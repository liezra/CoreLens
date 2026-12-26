import '../core/formatters.dart';

enum PartitionKind { physical, logical }

extension PartitionKindX on PartitionKind {
  String get label =>
      this == PartitionKind.logical ? '逻辑分区' : '物理分区';

  String get shortLabel => this == PartitionKind.logical ? '逻辑' : '物理';
}

enum PartitionHealth { good, warning, critical }

extension PartitionHealthX on PartitionHealth {
  String get label {
    switch (this) {
      case PartitionHealth.good:
        return '正常';
      case PartitionHealth.warning:
        return '注意';
      case PartitionHealth.critical:
        return '异常';
    }
  }
}

class PartitionInfo {
  final String name;
  final PartitionKind kind;
  final String linkPath;
  final String devicePath;
  final String fsType;
  final bool blockReadOnly;
  final bool mountReadOnly;
  final bool mounted;
  final String mountPoint;
  final String mountOptions;
  final int sizeBytes;
  final int? usedBytes;
  final int? availableBytes;
  final int? dfTotalBytes;
  final int? fsErrors;
  final String flashLife;
  final String preEol;
  final String deviceHealth;
  final String deviceState;
  final String flashLifeLabel;
  final String preEolLabel;
  final String deviceHealthLabel;
  final String deviceStateLabel;
  final String healthNote;
  final PartitionHealth health;

  const PartitionInfo({
    required this.name,
    required this.kind,
    required this.linkPath,
    required this.devicePath,
    required this.fsType,
    required this.blockReadOnly,
    required this.mountReadOnly,
    required this.mounted,
    required this.mountPoint,
    required this.mountOptions,
    required this.sizeBytes,
    required this.usedBytes,
    required this.availableBytes,
    required this.dfTotalBytes,
    required this.fsErrors,
    required this.flashLife,
    required this.preEol,
    required this.deviceHealth,
    required this.deviceState,
    required this.flashLifeLabel,
    required this.preEolLabel,
    required this.deviceHealthLabel,
    required this.deviceStateLabel,
    required this.healthNote,
    required this.health,
  });

  String get fsTypeLabel => fsType.isEmpty ? 'raw' : fsType;

  String get kindLabel => kind.label;

  String get mountLabel => mounted ? mountPoint : '未挂载';

  bool get readOnly => mountReadOnly || blockReadOnly;

  String get readOnlyLabel => readOnly ? '只读' : '读写';

  bool get hasUsage =>
      mounted &&
      usedBytes != null &&
      availableBytes != null &&
      (usedBytes! + availableBytes!) > 0;

  double? get usageFraction {
    if (!hasUsage) return null;
    final denominator = usedBytes! + availableBytes!;
    if (denominator <= 0) return null;
    return clamp01(usedBytes! / denominator);
  }

  int get usagePercent {
    final fraction = usageFraction;
    return fraction == null ? 0 : (fraction * 100).round();
  }

  int get sizeMb => sizeBytes ~/ (1024 * 1024);
}
