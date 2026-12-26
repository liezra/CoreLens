/// ARM CPU part (MIDR) name table derived from the Linux kernel's
/// `arch/arm64/include/asm/cputype.h` (ARM implementer 0x41).
library;

import 'formatters.dart';

const Map<int, String> armCpuPartNames = <int, String>{
  0xD03: 'Cortex-A53',
  0xD04: 'Cortex-A35',
  0xD05: 'Cortex-A55',
  0xD07: 'Cortex-A57',
  0xD08: 'Cortex-A72',
  0xD09: 'Cortex-A73',
  0xD0A: 'Cortex-A75',
  0xD0B: 'Cortex-A76',
  0xD0C: 'Neoverse-N1',
  0xD0D: 'Cortex-A77',
  0xD0E: 'Cortex-A76AE',
  0xD40: 'Neoverse-V1',
  0xD41: 'Cortex-A78',
  0xD42: 'Cortex-A78AE',
  0xD44: 'Cortex-X1',
  0xD46: 'Cortex-A510',
  0xD47: 'Cortex-A710',
  0xD48: 'Cortex-X2',
  0xD49: 'Neoverse-N2',
  0xD4B: 'Cortex-A78C',
  0xD4C: 'Cortex-X1C',
  0xD4D: 'Cortex-A715',
  0xD4E: 'Cortex-X3',
  0xD4F: 'Neoverse-V2',
  0xD80: 'Cortex-A520',
  0xD81: 'Cortex-A720',
  0xD82: 'Cortex-X4',
  0xD83: 'Neoverse-V3AE',
  0xD84: 'Neoverse-V3',
  0xD85: 'Cortex-X925',
  0xD87: 'Cortex-A725',
  0xD88: 'Cortex-A520AE',
  0xD89: 'Cortex-A720AE',
  0xD8A: 'C1-Nano',
  0xD8B: 'C1-Pro',
  0xD8C: 'C1-Ultra',
  0xD8E: 'Neoverse-N3',
  0xD8F: 'Cortex-A320',
  0xD90: 'C1-Premium',
};

const Map<int, String> armImplementerNames = <int, String>{
  0x41: 'ARM',
  0x42: 'Broadcom',
  0x43: 'Cavium',
  0x44: 'DEC',
  0x46: 'Fujitsu',
  0x48: 'HiSilicon',
  0x49: 'Infineon',
  0x4D: 'Motorola',
  0x4E: 'NVIDIA',
  0x50: 'AppliedMicro',
  0x51: 'Qualcomm',
  0x53: 'Samsung',
  0x56: 'Marvell',
  0x61: 'Apple',
  0x69: 'Intel',
  0xC0: 'Ampere',
};

String? armImplementerLabel(String? implementerHex) {
  final id = parseIntAuto(implementerHex);
  if (id == null) return null;
  return armImplementerNames[id];
}

/// Returns the marketing core name for a Cortex/Neoverse part, if known.
String? armCoreName(String? partHex) {
  final id = parseIntAuto(partHex);
  if (id == null) return null;
  return armCpuPartNames[id];
}

/// Best-effort human label for a core's CPU part, paired with the raw code.
String cpuPartDisplay(String? partHex, String? implementerHex) {
  final raw = partHex?.trim();
  if (raw == null || raw.isEmpty) return '—';
  final numeric = parseIntAuto(raw);
  final normalized = numeric == null
      ? raw
      : '0x${numeric.toRadixString(16).padLeft(3, '0')}';
  final implementer = parseIntAuto(implementerHex);
  final coreName = implementer == null || implementer == 0x41
      ? armCoreName(raw)
      : null;
  if (coreName != null) return '$coreName · $normalized';
  if (implementer == 0x51) return 'Qualcomm 自定义核心 · $normalized';
  final vendor = armImplementerLabel(implementerHex);
  if (vendor != null) return '$vendor 核心 · $normalized';
  return normalized;
}
