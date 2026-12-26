import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/kernel_config.dart';
import '../models/partition_info.dart';
import '../models/root_grant.dart';
import '../models/section_state.dart';
import '../models/system_report.dart';
import 'backup_service.dart';
import 'cpu_monitor.dart';
import 'kernel_config_parser.dart';
import 'partition_parser.dart';
import 'root_backend.dart';
import 'shell_commands.dart';
import 'system_report_parser.dart';

/// Owns root access, the static system report, kernel config, partitions and
/// the live CPU monitor for the whole app.
class AppController extends ChangeNotifier {
  AppController({
    required this.backend,
    Duration cpuInterval = const Duration(milliseconds: 1500),
  })  : cpu = CpuMonitor(backend, interval: cpuInterval),
        backup = BackupService(backend);

  final RootBackend backend;
  final CpuMonitor cpu;
  final BackupService backup;

  RootPhase phase = RootPhase.requesting;
  RootGrant? grant;

  SectionState<SystemReport> report = const SectionState(loading: true);
  SectionState<KernelConfigResult> kernelConfig =
      const SectionState(loading: true);
  SectionState<List<PartitionInfo>> partitions =
      const SectionState(loading: true);

  bool _initialized = false;
  bool _rootBusy = false;
  bool _disposed = false;
  bool _foreground = true;

  bool get isRefreshing =>
      report.loading || kernelConfig.loading || partitions.loading;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await _requestRoot();
  }

  Future<void> retryRoot() async {
    if (_rootBusy || phase == RootPhase.granted) return;
    await _requestRoot();
  }

  Future<void> _requestRoot() async {
    if (_disposed || _rootBusy) return;
    _rootBusy = true;
    phase = RootPhase.requesting;
    grant = null;
    cpu.stop();
    _notify();
    try {
      RootGrant result;
      try {
        result = await backend.requestGrant();
      } catch (error) {
        result = RootGrant.denied(_humanize(error));
      }
      if (_disposed) return;
      grant = result;
      if (!result.granted) {
        phase = RootPhase.denied;
        report = const SectionState<SystemReport>(
          error: '需要 Root 权限',
          loading: false,
        );
        kernelConfig = const SectionState<KernelConfigResult>(
          error: '需要 Root 权限',
          loading: false,
        );
        partitions = const SectionState<List<PartitionInfo>>(
          error: '需要 Root 权限',
          loading: false,
        );
        _notify();
        return;
      }

      phase = RootPhase.granted;
      report = const SectionState(loading: true);
      kernelConfig = const SectionState(loading: true);
      partitions = const SectionState(loading: true);
      _notify();
      if (_foreground) cpu.start();
      await Future.wait<void>(<Future<void>>[
        _loadReport(),
        _loadConfig(),
        _loadPartitions(),
      ]);
    } finally {
      _rootBusy = false;
    }
  }

  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (phase != RootPhase.granted) return;
    if (foreground) {
      cpu.start();
    } else {
      cpu.stop();
    }
  }

  Future<void> refreshAll() async {
    if (_disposed || phase != RootPhase.granted) return;
    await Future.wait<void>(<Future<void>>[
      _loadReport(),
      _loadConfig(),
      _loadPartitions(),
    ]);
    if (_disposed) return;
    if (_foreground) {
      if (cpu.hasError || cpu.snapshot == null) {
        cpu.restart();
      } else {
        cpu.start();
      }
    }
  }

  Future<void> retryReport() async {
    if (phase != RootPhase.granted) return;
    await _loadReport();
  }

  Future<void> retryConfig() async {
    if (phase != RootPhase.granted) return;
    await _loadConfig();
  }

  Future<void> retryPartitions() async {
    if (phase != RootPhase.granted) return;
    await _loadPartitions();
  }

  Future<void> _loadReport() async {
    report = report.beginRefresh();
    _notify();
    try {
      final output = await backend.run(
        ShellCommands.systemReport,
        timeout: const Duration(seconds: 25),
      );
      if (_disposed) return;
      report = SectionState<SystemReport>(
        value: SystemReportParser.parse(output),
      );
    } catch (error) {
      if (_disposed) return;
      report = SectionState<SystemReport>(
        value: report.value,
        error: _humanize(error),
      );
    }
    _notify();
  }

  Future<void> _loadConfig() async {
    kernelConfig = kernelConfig.beginRefresh();
    _notify();
    try {
      final output = await backend.run(
        ShellCommands.kernelConfig,
        timeout: const Duration(seconds: 25),
      );
      if (_disposed) return;
      kernelConfig = SectionState<KernelConfigResult>(
        value: KernelConfigParser.parseCommandOutput(output),
      );
    } catch (error) {
      if (_disposed) return;
      kernelConfig = SectionState<KernelConfigResult>(
        value: kernelConfig.value,
        error: _humanize(error),
      );
    }
    _notify();
  }

  Future<void> _loadPartitions() async {
    partitions = partitions.beginRefresh();
    _notify();
    try {
      final output = await backend.run(
        ShellCommands.partitions,
        timeout: const Duration(seconds: 40),
      );
      if (_disposed) return;
      partitions = SectionState<List<PartitionInfo>>(
        value: PartitionParser.parse(output),
      );
    } catch (error) {
      if (_disposed) return;
      partitions = SectionState<List<PartitionInfo>>(
        value: partitions.value,
        error: _humanize(error),
      );
    }
    _notify();
  }

  String _humanize(Object error) {
    if (error is RootException) return error.message;
    if (error is FormatException) return error.message;
    return '读取失败，请检查 Root 权限后重试。';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    cpu.dispose();
    super.dispose();
    unawaited(backend.dispose());
  }
}
