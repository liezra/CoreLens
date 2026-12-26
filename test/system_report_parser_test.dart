import 'package:corelens/services/system_report_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('parses device, Android, CPU and kernel information', () {
    final report = SystemReportParser.parse(reportFixture());

    expect(report.device.displayName, fixtureMarketName);
    expect(report.device.marketName, fixtureMarketName);
    expect(report.device.model, fixtureModel);
    expect(report.device.codename, fixtureDeviceCodename);
    expect(report.device.brandLabel, 'Xiaomi');
    expect(report.device.productName, fixtureDeviceCodename);
    expect(report.device.hardware, 'qcom');
    expect(report.device.board, 'pineapple');

    expect(report.android.release, '17');
    expect(report.android.androidLabel, 'Android 17');
    expect(report.android.sdkInt, '37');
    expect(report.android.sdkLabel, 'API 37');
    expect(report.android.securityPatch, '2026-12-01');
    expect(report.android.osName, 'HyperOS 4.0');
    expect(report.android.osLabel, 'HyperOS 4.0');
    expect(report.android.osIncremental, fixtureOsIncremental);
    expect(report.android.osBuild, fixtureOsIncremental);
    expect(report.android.bootloaderLabel, '已锁定');
    expect(report.android.isBootloaderUnlocked, isFalse);
    expect(report.android.verifiedBootLabel, 'green · 已验证');
    expect(report.android.verityModeLabel, 'enforcing');
    expect(report.android.fingerprint, contains('Xiaomi/shennong/shennong:17'));
    expect(report.android.miuiVersionCode, '816');

    expect(report.cpu.model, fixtureSocModel);
    expect(report.cpu.manufacturer, 'Qualcomm');
    expect(report.cpu.codename, fixtureSocCodename);
    expect(report.cpu.architecture, 'aarch64');
    expect(report.cpu.machine, contains('SM8650'));
    expect(
      report.cpu.architectureLabel,
      'aarch64 · arm64-v8a · armeabi-v7a · armeabi',
    );
    expect(report.cpu.coreCount, 8);
    expect(report.cpu.hasFrequencyData, isTrue);

    final first = report.cpu.cores.first;
    expect(first.index, 0);
    expect(first.maxKhz, 3302400);
    expect(first.minKhz, 537600);
    expect(first.governor, 'walt');
    expect(first.cpuPart, '0xd82');
    expect(first.cpuImplementer, '0x41');
    expect(first.maxFrequencyLabel, '3.30 GHz');
    expect(first.minFrequencyLabel, '538 MHz');

    final efficiency = report.cpu.cores.last;
    expect(efficiency.index, 7);
    expect(efficiency.cpuPart, '0xd80');
    expect(efficiency.maxKhz, 2265600);
    expect(efficiency.minKhz, 307200);
    expect(report.cpu.cores[1].cpuPart, '0xd81');

    expect(report.kernel.release, fixtureKernelRelease);
    expect(report.kernel.releaseLabel, fixtureKernelRelease);
    expect(report.kernel.linuxReleaseLabel, 'Linux $fixtureKernelRelease');
    expect(report.kernel.architecture, 'aarch64');
    expect(report.kernel.buildDate, fixtureBuildDate);
    expect(report.kernel.buildNumber, '#1');
    expect(report.kernel.builder, 'build-user@build-host');
    expect(report.kernel.unameVersion, '#1 SMP PREEMPT $fixtureBuildDate');
    expect(
      report.kernel.compiler,
      'Android (12407617, +pgo, +bolt, +lto, +mlgo, based on r563586) '
      'clang version 19.0.1 '
      '(https://android.googlesource.com/toolchain/llvm-project 9f8e7d6c5b4a) '
      '(based on LLVM 19.0.1svn)',
    );
    expect(report.kernel.compiler, isNot(startsWith('(')));
    expect(report.kernel.fullVersionLabel, startsWith('Linux version '));
  });

  test('recognizes HyperOS from the V816 marker when version props are absent', () {
    var report = reportFixture();
    for (final line in <String>[
      'ro.mi.os.version.name=OS4.0',
      'ro.mi.os.version.code=4',
      'ro.mi.os.version.incremental=$fixtureOsIncremental',
      'ro.mi.os.bigversion=OS4.0',
      'ro.mi.os.smallversion=$fixtureOsIncremental',
    ]) {
      report = report.replaceFirst('$line\n', '');
    }
    final parsed = SystemReportParser.parse(report);
    expect(parsed.android.osName, 'HyperOS');
  });

  test('rejects output that lacks the expected frame', () {
    expect(
      () => SystemReportParser.parse('hello world'),
      throwsA(isA<FormatException>()),
    );
  });
}
