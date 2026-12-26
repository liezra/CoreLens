import '../core/formatters.dart';
import '../models/cpu_live.dart';

class CpuTimes {
  final int total;
  final int idle;

  const CpuTimes({required this.total, required this.idle});
}

/// A raw `/proc/stat` + sysfs reading before two samples are combined.
class CpuRawReading {
  final CpuTimes? aggregate;
  final Map<int, CpuTimes> perCore;
  final Map<int, bool> online;
  final Map<int, int> freqKhz;

  const CpuRawReading({
    required this.aggregate,
    required this.perCore,
    required this.online,
    required this.freqKhz,
  });
}

/// A decoded sample ready to be combined with the previous one.
class CpuSampleReading {
  final CpuRawReading raw;

  const CpuSampleReading(this.raw);
}

class CpuSampleParser {
  CpuSampleParser._();

  static const String freqMarker = '@@CL:CPU_FREQ@@';

  static CpuSampleReading parse(String output) {
    final markerIndex = output.indexOf(freqMarker);
    if (markerIndex < 0) {
      throw const FormatException('CPU 采样输出缺少分隔标记');
    }
    final statPart = output.substring(0, markerIndex);
    final freqPart = output.substring(markerIndex + freqMarker.length);

    CpuTimes? aggregate;
    final perCore = <int, CpuTimes>{};
    for (final rawLine in statPart.split('\n')) {
      final line = rawLine.trim();
      if (!line.startsWith('cpu')) continue;
      final tokens = line.split(RegExp(r'\s+'));
      if (tokens.length < 5) continue;
      final label = tokens.first;
      final values = <int>[];
      for (var i = 1; i < tokens.length && i <= 8; i++) {
        final parsed = int.tryParse(tokens[i]);
        if (parsed == null) break;
        values.add(parsed);
      }
      if (values.length < 4) continue;
      final user = values[0];
      final nice = values[1];
      final system = values[2];
      final idle = values[3];
      final iowait = values.length > 4 ? values[4] : 0;
      final irq = values.length > 5 ? values[5] : 0;
      final softirq = values.length > 6 ? values[6] : 0;
      final steal = values.length > 7 ? values[7] : 0;
      final times = CpuTimes(
        total: user + nice + system + idle + iowait + irq + softirq + steal,
        idle: idle + iowait,
      );
      if (label == 'cpu') {
        aggregate = times;
      } else {
        final index = int.tryParse(label.substring(3));
        if (index != null && index >= 0 && index <= 512) {
          perCore[index] = times;
        }
      }
    }
    if (aggregate == null && perCore.isEmpty) {
      throw const FormatException('未能解析 /proc/stat');
    }

    final online = <int, bool>{};
    final freqKhz = <int, int>{};
    for (final rawLine in freqPart.split('\n')) {
      final line = rawLine.trim();
      if (!line.startsWith('CORE|')) continue;
      final parts = line.split('|');
      if (parts.length < 4) continue;
      final index = int.tryParse(parts[1]);
      if (index == null || index < 0 || index > 512) continue;
      online[index] = parts[2].trim() != '0';
      freqKhz[index] = int.tryParse(parts[3].trim()) ?? 0;
    }

    return CpuSampleReading(
      CpuRawReading(
        aggregate: aggregate,
        perCore: perCore,
        online: online,
        freqKhz: freqKhz,
      ),
    );
  }

  /// Combines [current] with [previous] (the sample taken one interval ago).
  static CpuLiveSnapshot combine(
    CpuRawReading current,
    CpuRawReading? previous, {
    DateTime? timestamp,
  }) {
    final indices = <int>{
      ...current.perCore.keys,
      ...current.online.keys,
      ...current.freqKhz.keys,
      if (previous != null) ...previous.perCore.keys,
    }.toList()
      ..sort();

    double? overall;
    if (previous != null &&
        current.aggregate != null &&
        previous.aggregate != null) {
      overall = percentOfDelta(
        current.aggregate!.total - previous.aggregate!.total,
        current.aggregate!.idle - previous.aggregate!.idle,
      );
    }

    var rollupTotal = 0;
    var rollupIdle = 0;
    final cores = <CpuCoreLive>[];
    var peak = 0;
    var frequencySum = 0;
    var frequencyCount = 0;

    for (final index in indices) {
      final nowTimes = current.perCore[index];
      final beforeTimes = previous?.perCore[index];
      double usage = 0;
      if (previous != null && nowTimes != null && beforeTimes != null) {
        final totalDelta = nowTimes.total - beforeTimes.total;
        final idleDelta = nowTimes.idle - beforeTimes.idle;
        usage = percentOfDelta(totalDelta, idleDelta);
        rollupTotal += totalDelta > 0 ? totalDelta : 0;
        rollupIdle += idleDelta > 0 ? idleDelta : 0;
      }
      final online = current.online[index] ?? true;
      final freq = current.freqKhz[index] ?? 0;
      if (!online) {
        usage = 0;
      } else if (freq > 0) {
        frequencySum += freq;
        frequencyCount++;
        if (freq > peak) peak = freq;
      }
      cores.add(
        CpuCoreLive(
          index: index,
          online: online,
          freqKhz: online ? freq : 0,
          usagePercent: usage,
        ),
      );
    }

    if (overall == null && previous != null && rollupTotal > 0) {
      overall = percentOfDelta(rollupTotal, rollupIdle);
    }

    return CpuLiveSnapshot(
      overallUsagePercent: overall ?? 0,
      cores: cores,
      peakFreqKhz: peak,
      averageFreqKhz: frequencyCount == 0 ? 0 : frequencySum ~/ frequencyCount,
      timestamp: timestamp ?? DateTime.now(),
    );
  }
}
