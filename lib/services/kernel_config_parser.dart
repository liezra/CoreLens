import '../models/kernel_config.dart';

/// Parses `/proc/config.gz`-style kernel configuration text and the framed
/// output produced by [ShellCommands.kernelConfig].
class KernelConfigParser {
  KernelConfigParser._();

  static const String _sourceMarker = '@@CL:CONFIG@@source=';
  static final RegExp _disabledPattern =
      RegExp(r'^#\s*(CONFIG_[A-Za-z0-9_]+) is not set\s*$');
  static final RegExp _enabledPattern =
      RegExp(r'^(CONFIG_[A-Za-z0-9_]+)=(.*)$');

  /// Parses plain config text. Throws when no entries can be recognized.
  static List<KernelConfigEntry> parseEntries(String content) {
    final entries = <KernelConfigEntry>[];
    final seen = <String>{};
    for (final rawLine in content.split('\n')) {
      final line = rawLine.replaceAll('\r', '').trimRight();
      final disabled = _disabledPattern.firstMatch(line);
      if (disabled != null) {
        final name = disabled.group(1)!;
        if (seen.add(name)) {
          entries.add(
            KernelConfigEntry(
              name: name,
              rawValue: '未设置',
              state: KernelConfigState.disabled,
            ),
          );
        }
        continue;
      }
      final enabled = _enabledPattern.firstMatch(line);
      if (enabled == null) continue;
      final name = enabled.group(1)!;
      if (!seen.add(name)) continue;
      final value = enabled.group(2)!.trim();
      final KernelConfigState state;
      if (value == 'y') {
        state = KernelConfigState.builtIn;
      } else if (value == 'm') {
        state = KernelConfigState.module;
      } else {
        state = KernelConfigState.value;
      }
      entries.add(
        KernelConfigEntry(name: name, rawValue: value, state: state),
      );
    }
    return entries;
  }

  /// Decodes the full stdout of [ShellCommands.kernelConfig].
  static KernelConfigResult parseCommandOutput(String raw) {
    final markerIndex = raw.lastIndexOf(_sourceMarker);
    if (markerIndex < 0) {
      throw const FormatException('内核配置输出格式无法识别');
    }
    final meta = raw.substring(markerIndex);
    final source = RegExp(r'@@CL:CONFIG@@source=([^\s]+)')
            .firstMatch(meta)
            ?.group(1) ??
        '';
    final rc = int.tryParse(
          RegExp(r'@@CL:CONFIG@@rc=(\d+)').firstMatch(meta)?.group(1) ?? '',
        ) ??
        1;

    if (source == 'none') {
      return KernelConfigResult.unavailable(
        message: '当前内核没有导出 /proc/config.gz，也未找到可读的内核配置文件。'
            '这通常说明内核未启用 CONFIG_IKCONFIG_PROC。',
      );
    }
    if (rc != 0) {
      return KernelConfigResult.unavailable(
        source: source,
        message: '读取内核配置失败（错误码 $rc）。请确认内核配置可访问，且 gzip 解压可用。',
      );
    }
    final content = raw.substring(0, markerIndex).trimRight();
    if (content.trim().isEmpty) {
      return KernelConfigResult.unavailable(
        source: source,
        message: '内核配置文件为空，无法读取编译时配置。',
      );
    }
    final entries = parseEntries(content);
    if (entries.isEmpty) {
      return KernelConfigResult.unavailable(
        source: source,
        message: '内核配置内容无法识别，未找到 CONFIG_ 配置项。',
      );
    }
    return KernelConfigResult(
      entries: entries,
      available: true,
      source: source,
    );
  }
}
