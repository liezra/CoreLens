import 'package:corelens/services/cpu_direct_reader.dart';
import 'package:corelens/services/cpu_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';
import 'support/fixtures.dart';

class _FakeDirectReader implements CpuDirectReader {
  _FakeDirectReader(this._outputs, {this.throwError = false});

  final List<String?> _outputs;
  final bool throwError;
  int calls = 0;

  @override
  Future<String?> readSample() async {
    if (throwError) {
      calls++;
      throw StateError('permission denied');
    }
    final output =
        _outputs[calls < _outputs.length ? calls : _outputs.length - 1];
    calls++;
    return output;
  }
}

void main() {
  test('prefers direct file reads and does not spawn a root shell', () async {
    final fake = FakeRootBackend();
    final reader = _FakeDirectReader(<String?>[
      cpuSampleFixture(second: false),
      cpuSampleFixture(second: true),
    ]);
    final monitor = CpuMonitor(
      fake,
      interval: const Duration(hours: 1),
      directReader: reader,
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 450));

    expect(reader.calls, 2);
    expect(fake.cpuCalls, 0);
    expect(monitor.snapshot?.overallUsagePercent, closeTo(15.125, 0.01));
    expect(monitor.snapshot?.peakFreqKhz, 2803200);
    expect(monitor.errorMessage, isNull);
  });

  test('falls back to su when direct reads are unavailable', () async {
    final fake = FakeRootBackend();
    final reader = _FakeDirectReader(<String?>[null]);
    final monitor = CpuMonitor(
      fake,
      interval: const Duration(hours: 1),
      directReader: reader,
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 450));

    expect(reader.calls, 1);
    expect(fake.cpuCalls, 2);
    expect(monitor.snapshot, isNotNull);
    expect(monitor.errorMessage, isNull);
  });

  test('falls back to su when direct reads throw', () async {
    final fake = FakeRootBackend();
    final reader = _FakeDirectReader(<String?>[], throwError: true);
    final monitor = CpuMonitor(
      fake,
      interval: const Duration(hours: 1),
      directReader: reader,
    );
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 450));

    expect(reader.calls, 1);
    expect(fake.cpuCalls, 2);
    expect(monitor.snapshot, isNotNull);
  });

  test('stop clears the live snapshot, history and error', () async {
    final fake = FakeRootBackend();
    final monitor = CpuMonitor(fake, interval: const Duration(hours: 1));
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(monitor.snapshot, isNotNull);
    expect(monitor.history, isNotEmpty);

    monitor.stop();
    expect(monitor.running, isFalse);
    expect(monitor.snapshot, isNull);
    expect(monitor.history, isEmpty);
    expect(monitor.errorMessage, isNull);
  });

  test('pause stops sampling but keeps the last shown values', () async {
    final fake = FakeRootBackend();
    final monitor = CpuMonitor(fake, interval: const Duration(hours: 1));
    addTearDown(monitor.dispose);

    monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final snapshot = monitor.snapshot;
    final calls = fake.cpuCalls;
    expect(snapshot, isNotNull);
    expect(monitor.history, isNotEmpty);

    monitor.pause();
    expect(monitor.running, isFalse);
    expect(monitor.snapshot, same(snapshot));
    expect(monitor.history, isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(fake.cpuCalls, calls);

    monitor.start();
    expect(monitor.running, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(fake.cpuCalls, greaterThan(calls));
  });
}
