import 'package:corelens/services/cpu_parsers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('combines two /proc/stat samples with cpufreq readings', () {
    final first = CpuSampleParser.parse(cpuSampleFixture(second: false)).raw;
    final second = CpuSampleParser.parse(cpuSampleFixture(second: true)).raw;
    final snapshot = CpuSampleParser.combine(
      second,
      first,
      timestamp: DateTime(2026, 12, 26, 13, 30),
    );

    expect(snapshot.overallUsagePercent, closeTo(15.125, 0.01));
    expect(snapshot.cores, hasLength(8));
    expect(snapshot.onlineCores, 8);
    expect(snapshot.peakFreqKhz, 2803200);
    expect(snapshot.averageFreqKhz, 1673200);
    expect(snapshot.timestamp, DateTime(2026, 12, 26, 13, 30));

    final core0 = snapshot.coreAt(0)!;
    expect(core0.online, isTrue);
    expect(core0.freqKhz, 2803200);
    expect(core0.usagePercent, closeTo(42, 0.01));

    final core7 = snapshot.coreAt(7)!;
    expect(core7.freqKhz, 768000);
    expect(core7.usagePercent, closeTo(3, 0.01));
  });

  test('first sample reports frequencies but zero usage', () {
    final sample = CpuSampleParser.parse(cpuSampleFixture(second: true)).raw;
    final snapshot = CpuSampleParser.combine(sample, null);

    expect(snapshot.overallUsagePercent, 0);
    expect(snapshot.peakFreqKhz, 2803200);
    for (final core in snapshot.cores) {
      expect(core.usagePercent, 0);
    }
  });

  test('offline cores report zero frequency and usage', () {
    const first = 'cpu 100 0 50 850 0 0 0 0\n'
        'cpu0 100 0 50 850 0 0 0 0\n'
        'cpu1 50 0 20 930 0 0 0 0\n'
        '@@CL:CPU_FREQ@@\n'
        'CORE|0|1|1000000\n'
        'CORE|1|0|0\n';
    const second = 'cpu 200 0 100 900 0 0 0 0\n'
        'cpu0 180 0 80 940 0 0 0 0\n'
        'cpu1 50 0 20 930 0 0 0 0\n'
        '@@CL:CPU_FREQ@@\n'
        'CORE|0|1|2000000\n'
        'CORE|1|0|0\n';

    final previous = CpuSampleParser.parse(first).raw;
    final current = CpuSampleParser.parse(second).raw;
    final snapshot = CpuSampleParser.combine(current, previous);

    expect(snapshot.overallUsagePercent, closeTo(75, 0.001));
    expect(snapshot.onlineCores, 1);
    expect(snapshot.peakFreqKhz, 2000000);
    expect(snapshot.averageFreqKhz, 2000000);
    expect(snapshot.coreAt(0)!.usagePercent, closeTo(55, 0.001));
    expect(snapshot.coreAt(0)!.freqKhz, 2000000);

    final offline = snapshot.coreAt(1)!;
    expect(offline.online, isFalse);
    expect(offline.freqKhz, 0);
    expect(offline.usagePercent, 0);
  });

  test('rejects malformed sample output', () {
    expect(
      () => CpuSampleParser.parse('cpu 1 2 3 4\n'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => CpuSampleParser.parse(
        'not a stat line\n@@CL:CPU_FREQ@@\nCORE|0|1|1000\n',
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
