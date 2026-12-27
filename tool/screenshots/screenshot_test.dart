import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:corelens/app.dart';
import 'package:corelens/models/root_grant.dart';
import 'package:corelens/services/app_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/support/fake_backend.dart';
import '../../test/support/fixtures.dart';

/// Local visual QA tool. Not part of the normal unit/widget test suite.
/// Run with:
///   flutter test tool/screenshots/screenshot_test.dart
///
/// Fonts are looked up in ../.toolchain/fonts (local preview setup) or
/// tool/screenshots/fonts. See tool/screenshots/README.md.
class _NeverGrantBackend extends FakeRootBackend {
  final Completer<RootGrant> _gate = Completer<RootGrant>();

  @override
  Future<RootGrant> requestGrant() => _gate.future;
}

const double _dpr = 2.0;
const Size _physicalSize = Size(780, 1688);

Future<void> _loadFonts() async {
  Future<ByteData> load(String name) async {
    final candidates = <File>[
      File('../.toolchain/fonts/$name'),
      File('.toolchain/fonts/$name'),
      File('tool/screenshots/fonts/$name'),
    ];
    for (final file in candidates) {
      if (file.existsSync()) {
        return ByteData.sublistView(await file.readAsBytes());
      }
    }
    throw StateError(
      'Missing preview font $name. See tool/screenshots/README.md.',
    );
  }

  final text = FontLoader('Roboto')..addFont(load('NotoSansSC-VF.ttf'));
  await text.load();
  final mono = FontLoader('monospace')..addFont(load('NotoSansMono-VF.ttf'));
  await mono.load();

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final iconCandidates = <File>[
    if (flutterRoot != null && flutterRoot.isNotEmpty)
      File(
        '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    File(
      '../.toolchain/flutter/bin/cache/artifacts/material_fonts/'
      'MaterialIcons-Regular.otf',
    ),
    File('build/unit_test_assets/fonts/MaterialIcons-Regular.otf'),
    File(
      'build/app/intermediates/flutter/debug/flutter_assets/fonts/'
      'MaterialIcons-Regular.otf',
    ),
  ];
  File? iconFile;
  for (final candidate in iconCandidates) {
    if (candidate.existsSync()) {
      iconFile = candidate;
      break;
    }
  }
  if (iconFile == null) {
    throw StateError(
      'Missing MaterialIcons-Regular.otf. Run flutter test once so '
      'build/unit_test_assets/fonts/ is populated, or set FLUTTER_ROOT.',
    );
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      iconFile.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
  await icons.load();
}

void _configureView(WidgetTester tester, {Brightness? brightness}) {
  tester.view.physicalSize = _physicalSize;
  tester.view.devicePixelRatio = _dpr;
  // Emulate a modern edge-to-edge display: 28dp status bar, 20dp gesture inset.
  tester.view.padding = const FakeViewPadding(top: 56, bottom: 40);
  tester.view.viewPadding = const FakeViewPadding(top: 56, bottom: 40);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
  if (brightness != null) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }
}

FakeRootBackend _demoBackend() {
  return FakeRootBackend(cpuOutputs: cpuSeriesFixture(count: 34));
}

Future<({GlobalKey key, AppController controller})> _startApp(
  WidgetTester tester, {
  FakeRootBackend? fake,
  bool waitForLoad = true,
}) async {
  final controller = AppController(backend: fake ?? _demoBackend());
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: CoreLensApp(controller: controller),
    ),
  );
  await tester.pump();
  await tester.runAsync(() async {
    for (final asset in const <String>[
      'assets/images/dock_glass_light.png',
      'assets/images/dock_glass_dark.png',
    ]) {
      final context = key.currentContext;
      if (context == null) return;
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  if (waitForLoad) {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
  }
  return (key: key, controller: controller);
}

Future<void> _settle(
  WidgetTester tester, {
  int count = 7,
  int stepMs = 100,
}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(Duration(milliseconds: stepMs));
  }
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _dpr);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  final file = File('docs/screenshots/$name');
  await tester.runAsync(() => file.writeAsBytes(bytes!, flush: true));
  // ignore: avoid_print
  print('wrote ${file.path} (${bytes!.lengthInBytes} bytes)');
}

Future<void> _tapNav(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(ValueKey<String>('nav-$id')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 620));
  await _settle(tester, count: 8);
}

/// Pumps enough virtual time to fill the CPU history with ~25 samples.
Future<void> _seedCpuHistory(WidgetTester tester, {int samples = 24}) async {
  for (var i = 0; i < samples; i++) {
    await tester.pump(const Duration(milliseconds: 2600));
  }
  await _settle(tester, count: 8);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
    Directory('docs/screenshots').createSync(recursive: true);
  });

  testWidgets('00 requesting', (tester) async {
    _configureView(tester);
    final app = await _startApp(
      tester,
      fake: _NeverGrantBackend(),
      waitForLoad: false,
    );
    await tester.pump(const Duration(milliseconds: 950));
    await _capture(tester, app.key, '00_requesting.png');
    await _disposeApp(tester);
  });

  testWidgets('01 overview light', (tester) async {
    _configureView(tester);
    final app = await _startApp(tester);
    await _capture(tester, app.key, '01_overview.png');
    await _disposeApp(tester);
  });

  testWidgets('02 cpu light', (tester) async {
    _configureView(tester);
    final app = await _startApp(tester);
    await _tapNav(tester, 'cpu');
    await _seedCpuHistory(tester);
    await _capture(tester, app.key, '02_cpu.png');

    await tester.drag(
      find.byKey(const ValueKey<String>('cpu-list')),
      const Offset(0, -470),
    );
    await _settle(tester, count: 9);
    await _capture(tester, app.key, '03_cpu_cores.png');
    await _disposeApp(tester);
  });

  testWidgets('04 kernel light and config search', (tester) async {
    _configureView(tester);
    final app = await _startApp(tester);
    await _tapNav(tester, 'kernel');
    await _capture(tester, app.key, '04_kernel.png');

    await tester.drag(
      find.byKey(const ValueKey<String>('kernel-list')),
      const Offset(0, -900),
    );
    await _settle(tester, count: 8);
    final launcher = find.text('搜索内核编译配置…');
    if (launcher.evaluate().isEmpty) {
      await tester.drag(
        find.byKey(const ValueKey<String>('kernel-list')),
        const Offset(0, -500),
      );
      await _settle(tester, count: 6);
    }
    expect(launcher, findsOneWidget);
    await tester.ensureVisible(launcher);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(launcher);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));
    await _settle(tester, count: 3);
    await tester.enterText(find.byType(TextField), 'SUSFS');
    await tester.pump(const Duration(milliseconds: 180));
    await _capture(tester, app.key, '05_kernel_config.png');
    await _disposeApp(tester);
  });

  testWidgets('06 device light', (tester) async {
    _configureView(tester);
    final app = await _startApp(tester);
    await _tapNav(tester, 'device');
    await _capture(tester, app.key, '06_device.png');

    await tester.drag(
      find.byKey(const ValueKey<String>('device-list')),
      const Offset(0, -560),
    );
    await _settle(tester, count: 8);
    await _capture(tester, app.key, '06b_device_details.png');
    await _disposeApp(tester);
  });

  testWidgets('07 partitions light and backup flow', (tester) async {
    _configureView(tester);
    final fake = _demoBackend();
    final app = await _startApp(tester, fake: fake);
    await _tapNav(tester, 'partitions');
    await _capture(tester, app.key, '07_partitions.png');

    final backedFilter = find.byKey(
      const ValueKey<String>('partitions-filter-backedUp'),
    );
    await tester.ensureVisible(backedFilter);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(backedFilter);
    await tester.pump(const Duration(milliseconds: 260));
    await _settle(tester, count: 9);
    await tester.drag(
      find.byKey(const ValueKey<String>('partitions-list')),
      const Offset(0, -70),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, app.key, '07b_partitions_backed_up.png');
    final allFilter = find.byKey(
      const ValueKey<String>('partitions-filter-all'),
    );
    await tester.ensureVisible(allFilter);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(allFilter);
    await tester.pump(const Duration(milliseconds: 200));

    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(field, 'system');
    await tester.pump(const Duration(milliseconds: 200));
    final systemCard = find.byKey(
      const ValueKey<String>('partition-card-logical-/dev/block/dm-0'),
    );
    expect(systemCard, findsOneWidget);
    await tester.ensureVisible(systemCard);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(systemCard);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    await _capture(tester, app.key, '08_partition_sheet.png');

    final startButton = find.text('开始备份');
    await tester.ensureVisible(startButton);
    await tester.pump(const Duration(milliseconds: 220));
    await tester.tap(startButton);
    await tester.pump();
    await _settle(tester, count: 9);
    expect(fake.startCalls, 1);
    expect(find.text('备份完成'), findsOneWidget);
    final resultTitle = find.text('备份完成');
    await tester.ensureVisible(resultTitle);
    await tester.pump(const Duration(milliseconds: 220));
    await _capture(tester, app.key, '09_partition_backup.png');
    await _disposeApp(tester);
  });

  testWidgets('10 overview dark', (tester) async {
    _configureView(tester, brightness: Brightness.dark);
    final app = await _startApp(tester);
    await _capture(tester, app.key, '10_overview_dark.png');
    await _disposeApp(tester);
  });

  testWidgets('11 cpu dark', (tester) async {
    _configureView(tester, brightness: Brightness.dark);
    final app = await _startApp(tester);
    await _tapNav(tester, 'cpu');
    await _seedCpuHistory(tester);
    await tester.drag(
      find.byKey(const ValueKey<String>('cpu-list')),
      const Offset(0, -420),
    );
    await _settle(tester, count: 9);
    await _capture(tester, app.key, '11_cpu_dark.png');
    await _disposeApp(tester);
  });
}
