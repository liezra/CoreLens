import 'package:corelens/models/root_grant.dart';
import 'package:corelens/services/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';

void main() {
  test('requests root, loads every section and starts CPU sampling', () async {
    final fake = FakeRootBackend();
    final controller = AppController(
      backend: fake,
      cpuInterval: const Duration(hours: 1),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    expect(controller.phase, RootPhase.granted);
    expect(controller.grant?.granted, isTrue);
    expect(controller.grant?.manager, 'SukiSU Ultra');
    expect(controller.isRefreshing, isFalse);
    expect(fake.grantCalls, 1);
    expect(fake.systemReportCalls, 1);
    expect(fake.kernelConfigCalls, 1);
    expect(fake.partitionCalls, 1);

    final report = controller.report.value;
    expect(report, isNotNull);
    expect(report!.android.osLabel, 'HyperOS 4.0');
    expect(controller.kernelConfig.value?.available, isTrue);
    expect(controller.kernelConfig.value?.total, 41);
    expect(controller.partitions.value, hasLength(40));
    expect(controller.report.error, isNull);

    await Future<void>.delayed(const Duration(milliseconds: 450));
    final snapshot = controller.cpu.snapshot;
    expect(snapshot, isNotNull);
    expect(snapshot!.overallUsagePercent, closeTo(15.125, 0.01));
    expect(snapshot.peakFreqKhz, 2803200);
    expect(controller.cpu.errorMessage, isNull);

    // initialize is idempotent.
    await controller.initialize();
    expect(fake.grantCalls, 1);
  });

  test('holds a denied request and grants after retry', () async {
    final fake = FakeRootBackend(
      grantResults: <RootGrant>[
        const RootGrant.denied('测试拒绝：请在 SukiSU 中允许 CoreLens'),
        const RootGrant.granted(manager: 'SukiSU Ultra', version: '4.3.0'),
      ],
    );
    final controller = AppController(
      backend: fake,
      cpuInterval: const Duration(hours: 1),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    expect(controller.phase, RootPhase.denied);
    expect(controller.grant?.message, contains('测试拒绝'));
    expect(controller.report.value, isNull);
    expect(controller.report.error, '需要 Root 权限');
    expect(controller.cpu.running, isFalse);
    expect(fake.partitionCalls, 0);

    await controller.retryRoot();
    expect(controller.phase, RootPhase.granted);
    expect(fake.grantCalls, 2);
    expect(controller.report.value, isNotNull);
    expect(controller.kernelConfig.value, isNotNull);
    expect(controller.partitions.value, isNotNull);
    expect(controller.report.error, isNull);

    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(controller.cpu.snapshot, isNotNull);
  });

  test('refresh reloads all sections while preserving data', () async {
    final fake = FakeRootBackend();
    final controller = AppController(
      backend: fake,
      cpuInterval: const Duration(hours: 1),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshAll();
    expect(fake.systemReportCalls, 2);
    expect(fake.kernelConfigCalls, 2);
    expect(fake.partitionCalls, 2);
    expect(controller.report.value, isNotNull);
    expect(controller.report.value!.android.osName, 'HyperOS 4.0');
    expect(controller.kernelConfig.value?.available, isTrue);
    expect(controller.partitions.value, hasLength(40));
    expect(controller.report.error, isNull);
    expect(controller.partitions.error, isNull);
    expect(controller.isRefreshing, isFalse);
  });
}
