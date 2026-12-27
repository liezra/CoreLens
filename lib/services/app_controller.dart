import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_section.dart';
import '../models/kernel_config.dart';
import '../models/partition_info.dart';
import '../models/root_grant.dart';
import '../models/section_state.dart';
import '../models/storage_chip.dart';
import '../models/system_report.dart';
import 'backup_service.dart';
import 'cpu_direct_reader.dart';
import 'cpu_monitor.dart';
import 'kernel_config_parser.dart';
import 'partition_parser.dart';
import 'root_backend.dart';
import 'shell_commands.dart';
import 'system_report_parser.dart';

/// Owns root access, the system report, lazily scanned kernel config and
/// partitions, and the live CPU monitor.
///
/// Data policy:
/// * the static system report is loaded once after root is granted;
/// * kernel config and partitions are scanned the first time their screen is
///   opened and then cached for the rest of the session;
/// * CPU sampling only runs while the processor tab is visible and the app is
///   in the foreground.
class AppController extends ChangeNotifier {
  AppController({
    required this.backend,
    CpuDirectReader? cpuReader,
    Duration cpuInterval = const Duration(milliseconds: 2500),
  }) : cpu = CpuMonitor(
         backend,
         interval: cpuInterval,
         directReader: cpuReader,
       ),
       backup = BackupService(backend);

  final RootBackend backend;
  final CpuMonitor cpu;
  final BackupService backup;

  RootPhase phase = RootPhase.requesting;
  RootGrant? grant;

  SectionState<SystemReport> report = const SectionState(loading: true);
  SectionState<KernelConfigResult> kernelConfig =
      const SectionState<KernelConfigResult>();
  SectionState<List<PartitionInfo>> partitions =
      const SectionState<List<PartitionInfo>>();
  StorageChipInfo? storageChip;

  AppSection _activeSection = AppSection.overview;
  bool _initialized = false;
  bool _rootBusy = false;
  bool _disposed = false;
  bool _foreground = true;

  bool _configRequested = false;
  Future<void>? _configInFlight;
  bool _partitionsRequested = false;
  Future<void>? _partitionsInFlight;
  Map<String, int> _backupCounts = const <String, int>{};

  AppSection get activeSection => _activeSection;

  /// Whether the refresh indicator should spin for the section on screen.
  bool get isActiveSectionLoading {
    switch (_activeSection) {
      case AppSection.overview:
      case AppSection.device:
      case AppSection.kernel:
        return report.loading;
      case AppSection.cpu:
        return false;
      case AppSection.partitions:
        return partitions.loading;
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await _requestRoot();
  }

  Future<void> retryRoot() async {
    if (_rootBusy || phase == RootPhase.granted) return;
    await _requestRoot();
  }

  /// Called by the shell when a tab becomes visible.
  void activateSection(AppSection section) {
    if (_activeSection == section) {
      _syncCpuMonitor();
      return;
    }
    _activeSection = section;
    if (section == AppSection.partitions) {
      unawaited(ensurePartitionsLoaded());
    }
    _syncCpuMonitor();
    _notify();
  }

  Future<void> _requestRoot() async {
    if (_disposed || _rootBusy) return;
    _rootBusy = true;
    phase = RootPhase.requesting;
    grant = null;
    _activeSection = AppSection.overview;
    cpu.stop();
    _resetLazySections();
    report = const SectionState<SystemReport>(loading: true);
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
        report = const SectionState<SystemReport>(error: '需要 Root 权限');
        _notify();
        return;
      }

      phase = RootPhase.granted;
      report = const SectionState<SystemReport>(loading: true);
      _resetLazySections();
      _notify();
      await _loadReport();
      if (_disposed) return;
      _syncCpuMonitor();
    } finally {
      _rootBusy = false;
    }
  }

  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (foreground) {
      _syncCpuMonitor();
    } else {
      // Keep the last values on screen while the system animates into
      // recents; sampling stops without triggering a repaint storm.
      cpu.pause();
    }
  }

  void _syncCpuMonitor() {
    final shouldRun =
        !_disposed &&
        phase == RootPhase.granted &&
        _foreground &&
        _activeSection == AppSection.cpu;
    if (shouldRun) {
      cpu.start();
    } else {
      cpu.stop(notify: false);
    }
  }

  void _resetLazySections() {
    kernelConfig = const SectionState<KernelConfigResult>();
    partitions = const SectionState<List<PartitionInfo>>();
    storageChip = null;
    _backupCounts = const <String, int>{};
    _configRequested = false;
    _configInFlight = null;
    _partitionsRequested = false;
    _partitionsInFlight = null;
  }

  /// Number of backup images currently found for [partition].
  int backupCountFor(PartitionInfo partition) {
    return _backupCounts[BackupService.sanitizeName(partition.name)] ?? 0;
  }

  bool isBackedUp(PartitionInfo partition) => backupCountFor(partition) > 0;

  /// Called by the partition sheet after a verified backup image was written.
  void markBackupCompleted(PartitionInfo partition) {
    if (_disposed) return;
    final key = BackupService.sanitizeName(partition.name);
    _backupCounts = <String, int>{
      ..._backupCounts,
      key: (_backupCounts[key] ?? 0) + 1,
    };
    _notify();
  }

  /// Loads the kernel config once, when the config screen is first opened.
  Future<void> ensureKernelConfigLoaded() async {
    if (_disposed || phase != RootPhase.granted) return;
    final inFlight = _configInFlight;
    if (inFlight != null) return inFlight;
    if (_configRequested) return;
    _configRequested = true;
    final future = _loadConfig();
    _configInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_configInFlight, future)) _configInFlight = null;
    }
  }

  /// Loads partitions once, when the partitions tab is first opened.
  Future<void> ensurePartitionsLoaded() async {
    if (_disposed || phase != RootPhase.granted) return;
    final inFlight = _partitionsInFlight;
    if (inFlight != null) return inFlight;
    if (_partitionsRequested) return;
    _partitionsRequested = true;
    final future = _loadPartitions();
    _partitionsInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_partitionsInFlight, future)) _partitionsInFlight = null;
    }
  }

  /// Refreshes only the data relevant to the section currently on screen.
  Future<void> refreshActiveSection() async {
    if (_disposed || phase != RootPhase.granted) return;
    switch (_activeSection) {
      case AppSection.overview:
      case AppSection.device:
      case AppSection.kernel:
        await _loadReport();
        return;
      case AppSection.cpu:
        cpu.restart();
        return;
      case AppSection.partitions:
        await _loadPartitions();
        return;
    }
  }

  Future<void> retryReport() async {
    if (phase != RootPhase.granted) return;
    await _loadReport();
  }

  Future<void> retryConfig() async {
    if (phase != RootPhase.granted) return;
    _configRequested = true;
    await _loadConfig();
  }

  Future<void> retryPartitions() async {
    if (phase != RootPhase.granted) return;
    _partitionsRequested = true;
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
        timeout: const Duration(seconds: 60),
      );
      if (_disposed) return;
      partitions = SectionState<List<PartitionInfo>>(
        value: PartitionParser.parse(output),
      );
      storageChip = PartitionParser.parseStorageChip(output);
      _backupCounts = BackupService.parseBackupCounts(output);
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
