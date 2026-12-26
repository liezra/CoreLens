import 'package:corelens/models/kernel_config.dart';
import 'package:corelens/services/kernel_config_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('parses built-in, module, value and disabled options', () {
    final result = KernelConfigParser.parseCommandOutput(configFixture());

    expect(result.available, isTrue);
    expect(result.sourceLabel, '/proc/config.gz');
    expect(result.total, fixtureConfigLines.length);
    expect(result.disabledCount, 5);
    expect(result.enabledCount, result.total - 5);
    expect(result.entries.first.name, 'CONFIG_IKCONFIG');
    expect(result.entries.first.state, KernelConfigState.builtIn);

    final localVersion = result.entries
        .firstWhere((entry) => entry.name == 'CONFIG_LOCALVERSION');
    expect(localVersion.state, KernelConfigState.value);
    expect(localVersion.rawValue, '"-CoreLens"');

    final tun = result.entries.firstWhere((entry) => entry.name == 'CONFIG_TUN');
    expect(tun.state, KernelConfigState.module);
    expect(tun.rawValue, 'm');

    final disabled = result.entries
        .firstWhere((entry) => entry.name == 'CONFIG_DEBUG_INFO');
    expect(disabled.state, KernelConfigState.disabled);
    expect(disabled.enabled, isFalse);
    expect(disabled.rawValue, '未设置');
  });

  test('counts are derived independently from the fixture', () {
    final result = KernelConfigParser.parseCommandOutput(configFixture());
    final builtIn = fixtureConfigLines
        .where((line) => line.startsWith('CONFIG_') && line.endsWith('=y'))
        .length;
    final modules = fixtureConfigLines
        .where((line) => line.startsWith('CONFIG_') && line.endsWith('=m'))
        .length;
    final disabled = fixtureConfigLines
        .where((line) => line.startsWith('# CONFIG_'))
        .length;

    expect(result.builtInCount, builtIn);
    expect(result.moduleCount, modules);
    expect(result.disabledCount, disabled);
    expect(result.total, fixtureConfigLines.length);
  });

  test('search and filter combine', () {
    final result = KernelConfigParser.parseCommandOutput(configFixture());

    final susfs = filterKernelConfig(result.entries, 'susfs');
    expect(susfs, isNotEmpty);
    expect(
      susfs.every((entry) => entry.name.toLowerCase().contains('susfs')),
      isTrue,
    );

    final disabledSusfs = filterKernelConfig(
      result.entries,
      'susfs',
      filter: KernelConfigFilter.disabled,
    );
    expect(disabledSusfs.map((entry) => entry.name), <String>[
      'CONFIG_KSU_SUSFS_SUS_KSTAT',
    ]);

    expect(
      filterKernelConfig(
        result.entries,
        'debug_info',
        filter: KernelConfigFilter.enabled,
      ),
      isEmpty,
    );
    expect(filterKernelConfig(result.entries, 'not-a-config'), isEmpty);

    final builtIn = filterKernelConfig(
      result.entries,
      '',
      filter: KernelConfigFilter.enabled,
    );
    expect(builtIn.every((entry) => entry.enabled), isTrue);
  });

  test('reports unavailable when the kernel does not export config', () {
    final result = KernelConfigParser.parseCommandOutput(
      '@@CL:CONFIG@@source=none\n@@CL:CONFIG@@rc=1\n',
    );
    expect(result.available, isFalse);
    expect(result.entries, isEmpty);
    expect(result.message, contains('/proc/config.gz'));
  });

  test('reports decompression failures', () {
    final result = KernelConfigParser.parseCommandOutput(
      '@@CL:CONFIG@@source=proc.gz\n@@CL:CONFIG@@rc=1\n',
    );
    expect(result.available, isFalse);
    expect(result.message, contains('错误码 1'));
  });

  test('recognizes alternate config sources', () {
    final result = KernelConfigParser.parseCommandOutput(
      'CONFIG_A=y\n# CONFIG_B is not set\n\n'
      '@@CL:CONFIG@@source=boot\n@@CL:CONFIG@@rc=0\n',
    );
    expect(result.available, isTrue);
    expect(result.sourceLabel, '/boot/config');
    expect(result.total, 2);
  });

  test('rejects output without source metadata', () {
    expect(
      () => KernelConfigParser.parseCommandOutput('CONFIG_A=y\n'),
      throwsA(isA<FormatException>()),
    );
  });
}
