import 'package:corelens/core/cpu_core_names.dart';
import 'package:corelens/core/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatBytes', () {
    test('handles small and large binary units', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(1023), '1023 B');
      expect(formatBytes(1024), '1.0 KB');
      expect(formatBytes(96 * 1024 * 1024), '96.0 MB');
      expect(formatBytes(3 * 1024 * 1024 * 1024), '3.0 GB');
      expect(formatBytes(256000000000), '238 GB');
      expect(formatBytes(-1), '—');
      expect(formatBytes(null), '—');
    });
  });

  group('frequency and percentage formatting', () {
    test('formats kHz as GHz or MHz', () {
      expect(formatFrequencyKhz(3302400), '3.30 GHz');
      expect(formatFrequencyKhz(2803200), '2.80 GHz');
      expect(formatFrequencyKhz(998400), '998 MHz');
      expect(formatFrequencyKhz(1000), '1 MHz');
      expect(formatFrequencyKhz(500), '500 kHz');
      expect(formatFrequencyKhz(0), '—');
      expect(formatFrequencyKhz(null), '—');
    });

    test('formats percentages and durations', () {
      expect(formatPercent(15.125), '15%');
      expect(formatPercent(null), '—');
      expect(formatDurationZh(const Duration(seconds: 9)), '9 秒');
      expect(formatDurationZh(const Duration(seconds: 65)), '1 分 05 秒');
      expect(formatDurationZh(const Duration(hours: 1, minutes: 1)),
          '1 小时 01 分');
      expect(formatClock(const Duration(seconds: 65)), '01:05');
      expect(formatRate(0), '—');
      expect(formatRate(1048576), '1.0 MB/s');
    });
  });

  group('CPU core names', () {
    test('maps known ARM parts', () {
      expect(armCoreName('0xd82'), 'Cortex-X4');
      expect(armCoreName('0xd81'), 'Cortex-A720');
      expect(armCoreName('0xd80'), 'Cortex-A520');
      expect(armCoreName('0xffffff'), isNull);
      expect(armImplementerLabel('0x41'), 'ARM');
      expect(cpuPartDisplay('0xd82', '0x41'), 'Cortex-X4 · 0xd82');
      expect(cpuPartDisplay('0x001', '0x51'), 'Qualcomm 自定义核心 · 0x001');
      expect(cpuPartDisplay('', '0x41'), '—');
    });
  });

  test('parses numbers and usage deltas', () {
    expect(parseIntAuto('0x10'), 16);
    expect(parseIntAuto('42'), 42);
    expect(parseIntAuto(''), isNull);
    expect(percentOfDelta(200, 50), closeTo(75, 0.001));
    expect(percentOfDelta(0, 0), 0);
    expect(clamp01(1.5), 1);
    expect(clamp01(-2), 0);
  });
}
