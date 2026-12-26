import 'dart:io';

import 'cpu_parsers.dart';

/// Reads a CPU sample without spawning a root shell. Implementations may
/// return `null` when the app process is not allowed to read the required
/// files; the monitor will then fall back to `su`.
abstract class CpuDirectReader {
  Future<String?> readSample();
}

/// Reads `/proc/stat` and cpufreq sysfs directly from the app process.
///
/// On many Android builds `/proc/stat` is readable by untrusted apps while
/// cpufreq nodes are restricted by SELinux. Permission errors are reported as
/// `null` so the monitor can switch to its root-shell path for the session.
class FileCpuReader implements CpuDirectReader {
  const FileCpuReader();

  @override
  Future<String?> readSample() async {
    try {
      final stat = await File('/proc/stat').readAsString();
      final cores = <int>[];
      for (final rawLine in stat.split('\n')) {
        final line = rawLine.trim();
        if (!line.startsWith('cpu')) continue;
        final label = line.split(RegExp(r'\s+')).first;
        if (label == 'cpu') continue;
        final index = int.tryParse(label.substring(3));
        if (index != null && index >= 0) cores.add(index);
      }
      if (cores.isEmpty) return null;

      final buffer = StringBuffer(stat);
      if (!stat.endsWith('\n')) buffer.writeln();
      buffer.writeln(CpuSampleParser.freqMarker);
      cores.sort();
      for (final index in cores) {
        final sys = '/sys/devices/system/cpu/cpu$index';
        final onlineText = await _readIfPresent('$sys/online');
        final online = onlineText == null || onlineText != '0';
        var frequency = 0;
        if (online) {
          final scaling = await _readIfPresent('$sys/cpufreq/scaling_cur_freq');
          final current =
              scaling ?? await _readIfPresent('$sys/cpufreq/cpuinfo_cur_freq');
          frequency = int.tryParse(current ?? '') ?? 0;
        }
        buffer.writeln('CORE|$index|${online ? '1' : '0'}|$frequency');
      }
      return buffer.toString();
    } on FileSystemException {
      return null;
    } on IOException {
      return null;
    }
  }

  Future<String?> _readIfPresent(String path) async {
    try {
      return (await File(path).readAsString()).trim();
    } on FileSystemException catch (error) {
      final code = error.osError?.errorCode;
      // ENOENT / ENOTDIR: the kernel does not expose this optional knob.
      // Anything else (EACCES, EPERM, EIO, ...) must trigger the su fallback.
      if (code == 2 || code == 20) return null;
      rethrow;
    }
  }
}
