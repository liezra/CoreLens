import 'partition_info.dart';

enum StorageChipType { ufs, emmc, unknown }

extension StorageChipTypeX on StorageChipType {
  String get label {
    switch (this) {
      case StorageChipType.ufs:
        return 'UFS';
      case StorageChipType.emmc:
        return 'eMMC';
      case StorageChipType.unknown:
        return '未知';
    }
  }

  String get description {
    switch (this) {
      case StorageChipType.ufs:
        return '通用闪存存储';
      case StorageChipType.emmc:
        return '嵌入式多媒体卡';
      case StorageChipType.unknown:
        return '未能识别存储类型';
    }
  }
}

/// Type, model and kernel-exposed health data of the primary flash chip.
class StorageChipInfo {
  const StorageChipInfo({
    required this.type,
    required this.name,
    required this.lifeLabel,
    required this.preEolLabel,
    required this.deviceHealthLabel,
    required this.deviceStateLabel,
    required this.health,
    required this.hasHealthData,
    required this.healthNote,
  });

  final StorageChipType type;
  final String name;
  final String lifeLabel;
  final String preEolLabel;
  final String deviceHealthLabel;
  final String deviceStateLabel;
  final PartitionHealth health;
  final bool hasHealthData;
  final String healthNote;

  String get typeLabel => type.label;

  bool get hasName => name.trim().isNotEmpty;

  String get title => hasName ? name.trim() : typeLabel;

  String get healthLabel => hasHealthData ? health.label : '无数据';
}
