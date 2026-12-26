import 'dart:async';

import 'package:corelens/models/root_grant.dart';
import 'package:corelens/services/backup_service.dart';
import 'package:corelens/services/root_backend.dart';
import 'package:corelens/services/shell_commands.dart';

import 'fixtures.dart';

/// A deterministic root backend double used by unit and widget tests.
class FakeRootBackend implements RootBackend {
  FakeRootBackend({
    List<RootGrant>? grantResults,
    List<String>? cpuOutputs,
    String? reportOutput,
    String? configOutput,
    String? partitionsOutput,
    this.freeDataKb = 123000000,
    this.prepareDirWritable = true,
    this.prepareSrcReadable = true,
    this.backupExitCode = 0,
    this.backupReturnBytes,
    this.backupStartDelay = const Duration(milliseconds: 30),
    this.holdBackup = false,
  })  : grantResults = grantResults ??
            <RootGrant>[
              const RootGrant.granted(
                manager: 'SukiSU Ultra',
                version: 'ksud 4.3.0-r2 (uapi: 6)',
              ),
            ],
        cpuOutputs = cpuOutputs ??
            <String>[
              cpuSampleFixture(second: false),
              cpuSampleFixture(second: true),
            ],
        reportOutput = reportOutput ?? reportFixture(),
        configOutput = configOutput ?? configFixture(),
        partitionsOutput = partitionsOutput ?? partitionsFixture();

  final List<RootGrant> grantResults;
  final List<String> cpuOutputs;
  final String reportOutput;
  final String configOutput;
  final String partitionsOutput;
  final int freeDataKb;
  final bool prepareDirWritable;
  final bool prepareSrcReadable;
  final int backupExitCode;
  final int? backupReturnBytes;
  final Duration backupStartDelay;
  final bool holdBackup;

  int grantCalls = 0;
  int cpuCalls = 0;
  int systemReportCalls = 0;
  int kernelConfigCalls = 0;
  int partitionCalls = 0;
  int prepareCalls = 0;
  int startCalls = 0;
  int cleanupCalls = 0;
  int killCalls = 0;
  int? _lastBackupBytes;
  Timer? _autoExitTimer;
  Completer<int>? _activeExit;
  String? lastStartCommand;

  @override
  Future<void> dispose() async {}

  @override
  @override
  Future<RootGrant> requestGrant() async {
    final index = grantCalls < grantResults.length
        ? grantCalls
        : grantResults.length - 1;
    grantCalls++;
    return grantResults[index];
  }

  @override
  @override
  Future<String> run(
    String command, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    if (command == ShellCommands.systemReport) {
      systemReportCalls++;
      return reportOutput;
    }
    if (command == ShellCommands.kernelConfig) {
      kernelConfigCalls++;
      return configOutput;
    }
    if (command == ShellCommands.partitions) {
      partitionCalls++;
      return partitionsOutput;
    }
    if (command.contains('@@CL:CPU_FREQ@@')) {
      final index =
          cpuCalls < cpuOutputs.length ? cpuCalls : cpuOutputs.length - 1;
      cpuCalls++;
      return cpuOutputs[index];
    }
    if (command.contains('DIR_OK=')) {
      prepareCalls++;
      final dir = prepareDirWritable ? 1 : 0;
      final src = prepareSrcReadable ? 1 : 0;
      return 'DIR_OK=$dir\nSRC_OK=$src\n'
          '/data 250000000 127000000 $freeDataKb 51% /data\n';
    }
    if (command.contains('wc -c <') &&
        command.contains(BackupService.destinationDir)) {
      return '${_lastBackupBytes ?? 0}\n';
    }
    if (command.contains('rm -f')) {
      cleanupCalls++;
      return '';
    }
    if (command.contains('kill -TERM')) {
      killCalls++;
      _autoExitTimer?.cancel();
      _autoExitTimer = null;
      final exit = _activeExit;
      if (exit != null && !exit.isCompleted) exit.complete(-15);
      return '';
    }
    if (command.trim() == 'true') {
      return '';
    }
    throw StateError('FakeRootBackend received unexpected command:\n$command');
  }

  @override
  @override
  Future<RootProcessHandle> start(String command) async {
    if (!command.contains('exec dd if=')) {
      throw StateError('FakeRootBackend received unexpected start command:\n$command');
    }
    startCalls++;
    lastStartCommand = command;
    final sourceMatch = RegExp(r"if='([^']+)'").firstMatch(command);
    final source = sourceMatch?.group(1) ?? '';
    var expectedBytes = 1024;
    try {
      expectedBytes = fixturePartitions()
          .firstWhere((partition) => partition.devicePath == source)
          .sizeBytes;
    } catch (_) {
      // Keep the small fallback for deliberately unusual test commands.
    }
    _lastBackupBytes = backupReturnBytes ?? expectedBytes;
    final exit = Completer<int>();
    _activeExit = exit;
    final handle = _FakeProcessHandle(exit);
    if (!holdBackup) {
      _autoExitTimer?.cancel();
      _autoExitTimer = Timer(backupStartDelay, () {
        _autoExitTimer = null;
        if (!exit.isCompleted) exit.complete(backupExitCode);
      });
    }
    return handle;
  }

  /// Lets a test finish a backup started with [holdBackup] enabled.
  void completeBackup(int exitCode) {
    _autoExitTimer?.cancel();
    _autoExitTimer = null;
    final exit = _activeExit;
    if (exit != null && !exit.isCompleted) exit.complete(exitCode);
  }
}

class _FakeProcessHandle implements RootProcessHandle {
  _FakeProcessHandle(this._exitCode);

  final Completer<int> _exitCode;

  @override
  Stream<List<int>> get stdout => const Stream<List<int>>.empty();

  @override
  Stream<List<int>> get stderr => const Stream<List<int>>.empty();

  @override
  Future<int> get exitCode => _exitCode.future;

  @override
  bool kill() {
    if (!_exitCode.isCompleted) _exitCode.complete(-9);
    return true;
  }
}
