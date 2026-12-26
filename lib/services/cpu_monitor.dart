import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/formatters.dart';
import '../models/cpu_live.dart';
import 'cpu_parsers.dart';
import 'root_backend.dart';
import 'shell_commands.dart';

/// Polls `/proc/stat` and cpufreq sysfs on a root shell and exposes live
/// per-core frequency and utilisation values.
class CpuMonitor extends ChangeNotifier {
  CpuMonitor(
    this._backend, {
    this.interval = const Duration(milliseconds: 1500),
  });

  final RootBackend _backend;
  final Duration interval;
  static const Duration _retryInterval = Duration(milliseconds: 3000);
  static const int _historyLength = 36;

  CpuRawReading? _previous;
  CpuLiveSnapshot? _snapshot;
  String? _errorMessage;
  final List<double> _history = <double>[];
  List<double> _historyView = const <double>[];
  bool _running = false;
  bool _disposed = false;
  int _generation = 0;
  Timer? _waitTimer;
  Completer<void>? _waitCompleter;

  CpuLiveSnapshot? get snapshot => _snapshot;
  bool get running => _running;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  List<double> get history => _historyView;

  bool _isCurrent(int generation) =>
      _running && !_disposed && generation == _generation;

  void start() {
    if (_disposed || _running) return;
    _launch();
  }

  /// Re-seeds the sampler, e.g. after a sampling error or manual refresh.
  void restart() {
    if (_disposed) return;
    _generation++;
    _running = false;
    _cancelWait();
    _previous = null;
    _errorMessage = null;
    _launch();
  }

  void stop() {
    if (!_running) return;
    _running = false;
    _generation++;
    _cancelWait();
    if (!_disposed) notifyListeners();
  }

  void _launch() {
    _cancelWait();
    _running = true;
    _previous = null;
    final generation = ++_generation;
    notifyListeners();
    unawaited(_run(generation));
  }

  Future<CpuSampleReading> _collect() async {
    final output = await _backend.run(
      ShellCommands.cpuSample,
      timeout: const Duration(seconds: 8),
    );
    return CpuSampleParser.parse(output);
  }

  Future<void> _wait(Duration duration) {
    _cancelWait();
    final completer = Completer<void>();
    _waitCompleter = completer;
    _waitTimer = Timer(duration, () {
      _waitTimer = null;
      _waitCompleter = null;
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  void _cancelWait() {
    _waitTimer?.cancel();
    _waitTimer = null;
    final completer = _waitCompleter;
    _waitCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  Future<void> _run(int generation) async {
    try {
      final first = await _collect();
      if (!_isCurrent(generation)) return;
      await _wait(const Duration(milliseconds: 320));
      if (!_isCurrent(generation)) return;
      final second = await _collect();
      if (!_isCurrent(generation)) return;
      _previous = second.raw;
      _snapshot = CpuSampleParser.combine(
        second.raw,
        first.raw,
        timestamp: DateTime.now(),
      );
      _errorMessage = null;
      _addHistory(_snapshot!.overallUsagePercent);
      notifyListeners();
    } catch (error) {
      if (!_isCurrent(generation)) return;
      _errorMessage = _humanize(error);
      notifyListeners();
    }

    while (_isCurrent(generation)) {
      final wait = _errorMessage != null ? _retryInterval : interval;
      await _wait(wait);
      if (!_isCurrent(generation)) return;
      try {
        final reading = await _collect();
        if (!_isCurrent(generation)) return;
        final snapshot = CpuSampleParser.combine(
          reading.raw,
          _previous,
          timestamp: DateTime.now(),
        );
        _previous = reading.raw;
        _snapshot = snapshot;
        _errorMessage = null;
        _addHistory(snapshot.overallUsagePercent);
        notifyListeners();
      } catch (error) {
        if (!_isCurrent(generation)) return;
        _errorMessage = _humanize(error);
        notifyListeners();
      }
    }
  }

  void _addHistory(double percent) {
    _history.add(clamp01(percent / 100) * 100);
    while (_history.length > _historyLength) {
      _history.removeAt(0);
    }
    _historyView = List<double>.unmodifiable(_history);
  }

  String _humanize(Object error) {
    if (error is RootException) return error.message;
    if (error is FormatException) return error.message;
    return 'CPU 采样暂时失败，正在重试。';
  }

  @override
  void dispose() {
    _disposed = true;
    _running = false;
    _generation++;
    _cancelWait();
    super.dispose();
  }
}
