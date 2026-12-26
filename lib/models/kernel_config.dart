/// A single kernel build-time configuration option.
enum KernelConfigState { builtIn, module, disabled, value }

extension KernelConfigStateX on KernelConfigState {
  bool get isEnabled => this != KernelConfigState.disabled;

  String get label {
    switch (this) {
      case KernelConfigState.builtIn:
        return '内置';
      case KernelConfigState.module:
        return '模块';
      case KernelConfigState.disabled:
        return '未启用';
      case KernelConfigState.value:
        return '已设置';
    }
  }
}

class KernelConfigEntry {
  final String name;
  final String rawValue;
  final KernelConfigState state;

  const KernelConfigEntry({
    required this.name,
    required this.rawValue,
    required this.state,
  });

  bool get enabled => state.isEnabled;
}

class KernelConfigResult {
  final List<KernelConfigEntry> entries;
  final bool available;
  final String source;
  final String? message;

  const KernelConfigResult({
    required this.entries,
    required this.available,
    this.source = '',
    this.message,
  });

  const KernelConfigResult.unavailable({
    required this.message,
    this.source = '',
  })  : entries = const <KernelConfigEntry>[],
        available = false;

  int get total => entries.length;
  int get enabledCount => entries.where((e) => e.enabled).length;
  int get disabledCount => entries.where((e) => !e.enabled).length;
  int get builtInCount =>
      entries.where((e) => e.state == KernelConfigState.builtIn).length;
  int get moduleCount =>
      entries.where((e) => e.state == KernelConfigState.module).length;

  String get sourceLabel {
    switch (source) {
      case 'proc.gz':
        return '/proc/config.gz';
      case 'boot':
        return '/boot/config';
      case 'proc':
        return '/proc/config';
      case '':
        return '—';
      default:
        return source;
    }
  }
}

enum KernelConfigFilter { all, enabled, disabled }

List<KernelConfigEntry> filterKernelConfig(
  List<KernelConfigEntry> entries,
  String query, {
  KernelConfigFilter filter = KernelConfigFilter.all,
}) {
  final needle = query.trim().toLowerCase();
  Iterable<KernelConfigEntry> filtered = entries;
  switch (filter) {
    case KernelConfigFilter.enabled:
      filtered = filtered.where((e) => e.enabled);
      break;
    case KernelConfigFilter.disabled:
      filtered = filtered.where((e) => !e.enabled);
      break;
    case KernelConfigFilter.all:
      break;
  }
  if (needle.isNotEmpty) {
    filtered = filtered.where((entry) {
      if (entry.name.toLowerCase().contains(needle)) return true;
      if (entry.rawValue.toLowerCase().contains(needle)) return true;
      if (entry.state.label.toLowerCase().contains(needle)) return true;
      return false;
    });
  }
  return filtered.toList(growable: false);
}
