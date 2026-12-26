/// Small, dependency-free formatting helpers shared by the data and UI layers.
library;

import 'dart:math' as math;

double clamp01(num value) {
  if (value.isNaN) return 0;
  return value.clamp(0.0, 1.0).toDouble();
}

/// Formats a byte count using binary units (1 KB = 1024 bytes).
String formatBytes(int? bytes, {int decimals = 1}) {
  if (bytes == null || bytes < 0) return '—';
  const units = <String>['B', 'KB', 'MB', 'GB', 'TB', 'PB'];
  if (bytes < 1024) return '$bytes B';
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = value >= 100 ? 0 : decimals;
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}

/// Formats a frequency given in kHz. Returns an em dash for missing values.
String formatFrequencyKhz(int? khz) {
  if (khz == null || khz <= 0) return '—';
  if (khz >= 1000000) return '${(khz / 1000000).toStringAsFixed(2)} GHz';
  if (khz >= 1000) return '${(khz / 1000).round()} MHz';
  return '$khz kHz';
}

String formatPercent(double? percent, {int decimals = 0}) {
  if (percent == null || percent.isNaN) return '—';
  return '${percent.clamp(0, 100).toStringAsFixed(decimals)}%';
}

/// Human friendly duration such as `1 分 05 秒`.
String formatDurationZh(Duration duration) {
  final total = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  if (hours > 0) {
    return '$hours 小时 ${minutes.toString().padLeft(2, '0')} 分';
  }
  if (minutes > 0) {
    return '$minutes 分 ${seconds.toString().padLeft(2, '0')} 秒';
  }
  return '$seconds 秒';
}

/// Compact clock style, e.g. `01:23`.
String formatClock(Duration duration) {
  final total = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final minutes = total ~/ 60;
  final seconds = total % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

String formatRate(num bytesPerSecond) {
  if (bytesPerSecond.isNaN || bytesPerSecond <= 0) return '—';
  final rounded = bytesPerSecond.round();
  return '${formatBytes(rounded)}/s';
}

String _two(int value) => value.toString().padLeft(2, '0');

String formatDateTime(DateTime time) {
  final local = time.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)} '
      '${_two(local.hour)}:${_two(local.minute)}';
}

/// Timestamp fragment used in backup file names. Safe for file systems.
String formatFileStamp(DateTime time) {
  final local = time.toLocal();
  return '${local.year}${_two(local.month)}${_two(local.day)}-'
      '${_two(local.hour)}${_two(local.minute)}${_two(local.second)}-'
      '${local.millisecond.toString().padLeft(3, '0')}';
}

/// Parses a hexadecimal or decimal integer, tolerating `0x` prefixes.
int? parseIntAuto(String? raw) {
  if (raw == null) return null;
  var text = raw.trim().toLowerCase();
  if (text.isEmpty) return null;
  var negative = false;
  if (text.startsWith('-')) {
    negative = true;
    text = text.substring(1);
  }
  int? value;
  if (text.startsWith('0x')) {
    value = int.tryParse(text.substring(2), radix: 16);
  } else {
    value = int.tryParse(text) ?? int.tryParse(text, radix: 16);
  }
  if (value == null) return null;
  return negative ? -value : value;
}

/// Smooths a noisy scroll/usage value into a display percentage (0..100).
double percentOfDelta(int totalDelta, int idleDelta) {
  if (totalDelta <= 0) return 0;
  final busy = 1 - (idleDelta / totalDelta);
  return clamp01(busy) * 100;
}

/// Rounds positive values up to a neat magnitude for spacing calculations.
double niceCeil(double value) {
  if (value <= 0) return 1;
  final exponent = (math.log(value) / math.ln10).floor();
  final fraction = value / math.pow(10, exponent);
  double nice;
  if (fraction <= 1) {
    nice = 1;
  } else if (fraction <= 2) {
    nice = 2;
  } else if (fraction <= 5) {
    nice = 5;
  } else {
    nice = 10;
  }
  return nice * math.pow(10, exponent);
}
