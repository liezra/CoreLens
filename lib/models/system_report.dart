import '../core/formatters.dart';

class DeviceInfo {
  final String marketName;
  final String model;
  final String codename;
  final String brand;
  final String manufacturer;
  final String productName;
  final String board;
  final String hardware;
  final String deviceTreeModel;

  const DeviceInfo({
    required this.marketName,
    required this.model,
    required this.codename,
    required this.brand,
    required this.manufacturer,
    required this.productName,
    required this.board,
    required this.hardware,
    required this.deviceTreeModel,
  });

  String get displayName {
    if (marketName.isNotEmpty) return marketName;
    if (model.isNotEmpty) return model;
    if (deviceTreeModel.isNotEmpty) return deviceTreeModel;
    return '未知设备';
  }

  /// The model shown in Settings → About phone, when available.
  String get modelForDisplay => model.isNotEmpty ? model : '—';

  String get codenameForDisplay => codename.isNotEmpty ? codename : '—';
  String get brandLabel {
    final parts = <String>[
      if (manufacturer.isNotEmpty) manufacturer,
      if (brand.isNotEmpty && brand.toLowerCase() != manufacturer.toLowerCase())
        brand,
    ];
    return parts.isEmpty ? '—' : parts.join(' · ');
  }
}

class AndroidInfo {
  final String release;
  final String releaseOrCodename;
  final String sdkInt;
  final String securityPatch;
  final String buildId;
  final String displayId;
  final String incremental;
  final String fingerprint;
  final String osName;
  final String osVersionName;
  final String osIncremental;
  final String miuiVersionName;
  final String miuiVersionCode;
  final String verifiedBootState;
  final String bootloaderLocked;
  final String vbmetaState;
  final String verityMode;

  const AndroidInfo({
    required this.release,
    required this.releaseOrCodename,
    required this.sdkInt,
    required this.securityPatch,
    required this.buildId,
    required this.displayId,
    required this.incremental,
    required this.fingerprint,
    required this.osName,
    required this.osVersionName,
    required this.osIncremental,
    required this.miuiVersionName,
    required this.miuiVersionCode,
    required this.verifiedBootState,
    required this.bootloaderLocked,
    required this.vbmetaState,
    required this.verityMode,
  });

  String get androidLabel =>
      release.isNotEmpty ? 'Android $release' : '未知 Android 版本';

  String get sdkLabel => sdkInt.isNotEmpty ? 'API $sdkInt' : 'API —';

  String get osLabel => osName.isNotEmpty ? osName : '—';

  String get osBuild {
    if (osIncremental.isNotEmpty) return osIncremental;
    if (osVersionName.isNotEmpty) return osVersionName;
    return '—';
  }

  String get bootloaderLabel {
    final locked = bootloaderLocked.trim();
    if (locked == '1') return '已锁定';
    if (locked == '0') return '已解锁';
    final vbmeta = vbmetaState.trim().toLowerCase();
    if (vbmeta == 'locked') return '已锁定';
    if (vbmeta == 'unlocked') return '已解锁';
    return '—';
  }

  bool get isBootloaderUnlocked => bootloaderLabel == '已解锁';

  String get verifiedBootLabel {
    switch (verifiedBootState.trim().toLowerCase()) {
      case 'green':
        return 'green · 已验证';
      case 'orange':
        return 'orange · 已解锁';
      case 'yellow':
        return 'yellow · 自定义密钥';
      case 'red':
        return 'red · 验证失败';
      case '':
        return '—';
      default:
        return verifiedBootState.trim();
    }
  }

  String get verityModeLabel {
    final mode = verityMode.trim();
    if (mode.isEmpty) return '—';
    return mode;
  }
}

class CpuCoreMeta {
  final int index;
  final int minKhz;
  final int maxKhz;
  final String governor;
  final String cpuPart;
  final String cpuImplementer;

  const CpuCoreMeta({
    required this.index,
    required this.minKhz,
    required this.maxKhz,
    required this.governor,
    required this.cpuPart,
    required this.cpuImplementer,
  });

  String get maxFrequencyLabel => formatFrequencyKhz(maxKhz);
  String get minFrequencyLabel => formatFrequencyKhz(minKhz);
  String get governorLabel => governor.isEmpty ? '—' : governor;

  CpuCoreMeta copyWith({int? index, String? cpuPart, String? cpuImplementer}) {
    return CpuCoreMeta(
      index: index ?? this.index,
      minKhz: minKhz,
      maxKhz: maxKhz,
      governor: governor,
      cpuPart: cpuPart ?? this.cpuPart,
      cpuImplementer: cpuImplementer ?? this.cpuImplementer,
    );
  }
}

class CpuInfo {
  final String model;
  final String manufacturer;
  final String codename;
  final String architecture;
  final String abiList;
  final String machine;
  final List<CpuCoreMeta> cores;

  const CpuInfo({
    required this.model,
    required this.manufacturer,
    required this.codename,
    required this.architecture,
    required this.abiList,
    required this.machine,
    required this.cores,
  });

  String get modelLabel => model.isNotEmpty ? model : '未知处理器';
  String get codenameLabel => codename.isNotEmpty ? codename : '—';
  String get manufacturerLabel => manufacturer.isNotEmpty ? manufacturer : '—';
  int get coreCount => cores.length;

  String get architectureLabel {
    final parts = <String>[];
    void add(String value) {
      final clean = value.trim();
      if (clean.isNotEmpty && !parts.contains(clean)) parts.add(clean);
    }

    add(architecture);
    for (final abi in abiList.split(',')) {
      add(abi);
    }
    return parts.isEmpty ? '—' : parts.join(' · ');
  }

  /// True when at least one core exposes frequency metadata.
  bool get hasFrequencyData => cores.any((core) => core.maxKhz > 0);
}

class KernelInfo {
  final String release;
  final String unameVersion;
  final String fullVersion;
  final String architecture;
  final String buildDate;
  final String buildNumber;
  final String builder;
  final String compiler;

  const KernelInfo({
    required this.release,
    required this.unameVersion,
    required this.fullVersion,
    required this.architecture,
    required this.buildDate,
    required this.buildNumber,
    required this.builder,
    required this.compiler,
  });

  String get releaseLabel => release.isNotEmpty ? release : '未知内核';
  String get linuxReleaseLabel =>
      release.isEmpty ? '未知内核' : 'Linux $release';
  String get buildDateLabel => buildDate.isNotEmpty ? buildDate : '—';
  String get builderLabel => builder.isNotEmpty ? builder : '—';
  String get compilerLabel => compiler.isNotEmpty ? compiler : '—';
  String get architectureLabel => architecture.isNotEmpty ? architecture : '—';
  String get unameVersionLabel => unameVersion.isNotEmpty ? unameVersion : '—';
  String get fullVersionLabel => fullVersion.isNotEmpty ? fullVersion : '—';
}

class SystemReport {
  final DeviceInfo device;
  final AndroidInfo android;
  final CpuInfo cpu;
  final KernelInfo kernel;

  const SystemReport({
    required this.device,
    required this.android,
    required this.cpu,
    required this.kernel,
  });
}
