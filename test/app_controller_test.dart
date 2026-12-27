import 'package:corelens/models/app_section.dart';
import 'package:corelens/models/root_grant.dart';
import 'package:corelens/models/storage_chip.dart';
import 'package:corelens/services/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';

void main() {
  test(
    'startup loads only the static report and CPU stays idle until its tab',
    () async {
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
      expect(fake.grantCalls, 1);
      expect(fake.systemReportCalls, 1);
      expect(fake.kernelConfigCalls, 0);
      expect(fake.partitionCalls, 0);
      expect(controller.kernelConfig.value, isNull);
      expect(controller.kernelConfig.loading, isFalse);
      expect(controller.partitions.value, isNull);
      expect(controller.partitions.loading, isFalse);
      expect(controller.activeSection, AppSection.overview);
      expect(controller.isActiveSectionLoading, isFalse);
      expect(controller.cpu.running, isFalse);
      expect(controller.cpu.snapshot, isNull);

      final report = controller.report.value;
      expect(report, isNotNull);
      expect(report!.android.osLabel, 'HyperOS 4.0');
      expect(controller.report.error, isNull);

      // Opening the CPU tab seeds the live sampler.
      controller.activateSection(AppSection.cpu);
      expect(controller.cpu.running, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      final snapshot = controller.cpu.snapshot;
      expect(snapshot, isNotNull);
      expect(snapshot!.overallUsagePercent, closeTo(15.125, 0.01));
      expect(snapshot.peakFreqKhz, 2803200);
      expect(controller.cpu.errorMessage, isNull);
      expect(fake.kernelConfigCalls, 0);
      expect(fake.partitionCalls, 0);

      // Leaving the tab stops sampling and clears the temporary history.
      controller.activateSection(AppSection.overview);
      expect(controller.cpu.running, isFalse);
      expect(controller.cpu.snapshot, isNull);
      expect(controller.cpu.history, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(fake.cpuCalls, 2);

      // initialize is idempotent.
      await controller.initialize();
      expect(fake.grantCalls, 1);
    },
  );

  test('kernel config and partitions are scanned once on first open', () async {
    final fake = FakeRootBackend();
    final controller = AppController(
      backend: fake,
      cpuInterval: const Duration(hours: 1),
    );
    addTearDown(controller.dispose);

    await controller.initialize();

    controller.activateSection(AppSection.kernel);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(fake.kernelConfigCalls, 0);
    expect(controller.kernelConfig.value, isNull);

    await controller.ensureKernelConfigLoaded();
    expect(fake.kernelConfigCalls, 1);
    expect(controller.kernelConfig.value?.available, isTrue);
    expect(controller.kernelConfig.value?.total, 41);
    expect(controller.kernelConfig.error, isNull);

    await controller.ensureKernelConfigLoaded();
    controller.activateSection(AppSection.overview);
    controller.activateSection(AppSection.kernel);
    await controller.ensureKernelConfigLoaded();
    expect(fake.kernelConfigCalls, 1);

    controller.activateSection(AppSection.partitions);
    await controller.ensurePartitionsLoaded();
    expect(fake.partitionCalls, 1);
    expect(controller.partitions.value, hasLength(40));
    expect(controller.partitions.error, isNull);
    expect(controller.storageChip?.type, StorageChipType.ufs);
    expect(controller.storageChip?.title, 'KLUED4G1GE-B0B1');
    final system = controller.partitions.value!.firstWhere(
      (partition) => partition.name == 'system',
    );
    final boot = controller.partitions.value!.firstWhere(
      (partition) => partition.name == 'boot_a',
    );
    expect(controller.backupCountFor(system), 2);
    expect(controller.isBackedUp(system), isTrue);
    expect(controller.isBackedUp(boot), isFalse);
    controller.markBackupCompleted(boot);
    expect(controller.backupCountFor(boot), 1);

    await controller.ensurePartitionsLoaded();
    controller.activateSection(AppSection.overview);
    controller.activateSection(AppSection.partitions);
    await controller.ensurePartitionsLoaded();
    expect(fake.partitionCalls, 1);
    expect(controller.cpu.running, isFalse);
  });

  test(
    'holds a denied request and only loads report after retry succeeds',
    () async {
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
      expect(controller.kernelConfig.value, isNull);
      expect(controller.partitions.value, isNull);
      expect(controller.cpu.running, isFalse);
      expect(fake.partitionCalls, 0);

      await controller.retryRoot();
      expect(controller.phase, RootPhase.granted);
      expect(fake.grantCalls, 2);
      expect(fake.systemReportCalls, 1);
      expect(controller.report.value, isNotNull);
      expect(controller.report.error, isNull);
      expect(fake.kernelConfigCalls, 0);
      expect(fake.partitionCalls, 0);
      expect(controller.kernelConfig.value, isNull);
      expect(controller.partitions.value, isNull);
      expect(controller.cpu.running, isFalse);
    },
  );

  test('refresh only reloads the active section', () async {
    final fake = FakeRootBackend();
    final controller = AppController(
      backend: fake,
      cpuInterval: const Duration(hours: 1),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshActiveSection();
    expect(fake.systemReportCalls, 2);
    expect(fake.kernelConfigCalls, 0);
    expect(fake.partitionCalls, 0);
    expect(controller.report.value, isNotNull);

    controller.activateSection(AppSection.device);
    await controller.refreshActiveSection();
    expect(fake.systemReportCalls, 3);

    controller.activateSection(AppSection.kernel);
    await controller.refreshActiveSection();
    expect(fake.systemReportCalls, 4);
    expect(fake.kernelConfigCalls, 0);

    controller.activateSection(AppSection.cpu);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final calls = fake.cpuCalls;
    expect(controller.cpu.snapshot, isNotNull);
    await controller.refreshActiveSection();
    expect(controller.cpu.running, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(fake.cpuCalls, greaterThan(calls));
    expect(fake.systemReportCalls, 4);

    controller.activateSection(AppSection.partitions);
    await controller.ensurePartitionsLoaded();
    expect(fake.partitionCalls, 1);
    await controller.refreshActiveSection();
    expect(fake.partitionCalls, 2);
    expect(controller.partitions.value, hasLength(40));
    expect(controller.partitions.error, isNull);
    expect(fake.kernelConfigCalls, 0);
    expect(controller.cpu.running, isFalse);
  });

  test(
    'CPU pauses in the background without clearing values and resumes',
    () async {
      final fake = FakeRootBackend();
      final controller = AppController(
        backend: fake,
        cpuInterval: const Duration(hours: 1),
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      controller.activateSection(AppSection.cpu);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(controller.cpu.snapshot, isNotNull);
      final callsWhileVisible = fake.cpuCalls;

      controller.setForeground(false);
      expect(controller.cpu.running, isFalse);
      expect(controller.cpu.snapshot, isNotNull);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(fake.cpuCalls, callsWhileVisible);

      controller.setForeground(true);
      expect(controller.cpu.running, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(controller.cpu.snapshot, isNotNull);
      expect(fake.cpuCalls, greaterThan(callsWhileVisible));

      controller.activateSection(AppSection.overview);
      controller.setForeground(false);
      controller.setForeground(true);
      expect(controller.cpu.running, isFalse);
    },
  );
}
