import 'package:corelens/models/partition_info.dart';
import 'package:corelens/models/storage_chip.dart';
import 'package:corelens/services/backup_service.dart';
import 'package:corelens/services/partition_parser.dart';

/// Shared demo data for tests and visual previews. It models a HyperOS 4
/// device (Android 17) with a Snapdragon 8 Gen 3-class CPU.
const String fixtureMarketName = 'Xiaomi 14 Pro';
const String fixtureModel = '23116PN5BC';
const String fixtureDeviceCodename = 'shennong';
const String fixtureSocModel = 'SM8650-AB';
const String fixtureSocCodename = 'pineapple';
const String fixtureKernelRelease = '6.12.23-android16-5-g1a2b3c4d5e6f';
const String fixtureBuildDate = 'Thu Oct 15 08:21:43 UTC 2026';
const String fixtureOsIncremental = 'OS4.0.100.1.XFRCNXM';

const List<String> _props = <String>[
  'ro.product.manufacturer=Xiaomi',
  'ro.product.brand=Xiaomi',
  'ro.product.model=$fixtureModel',
  'ro.product.marketname=$fixtureMarketName',
  'ro.product.device=$fixtureDeviceCodename',
  'ro.product.name=$fixtureDeviceCodename',
  'ro.product.board=pineapple',
  'ro.board.platform=$fixtureSocCodename',
  'ro.hardware=qcom',
  'ro.boot.hardware=qcom',
  'ro.soc.model=$fixtureSocModel',
  'ro.soc.manufacturer=Qualcomm',
  'ro.product.cpu.abi=arm64-v8a',
  'ro.product.cpu.abilist=arm64-v8a,armeabi-v7a,armeabi',
  'ro.build.version.release=17',
  'ro.build.version.release_or_codename=17',
  'ro.build.version.sdk=37',
  'ro.build.version.security_patch=2026-12-01',
  'ro.build.id=BP4A.261101.001',
  'ro.build.display.id=BP4A.261101.001',
  'ro.build.version.incremental=eng.test.20261201',
  'ro.build.fingerprint=Xiaomi/shennong/shennong:17/BP4A.261101.001/eng.test.20261201:user/release-keys',
  'ro.mi.os.version.name=OS4.0',
  'ro.mi.os.version.code=4',
  'ro.mi.os.version.incremental=$fixtureOsIncremental',
  'ro.mi.os.bigversion=OS4.0',
  'ro.mi.os.smallversion=$fixtureOsIncremental',
  'ro.miui.ui.version.name=V816',
  'ro.miui.ui.version.code=816',
  'ro.boot.verifiedbootstate=green',
  'ro.boot.flash.locked=1',
  'ro.boot.vbmeta.device_state=locked',
  'ro.boot.veritymode=enforcing',
];

class _CoreSeed {
  final int minKhz;
  final int maxKhz;
  final String part;

  const _CoreSeed(this.minKhz, this.maxKhz, this.part);
}

const List<_CoreSeed> _cores = <_CoreSeed>[
  _CoreSeed(537600, 3302400, '0xd82'), // Cortex-X4
  _CoreSeed(537600, 3200000, '0xd81'), // Cortex-A720
  _CoreSeed(537600, 3200000, '0xd81'),
  _CoreSeed(537600, 3200000, '0xd81'),
  _CoreSeed(537600, 2969600, '0xd81'),
  _CoreSeed(537600, 2969600, '0xd81'),
  _CoreSeed(307200, 2265600, '0xd80'), // Cortex-A520
  _CoreSeed(307200, 2265600, '0xd80'),
];

String _buildCpuInfo() {
  final buffer = StringBuffer();
  for (var i = 0; i < _cores.length; i++) {
    final core = _cores[i];
    buffer
      ..writeln('processor\t: $i')
      ..writeln('BogoMIPS\t: 38.40')
      ..writeln(
        'Features\t: fp asimd evtstrm aes pmull sha1 sha2 crc32 atomics '
        'fphp asimdhp cpuid asimdrdm jscvt fcma lrcpc dcpop sha3 sm3 sm4 '
        'asimddp sha512 sve asimdfhm dit uscat ilrcpc flagm ssbs sb paca '
        'pacg dcpodp svei8mm svebf16 i8mm bf16 dgh rng',
      )
      ..writeln('CPU implementer\t: 0x41')
      ..writeln('CPU architecture: 8')
      ..writeln('CPU variant\t: 0x0')
      ..writeln('CPU part\t: ${core.part}')
      ..writeln('CPU revision\t: 0')
      ..writeln();
  }
  buffer.writeln('Hardware\t: Qualcomm Technologies, Inc SM8650');
  return buffer.toString();
}

String _buildCoresSection() {
  final buffer = StringBuffer();
  for (var i = 0; i < _cores.length; i++) {
    final core = _cores[i];
    buffer.writeln('CORE|$i|${core.minKhz}|${core.maxKhz}|walt');
  }
  return buffer.toString();
}

String _unameVersion() => '#1 SMP PREEMPT $fixtureBuildDate';

String _fullKernelVersion() {
  return 'Linux version $fixtureKernelRelease (build-user@build-host) '
      '(Android (12407617, +pgo, +bolt, +lto, +mlgo, based on r563586) '
      'clang version 19.0.1 '
      '(https://android.googlesource.com/toolchain/llvm-project 9f8e7d6c5b4a) '
      '(based on LLVM 19.0.1svn)) '
      '${_unameVersion()}';
}

/// stdout of `ShellCommands.systemReport`.
String reportFixture() {
  final buffer = StringBuffer()
    ..writeln('@@CL:PROPS@@')
    ..writeln(_props.join('\n'))
    ..writeln('@@CL:CPUINFO@@')
    ..writeln(_buildCpuInfo())
    ..writeln('@@CL:UNAME_S@@')
    ..writeln('Linux')
    ..writeln('@@CL:UNAME_R@@')
    ..writeln(fixtureKernelRelease)
    ..writeln('@@CL:UNAME_V@@')
    ..writeln(_unameVersion())
    ..writeln('@@CL:UNAME_M@@')
    ..writeln('aarch64')
    ..writeln('@@CL:VERSION@@')
    ..writeln(_fullKernelVersion())
    ..writeln()
    ..writeln('@@CL:SOC@@')
    ..writeln('/sys/devices/soc0/machine=Qualcomm Technologies, Inc. SM8650')
    ..writeln('/sys/devices/soc0/family=Snapdragon')
    ..writeln('/sys/devices/soc0/soc_id=498')
    ..writeln('/sys/firmware/devicetree/base/model=$fixtureMarketName')
    ..writeln('@@CL:CORES@@')
    ..writeln(_buildCoresSection())
    ..writeln('@@CL:END@@');
  return buffer.toString();
}

const List<String> fixtureConfigLines = <String>[
  'CONFIG_IKCONFIG=y',
  'CONFIG_IKCONFIG_PROC=y',
  'CONFIG_KSU=y',
  'CONFIG_KSU_SUSFS=y',
  'CONFIG_KSU_SUSFS_SUS_MOUNT=y',
  'CONFIG_KSU_SUSFS_TRY_UMOUNT=y',
  'CONFIG_KSU_SUSFS_SPOOF_UNAME=y',
  'CONFIG_KSU_SUSFS_ENABLE_LOG=y',
  'CONFIG_KSU_SUSFS_HAS_MAGIC_MOUNT=y',
  'CONFIG_KSU_SUSFS_OPEN_REDIRECT=y',
  '# CONFIG_KSU_SUSFS_SUS_KSTAT is not set',
  'CONFIG_MODULES=y',
  'CONFIG_KALLSYMS=y',
  'CONFIG_KALLSYMS_ALL=y',
  'CONFIG_KALLSYMS_BASE_RELATIVE=y',
  '# CONFIG_KALLSYMS_ABSOLUTE_PERCPU is not set',
  'CONFIG_ARM64=y',
  'CONFIG_ARM64_SVE=y',
  'CONFIG_ARM64_PTR_AUTH=y',
  'CONFIG_ARM64_BTI_KERNEL=y',
  'CONFIG_SCHED_WALT=y',
  'CONFIG_SCHED_CLASS_EXT=y',
  'CONFIG_CFI_CLANG=y',
  'CONFIG_LTO_CLANG_THIN=y',
  'CONFIG_OVERLAY_FS=y',
  'CONFIG_F2FS_FS=y',
  'CONFIG_EXT4_FS=y',
  'CONFIG_EROFS_FS=y',
  'CONFIG_TUN=m',
  'CONFIG_NETFILTER_XT_MATCH_STRING=m',
  'CONFIG_LOCALVERSION="-CoreLens"',
  'CONFIG_HZ=300',
  'CONFIG_DEFAULT_HOSTNAME="localhost"',
  'CONFIG_BPF_SYSCALL=y',
  'CONFIG_BPF_JIT=y',
  '# CONFIG_DEBUG_INFO is not set',
  '# CONFIG_KASAN is not set',
  '# CONFIG_KCSAN is not set',
  'CONFIG_SECURITY_SELINUX=y',
  'CONFIG_SECURITY_SELINUX_BOOTPARAM=y',
  'CONFIG_LSM="landlock,lockdown,yama,integrity,selinux,bpf"',
];

/// stdout of `ShellCommands.kernelConfig`.
String configFixture() {
  return '${fixtureConfigLines.join('\n')}\n\n'
      '@@CL:CONFIG@@source=proc.gz\n'
      '@@CL:CONFIG@@rc=0\n';
}

class _PartitionSeed {
  final String name;
  final bool logical;
  final String node;
  final int sizeBytes;
  final String fsType;
  final String? mountPoint;
  final int? usedKb;
  final int? availableKb;
  final bool readOnly;
  final int? errors;

  const _PartitionSeed({
    required this.name,
    required this.logical,
    required this.node,
    required this.sizeBytes,
    required this.fsType,
    this.mountPoint,
    this.usedKb,
    this.availableKb,
    this.readOnly = false,
    this.errors,
  });
}

const int _mib = 1024 * 1024;
const int _gib = 1024 * 1024 * 1024;

const List<_PartitionSeed> _physicalPartitions = <_PartitionSeed>[
  _PartitionSeed(
    name: 'abl_a',
    logical: false,
    node: 'sda1',
    sizeBytes: 8 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'abl_b',
    logical: false,
    node: 'sda2',
    sizeBytes: 8 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'xbl_a',
    logical: false,
    node: 'sda3',
    sizeBytes: 4 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'xbl_b',
    logical: false,
    node: 'sda4',
    sizeBytes: 4 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'super',
    logical: false,
    node: 'sda5',
    sizeBytes: 9728 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'boot_a',
    logical: false,
    node: 'sda6',
    sizeBytes: 96 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'boot_b',
    logical: false,
    node: 'sda7',
    sizeBytes: 96 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'init_boot_a',
    logical: false,
    node: 'sda8',
    sizeBytes: 8 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'init_boot_b',
    logical: false,
    node: 'sda9',
    sizeBytes: 8 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'vendor_boot_a',
    logical: false,
    node: 'sda10',
    sizeBytes: 64 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'vendor_boot_b',
    logical: false,
    node: 'sda11',
    sizeBytes: 64 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'dtbo_a',
    logical: false,
    node: 'sda12',
    sizeBytes: 24 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'dtbo_b',
    logical: false,
    node: 'sda13',
    sizeBytes: 24 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'vbmeta_a',
    logical: false,
    node: 'sda14',
    sizeBytes: 8 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'vbmeta_b',
    logical: false,
    node: 'sda15',
    sizeBytes: 8 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'metadata',
    logical: false,
    node: 'sda16',
    sizeBytes: 64 * _mib,
    fsType: 'f2fs',
    mountPoint: '/metadata',
    usedKb: 12288,
    availableKb: 40960,
  ),
  _PartitionSeed(
    name: 'userdata',
    logical: false,
    node: 'sda17',
    sizeBytes: 256000000000,
    fsType: 'f2fs',
    mountPoint: '/data',
    usedKb: 124000000,
    availableKb: 123000000,
  ),
  _PartitionSeed(
    name: 'persist',
    logical: false,
    node: 'sda18',
    sizeBytes: 32 * _mib,
    fsType: 'ext4',
    mountPoint: '/mnt/vendor/persist',
    usedKb: 4096,
    availableKb: 24576,
    errors: 0,
  ),
  _PartitionSeed(
    name: 'misc',
    logical: false,
    node: 'sda19',
    sizeBytes: 1 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'modem_a',
    logical: false,
    node: 'sda20',
    sizeBytes: 128 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'modem_b',
    logical: false,
    node: 'sda21',
    sizeBytes: 128 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'modemst1',
    logical: false,
    node: 'sda22',
    sizeBytes: 3 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'modemst2',
    logical: false,
    node: 'sda23',
    sizeBytes: 3 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'fsc',
    logical: false,
    node: 'sda24',
    sizeBytes: 3 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'fsg',
    logical: false,
    node: 'sda25',
    sizeBytes: 3 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'devinfo',
    logical: false,
    node: 'sda26',
    sizeBytes: 1 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'logo_a',
    logical: false,
    node: 'sda27',
    sizeBytes: 16 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'logo_b',
    logical: false,
    node: 'sda28',
    sizeBytes: 16 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'apdp',
    logical: false,
    node: 'sda29',
    sizeBytes: 1 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'frp',
    logical: false,
    node: 'sda30',
    sizeBytes: 1 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'keystore',
    logical: false,
    node: 'sda31',
    sizeBytes: 1 * _mib,
    fsType: 'raw',
  ),
  _PartitionSeed(
    name: 'countrycode',
    logical: false,
    node: 'sda32',
    sizeBytes: 1 * _mib,
    fsType: 'raw',
  ),
];

const List<_PartitionSeed> _logicalPartitions = <_PartitionSeed>[
  _PartitionSeed(
    name: 'system',
    logical: true,
    node: 'dm-0',
    sizeBytes: 3 * _gib,
    fsType: 'ext4',
    mountPoint: '/system',
    usedKb: 2700000,
    availableKb: 445728,
    readOnly: true,
  ),
  _PartitionSeed(
    name: 'system_ext',
    logical: true,
    node: 'dm-1',
    sizeBytes: 768 * _mib,
    fsType: 'ext4',
    mountPoint: '/system_ext',
    usedKb: 640000,
    availableKb: 140000,
    readOnly: true,
  ),
  _PartitionSeed(
    name: 'product',
    logical: true,
    node: 'dm-2',
    sizeBytes: 1536 * _mib,
    fsType: 'ext4',
    mountPoint: '/product',
    usedKb: 1280000,
    availableKb: 285000,
    readOnly: true,
  ),
  _PartitionSeed(
    name: 'vendor',
    logical: true,
    node: 'dm-3',
    sizeBytes: 1280 * _mib,
    fsType: 'ext4',
    mountPoint: '/vendor',
    usedKb: 980000,
    availableKb: 320000,
    readOnly: true,
  ),
  _PartitionSeed(
    name: 'vendor_dlkm',
    logical: true,
    node: 'dm-4',
    sizeBytes: 96 * _mib,
    fsType: 'ext4',
    mountPoint: '/vendor_dlkm',
    usedKb: 60000,
    availableKb: 36000,
    readOnly: true,
  ),
  _PartitionSeed(
    name: 'odm',
    logical: true,
    node: 'dm-5',
    sizeBytes: 96 * _mib,
    fsType: 'ext4',
    mountPoint: '/odm',
    usedKb: 38000,
    availableKb: 56000,
    readOnly: true,
  ),
  _PartitionSeed(
    name: 'odm_dlkm',
    logical: true,
    node: 'dm-6',
    sizeBytes: 24 * _mib,
    fsType: 'ext4',
    mountPoint: '/odm_dlkm',
    usedKb: 12000,
    availableKb: 11000,
    readOnly: true,
  ),
  _PartitionSeed(
    name: 'system_dlkm',
    logical: true,
    node: 'dm-7',
    sizeBytes: 16 * _mib,
    fsType: 'erofs',
    mountPoint: '/system_dlkm',
    usedKb: 12000,
    availableKb: 4000,
    readOnly: true,
  ),
];

List<_PartitionSeed> get _allPartitionSeeds => <_PartitionSeed>[
  ..._physicalPartitions,
  ..._logicalPartitions,
];

/// stdout of `ShellCommands.partitions`.
String partitionsFixture() {
  final buffer = StringBuffer();
  buffer.writeln('@@CL:MOUNTS@@');
  for (final seed in _allPartitionSeeds) {
    if (seed.mountPoint == null) continue;
    final options = seed.readOnly
        ? 'ro,seclabel,relatime'
        : seed.fsType == 'f2fs'
        ? 'rw,lazytime,seclabel,background_gc=on'
        : 'rw,seclabel,relatime';
    buffer.writeln(
      'M|/dev/block/${seed.node}|/dev/block/${seed.node}|'
      '${seed.mountPoint}|${seed.fsType}|$options',
    );
  }

  buffer.writeln('@@CL:DF@@');
  buffer.writeln('Filesystem 1K-blocks Used Available Use% Mounted on');
  for (final seed in _allPartitionSeeds) {
    if (seed.mountPoint == null) continue;
    final totalKb = seed.sizeBytes ~/ 1024;
    final usedKb = seed.usedKb ?? 0;
    final availableKb = seed.availableKb ?? 0;
    final percent = usedKb + availableKb == 0
        ? 0
        : (usedKb * 100 / (usedKb + availableKb)).round();
    buffer.writeln(
      '/dev/block/${seed.node} $totalKb $usedKb $availableKb '
      '$percent% ${seed.mountPoint}',
    );
  }

  buffer.writeln('@@CL:ENTRIES@@');
  for (final seed in _allPartitionSeeds) {
    final kind = seed.logical ? 'L' : 'P';
    final link = seed.logical
        ? '/dev/block/mapper/${seed.name}'
        : '/dev/block/by-name/${seed.name}';
    buffer.writeln('E|$kind|${seed.name}|$link|/dev/block/${seed.node}');
  }

  buffer.writeln('@@CL:FILES@@');
  for (final seed in _allPartitionSeeds) {
    final sizeBlocks = seed.sizeBytes ~/ 512;
    final errors = seed.errors?.toString() ?? '';
    final life = seed.logical ? '' : '0x01 0x02';
    final eol = seed.logical ? '' : '0x01';
    final state = seed.logical ? '' : 'running';
    buffer.writeln(
      <String>[
        'F',
        '/dev/block/${seed.node}',
        '$sizeBlocks',
        '0',
        errors,
        life,
        eol,
        '',
        '',
        state,
        seed.node,
      ].join('|'),
    );
  }

  buffer.writeln('@@CL:BLKID@@');
  for (final seed in _allPartitionSeeds) {
    if (seed.fsType == 'raw') continue;
    buffer.writeln('/dev/block/${seed.node}: TYPE="${seed.fsType}"');
  }

  buffer.writeln('@@CL:STORAGE@@');
  buffer.writeln('TYPE=ufs');
  buffer.writeln('NAME=KLUED4G1GE-B0B1');
  buffer.writeln('LIFE=0x01 0x02');
  buffer.writeln('EOL=0x01');
  buffer.writeln('HEALTH=');
  buffer.writeln('STATE=running');

  buffer.writeln('@@CL:BACKUPS@@');
  buffer.writeln('B|CoreLens_system_20261226-160000-123.img');
  buffer.writeln('B|CoreLens_system_20261225-091500-456.img');
  buffer.writeln('B|CoreLens_xbl_a_20261224-203000-789.img');

  buffer.writeln('@@CL:END@@');
  return buffer.toString();
}

int fixtureUserdataSizeBytes() {
  return _physicalPartitions
      .firstWhere((seed) => seed.name == 'userdata')
      .sizeBytes;
}

List<PartitionInfo> fixturePartitions() =>
    PartitionParser.parse(partitionsFixture());

StorageChipInfo? fixtureStorageChip() =>
    PartitionParser.parseStorageChip(partitionsFixture());

Map<String, int> fixtureBackupCounts() =>
    BackupService.parseBackupCounts(partitionsFixture());

PartitionInfo fixturePartitionNamed(String name) {
  return fixturePartitions().firstWhere((partition) => partition.name == name);
}

int fixturePartitionCount() => _allPartitionSeeds.length;
int fixturePhysicalPartitionCount() => _physicalPartitions.length;
int fixtureLogicalPartitionCount() => _logicalPartitions.length;

const List<int> _fixtureBusyPermille = <int>[
  420,
  240,
  180,
  120,
  100,
  80,
  40,
  30,
];

/// Builds two consecutive `/proc/stat` + cpufreq samples for the CPU monitor.
String cpuSampleFixture({required bool second}) {
  final frequencies = second
      ? <int>[
          2803200,
          2400000,
          2016000,
          1800000,
          1400000,
          1200000,
          998400,
          768000,
        ]
      : <int>[
          2200000,
          1900000,
          1700000,
          1500000,
          1200000,
          1100000,
          800000,
          600000,
        ];
  const totalDelta = 100000;

  final aggregate = List<int>.filled(10, 0);
  final coreLines = <String>[];
  for (var i = 0; i < 8; i++) {
    var user = 100000 + i * 10000;
    final nice = 1000 + i;
    final system = 50000 + i * 5000;
    var idle = 700000 + i * 10000;
    final iowait = 5000 + i;
    final irq = 1000;
    final softirq = 2000 + i * 100;
    const steal = 0;
    if (second) {
      final busy = totalDelta * _fixtureBusyPermille[i] ~/ 1000;
      user += busy;
      idle += totalDelta - busy;
    }
    final values = <int>[
      user,
      nice,
      system,
      idle,
      iowait,
      irq,
      softirq,
      steal,
      0,
      0,
    ];
    for (var field = 0; field < 10; field++) {
      aggregate[field] += values[field];
    }
    coreLines.add('cpu$i ${values.join(' ')}');
  }

  final buffer = StringBuffer()
    ..writeln('cpu ${aggregate.join(' ')}')
    ..writeln(coreLines.join('\n'))
    ..writeln('@@CL:CPU_FREQ@@');
  for (var i = 0; i < 8; i++) {
    buffer.writeln('CORE|$i|1|${frequencies[i]}');
  }
  return buffer.toString();
}

/// A longer, smooth sequence of CPU samples used by the visual preview tool so
/// the usage sparkline has a meaningful history. It starts with the same two
/// samples as [cpuSampleFixture].
List<String> cpuSeriesFixture({int count = 34}) {
  const patterns = <double>[
    1.00,
    0.88,
    0.76,
    0.82,
    0.95,
    1.18,
    1.45,
    1.62,
    1.40,
    1.15,
    0.92,
    0.78,
    0.70,
    0.82,
    1.02,
    1.28,
    1.55,
    1.70,
    1.48,
    1.18,
    0.95,
    0.80,
    0.72,
    0.85,
    1.08,
    1.32,
    1.50,
    1.30,
    1.05,
    0.88,
    0.78,
    0.86,
    1.00,
    1.20,
    1.40,
    1.20,
  ];
  const baseFrequencies = <int>[
    2803200,
    2400000,
    2016000,
    1800000,
    1400000,
    1200000,
    998400,
    768000,
  ];
  const startupFrequencies = <int>[
    2200000,
    1900000,
    1700000,
    1500000,
    1200000,
    1100000,
    800000,
    600000,
  ];

  final user = <int>[for (var i = 0; i < 8; i++) 100000 + i * 10000];
  final nice = <int>[for (var i = 0; i < 8; i++) 1000 + i];
  final system = <int>[for (var i = 0; i < 8; i++) 50000 + i * 5000];
  final idle = <int>[for (var i = 0; i < 8; i++) 700000 + i * 10000];
  final iowait = <int>[for (var i = 0; i < 8; i++) 5000 + i];
  final irq = <int>[for (var i = 0; i < 8; i++) 1000];
  final softirq = <int>[for (var i = 0; i < 8; i++) 2000 + i * 100];
  final steal = <int>[for (var i = 0; i < 8; i++) 0];

  String emit(List<int> frequencies) {
    final aggregate = List<int>.filled(10, 0);
    final lines = StringBuffer();
    for (var i = 0; i < 8; i++) {
      final values = <int>[
        user[i],
        nice[i],
        system[i],
        idle[i],
        iowait[i],
        irq[i],
        softirq[i],
        steal[i],
        0,
        0,
      ];
      for (var field = 0; field < 10; field++) {
        aggregate[field] += values[field];
      }
      lines.writeln('cpu$i ${values.join(' ')}');
    }
    final buffer = StringBuffer()
      ..writeln('cpu ${aggregate.join(' ')}')
      ..write(lines.toString())
      ..writeln('@@CL:CPU_FREQ@@');
    for (var i = 0; i < 8; i++) {
      buffer.writeln('CORE|$i|1|${frequencies[i]}');
    }
    return buffer.toString();
  }

  final samples = <String>[emit(startupFrequencies)];
  for (var step = 1; step < count; step++) {
    final factor = step == 1 ? 1.0 : patterns[(step - 2) % patterns.length];
    for (var i = 0; i < 8; i++) {
      final fraction = (_fixtureBusyPermille[i] / 1000 * factor)
          .clamp(0.01, 0.97)
          .toDouble();
      const totalDelta = 100000;
      final busy = (totalDelta * fraction).round();
      user[i] += busy;
      idle[i] += totalDelta - busy;
    }
    final scale = step == 1
        ? 1.0
        : (0.82 + 0.16 * factor.clamp(0.7, 1.5)).clamp(0.86, 1.0).toDouble();
    final frequencies = <int>[
      for (final frequency in baseFrequencies)
        ((frequency * scale) / 100).round() * 100,
    ];
    samples.add(emit(frequencies));
  }
  return samples;
}
