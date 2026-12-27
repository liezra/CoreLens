import '../core/formatters.dart';
import '../models/partition_info.dart';
import '../models/storage_chip.dart';
import 'section_utils.dart';

class _RawEntry {
  final PartitionKind kind;
  final String name;
  final String linkPath;
  final String realPath;

  const _RawEntry({
    required this.kind,
    required this.name,
    required this.linkPath,
    required this.realPath,
  });
}

class _FileRecord {
  final String realPath;
  final int sizeBytes;
  final bool readOnly;
  final int? errors;
  final String life;
  final String eol;
  final String fsType;
  final String health;
  final String state;

  const _FileRecord({
    required this.realPath,
    required this.sizeBytes,
    required this.readOnly,
    required this.errors,
    required this.life,
    required this.eol,
    required this.fsType,
    required this.health,
    required this.state,
  });
}

class _MountRecord {
  final String source;
  final String canon;
  final String mountPoint;
  final String fsType;
  final String options;

  const _MountRecord({
    required this.source,
    required this.canon,
    required this.mountPoint,
    required this.fsType,
    required this.options,
  });

  bool get readOnly {
    final parts = options.split(',');
    return parts.contains('ro');
  }
}

class _DfRecord {
  final int totalKb;
  final int usedKb;
  final int availableKb;
  final String mountPoint;

  const _DfRecord({
    required this.totalKb,
    required this.usedKb,
    required this.availableKb,
    required this.mountPoint,
  });
}

class _HealthValues {
  final String flashLifeLabel;
  final String preEolLabel;
  final String deviceHealthLabel;
  final String deviceStateLabel;
  final PartitionHealth health;
  final String healthNote;

  const _HealthValues({
    required this.flashLifeLabel,
    required this.preEolLabel,
    required this.deviceHealthLabel,
    required this.deviceStateLabel,
    required this.health,
    required this.healthNote,
  });
}

/// Parses the output of [ShellCommands.partitions].
class PartitionParser {
  PartitionParser._();

  static final RegExp _dfPattern = RegExp(
    r'^(\S+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)%\s+(.+?)\s*$',
  );

  static List<PartitionInfo> parse(String raw) {
    final sections = splitMarkedSections(raw);
    if (!sections.containsKey('ENTRIES')) {
      throw const FormatException('分区信息输出格式无法识别');
    }

    final mounts = _parseMounts(sections['MOUNTS'] ?? '');
    final df = _parseDf(sections['DF'] ?? '');
    final files = _parseFiles(sections['FILES'] ?? '');
    final blkid = _parseBlkid(sections['BLKID'] ?? '');
    final rawEntries = _parseEntries(sections['ENTRIES'] ?? '');

    final entries = <String, _RawEntry>{};
    for (final entry in rawEntries) {
      final existing = entries[entry.realPath];
      if (existing == null) {
        entries[entry.realPath] = entry;
      } else if (existing.kind == PartitionKind.physical &&
          entry.kind == PartitionKind.logical) {
        // The mapper name is the nicer, user-facing name for dm devices.
        entries[entry.realPath] = entry;
      }
    }

    final mountsByCanon = <String, List<_MountRecord>>{};
    for (final mount in mounts) {
      mountsByCanon.putIfAbsent(mount.canon, () => <_MountRecord>[]).add(mount);
      // Devices created by init without a mapper symlink are still partitions.
      if (mount.canon.startsWith('/dev/block/dm-') &&
          !entries.containsKey(mount.canon)) {
        entries[mount.canon] = _RawEntry(
          kind: PartitionKind.logical,
          name: mount.canon.split('/').last,
          linkPath: mount.source,
          realPath: mount.canon,
        );
      }
    }

    final nameCounts = <String, int>{};
    for (final entry in entries.values) {
      nameCounts.update(entry.name, (value) => value + 1, ifAbsent: () => 1);
    }

    // Storage device-wide health attributes, used when a partition (logical
    // dm devices in particular) has no sysfs attributes of its own.
    String fallback(String Function(_FileRecord record) selector) {
      for (final record in files.values) {
        final value = selector(record);
        if (value.isNotEmpty) return value;
      }
      return '';
    }

    final fallbackLife = fallback((record) => record.life);
    final fallbackEol = fallback((record) => record.eol);
    final fallbackHealth = fallback((record) => record.health);
    final fallbackState = fallback((record) => record.state);

    final partitions = <PartitionInfo>[];
    for (final entry in entries.values) {
      final file = files[entry.realPath];
      final candidates =
          (mountsByCanon[entry.realPath] ?? const <_MountRecord>[])
              .where((mount) => mount.fsType != 'overlay')
              .toList()
            ..sort(
              (a, b) => a.mountPoint.length.compareTo(b.mountPoint.length),
            );
      final mount = candidates.isEmpty ? null : candidates.first;
      final dfRecord = mount == null ? null : df[mount.mountPoint];

      final fsType = firstNonEmpty([
        file?.fsType,
        mount?.fsType,
        blkid[entry.realPath],
      ], fallback: 'raw');
      var sizeBytes = file?.sizeBytes ?? 0;
      if (sizeBytes <= 0 && dfRecord != null) {
        sizeBytes = dfRecord.totalKb * 1024;
      }

      final life = firstNonEmpty([file?.life, fallbackLife]);
      final eol = firstNonEmpty([file?.eol, fallbackEol]);
      final healthRaw = firstNonEmpty([file?.health, fallbackHealth]);
      final stateRaw = firstNonEmpty([file?.state, fallbackState]);
      final health = _evaluateHealth(
        errors: file?.errors,
        flashLife: life,
        preEol: eol,
        deviceHealth: healthRaw,
        deviceState: stateRaw,
      );

      final count = nameCounts[entry.name] ?? 1;
      final displayName = count > 1
          ? '${entry.name}·${entry.kind == PartitionKind.logical ? 'dm' : 'raw'}'
          : entry.name;

      partitions.add(
        PartitionInfo(
          name: displayName,
          kind: entry.kind,
          linkPath: entry.linkPath,
          devicePath: entry.realPath,
          fsType: fsType,
          blockReadOnly: file?.readOnly ?? false,
          mountReadOnly: mount?.readOnly ?? false,
          mounted: mount != null,
          mountPoint: mount?.mountPoint ?? '',
          mountOptions: mount?.options ?? '',
          sizeBytes: sizeBytes,
          usedBytes: dfRecord == null ? null : dfRecord.usedKb * 1024,
          availableBytes: dfRecord == null ? null : dfRecord.availableKb * 1024,
          dfTotalBytes: dfRecord == null ? null : dfRecord.totalKb * 1024,
          fsErrors: file?.errors,
          flashLife: life,
          preEol: eol,
          deviceHealth: healthRaw,
          deviceState: stateRaw,
          flashLifeLabel: health.flashLifeLabel,
          preEolLabel: health.preEolLabel,
          deviceHealthLabel: health.deviceHealthLabel,
          deviceStateLabel: health.deviceStateLabel,
          healthNote: health.healthNote,
          health: health.health,
        ),
      );
    }

    if (partitions.isEmpty) {
      throw const FormatException('未发现任何分区（by-name 与 mapper 均为空）');
    }
    partitions.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return partitions;
  }

  /// Parses the optional `@@CL:STORAGE@@` section produced by the partition
  /// scan. Returns `null` when the section is absent (for example when the
  /// kernel exposes neither UFS nor eMMC sysfs nodes).
  static StorageChipInfo? parseStorageChip(String raw) {
    final sections = splitMarkedSections(raw);
    final content = sections['STORAGE'];
    if (content == null) return null;
    final values = parseKeyValueLines(content);
    final typeRaw = (values['TYPE'] ?? '').trim().toLowerCase();
    final type = typeRaw == 'ufs'
        ? StorageChipType.ufs
        : typeRaw == 'emmc'
        ? StorageChipType.emmc
        : StorageChipType.unknown;
    final life = values['LIFE'] ?? '';
    final preEol = values['EOL'] ?? '';
    final deviceHealth = values['HEALTH'] ?? '';
    final deviceState = values['STATE'] ?? '';
    final evaluated = _evaluateHealth(
      errors: null,
      flashLife: life,
      preEol: preEol,
      deviceHealth: deviceHealth,
      deviceState: deviceState,
      eolPrefix: type == StorageChipType.ufs ? 'UFS 寿命预警' : 'eMMC 寿命预警',
    );
    final hasLifeValue = RegExp(r'0x[0-9a-fA-F]+')
        .allMatches(life)
        .any((match) => (parseIntAuto(match.group(0)) ?? 0) != 0);
    final hasHealthData =
        hasLifeValue ||
        evaluated.preEolLabel.isNotEmpty ||
        deviceHealth.trim().isNotEmpty ||
        deviceState.trim().isNotEmpty;
    return StorageChipInfo(
      type: type,
      name: (values['NAME'] ?? '').trim(),
      lifeLabel: evaluated.flashLifeLabel,
      preEolLabel: evaluated.preEolLabel,
      deviceHealthLabel: evaluated.deviceHealthLabel,
      deviceStateLabel: evaluated.deviceStateLabel,
      health: evaluated.health,
      hasHealthData: hasHealthData,
      healthNote: hasHealthData
          ? evaluated.healthNote
          : '内核未暴露寿命 / EOL / 健康数据，无法判断芯片健康状态。',
    );
  }

  static List<_RawEntry> _parseEntries(String content) {
    final entries = <_RawEntry>[];
    for (final rawLine in content.split('\n')) {
      final line = rawLine.replaceAll('\r', '').trim();
      if (!line.startsWith('E|')) continue;
      final parts = line.split('|');
      if (parts.length < 5) continue;
      final kind = parts[1] == 'L'
          ? PartitionKind.logical
          : PartitionKind.physical;
      final name = parts[2].trim();
      final linkPath = parts[3].trim();
      final realPath = parts[4].trim();
      if (name.isEmpty || realPath.isEmpty) continue;
      entries.add(
        _RawEntry(
          kind: kind,
          name: name,
          linkPath: linkPath,
          realPath: realPath,
        ),
      );
    }
    return entries;
  }

  static List<_MountRecord> _parseMounts(String content) {
    final mounts = <_MountRecord>[];
    for (final rawLine in content.split('\n')) {
      final line = rawLine.replaceAll('\r', '').trim();
      if (!line.startsWith('M|')) continue;
      final parts = line.split('|');
      if (parts.length < 6) continue;
      mounts.add(
        _MountRecord(
          source: parts[1],
          canon: parts[2],
          mountPoint: parts[3],
          fsType: parts[4],
          options: parts.sublist(5).join('|'),
        ),
      );
    }
    return mounts;
  }

  static Map<String, _DfRecord> _parseDf(String content) {
    final result = <String, _DfRecord>{};
    for (final rawLine in content.split('\n')) {
      final line = rawLine.replaceAll('\r', '').trim();
      if (line.isEmpty || line.startsWith('Filesystem')) continue;
      final match = _dfPattern.firstMatch(line);
      if (match == null) continue;
      final record = _DfRecord(
        totalKb: int.tryParse(match.group(2)!) ?? 0,
        usedKb: int.tryParse(match.group(3)!) ?? 0,
        availableKb: int.tryParse(match.group(4)!) ?? 0,
        mountPoint: match.group(6)!.trim(),
      );
      result.putIfAbsent(record.mountPoint, () => record);
    }
    return result;
  }

  static Map<String, _FileRecord> _parseFiles(String content) {
    final records = <String, _FileRecord>{};
    for (final rawLine in content.split('\n')) {
      final line = rawLine.replaceAll('\r', '').trimRight();
      if (!line.startsWith('F|')) continue;
      final parts = line.split('|');
      if (parts.length < 11) continue;
      final realPath = parts[1].trim();
      if (realPath.isEmpty) continue;
      final sizeBlocks = int.tryParse(parts[2].trim()) ?? 0;
      final sizeBytes = sizeBlocks > 0 ? sizeBlocks * 512 : 0;
      records[realPath] = _FileRecord(
        realPath: realPath,
        sizeBytes: sizeBytes,
        readOnly: parts[3].trim() == '1',
        errors: parseIntAuto(parts[4]),
        life: parts[5].trim(),
        eol: parts[6].trim(),
        fsType: parts[7].trim(),
        health: parts[8].trim(),
        state: parts[9].trim(),
      );
    }
    return records;
  }

  /// Parses batched `blkid` output such as
  /// `/dev/block/sda12: TYPE="ext4" LABEL="..."`.
  ///
  /// Filesystem types for mounted partitions come from `/proc/mounts`; this
  /// map fills in the type for unmounted partitions without starting a root
  /// process for each one.
  static Map<String, String> _parseBlkid(String content) {
    final types = <String, String>{};
    final typePattern = RegExp(r'TYPE="([^"]*)"');
    for (final rawLine in content.split('\n')) {
      final line = rawLine.replaceAll('\r', '').trim();
      final colon = line.indexOf(':');
      if (colon <= 0) continue;
      final path = line.substring(0, colon).trim();
      final match = typePattern.firstMatch(line.substring(colon + 1));
      if (path.isEmpty || match == null) continue;
      final type = match.group(1)?.trim() ?? '';
      if (type.isNotEmpty) types[path] = type;
    }
    return types;
  }

  static _HealthValues _evaluateHealth({
    required int? errors,
    required String flashLife,
    required String preEol,
    required String deviceHealth,
    required String deviceState,
    String eolPrefix = 'eMMC 寿命预警',
  }) {
    final flashLifeLabel = _flashLifeLabel(flashLife);
    final preEolValue = parseIntAuto(preEol);
    final preEolLabel = _preEolLabel(preEolValue);
    final deviceHealthLabel = deviceHealth.trim();
    final deviceStateLabel = deviceState.trim();

    var health = PartitionHealth.good;
    void raise(PartitionHealth next) {
      final rank = {
        PartitionHealth.good: 0,
        PartitionHealth.warning: 1,
        PartitionHealth.critical: 2,
      };
      if (rank[next]! > rank[health]!) health = next;
    }

    final notes = <String>[];
    var hasSignal = false;

    if (errors != null) {
      hasSignal = true;
      notes.add('文件系统错误计数 $errors');
      if (errors > 0) raise(PartitionHealth.critical);
    }

    if (flashLifeLabel.isNotEmpty) {
      hasSignal = true;
      notes.add('闪存寿命估算 $flashLifeLabel');
      final lifeBytes = _hexBytes(flashLife);
      if (lifeBytes.any((byte) => byte >= 0x0B)) {
        raise(PartitionHealth.warning);
      }
    }

    if (preEolValue != null && preEolValue != 0) {
      hasSignal = true;
      notes.add('$eolPrefix $preEolLabel');
      if (preEolValue == 2) raise(PartitionHealth.warning);
      if (preEolValue >= 3) raise(PartitionHealth.critical);
    }

    if (deviceHealthLabel.isNotEmpty) {
      hasSignal = true;
      notes.add('存储健康 $deviceHealthLabel');
      final lower = deviceHealthLabel.toLowerCase();
      if (RegExp(r'fatal|fail|critical|unsafe|dead|offline|error')
          .hasMatch(lower)) {
        raise(PartitionHealth.critical);
      } else if (lower.contains('warn')) {
        raise(PartitionHealth.warning);
      }
    }

    if (deviceStateLabel.isNotEmpty) {
      hasSignal = true;
      notes.add('存储状态 $deviceStateLabel');
      final lower = deviceStateLabel.toLowerCase();
      if (RegExp(r'offline|dead|fail|fault|error').hasMatch(lower)) {
        raise(PartitionHealth.critical);
      } else if (lower.contains('warn')) {
        raise(PartitionHealth.warning);
      }
    }

    final String healthNote;
    if (!hasSignal) {
      healthNote = '未发现异常（内核未暴露更详细的健康数据）。';
    } else {
      final verdict = health == PartitionHealth.critical
          ? '检测到异常信号，请尽快备份重要数据。'
          : health == PartitionHealth.warning
          ? '存在需要注意的信号，建议及时备份。'
          : '未发现异常。';
      healthNote = '${notes.join('；')}。$verdict';
    }

    return _HealthValues(
      flashLifeLabel: flashLifeLabel,
      preEolLabel: preEolLabel,
      deviceHealthLabel: deviceHealthLabel,
      deviceStateLabel: deviceStateLabel,
      health: health,
      healthNote: healthNote,
    );
  }

  static List<int> _hexBytes(String raw) {
    final bytes = <int>[];
    for (final match in RegExp(r'0x[0-9a-fA-F]+').allMatches(raw)) {
      final value = int.tryParse(match.group(0)!.substring(2), radix: 16);
      if (value != null) bytes.add(value);
    }
    return bytes;
  }

  static String _flashLifeLabel(String raw) {
    final bytes = _hexBytes(raw);
    if (bytes.isEmpty) return '';
    String describe(int byte) {
      if (byte == 0) return '未定义';
      if (byte >= 0x01 && byte <= 0x0A) {
        return '${(byte - 1) * 10}%–${byte * 10}%';
      }
      if (byte == 0x0B) return '已超出估算';
      return '0x${byte.toRadixString(16).padLeft(2, '0')}';
    }

    final parts = <String>[];
    for (var i = 0; i < bytes.length && i < 2; i++) {
      parts.add('${String.fromCharCode(65 + i)} ${describe(bytes[i])}');
    }
    return parts.join(' · ');
  }

  static String _preEolLabel(int? value) {
    switch (value) {
      case 0:
      case null:
        return '';
      case 1:
        return '正常（0x01）';
      case 2:
        return '警告：寿命已使用约 80%（0x02）';
      case 3:
        return '紧急：寿命已使用约 90%（0x03）';
      default:
        return '0x${value.toRadixString(16).padLeft(2, '0')}';
    }
  }
}
