/// One live sample for a single CPU core.
class CpuCoreLive {
  final int index;
  final bool online;
  final int freqKhz;
  final double usagePercent;

  const CpuCoreLive({
    required this.index,
    required this.online,
    required this.freqKhz,
    required this.usagePercent,
  });
}

/// A live snapshot produced from two consecutive `/proc/stat` readings.
class CpuLiveSnapshot {
  final double overallUsagePercent;
  final List<CpuCoreLive> cores;
  final int peakFreqKhz;
  final int averageFreqKhz;
  final DateTime timestamp;

  const CpuLiveSnapshot({
    required this.overallUsagePercent,
    required this.cores,
    required this.peakFreqKhz,
    required this.averageFreqKhz,
    required this.timestamp,
  });

  int get onlineCores => cores.where((c) => c.online).length;

  CpuCoreLive? coreAt(int index) {
    for (final core in cores) {
      if (core.index == index) return core;
    }
    return null;
  }

  factory CpuLiveSnapshot.empty() => CpuLiveSnapshot(
        overallUsagePercent: 0,
        cores: const <CpuCoreLive>[],
        peakFreqKhz: 0,
        averageFreqKhz: 0,
        timestamp: DateTime.fromMillisecondsSinceEpoch(0),
      );
}
