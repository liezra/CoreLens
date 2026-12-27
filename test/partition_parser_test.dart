import 'package:corelens/models/partition_info.dart';
import 'package:corelens/models/storage_chip.dart';
import 'package:corelens/services/partition_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  late List<PartitionInfo> partitions;

  setUpAll(() {
    partitions = fixturePartitions();
  });

  test('enumerates every physical and logical fixture partition', () {
    expect(partitions, hasLength(fixturePartitionCount()));
    expect(partitions, hasLength(40));
    expect(
      partitions.where((p) => p.kind == PartitionKind.physical).length,
      fixturePhysicalPartitionCount(),
    );
    expect(
      partitions.where((p) => p.kind == PartitionKind.logical).length,
      fixtureLogicalPartitionCount(),
    );
    expect(
      partitions.map((p) => p.name),
      containsAll(<String>[
        'super',
        'boot_a',
        'userdata',
        'system',
        'vendor_dlkm',
      ]),
    );

    final names = partitions.map((p) => p.name).toList();
    final sorted = List<String>.of(names)..sort((a, b) => a.compareTo(b));
    expect(names, sorted);
  });

  test('parses mounted physical userdata usage, type and health', () {
    final userdata = fixturePartitionNamed('userdata');
    expect(userdata.kind, PartitionKind.physical);
    expect(userdata.fsTypeLabel, 'f2fs');
    expect(userdata.devicePath, '/dev/block/sda17');
    expect(userdata.linkPath, '/dev/block/by-name/userdata');
    expect(userdata.mounted, isTrue);
    expect(userdata.mountPoint, '/data');
    expect(userdata.mountOptions, contains('rw'));
    expect(userdata.readOnly, isFalse);
    expect(userdata.sizeBytes, 256000000000);
    expect(userdata.usedBytes, 124000000 * 1024);
    expect(userdata.availableBytes, 123000000 * 1024);
    expect(userdata.usagePercent, 50);
    expect(userdata.usageFraction, closeTo(124 / 247, 0.0001));
    expect(userdata.fsErrors, isNull);
    expect(userdata.flashLifeLabel, 'A 0%–10% · B 10%–20%');
    expect(userdata.preEolLabel, '正常（0x01）');
    expect(userdata.deviceStateLabel, 'running');
    expect(userdata.health, PartitionHealth.good);
    expect(userdata.healthNote, contains('闪存寿命估算'));
    expect(userdata.healthNote, contains('未发现异常'));
  });

  test('parses logical read-only system partition', () {
    final system = fixturePartitionNamed('system');
    expect(system.kind, PartitionKind.logical);
    expect(system.fsTypeLabel, 'ext4');
    expect(system.devicePath, '/dev/block/dm-0');
    expect(system.linkPath, '/dev/block/mapper/system');
    expect(system.mounted, isTrue);
    expect(system.mountPoint, '/system');
    expect(system.mountReadOnly, isTrue);
    expect(system.blockReadOnly, isFalse);
    expect(system.readOnly, isTrue);
    expect(system.readOnlyLabel, '只读');
    expect(system.sizeBytes, 3 * 1024 * 1024 * 1024);
    expect(system.usedBytes, 2700000 * 1024);
    expect(system.availableBytes, 445728 * 1024);
    expect(system.usagePercent, 86);
    expect(system.health, PartitionHealth.good);
    expect(system.healthNote, contains('存储状态 running'));
  });

  test('parses unmounted raw partitions without usage', () {
    final boot = fixturePartitionNamed('boot_a');
    expect(boot.kind, PartitionKind.physical);
    expect(boot.fsTypeLabel, 'raw');
    expect(boot.mounted, isFalse);
    expect(boot.mountPoint, isEmpty);
    expect(boot.mountLabel, '未挂载');
    expect(boot.hasUsage, isFalse);
    expect(boot.usageFraction, isNull);
    expect(boot.sizeBytes, 96 * 1024 * 1024);
    expect(boot.usedBytes, isNull);
    expect(boot.health, PartitionHealth.good);

    final superPartition = fixturePartitionNamed('super');
    expect(superPartition.sizeBytes, 9728 * 1024 * 1024);
    expect(superPartition.fsTypeLabel, 'raw');
  });

  test('uses batched blkid output for unmounted filesystem types', () {
    const device = '/dev/block/sda40';
    final fileLine = <String>[
      'F',
      device,
      '2048',
      '0',
      '',
      '',
      '',
      '',
      '',
      '',
      'sda40',
    ].join('|');
    final raw =
        '''
@@CL:MOUNTS@@
@@CL:DF@@
@@CL:ENTRIES@@
E|P|metadata|/dev/block/by-name/metadata|$device
@@CL:FILES@@
$fileLine
@@CL:BLKID@@
$device: TYPE="ext4" LABEL="metadata"
@@CL:END@@
''';
    final metadata = PartitionParser.parse(raw).single;
    expect(metadata.name, 'metadata');
    expect(metadata.fsTypeLabel, 'ext4');
    expect(metadata.mounted, isFalse);
  });

  test('keeps filesystem error counts and mounted ext4 persist', () {
    final persist = fixturePartitionNamed('persist');
    expect(persist.mountPoint, '/mnt/vendor/persist');
    expect(persist.fsTypeLabel, 'ext4');
    expect(persist.fsErrors, 0);
    expect(persist.healthNote, contains('文件系统错误计数 0'));
  });

  test('assesses critical storage signals', () {
    const raw = '''
@@CL:MOUNTS@@
M|/dev/block/sda1|/dev/block/sda1|/data|f2fs|rw,seclabel
@@CL:DF@@
Filesystem 1K-blocks Used Available Use% Mounted on
/dev/block/sda1 1000 600 300 67% /data
@@CL:ENTRIES@@
E|P|data|/dev/block/by-name/data|/dev/block/sda1
E|P|data_alias|/dev/block/by-name/data_alias|/dev/block/sda1
E|L|mapped|/dev/block/mapper/mapped|/dev/block/dm-0
@@CL:FILES@@
F|/dev/block/sda1|2048|0|3|0x0B 0x02|0x03||fatal|offline|sda1
@@CL:END@@
''';
    final parsed = PartitionParser.parse(raw);
    expect(parsed.map((p) => p.name), <String>['data', 'mapped']);

    final data = parsed.firstWhere((p) => p.name == 'data');
    expect(data.usedBytes, 600 * 1024);
    expect(data.availableBytes, 300 * 1024);
    expect(data.usagePercent, 67);
    expect(data.readOnlyLabel, '读写');
    expect(data.fsErrors, 3);
    expect(data.flashLifeLabel, 'A 已超出估算 · B 10%–20%');
    expect(data.preEolLabel, '紧急：寿命已使用约 90%（0x03）');
    expect(data.deviceHealthLabel, 'fatal');
    expect(data.deviceStateLabel, 'offline');
    expect(data.health, PartitionHealth.critical);
    expect(data.healthNote, contains('文件系统错误计数 3'));
    expect(data.healthNote, contains('检测到异常信号'));

    // Logical mappings without their own health attributes inherit the
    // storage device's signals.
    final mapped = parsed.firstWhere((p) => p.name == 'mapped');
    expect(mapped.health, PartitionHealth.critical);
    expect(mapped.mounted, isFalse);
  });

  test('reports warning signals and normal pre-EOL values', () {
    const raw = '''
@@CL:MOUNTS@@
@@CL:DF@@
@@CL:ENTRIES@@
E|P|data|/dev/block/by-name/data|/dev/block/sda1
@@CL:FILES@@
F|/dev/block/sda1|2048|0|0|0x02 0x0B|0x02||warn|running|sda1
@@CL:END@@
''';
    final parsed = PartitionParser.parse(raw);
    final data = parsed.single;
    expect(data.flashLifeLabel, 'A 10%–20% · B 已超出估算');
    expect(data.preEolLabel, '警告：寿命已使用约 80%（0x02）');
    expect(data.health, PartitionHealth.warning);
    expect(data.healthNote, contains('存在需要注意的信号'));
  });

  test('adds mounted dm devices that are absent from mapper', () {
    const raw = '''
@@CL:MOUNTS@@
M|/dev/block/dm-9|/dev/block/dm-9|/extra|ext4|ro,seclabel
@@CL:DF@@
Filesystem 1K-blocks Used Available Use% Mounted on
/dev/block/dm-9 2000 1500 400 79% /extra
@@CL:ENTRIES@@
E|P|boot|/dev/block/by-name/boot|/dev/block/sda1
@@CL:FILES@@
F|/dev/block/sda1|512|0|||0x01||running|sda1
@@CL:END@@
''';
    final parsed = PartitionParser.parse(raw);
    expect(parsed, hasLength(2));
    final synthetic = parsed.firstWhere((p) => p.name == 'dm-9');
    expect(synthetic.kind, PartitionKind.logical);
    expect(synthetic.mounted, isTrue);
    expect(synthetic.mountPoint, '/extra');
    expect(synthetic.fsTypeLabel, 'ext4');
    expect(synthetic.mountReadOnly, isTrue);
    expect(synthetic.usedBytes, 1500 * 1024);
    expect(synthetic.sizeBytes, 2000 * 1024);
    expect(synthetic.usagePercent, 79);
  });

  test('disambiguates duplicate partition names across layers', () {
    const raw = '''
@@CL:MOUNTS@@
@@CL:DF@@
@@CL:ENTRIES@@
E|P|data|/dev/block/by-name/data|/dev/block/sda1
E|L|data|/dev/block/mapper/data|/dev/block/dm-1
@@CL:FILES@@
@@CL:END@@
''';
    final parsed = PartitionParser.parse(raw);
    expect(parsed.map((p) => p.name).toSet(), <String>{'data·raw', 'data·dm'});
  });

  test('parses UFS storage chip type, model and health', () {
    final chip = fixtureStorageChip();
    expect(chip, isNotNull);
    expect(chip!.type, StorageChipType.ufs);
    expect(chip.typeLabel, 'UFS');
    expect(chip.title, 'KLUED4G1GE-B0B1');
    expect(chip.hasHealthData, isTrue);
    expect(chip.lifeLabel, 'A 0%–10% · B 10%–20%');
    expect(chip.preEolLabel, '正常（0x01）');
    expect(chip.health, PartitionHealth.good);
    expect(chip.healthLabel, '正常');
    expect(chip.healthNote, contains('UFS 寿命预警'));
  });

  test('parses eMMC health and reports when kernel exposes no data', () {
    const emmcRaw = '''
@@CL:MOUNTS@@
@@CL:DF@@
@@CL:ENTRIES@@
@@CL:FILES@@
@@CL:STORAGE@@
TYPE=emmc
NAME=8GTF4R
LIFE=0x0B 0x02
EOL=0x02
STATE=
@@CL:END@@
''';
    final emmc = PartitionParser.parseStorageChip(emmcRaw);
    expect(emmc, isNotNull);
    expect(emmc!.type, StorageChipType.emmc);
    expect(emmc.title, '8GTF4R');
    expect(emmc.health, PartitionHealth.warning);
    expect(emmc.healthLabel, '注意');

    const unknownRaw = '''
@@CL:MOUNTS@@
@@CL:DF@@
@@CL:ENTRIES@@
@@CL:FILES@@
@@CL:STORAGE@@
TYPE=unknown
NAME=
LIFE=0x00
EOL=0x00
STATE=
@@CL:END@@
''';
    final unknown = PartitionParser.parseStorageChip(unknownRaw);
    expect(unknown, isNotNull);
    expect(unknown!.type, StorageChipType.unknown);
    expect(unknown.hasHealthData, isFalse);
    expect(unknown.healthLabel, '无数据');
    expect(unknown.healthNote, contains('未暴露'));
    expect(PartitionParser.parseStorageChip('@@CL:FILES@@\n'), isNull);
  });

  test('rejects incomplete partition output', () {
    expect(
      () => PartitionParser.parse('garbage'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => PartitionParser.parse(
        '@@CL:MOUNTS@@\n@@CL:DF@@\n@@CL:ENTRIES@@\n@@CL:FILES@@\n@@CL:END@@\n',
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
