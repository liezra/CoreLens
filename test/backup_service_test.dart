import 'dart:convert';
import 'dart:io';

import 'package:corelens/models/partition_info.dart';
import 'package:corelens/services/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';
import 'support/fixtures.dart';

void main() {
  late PartitionInfo boot;

  setUpAll(() {
    boot = fixturePartitionNamed('boot_a');
  });

  test('filename sanitisation and timestamping', () {
    expect(BackupService.sanitizeName('boot_a'), 'boot_a');
    expect(BackupService.sanitizeName('userdata·dm'), 'userdata_dm');
    expect(BackupService.sanitizeName('???'), 'partition');
    final name = BackupService.buildFileName(
      boot,
      DateTime(2026, 12, 26, 9, 8, 7),
    );
    expect(name, 'CoreLens_boot_a_20261226-090807-000.img');
  });

  test('counts backup images per partition from the scan output', () {
    final counts = fixtureBackupCounts();
    expect(counts['system'], 2);
    expect(counts['xbl_a'], 1);
    expect(counts['boot_a'], isNull);
    expect(counts.length, 2);

    final direct = BackupService.parseBackupListing(
      'B|CoreLens_userdata_20261226-160000-123.img\n'
      'B|CoreLens_userdata_20261226-170000-999.img\n'
      'B|not-a-backup.img\n'
      'CoreLens_boot_a_20261226-180000-001.img\n',
    );
    expect(direct['userdata'], 2);
    expect(direct['boot_a'], 1);
    expect(direct.values.fold<int>(0, (sum, count) => sum + count), 3);
  });

  test(
    'prepare succeeds with enough space and reports required bytes',
    () async {
      final fake = FakeRootBackend();
      final service = BackupService(fake);
      final prep = await service.prepare(boot);

      expect(prep.ready, isTrue);
      expect(prep.error, isNull);
      expect(prep.destinationDir, BackupService.destinationDir);
      expect(prep.fileName, startsWith('CoreLens_boot_a_'));
      expect(prep.fileName, endsWith('.img'));
      expect(
        prep.destinationPath,
        '${BackupService.destinationDir}/${prep.fileName}',
      );
      expect(prep.partitionBytes, boot.sizeBytes);
      expect(prep.requiredBytes, boot.sizeBytes + BackupService.reserveBytes);
      expect(prep.freeBytes, 123000000 * 1024);
      expect(fake.prepareCalls, 1);
    },
  );

  test('prepare refuses when free space is insufficient', () async {
    final fake = FakeRootBackend(freeDataKb: 1000);
    final service = BackupService(fake);
    final prep = await service.prepare(boot);

    expect(prep.ready, isFalse);
    expect(prep.error, contains('剩余空间不足'));
    expect(prep.freeBytes, 1000 * 1024);
    expect(prep.requiredBytes, boot.sizeBytes + BackupService.reserveBytes);
  });

  test('prepare surfaces directory and node failures', () async {
    final noDir = BackupService(FakeRootBackend(prepareDirWritable: false));
    final noDirPrep = await noDir.prepare(boot);
    expect(noDirPrep.ready, isFalse);
    expect(noDirPrep.error, contains('备份目录'));

    final noSource = BackupService(FakeRootBackend(prepareSrcReadable: false));
    final noSourcePrep = await noSource.prepare(boot);
    expect(noSourcePrep.ready, isFalse);
    expect(noSourcePrep.error, contains('块设备节点'));
  });

  test(
    'backup task validates size, emits 100% progress and cleans up',
    () async {
      final fake = FakeRootBackend(
        backupStartDelay: const Duration(milliseconds: 10),
      );
      final service = BackupService(fake);
      final prep = await service.prepare(boot);
      final task = service.startBackup(
        partition: boot,
        fileName: prep.fileName,
      );
      final events = <BackupProgress>[];
      final subscription = task.progress.listen(events.add);

      final result = await task.done;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await subscription.cancel();

      expect(result.success, isTrue);
      expect(result.cancelled, isFalse);
      expect(
        result.filePath,
        '${BackupService.destinationDir}/${prep.fileName}',
      );
      expect(result.bytes, boot.sizeBytes);
      expect(result.expectedBytes, boot.sizeBytes);
      expect(result.message, contains('校验一致'));
      expect(fake.startCalls, 1);
      expect(fake.cleanupCalls, greaterThanOrEqualTo(1));
      expect(fake.lastStartCommand, contains("if='/dev/block/sda6'"));
      expect(fake.lastStartCommand, contains('bs=4M'));
      expect(fake.lastStartCommand, contains(prep.fileName));

      // The generated shell start command must be syntactically valid.
      final temp = Directory.systemTemp.createTempSync('corelens-backup-');
      addTearDown(() => temp.deleteSync(recursive: true));
      final script = File('${temp.path}/start.sh')
        ..writeAsStringSync(fake.lastStartCommand!);
      final syntax = Process.runSync(
        'sh',
        <String>['-n', script.path],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(syntax.exitCode, 0, reason: '${syntax.stderr}');

      expect(events, isNotEmpty);
      expect(events.last.fraction, 1.0);
      expect(events.last.bytes, boot.sizeBytes);
    },
  );

  test('backup fails and deletes the image when sizes differ', () async {
    final fake = FakeRootBackend(
      backupStartDelay: const Duration(milliseconds: 5),
      backupReturnBytes: boot.sizeBytes - 4096,
    );
    final service = BackupService(fake);
    final prep = await service.prepare(boot);
    final task = service.startBackup(partition: boot, fileName: prep.fileName);

    final result = await task.done;
    expect(result.success, isFalse);
    expect(result.cancelled, isFalse);
    expect(result.message, contains('镜像大小校验失败'));
    expect(result.bytes, boot.sizeBytes - 4096);
    expect(fake.cleanupCalls, greaterThanOrEqualTo(1));
  });

  test('backup fails when dd exits non-zero', () async {
    final fake = FakeRootBackend(
      backupStartDelay: const Duration(milliseconds: 5),
      backupExitCode: 1,
    );
    final service = BackupService(fake);
    final prep = await service.prepare(boot);
    final task = service.startBackup(partition: boot, fileName: prep.fileName);

    final result = await task.done;
    expect(result.success, isFalse);
    expect(result.cancelled, isFalse);
    expect(result.message, contains('dd 写入失败'));
    expect(fake.cleanupCalls, greaterThanOrEqualTo(1));
  });

  test('cancelling a running backup terminates dd and cleans up', () async {
    final fake = FakeRootBackend(holdBackup: true);
    final service = BackupService(fake);
    final prep = await service.prepare(boot);
    final task = service.startBackup(partition: boot, fileName: prep.fileName);

    final deadline = DateTime.now().add(const Duration(seconds: 2));
    while (fake.startCalls == 0 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(fake.startCalls, 1);
    await Future<void>.delayed(const Duration(milliseconds: 5));

    await task.cancel();
    final result = await task.done;
    expect(result.cancelled, isTrue);
    expect(result.success, isFalse);
    expect(result.message, contains('已取消'));
    expect(fake.killCalls, greaterThanOrEqualTo(1));
    expect(fake.cleanupCalls, greaterThanOrEqualTo(1));
  });
}
