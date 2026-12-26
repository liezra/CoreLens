import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/root_grant.dart';
import 'section_utils.dart';
import 'shell_commands.dart';

class RootException implements Exception {
  final String message;

  const RootException(this.message);

  @override
  String toString() => message;
}

/// Minimal handle over a running `su` process, injectable for tests.
abstract class RootProcessHandle {
  Stream<List<int>> get stdout;
  Stream<List<int>> get stderr;
  Future<int> get exitCode;
  bool kill();
}

abstract class RootBackend {
  Future<RootGrant> requestGrant();

  Future<String> run(
    String command, {
    Duration timeout = const Duration(seconds: 25),
  });

  Future<RootProcessHandle> start(String command);

  Future<void> dispose();
}

class _RealProcessHandle implements RootProcessHandle {
  _RealProcessHandle(this._process);

  final Process _process;

  @override
  Stream<List<int>> get stdout => _process.stdout;

  @override
  Stream<List<int>> get stderr => _process.stderr;

  @override
  Future<int> get exitCode => _process.exitCode;

  @override
  bool kill() => _process.kill(ProcessSignal.sigkill);
}

/// Talks to the device's `su` binary. SukiSU Ultra / KernelSU / APatch / Magisk
/// all expose the standard `su -c <command>` interface.
class RealRootBackend implements RootBackend {
  const RealRootBackend();

  static const Duration _grantTimeout = Duration(seconds: 90);

  @override
  Future<RootGrant> requestGrant() async {
    try {
      final result = await Process.run(
        'su',
        <String>['-c', ShellCommands.rootGrant],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      ).timeout(_grantTimeout);
      final stdout = (result.stdout ?? '').toString();
      final stderr = (result.stderr ?? '').toString().trim();
      final values = parseKeyValueLines(stdout);
      final uid = values['uid'] ?? '';
      if (result.exitCode == 0 && uid == '0') {
        final manager = firstNonEmpty(
          <String?>[values['mgr'], 'Root (su)'],
          fallback: 'Root (su)',
        );
        final version = firstNonEmpty(<String?>[values['ver']]);
        return RootGrant.granted(
          manager: manager,
          version: version.isEmpty ? null : version,
        );
      }
      if (uid.isNotEmpty && uid != '0') {
        return RootGrant.denied(
          'Superuser 拒绝了本次授权请求（当前 uid=$uid）。'
          '请在 SukiSU / KernelSU 管理器中允许 CoreLens，然后重试。',
        );
      }
      final lowerError = stderr.toLowerCase();
      if (lowerError.contains('not found') ||
          lowerError.contains('no such file')) {
        return const RootGrant.denied(
          '未找到 su 可执行文件。请确认设备已刷入 SukiSU / KernelSU 并安装了管理器。',
        );
      }
      if (lowerError.contains('denied') ||
          lowerError.contains('permission')) {
        return const RootGrant.denied(
          '获取 Root 权限被拒绝。请在 SukiSU 管理器中为 CoreLens 开启超级用户授权后重试。',
        );
      }
      return RootGrant.denied(
        '未能获取 Root 权限。请确认 SukiSU 管理器已安装，并在授权弹窗中选择“允许”。',
      );
    } on TimeoutException {
      return const RootGrant.denied(
        '等待 SukiSU 授权超时。请打开 SukiSU 管理器，为 CoreLens 开启超级用户授权后重试。',
      );
    } on ProcessException {
      return const RootGrant.denied(
        '无法启动 su。请确认设备已通过 SukiSU / KernelSU 获取内核 Root，并安装了管理应用。',
      );
    } catch (_) {
      return const RootGrant.denied(
        '请求 Root 权限时出现未知错误，请稍后重试。',
      );
    }
  }

  @override
  Future<String> run(
    String command, {
    Duration timeout = const Duration(seconds: 25),
  }) async {
    try {
      final result = await Process.run(
        'su',
        <String>['-c', command],
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      ).timeout(timeout);
      if (result.exitCode != 0) {
        throw RootException(
          _commandError(result.exitCode, (result.stderr ?? '').toString()),
        );
      }
      return (result.stdout ?? '').toString();
    } on TimeoutException {
      throw const RootException('Root 命令执行超时，请稍后重试。');
    } on ProcessException {
      throw const RootException('无法执行 su，请确认 Root 环境正常。');
    }
  }

  @override
  Future<RootProcessHandle> start(String command) async {
    try {
      final process = await Process.start('su', <String>['-c', command]);
      return _RealProcessHandle(process);
    } on ProcessException {
      throw const RootException('无法启动 su 进程。');
    }
  }

  @override
  Future<void> dispose() async {}

  static String _commandError(int exitCode, String rawStderr) {
    final detail = rawStderr.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (detail.isEmpty) {
      return 'Root 命令执行失败（退出码 $exitCode）。';
    }
    final clipped =
        detail.length > 220 ? '${detail.substring(0, 220)}…' : detail;
    return 'Root 命令执行失败（退出码 $exitCode）：$clipped';
  }
}
