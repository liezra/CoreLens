import 'package:corelens/app.dart';
import 'package:corelens/models/root_grant.dart';
import 'package:corelens/services/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_backend.dart';

const Size _testSize = Size(390, 844);

Future<void> _configureView(WidgetTester tester) async {
  tester.view.physicalSize = _testSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpFrames(
  WidgetTester tester, {
  int count = 6,
  int stepMs = 100,
}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(Duration(milliseconds: stepMs));
  }
}

Future<AppController> _pumpApp(
  WidgetTester tester,
  FakeRootBackend fake, {
  bool waitForLoad = true,
}) async {
  await _configureView(tester);
  final controller = AppController(
    backend: fake,
    cpuInterval: const Duration(hours: 1),
  );
  await tester.pumpWidget(CoreLensApp(controller: controller));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  if (waitForLoad) {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
  }
  return controller;
}

Future<void> _switchTab(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(ValueKey<String>('nav-$id')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 620));
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  testWidgets(
    'boots into the glass overview, opens root info and core details',
    (tester) async {
      final fake = FakeRootBackend();
      final controller = await _pumpApp(tester, fake);

      expect(controller.phase, RootPhase.granted);
      expect(fake.grantCalls, 1);
      expect(find.text('设备一览'), findsOneWidget);
      expect(find.text('Xiaomi 14 Pro'), findsWidgets);
      expect(find.text('HyperOS 4.0'), findsWidgets);
      expect(find.text('SM8650-AB'), findsOneWidget);
      expect(find.text('SukiSU'), findsOneWidget);
      expect(find.textContaining('3.30 GHz'), findsWidgets);
      expect(fake.kernelConfigCalls, 0);
      expect(fake.partitionCalls, 0);
      expect(controller.cpu.running, isFalse);
      expect(controller.cpu.snapshot, isNull);

      // Root chip opens the authorization details sheet.
      await tester.tap(find.text('SukiSU'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Root 权限已授权'), findsOneWidget);
      expect(find.textContaining('ksud 4.3.0-r2'), findsOneWidget);
      expect(find.text('Root UID'), findsOneWidget);
      await tester.tap(find.text('完成'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Root 权限已授权'), findsNothing);

      await _switchTab(tester, 'cpu');
      expect(find.text('实时脉冲'), findsOneWidget);
      expect(find.text('实时'), findsOneWidget);
      await _pumpFrames(tester, count: 4, stepMs: 100);
      expect(find.textContaining('2.80 GHz'), findsWidgets);
      expect(find.text('各核心'), findsOneWidget);
      expect(find.text('核心 0'), findsOneWidget);
      expect(find.text('核心 7'), findsOneWidget);
      expect(find.textContaining('超大核'), findsWidgets);
      expect(controller.cpu.running, isTrue);
      expect(controller.cpu.snapshot, isNotNull);
      expect(fake.kernelConfigCalls, 0);
      expect(fake.partitionCalls, 0);

      // Every dock icon is centred vertically in the 54dp capsule and the
      // middle icon is centred horizontally.
      final dockCenter = tester.getCenter(
        find.byKey(const ValueKey<String>('glass-dock')),
      );
      for (final id in <String>[
        'overview',
        'cpu',
        'kernel',
        'device',
        'partitions',
      ]) {
        final item = find.byKey(ValueKey<String>('nav-$id'));
        final itemCenter = tester.getCenter(item);
        expect(itemCenter.dy, closeTo(dockCenter.dy, 0.01));
        final iconFinder = find.descendant(
          of: item,
          matching: find.byType(Icon),
        );
        expect(tester.getCenter(iconFinder).dy, closeTo(itemCenter.dy, 0.01));
      }
      expect(
        tester.getCenter(find.byKey(const ValueKey<String>('nav-kernel'))).dx,
        closeTo(dockCenter.dx, 0.01),
      );

      await tester.ensureVisible(find.text('核心 0'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('核心 0'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('CPU Part'), findsOneWidget);
      expect(find.text('Cortex-X4 · 0xd82'), findsOneWidget);
      expect(find.text('最高频率'), findsOneWidget);
      expect(find.text('最低频率'), findsOneWidget);
      expect(find.text('调频器'), findsOneWidget);

      await tester.ensureVisible(find.text('关闭'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('关闭'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('CPU Part'), findsNothing);

      await _switchTab(tester, 'overview');
      expect(controller.cpu.running, isFalse);
      expect(controller.cpu.snapshot, isNull);

      await _disposeApp(tester);
    },
  );

  testWidgets('CPU sampling pauses while the OS overview is opening', (
    tester,
  ) async {
    final fake = FakeRootBackend();
    final controller = await _pumpApp(tester, fake);

    await _switchTab(tester, 'cpu');
    await _pumpFrames(tester, count: 4, stepMs: 100);
    final snapshot = controller.cpu.snapshot;
    expect(snapshot, isNotNull);
    final calls = fake.cpuCalls;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(controller.cpu.running, isFalse);
    expect(controller.cpu.snapshot, same(snapshot));
    await _pumpFrames(tester, count: 4, stepMs: 100);
    expect(fake.cpuCalls, calls);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(controller.cpu.running, isTrue);
    await _pumpFrames(tester, count: 4, stepMs: 100);
    expect(controller.cpu.snapshot, isNotNull);

    await _disposeApp(tester);
  });

  testWidgets('kernel config search, filters and empty state work', (
    tester,
  ) async {
    final fake = FakeRootBackend();
    await _pumpApp(tester, fake);

    await _switchTab(tester, 'kernel');
    expect(find.text('编译信息'), findsOneWidget);
    expect(fake.kernelConfigCalls, 0);

    await tester.drag(
      find.byKey(const ValueKey<String>('kernel-list')),
      const Offset(0, -700),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final launcher = find.text('搜索内核编译配置…');
    expect(launcher, findsOneWidget);
    expect(fake.kernelConfigCalls, 0);
    await tester.ensureVisible(launcher);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(launcher);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    await _pumpFrames(tester, count: 4, stepMs: 100);

    expect(find.text('内核编译配置'), findsOneWidget);
    expect(fake.kernelConfigCalls, 1);
    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    final searchField = tester.widget<TextField>(field);
    expect(searchField.enableSuggestions, isTrue);
    expect(searchField.obscureText, isFalse);

    await tester.enterText(field, 'SUSFS');
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.textContaining('显示 8 / 41 项'), findsOneWidget);
    expect(find.text('CONFIG_KSU_SUSFS_SUS_KSTAT'), findsOneWidget);
    expect(find.text('CONFIG_IKCONFIG'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('config-filter-disabled')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.textContaining('显示 1 / 41 项'), findsOneWidget);
    expect(find.text('CONFIG_KSU_SUSFS_SUS_KSTAT'), findsOneWidget);

    await tester.enterText(field, 'DEBUG_INFO');
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('CONFIG_DEBUG_INFO'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('config-filter-enabled')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('没有匹配的配置项'), findsOneWidget);

    await tester.tap(find.text('清除搜索与筛选'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('显示 41 / 41 项'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    expect(find.text('编译信息'), findsOneWidget);
    expect(find.text('内核编译配置'), findsNothing);
    expect(fake.kernelConfigCalls, 1);

    await _disposeApp(tester);
  });

  testWidgets('device page exposes model, codename and boot security', (
    tester,
  ) async {
    final fake = FakeRootBackend();
    await _pumpApp(tester, fake);

    await _switchTab(tester, 'device');
    expect(find.text('设备'), findsWidgets);
    expect(find.text('Xiaomi 14 Pro'), findsWidgets);
    expect(find.text('设备代号 shennong'), findsOneWidget);
    expect(find.text('系统'), findsOneWidget);
    expect(find.text('构建指纹'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey<String>('device-list')),
      const Offset(0, -520),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('23116PN5BC'), findsOneWidget);
    expect(find.text('启动与安全'), findsOneWidget);
    expect(find.text('green · 已验证'), findsOneWidget);
    expect(find.text('已锁定'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey<String>('device-list')),
      const Offset(0, -700),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('平台'), findsOneWidget);
    expect(find.text('pineapple'), findsWidgets);

    await _disposeApp(tester);
  });

  testWidgets('partitions can be searched and filtered', (tester) async {
    final fake = FakeRootBackend();
    await _pumpApp(tester, fake);
    expect(fake.partitionCalls, 0);

    await _switchTab(tester, 'partitions');
    expect(fake.partitionCalls, 1);
    expect(find.text('40 个分区'), findsOneWidget);
    expect(find.text('8 逻辑分区'), findsOneWidget);

    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.pump(const Duration(milliseconds: 120));
    final textField = tester.widget<TextField>(field);
    expect(textField.enableSuggestions, isTrue);
    expect(textField.obscureText, isFalse);
    await tester.enterText(field, 'userdata');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('显示 1 / 40 个分区'), findsOneWidget);
    final userdataCard = find.byKey(
      const ValueKey<String>('partition-card-physical-/dev/block/sda17'),
    );
    expect(userdataCard, findsOneWidget);

    await tester.enterText(field, '');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('显示 40 / 40 个分区'), findsOneWidget);

    final logicalFilter = find.byKey(
      const ValueKey<String>('partitions-filter-logical'),
    );
    await tester.ensureVisible(logicalFilter);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(logicalFilter);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('显示 8 / 40 个分区'), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey<String>('partition-card-logical-/dev/block/dm-0'),
      ),
      findsOneWidget,
    );

    await _switchTab(tester, 'overview');
    await _switchTab(tester, 'partitions');
    expect(fake.partitionCalls, 1);

    await _disposeApp(tester);
  });

  testWidgets('partitions show storage chip and backed-up filter', (
    tester,
  ) async {
    final fake = FakeRootBackend();
    await _pumpApp(tester, fake);
    await _switchTab(tester, 'partitions');

    final chipCard = find.byKey(
      const ValueKey<String>('partitions-storage-chip'),
    );
    expect(chipCard, findsOneWidget);
    expect(
      find.descendant(of: chipCard, matching: find.text('存储芯片')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: chipCard, matching: find.text('KLUED4G1GE-B0B1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: chipCard, matching: find.textContaining('UFS ·')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: chipCard, matching: find.text('正常')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: chipCard,
        matching: find.textContaining('寿命 A 0%–10% · B 10%–20%'),
      ),
      findsOneWidget,
    );

    final backedFilter = find.byKey(
      const ValueKey<String>('partitions-filter-backedUp'),
    );
    await tester.ensureVisible(backedFilter);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(backedFilter);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('显示 2 / 40 个分区'), findsOneWidget);

    final systemCard = find.byKey(
      const ValueKey<String>('partition-card-logical-/dev/block/dm-0'),
    );
    expect(systemCard, findsOneWidget);
    expect(
      find.descendant(of: systemCard, matching: find.text('已备份 ×2')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>('partition-card-physical-/dev/block/sda3'),
      ),
      findsOneWidget,
    );

    await _disposeApp(tester);
  });

  testWidgets('partition sheet can back up a raw partition end to end', (
    tester,
  ) async {
    final fake = FakeRootBackend();
    await _pumpApp(tester, fake);

    await _switchTab(tester, 'partitions');
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.enterText(field, 'boot_a');
    await tester.pump(const Duration(milliseconds: 200));

    final bootCard = find.byKey(
      const ValueKey<String>('partition-card-physical-/dev/block/sda6'),
    );
    expect(bootCard, findsOneWidget);
    await tester.ensureVisible(bootCard);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(bootCard);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('健康评估'), findsOneWidget);
    expect(find.text('目标文件'), findsOneWidget);

    final startButton = find.text('开始备份');
    await tester.ensureVisible(startButton);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(startButton);
    await tester.pump();
    await _pumpFrames(tester, count: 8, stepMs: 100);

    expect(fake.startCalls, 1);
    expect(fake.lastStartCommand, contains("if='/dev/block/sda6'"));
    expect(find.text('备份完成'), findsOneWidget);
    expect(find.text('再次备份'), findsOneWidget);
    expect(find.textContaining('CoreLens_boot_a_'), findsWidgets);
    expect(find.textContaining('镜像大小校验一致，已写入 Downloads'), findsOneWidget);

    final closeIcon = find.byKey(
      const ValueKey<String>('partition-sheet-close'),
    );
    await tester.ensureVisible(closeIcon);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(closeIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('健康评估'), findsNothing);
    expect(closeIcon, findsNothing);
    expect(
      find.descendant(of: bootCard, matching: find.text('已备份')),
      findsOneWidget,
    );

    await _disposeApp(tester);
  });

  testWidgets('denied root access shows guidance and can be retried', (
    tester,
  ) async {
    final fake = FakeRootBackend(
      grantResults: <RootGrant>[
        const RootGrant.denied('测试拒绝：请在 SukiSU 中允许 CoreLens'),
        const RootGrant.granted(
          manager: 'SukiSU Ultra',
          version: 'ksud 4.3.0-r2 (uapi: 6)',
        ),
      ],
    );
    await _configureView(tester);
    final controller = AppController(
      backend: fake,
      cpuInterval: const Duration(hours: 1),
    );
    await tester.pumpWidget(CoreLensApp(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 700));

    expect(controller.phase, RootPhase.denied);
    expect(fake.grantCalls, 1);
    expect(fake.systemReportCalls, 0);
    expect(find.text('需要 Root 权限'), findsOneWidget);
    expect(find.textContaining('测试拒绝'), findsOneWidget);
    expect(find.text('重新申请授权'), findsOneWidget);

    await tester.ensureVisible(find.text('重新申请授权'));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.text('重新申请授权'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));

    expect(fake.grantCalls, 2);
    expect(controller.phase, RootPhase.granted);
    expect(find.text('设备一览'), findsOneWidget);
    expect(find.text('HyperOS 4.0'), findsWidgets);

    await _disposeApp(tester);
  });
}
