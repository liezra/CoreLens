import 'dart:convert';
import 'dart:io';

import 'package:corelens/services/shell_commands.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final scripts = <String, String>{
    'rootGrant': ShellCommands.rootGrant,
    'systemReport': ShellCommands.systemReport,
    'cpuSample': ShellCommands.cpuSample,
    'kernelConfig': ShellCommands.kernelConfig,
    'partitions': ShellCommands.partitions,
    'backupKillTemplate': ShellCommands.backupKillTemplate
        .replaceAll('__PIDFILE__', shellQuote('/data/local/tmp/corelens_backup.pid')),
  };

  for (final entry in scripts.entries) {
    test('${entry.key} is syntactically valid POSIX shell', () {
      if (Platform.isWindows) return;
      final dir = Directory.systemTemp.createTempSync('corelens-sh-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/${entry.key}.sh')
        ..writeAsStringSync(entry.value);
      final result = Process.runSync(
        'sh',
        <String>['-n', file.path],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
    });
  }

  test('shellQuote escapes embedded single quotes', () {
    expect(shellQuote('/dev/block/sda6'), "'/dev/block/sda6'");
    expect(shellQuote("a'b"), "'a'\\''b'");
  });
}
