import 'dart:async';
import 'dart:convert';

import '../core/formatters.dart';
import '../models/partition_info.dart';
import 'root_backend.dart';
import 'section_utils.dart';
import 'shell_commands.dart';

/// Result of checking whether a partition can be backed up right now.
class BackupPreparation {
  final bool ready;
  final String? error;
  final int freeBytes;
  final int requiredBytes;
  final String destinationDir;
  final String fileName;
  final int partitionBytes;

  const BackupPreparation({
    required this.ready,
    required this.error,
    required this.freeBytes,
    required this.requiredBytes,
    required this.destinationDir,
    required this.fileName,
    required this.partitionBytes,
  });

  String get destinationPath => '$destinationDir/$fileName';
}

class BackupProgress {
  final int bytes;
  final int totalBytes;
  final Duration elapsed;

  const BackupProgress({
    required this.bytes,
    required this.totalBytes,
    required this.elapsed,
  });

  double get fraction {
    if (totalBytes <= 0) return 0;
    return clamp01(bytes / totalBytes);
  }

  double get speedBytesPerSecond {
    final micros = elapsed.inMicroseconds;
    if (micros <= 0) return 0;
    return bytes / (micros / Duration.microsecondsPerSecond);
  }
}

class BackupResult {
  final bool success;
  final bool cancelled;
  final String? filePath;
  final String? message;
  final int bytes;
  final int expectedBytes;
  final Duration elapsed;

  const BackupResult({
    required this.success,
    required this.cancelled,
    this.filePath,
    this.message,
    this.bytes = 0,
    this.expectedBytes = 0,
    this.elapsed = Duration.zero,
  });

  String get messageOrFallback {
    if (message != null && message!.isNotEmpty) return message!;
    if (success) return '备份完成';
    if (cancelled) return '备份已取消';
    return '备份失败';
  }
}

class BackupTask {
  BackupTask._(this._backend, this._partition, this._fileName) {
    unawaited(_run());
  }

  final RootBackend _backend;
  final PartitionInfo _partition;
  final String _fileName;

  final StreamController<BackupProgress> _progress =
      StreamController<BackupProgress>();
  final Completer<BackupResult> _done = Completer<BackupResult>();
  final Stopwatch _watch = Stopwatch();
  final StringBuffer _output = StringBuffer();

  RootProcessHandle? _process;
  Timer? _pollTimer;
  bool _polling = false;
  bool _cancelRequested = false;
  bool _finished = false;

  String get fileName => _fileName;

  String get filePath => '${BackupService.destinationDir}/$_fileName';

  Stream<BackupProgress> get progress => _progress.stream;

  Future<BackupResult> get done => _done.future;

  Future<void> cancel() async {
    if (_finished || _cancelRequested) return;
    _cancelRequested = true;
    _stopPolling();
    if (_process == null) return;
    await _killOnce();
    if (!_finished) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!_finished) await _killOnce();
    }
  }

  String get _startCommand {
    final dir = shellQuote(BackupService.destinationDir);
    final pid = shellQuote(BackupService.pidFile);
    final source = shellQuote(_partition.devicePath);
    final destination = shellQuote(filePath);
    return 'mkdir -p $dir 2>/dev/null\n'
        'echo \$\$ > $pid\n'
        'exec dd if=$source of=$destination bs=4M 2>&1\n';
  }

  String get _finalizeCommand {
    final destination = shellQuote(filePath);
    return 'chmod 0644 $destination 2>/dev/null\n'
        'sync 2>/dev/null\n'
        'wc -c < $destination 2>/dev/null || echo 0\n';
  }

  Future<void> _run() async {
    _watch.start();
    try {
      final process = await _backend.start(_startCommand);
      _process = process;
      process.stdout.listen(_consumeOutput, onError: (_) {});
      process.stderr.listen(_consumeOutput, onError: (_) {});
      _startPolling();

      if (_cancelRequested) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await _killOnce();
      }

      final exitCode = await process.exitCode;
      _process = null;
      _stopPolling();

      if (_cancelRequested) {
        await _cleanup(removeDestination: true, removePid: true);
        _finishCancelled();
        return;
      }
      if (exitCode != 0) {
        await _cleanup(removeDestination: true, removePid: true);
        _finish(
          BackupResult(
            success: false,
            cancelled: false,
            message: _failureMessage(exitCode),
            bytes: 0,
            expectedBytes: _partition.sizeBytes,
            elapsed: _watch.elapsed,
          ),
        );
        return;
      }

      final output = await _backend.run(
        _finalizeCommand,
        timeout: const Duration(seconds: 180),
      );
      final actual = _parseTrailingInt(output);
      final expected = _partition.sizeBytes;
      if (actual == null ||
          actual <= 0 ||
          (expected > 0 && actual != expected)) {
        await _cleanup(removeDestination: true, removePid: true);
        final message = actual == null
            ? '无法读取备份文件大小，已删除未完成的镜像。'
            : '镜像大小校验失败：期望 ${formatBytes(expected)}，'
                  '实际 ${formatBytes(actual)}。已删除不完整的镜像。';
        _finish(
          BackupResult(
            success: false,
            cancelled: false,
            message: message,
            bytes: actual ?? 0,
            expectedBytes: expected,
            elapsed: _watch.elapsed,
          ),
        );
        return;
      }

      _emitProgress(actual);
      await _cleanup(removeDestination: false, removePid: true);
      _finish(
        BackupResult(
          success: true,
          cancelled: false,
          filePath: filePath,
          message: '镜像大小校验一致，已写入 Downloads。',
          bytes: actual,
          expectedBytes: expected,
          elapsed: _watch.elapsed,
        ),
      );
    } catch (error) {
      _process = null;
      _stopPolling();
      await _cleanup(removeDestination: true, removePid: true);
      if (_cancelRequested) {
        _finishCancelled();
      } else {
        _finish(
          BackupResult(
            success: false,
            cancelled: false,
            message: _humanize(error),
            bytes: 0,
            expectedBytes: _partition.sizeBytes,
            elapsed: _watch.elapsed,
          ),
        );
      }
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 750), (_) async {
      if (_finished || _cancelRequested || _polling) return;
      _polling = true;
      try {
        final output = await _backend.run(
          'wc -c < ${shellQuote(filePath)} 2>/dev/null || echo 0',
          timeout: const Duration(seconds: 8),
        );
        final bytes = _parseTrailingInt(output) ?? 0;
        if (!_finished && !_cancelRequested) {
          _emitProgress(bytes);
        }
      } catch (_) {
        // Transient poll failure: the final size verification is authoritative.
      } finally {
        _polling = false;
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _emitProgress(int bytes) {
    if (_finished || _cancelRequested) return;
    _progress.add(
      BackupProgress(
        bytes: bytes,
        totalBytes: _partition.sizeBytes,
        elapsed: _watch.elapsed,
      ),
    );
  }

  void _consumeOutput(List<int> chunk) {
    try {
      _output.write(utf8.decode(chunk, allowMalformed: true));
    } catch (_) {
      return;
    }
    if (_output.length > 3000) {
      final text = _output.toString();
      _output
        ..clear()
        ..write(text.substring(text.length - 1800));
    }
  }

  Future<void> _killOnce() async {
    final command = ShellCommands.backupKillTemplate.replaceAll(
      '__PIDFILE__',
      shellQuote(BackupService.pidFile),
    );
    try {
      await _backend.run(command, timeout: const Duration(seconds: 10));
    } catch (_) {
      // Best effort; cleanup and result handling still run.
    }
  }

  Future<void> _cleanup({
    required bool removeDestination,
    required bool removePid,
  }) async {
    final buffer = StringBuffer();
    if (removeDestination) {
      buffer.writeln('rm -f ${shellQuote(filePath)} 2>/dev/null');
    }
    if (removePid) {
      buffer.writeln('rm -f ${shellQuote(BackupService.pidFile)} 2>/dev/null');
    }
    buffer.writeln('true');
    try {
      await _backend.run(
        buffer.toString(),
        timeout: const Duration(seconds: 10),
      );
    } catch (_) {
      // Cleanup is best effort.
    }
  }

  String _failureMessage(int exitCode) {
    final detail = _output.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    final base = 'dd 写入失败（退出码 $exitCode），已删除不完整的镜像。';
    if (detail.isEmpty) return base;
    final clipped = detail.length > 180
        ? detail.substring(detail.length - 180)
        : detail;
    return '$base $clipped';
  }

  String _humanize(Object error) {
    if (error is RootException) return '备份失败：${error.message}';
    return '备份失败，请检查 Root 权限与存储空间后重试。';
  }

  void _finishCancelled() {
    _finish(
      const BackupResult(
        success: false,
        cancelled: true,
        message: '备份已取消，未完成的镜像已删除。',
      ),
    );
  }

  void _finish(BackupResult result) {
    if (_finished) return;
    _finished = true;
    _stopPolling();
    _progress.close();
    if (!_done.isCompleted) _done.complete(result);
  }

  static int? _parseTrailingInt(String raw) {
    final matches = RegExp(r'\d+').allMatches(raw).toList();
    if (matches.isEmpty) return null;
    return int.tryParse(matches.last.group(0)!);
  }
}

/// Handles raw GPT/block-device backups into the public Downloads folder.
class BackupService {
  BackupService(this._backend);

  final RootBackend _backend;

  static const String destinationDir = ShellCommands.backupDirectory;
  static const String pidFile = '/data/local/tmp/corelens_backup.pid';
  static const int reserveBytes = 32 * 1024 * 1024;

  static String sanitizeName(String name) {
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
    final trimmed = safe
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^[_.]+|[_.]+$'), '');
    return trimmed.isEmpty ? 'partition' : trimmed;
  }

  static String buildFileName(PartitionInfo partition, DateTime now) {
    return 'CoreLens_${sanitizeName(partition.name)}_'
        '${formatFileStamp(now)}.img';
  }

  static final RegExp _backupFilePattern = RegExp(
    r'^CoreLens_(.+)_\d{8}-\d{6}-\d{3}\.img$',
  );

  /// Counts backup images per [sanitizeName] key from the `B|filename` lines
  /// of the partition scan's `@@CL:BACKUPS@@` section.
  static Map<String, int> parseBackupListing(String content) {
    final counts = <String, int>{};
    for (final rawLine in content.split('\n')) {
      var line = rawLine.replaceAll('\r', '').trim();
      if (line.isEmpty) continue;
      if (line.startsWith('B|')) {
        line = line.substring(2).trim();
      }
      line = line.split('/').last;
      final match = _backupFilePattern.firstMatch(line);
      if (match == null) continue;
      final key = match.group(1);
      if (key == null || key.isEmpty) continue;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  /// Parses the whole partition scan output and extracts backup counts.
  static Map<String, int> parseBackupCounts(String raw) {
    return parseBackupListing(splitMarkedSections(raw)['BACKUPS'] ?? '');
  }

  Future<BackupPreparation> prepare(PartitionInfo partition) async {
    final fileName = buildFileName(partition, DateTime.now());
    final requiredBytes = partition.sizeBytes > 0
        ? partition.sizeBytes + reserveBytes
        : 0;

    BackupPreparation notReady(String message, {int freeBytes = 0}) {
      return BackupPreparation(
        ready: false,
        error: message,
        freeBytes: freeBytes,
        requiredBytes: requiredBytes,
        destinationDir: destinationDir,
        fileName: fileName,
        partitionBytes: partition.sizeBytes,
      );
    }

    if (partition.devicePath.trim().isEmpty) {
      return notReady('无法确定该分区的块设备路径。');
    }
    if (partition.sizeBytes <= 0) {
      return notReady('无法确定该分区的大小，不能安全备份。');
    }

    final dir = shellQuote(destinationDir);
    final source = shellQuote(partition.devicePath);
    final output = await _backend.run(
      'mkdir -p $dir 2>/dev/null\n'
      'if [ -d $dir ]; then echo "DIR_OK=1"; else echo "DIR_OK=0"; fi\n'
      'if [ -r $source ]; then echo "SRC_OK=1"; else echo "SRC_OK=0"; fi\n'
      'df -kP /data 2>/dev/null | tail -n 1\n',
      timeout: const Duration(seconds: 15),
    );

    var dirOk = false;
    var sourceOk = false;
    int? freeKb;
    final dfLine = RegExp(r'^(\S+)\s+(\d+)\s+(\d+)\s+(\d+)\s+\d+%');
    for (final rawLine in output.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('DIR_OK=')) {
        dirOk = line.endsWith('=1');
        continue;
      }
      if (line.startsWith('SRC_OK=')) {
        sourceOk = line.endsWith('=1');
        continue;
      }
      final match = dfLine.firstMatch(line);
      if (match != null) {
        freeKb = int.tryParse(match.group(4) ?? '');
      }
    }

    if (!dirOk) {
      return notReady('无法创建备份目录。请确认 /storage/emulated/0 已挂载，且 Root 权限可写入存储。');
    }
    if (!sourceOk) {
      return notReady('无法读取该分区的块设备节点：${partition.devicePath}');
    }
    if (freeKb == null) {
      return notReady('无法读取 /data 的剩余空间。');
    }
    final freeBytes = freeKb * 1024;
    if (requiredBytes <= 0) {
      return notReady('无法计算备份所需空间。', freeBytes: freeBytes);
    }
    if (freeBytes < requiredBytes) {
      return notReady(
        '剩余空间不足：需要 ${formatBytes(requiredBytes)}'
        '（镜像 ${formatBytes(partition.sizeBytes)} + 32 MB 缓冲），'
        '当前可用 ${formatBytes(freeBytes)}。',
        freeBytes: freeBytes,
      );
    }

    return BackupPreparation(
      ready: true,
      error: null,
      freeBytes: freeBytes,
      requiredBytes: requiredBytes,
      destinationDir: destinationDir,
      fileName: fileName,
      partitionBytes: partition.sizeBytes,
    );
  }

  BackupTask startBackup({
    required PartitionInfo partition,
    required String fileName,
  }) {
    return BackupTask._(_backend, partition, fileName);
  }
}
