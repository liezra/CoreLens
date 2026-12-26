import '../models/system_report.dart';
import 'section_utils.dart';

class _CoreHardware {
  String part = '';
  String implementer = '';
}

class _RawCore {
  final int index;
  final int minKhz;
  final int maxKhz;
  final String governor;

  const _RawCore({
    required this.index,
    required this.minKhz,
    required this.maxKhz,
    required this.governor,
  });
}

/// Parses the output of [ShellCommands.systemReport].
class SystemReportParser {
  SystemReportParser._();

  static final RegExp _datePattern = RegExp(
    r'([A-Z][a-z]{2})\s+([A-Z][a-z]{2})\s+(\d{1,2})\s+'
    r'(\d{2}:\d{2}:\d{2})\s+([A-Za-z]{2,6}|[+-]\d{4})\s+(\d{4})',
  );

  static SystemReport parse(String raw) {
    final sections = splitMarkedSections(raw);
    if (!sections.containsKey('PROPS') && !sections.containsKey('VERSION')) {
      throw const FormatException('系统信息输出格式无法识别');
    }
    final props = parseKeyValueLines(sections['PROPS'] ?? '');

    final cpuInfoText = sections['CPUINFO'] ?? '';
    final cpuInfo = _parseCpuInfo(cpuInfoText);
    final soc = parseKeyValueLines(sections['SOC'] ?? '');
    final rawCores = _parseCores(sections['CORES'] ?? '');

    String prop(String key) => (props[key] ?? '').trim();

    final unameS = cleanLine(sections['UNAME_S']);
    final unameR = cleanLine(sections['UNAME_R']);
    final unameV = cleanLine(sections['UNAME_V']);
    final unameM = cleanLine(sections['UNAME_M']);
    final fullVersion = cleanLine(sections['VERSION']);

    final abi = prop('ro.product.cpu.abi');
    final abiList = firstNonEmpty([prop('ro.product.cpu.abilist'), abi]);
    final machine = firstNonEmpty([
      soc['/sys/devices/soc0/machine'],
      soc['/sys/firmware/devicetree/base/model'],
    ]);

    final device = DeviceInfo(
      marketName: prop('ro.product.marketname'),
      model: prop('ro.product.model'),
      codename: prop('ro.product.device'),
      brand: prop('ro.product.brand'),
      manufacturer: prop('ro.product.manufacturer'),
      productName: prop('ro.product.name'),
      board: prop('ro.product.board'),
      hardware: firstNonEmpty([prop('ro.boot.hardware'), prop('ro.hardware')]),
      deviceTreeModel: soc['/sys/firmware/devicetree/base/model'] ?? '',
    );

    final android = AndroidInfo(
      release: firstNonEmpty([
        prop('ro.build.version.release'),
        prop('ro.build.version.release_or_codename'),
      ]),
      releaseOrCodename: prop('ro.build.version.release_or_codename'),
      sdkInt: prop('ro.build.version.sdk'),
      securityPatch: prop('ro.build.version.security_patch'),
      buildId: prop('ro.build.id'),
      displayId: prop('ro.build.display.id'),
      incremental: prop('ro.build.version.incremental'),
      fingerprint: prop('ro.build.fingerprint'),
      osName: _deriveOsName(props),
      osVersionName: prop('ro.mi.os.version.name'),
      osIncremental: prop('ro.mi.os.version.incremental'),
      miuiVersionName: prop('ro.miui.ui.version.name'),
      miuiVersionCode: prop('ro.miui.ui.version.code'),
      verifiedBootState: prop('ro.boot.verifiedbootstate'),
      bootloaderLocked: prop('ro.boot.flash.locked'),
      vbmetaState: prop('ro.boot.vbmeta.device_state'),
      verityMode: prop('ro.boot.veritymode'),
    );

    final cpu = _buildCpuInfo(
      props: props,
      hw: cpuInfo.cores,
      hardware: cpuInfo.hardware,
      processorLine: cpuInfo.processorLine,
      unameMachine: unameM,
      abi: abi,
      abiList: abiList,
      machine: machine,
      rawCores: rawCores,
    );

    final kernel = _parseKernel(
      release: unameR,
      unameVersion: unameV,
      fullVersion: fullVersion,
      architecture: firstNonEmpty([unameM, abi]),
      systemName: unameS,
    );

    return SystemReport(
      device: device,
      android: android,
      cpu: cpu,
      kernel: kernel,
    );
  }

  static KernelInfo _parseKernel({
    required String release,
    required String unameVersion,
    required String fullVersion,
    required String architecture,
    required String systemName,
  }) {
    final versionMatch =
        RegExp(r'Linux version (\S+)').firstMatch(fullVersion);
    final fullRelease = firstNonEmpty([
      release,
      versionMatch?.group(1),
    ]);
    final dateMatch = _datePattern.firstMatch(unameVersion) ??
        _datePattern.firstMatch(fullVersion);
    final buildDate = dateMatch?.group(0) ?? cleanLine(unameVersion);

    final buildMatch = RegExp(r'#(\d+)').firstMatch(
          unameVersion.isNotEmpty ? unameVersion : fullVersion,
        );
    final buildNumber = buildMatch == null ? '' : '#${buildMatch.group(1)}';

    String builder = '';
    final builderMatch =
        RegExp(r'\(([^()\s]+@[^()\s]+)\)').firstMatch(fullVersion);
    if (builderMatch != null) {
      builder = builderMatch.group(1) ?? '';
    } else {
      final afterRelease = RegExp(r'Linux version \S+\s+\(([^()]*)\)')
          .firstMatch(fullVersion);
      builder = afterRelease?.group(1) ?? '';
    }

    String compiler = '';
    if (builderMatch != null) {
      final afterBuilder = fullVersion.substring(builderMatch.end);
      final compilerStart = afterBuilder.indexOf('(');
      final compilerEnd = afterBuilder.lastIndexOf(') #');
      if (compilerStart >= 0 && compilerEnd > compilerStart) {
        compiler = afterBuilder
            .substring(compilerStart + 1, compilerEnd)
            .trim();
      }
    }
    if (compiler.isEmpty) {
      final match =
          RegExp(r'\)\s*\((.*)\)\s+#\d+', dotAll: true).firstMatch(fullVersion);
      compiler = match?.group(1)?.trim() ?? '';
    }

    return KernelInfo(
      release: fullRelease,
      unameVersion: cleanLine(unameVersion),
      fullVersion: cleanLine(fullVersion),
      architecture: firstNonEmpty([architecture, systemName]),
      buildDate: buildDate,
      buildNumber: buildNumber,
      builder: builder,
      compiler: compiler,
    );
  }

  static _CpuInfoParseResult _parseCpuInfo(String text) {
    final cores = <int, _CoreHardware>{};
    var hardware = '';
    var processorLine = '';
    int? current;
    for (final rawLine in text.split('\n')) {
      final line = rawLine.replaceAll('\r', '');
      final index = line.indexOf(':');
      if (index <= 0) continue;
      final key = line.substring(0, index).trim().toLowerCase();
      final value = line.substring(index + 1).trim();
      if (value.isEmpty) continue;
      switch (key) {
        case 'processor':
          final numeric = int.tryParse(value);
          if (numeric != null) {
            current = numeric;
            cores.putIfAbsent(numeric, _CoreHardware.new);
            if (cores.length > 512) current = null;
          } else {
            processorLine = value;
            current = null;
          }
          break;
        case 'hardware':
          hardware = value;
          break;
        case 'cpu part':
          if (current != null) cores[current]?.part = value;
          break;
        case 'cpu implementer':
          if (current != null) cores[current]?.implementer = value;
          break;
      }
    }
    return _CpuInfoParseResult(
      cores: cores,
      hardware: hardware,
      processorLine: processorLine,
    );
  }

  static Map<int, _RawCore> _parseCores(String content) {
    final cores = <int, _RawCore>{};
    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (!line.startsWith('CORE|')) continue;
      final parts = line.split('|');
      if (parts.length < 5) continue;
      final index = int.tryParse(parts[1]);
      if (index == null || index < 0 || index > 512) continue;
      cores[index] = _RawCore(
        index: index,
        minKhz: int.tryParse(parts[2]) ?? 0,
        maxKhz: int.tryParse(parts[3]) ?? 0,
        governor: parts.sublist(4).join('|').trim(),
      );
    }
    return cores;
  }

  static CpuInfo _buildCpuInfo({
    required Map<String, String> props,
    required Map<int, _CoreHardware> hw,
    required String hardware,
    required String processorLine,
    required String unameMachine,
    required String abi,
    required String abiList,
    required String machine,
    required Map<int, _RawCore> rawCores,
  }) {
    String prop(String key) => (props[key] ?? '').trim();

    final model = firstNonEmpty([
      prop('ro.soc.model'),
      hardware,
      processorLine,
      machine,
    ], fallback: '未知处理器');
    final manufacturer = prop('ro.soc.manufacturer');
    final codename = firstNonEmpty([
      prop('ro.board.platform'),
      prop('ro.boot.hardware'),
      prop('ro.hardware'),
      prop('ro.product.board'),
      machine,
    ]);
    final indices = <int>{...rawCores.keys, ...hw.keys}.toList()..sort();
    final cores = <CpuCoreMeta>[];
    for (final index in indices) {
      if (index < 0 || index > 512) continue;
      final raw = rawCores[index];
      final hardware = hw[index];
      cores.add(
        CpuCoreMeta(
          index: index,
          minKhz: raw?.minKhz ?? 0,
          maxKhz: raw?.maxKhz ?? 0,
          governor: raw?.governor ?? '',
          cpuPart: hardware?.part ?? '',
          cpuImplementer: hardware?.implementer ?? '',
        ),
      );
    }

    return CpuInfo(
      model: model,
      manufacturer: manufacturer,
      codename: codename,
      architecture: unameMachine,
      abiList: abiList.isNotEmpty ? abiList : abi,
      machine: machine,
      cores: cores,
    );
  }

  static String _deriveOsName(Map<String, String> props) {
    String prop(String key) => (props[key] ?? '').trim();
    final name = prop('ro.mi.os.version.name');
    final big = prop('ro.mi.os.bigversion');
    final code = prop('ro.mi.os.version.code');
    final incremental = prop('ro.mi.os.version.incremental');

    if (name.isNotEmpty ||
        big.isNotEmpty ||
        code.isNotEmpty ||
        incremental.isNotEmpty) {
      final candidate = firstNonEmpty([name, big, incremental]);
      var version = _extractOsVersion(candidate);
      if (version == null && code.isNotEmpty) version = code;
      if (version == null) return 'HyperOS';
      return 'HyperOS $version';
    }

    final miuiCode = prop('ro.miui.ui.version.code');
    final miuiName = prop('ro.miui.ui.version.name');
    if (miuiCode == '816' || miuiName.toUpperCase() == 'V816') {
      return 'HyperOS';
    }
    if (miuiCode.isNotEmpty) return 'MIUI $miuiCode';
    if (miuiName.isNotEmpty) {
      final match = RegExp(r'^V(\d+)').firstMatch(miuiName);
      return match == null ? 'MIUI' : 'MIUI ${match.group(1)}';
    }
    return '';
  }

  static String? _extractOsVersion(String raw) {
    if (raw.isEmpty) return null;
    final match = RegExp(r'(?:OS|HyperOS\s*)?\s*(\d+(?:\.\d+)?)').firstMatch(raw);
    return match?.group(1);
  }
}

class _CpuInfoParseResult {
  final Map<int, _CoreHardware> cores;
  final String hardware;
  final String processorLine;

  const _CpuInfoParseResult({
    required this.cores,
    required this.hardware,
    required this.processorLine,
  });
}
