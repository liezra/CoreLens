import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/partition_info.dart';
import '../../services/app_controller.dart';
import '../../services/backup_service.dart';
import '../../services/root_backend.dart';
import '../../theme.dart';
import '../widgets/animations.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

Future<void> showPartitionSheet(
  BuildContext context, {
  required AppController controller,
  required PartitionInfo partition,
}) {
  final p = CorePalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: p.sheetBarrier,
    builder: (context) => PartitionSheet(
      controller: controller,
      partition: partition,
    ),
  );
}

class PartitionSheet extends StatefulWidget {
  const PartitionSheet({
    super.key,
    required this.controller,
    required this.partition,
  });

  final AppController controller;
  final PartitionInfo partition;

  @override
  State<PartitionSheet> createState() => _PartitionSheetState();
}

class _PartitionSheetState extends State<PartitionSheet> {
  BackupPreparation? _prep;
  String? _prepError;
  bool _preparing = true;

  BackupTask? _task;
  StreamSubscription<BackupProgress>? _progressSub;
  BackupProgress? _progress;
  BackupResult? _result;
  bool _running = false;
  bool _cancelling = false;
  bool _closeBlocked = false;

  PartitionInfo get _partition => widget.partition;
  BackupService get _service => widget.controller.backup;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    final task = _task;
    if (_running && task != null) {
      unawaited(task.cancel());
    }
    super.dispose();
  }

  Future<void> _prepare() async {
    if (!mounted) return;
    setState(() {
      _preparing = true;
      _prepError = null;
      _prep = null;
    });
    try {
      final prep = await _service.prepare(_partition);
      if (!mounted) return;
      setState(() {
        _prep = prep;
        _preparing = false;
      });
    } on RootException catch (error) {
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _prepError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _prepError = '无法检查存储空间，请确认 Root 权限与存储挂载正常。';
      });
    }
  }

  Future<void> _startBackup() async {
    final prep = _prep;
    if (prep == null || !prep.ready || _running) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _running = true;
      _cancelling = false;
      _closeBlocked = false;
      _result = null;
      _progress = BackupProgress(
        bytes: 0,
        totalBytes: prep.partitionBytes,
        elapsed: Duration.zero,
      );
    });

    final task = _service.startBackup(
      partition: _partition,
      fileName: prep.fileName,
    );
    _task = task;
    _progressSub = task.progress.listen((progress) {
      if (!mounted) return;
      setState(() => _progress = progress);
    });

    BackupResult result;
    try {
      result = await task.done;
    } catch (_) {
      result = const BackupResult(
        success: false,
        cancelled: false,
        message: '备份任务异常结束，请重试。',
      );
    }
    if (!mounted) return;
    final subscription = _progressSub;
    _progressSub = null;
    if (subscription != null) unawaited(subscription.cancel());
    setState(() {
      _task = null;
      _running = false;
      _cancelling = false;
      _result = result;
    });
    unawaited(_prepare());
  }

  Future<void> _cancelBackup() async {
    if (!_running || _cancelling) return;
    setState(() => _cancelling = true);
    await _task?.cancel();
  }

  void _handleClose() {
    if (_running) {
      setState(() => _closeBlocked = true);
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final info = _partition;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return PopScope<Object?>(
      canPop: !_running,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _running) {
          setState(() => _closeBlocked = true);
        }
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: GlassCard(
          blurSigma: 30,
          radius: 32,
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.track,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _header(p, info),
              const SizedBox(height: 14),
              _usage(p, info),
              const SizedBox(height: 14),
              _healthPanel(p, info),
              const SizedBox(height: 10),
              _details(p, info),
              const SizedBox(height: 14),
              Divider(height: 1, thickness: 1, color: p.divider),
              const SizedBox(height: 14),
              _backupSection(p, info),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(CorePalette p, PartitionInfo info) {
    final icon = info.kind == PartitionKind.logical
        ? Icons.layers_rounded
        : Icons.sd_storage_rounded;
    final iconColor =
        info.kind == PartitionKind.logical ? p.accentAlt : p.accent;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        IconOrb(icon: icon, size: 46, color: iconColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '分区详情',
                style: CoreType.caption(p).copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                info.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: CoreType.cardTitle(p).copyWith(
                  fontSize: 20,
                  letterSpacing: -0.4,
                  height: 1.16,
                ),
              ),
              const SizedBox(height: 7),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  MetaChip(
                    label: info.fsTypeLabel,
                    icon: Icons.folder_rounded,
                    color: p.accent,
                  ),
                  MetaChip(
                    label: info.kindLabel,
                    icon: icon,
                  ),
                  MetaChip(label: info.readOnlyLabel),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        GlassIconButton(
          key: const ValueKey<String>('partition-sheet-close'),
          size: 32,
          onTap: _handleClose,
          semanticLabel: '关闭分区详情',
          child: const Icon(Icons.close_rounded, size: 17),
        ),
      ],
    );
  }

  Widget _usage(CorePalette p, PartitionInfo info) {
    if (!info.mounted) {
      return Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: p.codeBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.divider),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.sd_storage_rounded, size: 17, color: p.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('分区大小', style: CoreType.caption(p).copyWith(fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(
                    formatBytes(info.sizeBytes),
                    style: CoreType.cardTitle(p).copyWith(fontSize: 17),
                  ),
                ],
              ),
            ),
            Text(
              '未挂载',
              style: CoreType.caption(p).copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('空间占用', style: CoreType.label(p)),
            const Spacer(),
            Text(
              '${info.usagePercent}%',
              style: CoreType.cardTitle(p).copyWith(
                fontSize: 17,
                fontFeatures: kTabularFigures,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AnimatedUsageBar(fraction: info.usageFraction ?? 0, height: 8),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Text(
              '已用 ${formatBytes(info.usedBytes)}',
              style: CoreType.caption(p).copyWith(fontSize: 11),
            ),
            const Spacer(),
            Text(
              '可用 ${formatBytes(info.availableBytes)}',
              style: CoreType.caption(p).copyWith(fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }

  Widget _healthPanel(CorePalette p, PartitionInfo info) {
    final tone = healthColor(p, info.health);
    final IconData icon;
    switch (info.health) {
      case PartitionHealth.good:
        icon = Icons.verified_user_rounded;
        break;
      case PartitionHealth.warning:
        icon = Icons.warning_amber_rounded;
        break;
      case PartitionHealth.critical:
        icon = Icons.error_rounded;
        break;
    }
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.codeBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18, color: tone),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '健康评估',
                  style: CoreType.cardTitle(p).copyWith(fontSize: 14),
                ),
              ),
              StatusBadge(label: info.health.label, color: tone),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            info.healthNote,
            style: CoreType.caption(p).copyWith(height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _details(CorePalette p, PartitionInfo info) {
    final monoValue = CoreType.mono(
      p,
      size: 11.3,
      color: p.textPrimary,
      weight: FontWeight.w500,
    );
    return InfoList(
      children: <Widget>[
        InfoRow(label: '文件系统', value: info.fsTypeLabel, labelWidth: 78),
        InfoRow(label: '分区类型', value: info.kindLabel, labelWidth: 78),
        InfoRow(
          label: '分区大小',
          value: formatBytes(info.sizeBytes),
          labelWidth: 78,
        ),
        InfoRow(
          label: '挂载点',
          value: info.mounted ? info.mountPoint : '未挂载',
          labelWidth: 78,
          mono: info.mounted,
        ),
        if (info.mounted)
          InfoRow(
            label: '已用空间',
            value: '${formatBytes(info.usedBytes)} (${info.usagePercent}%)',
            labelWidth: 78,
          ),
        if (info.mounted)
          InfoRow(
            label: '可用空间',
            value: formatBytes(info.availableBytes),
            labelWidth: 78,
          ),
        InfoRow(
          label: '只读属性',
          value: info.readOnlyLabel,
          labelWidth: 78,
        ),
        InfoRow(
          label: '设备节点',
          value: info.devicePath,
          labelWidth: 78,
          selectable: true,
          valueStyle: monoValue,
        ),
        if (info.mounted)
          InfoRow(
            label: '挂载选项',
            value: info.mountOptions,
            labelWidth: 78,
            selectable: true,
            valueStyle: CoreType.mono(
              p,
              size: 10.6,
              color: p.textSecondary,
              weight: FontWeight.w500,
            ).copyWith(height: 1.5),
          ),
      ],
    );
  }

  Widget _backupSection(CorePalette p, PartitionInfo info) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const IconOrb(icon: Icons.download_rounded, size: 36),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '分区备份',
                    style: CoreType.cardTitle(p).copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '原始磁盘镜像 (.img) · 写入 Downloads',
                    style: CoreType.caption(p).copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_result != null) ...<Widget>[
          _BackupResultPanel(result: _result!),
          const SizedBox(height: 12),
        ],
        if (_running) _runningPanel(p, info) else _idlePanel(p),
      ],
    );
  }

  Widget _runningPanel(CorePalette p, PartitionInfo info) {
    final progress = _progress;
    final fraction = progress?.fraction ?? 0;
    final percent = (fraction * 100).clamp(0, 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.codeBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2.1,
                  color: p.accent,
                  backgroundColor: p.track,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _cancelling ? '正在取消备份…' : '正在读取分区并写入镜像…',
                  style: CoreType.cardTitle(p).copyWith(fontSize: 13.5),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: CoreType.cardTitle(p).copyWith(
                  fontSize: 15.5,
                  fontFeatures: kTabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedUsageBar(fraction: fraction, height: 8),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${formatBytes(progress?.bytes ?? 0)} / ${formatBytes(info.sizeBytes)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CoreType.caption(p).copyWith(fontSize: 11),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${formatRate(progress?.speedBytesPerSecond ?? 0)} · ${formatClock(progress?.elapsed ?? Duration.zero)}',
                style: CoreType.caption(p).copyWith(fontSize: 11),
              ),
            ],
          ),
          if (_closeBlocked) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.warning_amber_rounded,
                  size: 15,
                  color: p.warning,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '备份仍在进行。请先取消备份，再关闭这个面板。',
                    style: CoreType.caption(p).copyWith(color: p.warning),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          GhostButton(
            label: _cancelling ? '正在取消…' : '取消备份',
            icon: Icons.close_rounded,
            onPressed: _cancelling ? null : () {
              unawaited(_cancelBackup());
            },
          ),
        ],
      ),
    );
  }

  Widget _idlePanel(CorePalette p) {
    if (_preparing) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.codeBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.divider),
        ),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2.1,
                color: p.accent,
                backgroundColor: p.track,
              ),
            ),
            const SizedBox(width: 9),
            Text('正在检查存储空间与设备节点…', style: CoreType.caption(p)),
          ],
        ),
      );
    }

    final prep = _prep;
    final error = _prepError ?? (prep != null && !prep.ready ? prep.error : null);
    if (prep == null || !prep.ready) {
      final message = error ?? '暂时无法开始备份。';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: p.warning.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.warning.withValues(alpha: 0.20)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 17,
                    color: p.warning,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: CoreType.caption(p).copyWith(height: 1.55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GhostButton(
            label: '重新检查',
            icon: Icons.refresh_rounded,
            onPressed: () {
              unawaited(_prepare());
            },
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: p.codeBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.divider),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.folder_rounded,
                  size: 17,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '目标文件',
                      style: CoreType.caption(p).copyWith(fontSize: 10.5),
                    ),
                    const SizedBox(height: 3),
                    SelectableText(
                      '${prep.destinationDir}/${prep.fileName}',
                      style: CoreType.mono(
                        p,
                        size: 11.2,
                        color: p.textPrimary,
                        weight: FontWeight.w600,
                      ).copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '镜像 ${formatBytes(prep.partitionBytes)} · 可用 ${formatBytes(prep.freeBytes)} · 已预留 32 MB 缓冲',
                      style: CoreType.caption(p).copyWith(fontSize: 10.8),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: p.textTertiary,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '备份会逐块读取整个分区。已挂载分区属于热备份，数据可能尚未完全落盘；'
                '恢复需在 Recovery 或 Root 环境下手动写回，CoreLens 不提供恢复功能。',
                style: CoreType.caption(p).copyWith(fontSize: 10.8, height: 1.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GradientButton(
          label: _result?.success == true ? '再次备份' : '开始备份',
          icon: Icons.download_rounded,
          onPressed: () {
            unawaited(_startBackup());
          },
        ),
      ],
    );
  }
}

class _BackupResultPanel extends StatelessWidget {
  const _BackupResultPanel({required this.result});

  final BackupResult result;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final Color tone;
    final IconData icon;
    final String title;
    if (result.success) {
      tone = p.good;
      icon = Icons.check_circle_rounded;
      title = '备份完成';
    } else if (result.cancelled) {
      tone = p.warning;
      icon = Icons.cancel_rounded;
      title = '备份已取消';
    } else {
      tone = p.critical;
      icon = Icons.error_rounded;
      title = '备份失败';
    }

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 19, color: tone),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: CoreType.cardTitle(p).copyWith(fontSize: 14.5),
                ),
              ),
              if (result.success)
                Text(
                  formatBytes(result.bytes),
                  style: CoreType.caption(p).copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: kTabularFigures,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            result.messageOrFallback,
            style: CoreType.caption(p).copyWith(height: 1.5),
          ),
          if (result.success && result.filePath != null) ...<Widget>[
            const SizedBox(height: 8),
            SelectableText(
              result.filePath!,
              style: CoreType.mono(
                p,
                size: 11,
                color: p.textPrimary,
                weight: FontWeight.w600,
              ).copyWith(height: 1.45),
            ),
            const SizedBox(height: 5),
            Text(
              '用时 ${formatClock(result.elapsed)}',
              style: CoreType.caption(p).copyWith(fontSize: 10.8),
            ),
          ],
        ],
      ),
    );
  }
}
