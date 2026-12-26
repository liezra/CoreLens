import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/partition_info.dart';
import '../../models/section_state.dart';
import '../../models/system_report.dart';
import '../../services/app_controller.dart';
import '../../services/cpu_monitor.dart';
import '../../theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.controller,
    required this.onOpenTab,
  });

  final AppController controller;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom + 112;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final report = controller.report.value;
        final reportError = controller.report.error;
        final partitionError = controller.partitions.error;
        final stale = <String>[
          if (report != null && reportError != null) '设备信息：$reportError',
          if (controller.partitions.value != null && partitionError != null)
            '分区：$partitionError',
        ];

        return ListView(
          key: const ValueKey<String>('overview-list'),
          padding: EdgeInsets.fromLTRB(20, 6, 20, bottom),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: <Widget>[
            const PageHeading(
              eyebrow: 'SYSTEM LENS',
              title: '设备一览',
              subtitle: '柔光玻璃之下，看见处理器、内核与分区的实时状态。',
            ),
            const SizedBox(height: 20),
            if (stale.isNotEmpty) ...<Widget>[
              StaleNotice(
                message: '部分数据刷新失败：${stale.join('；')}',
                onRetry: controller.refreshAll,
              ),
              const SizedBox(height: 14),
            ],
            if (report == null)
              if (reportError != null)
                InlineError(
                  message: reportError,
                  onRetry: controller.retryReport,
                )
              else ...<Widget>[
                const LoadingBlock(
                  label: '正在读取设备与内核信息…',
                  lines: 2,
                ),
                const SizedBox(height: 14),
                const LoadingBlock(
                  label: '正在采样处理器频率…',
                  lines: 1,
                ),
              ]
            else ...<Widget>[
              Reveal.staggered(
                0,
                _DeviceHero(device: report.device, android: report.android),
                key: const ValueKey<String>('overview-device'),
              ),
              const SizedBox(height: 14),
              Reveal.staggered(
                1,
                _CpuSummaryCard(
                  cpu: report.cpu,
                  monitor: controller.cpu,
                  onTap: () => onOpenTab(1),
                ),
                key: const ValueKey<String>('overview-cpu'),
              ),
              const SizedBox(height: 14),
              Reveal.staggered(
                2,
                _QuickStatsRow(
                  report: report,
                  onOpenKernel: () => onOpenTab(2),
                  onOpenDevice: () => onOpenTab(3),
                ),
                key: const ValueKey<String>('overview-quick'),
              ),
              const SizedBox(height: 14),
              Reveal.staggered(
                3,
                _PartitionSummaryCard(
                  state: controller.partitions,
                  onTap: () => onOpenTab(4),
                  onRetry: controller.retryPartitions,
                ),
                key: const ValueKey<String>('overview-partitions'),
              ),
              const SizedBox(height: 22),
              Reveal.staggered(
                4,
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.lock_rounded,
                      size: 13,
                      color: p.textTertiary,
                    ),
                    const SizedBox(width: 6),
                    Text('所有数据均在本机读取 · 无网络权限', style: CoreType.caption(p)),
                  ],
                ),
                key: const ValueKey<String>('overview-footer'),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DeviceHero extends StatelessWidget {
  const _DeviceHero({required this.device, required this.android});

  final DeviceInfo device;
  final AndroidInfo android;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final hasOs = android.osName.isNotEmpty;
    return GlassCard(
      radius: 30,
      shine: true,
      padding: const EdgeInsets.all(21),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            right: -34,
            top: -44,
            child: const _DeviceRings(),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconOrb(icon: Icons.smartphone_rounded, size: 43),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('我的设备', style: CoreType.caption(p)),
                        const SizedBox(height: 3),
                        Text(
                          device.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: CoreType.cardTitle(p).copyWith(
                            fontSize: 21,
                            letterSpacing: -0.45,
                            height: 1.18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: <Widget>[
                  if (hasOs)
                    MetaChip(
                      label: android.osLabel,
                      icon: Icons.auto_awesome_rounded,
                      color: p.accent,
                    ),
                  MetaChip(
                    label: android.androidLabel,
                    icon: Icons.android_rounded,
                  ),
                  MetaChip(
                    label: device.codename,
                    icon: Icons.tag_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      hasOs
                          ? '${device.brandLabel} · ${android.osBuild}'
                          : '${device.brandLabel} · ${android.sdkLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CoreType.caption(p),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: p.textTertiary,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeviceRings extends StatelessWidget {
  const _DeviceRings();

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return IgnorePointer(
      child: SizedBox(
        width: 150,
        height: 150,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    p.accent.withValues(alpha: 0.18),
                    p.accentAlt.withValues(alpha: 0.08),
                    p.accentAlt.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            Container(
              width: 118,
              height: 118,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: p.isDark ? 0.10 : 0.55),
                  width: 12,
                ),
              ),
            ),
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: p.isDark ? 0.08 : 0.45),
                  width: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CpuSummaryCard extends StatelessWidget {
  const _CpuSummaryCard({
    required this.cpu,
    required this.monitor,
    required this.onTap,
  });

  final CpuInfo cpu;
  final CpuMonitor monitor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return ListenableBuilder(
      listenable: monitor,
      builder: (context, _) {
        final snapshot = monitor.snapshot;
        final coreCount =
            cpu.coreCount > 0 ? cpu.coreCount : (snapshot?.cores.length ?? 0);
        final peakLabel = snapshot == null
            ? '采样中'
            : formatFrequencyKhz(snapshot.peakFreqKhz);
        final averageLabel =
            snapshot == null ? '—' : formatFrequencyKhz(snapshot.averageFreqKhz);
        return GlassCard(
          radius: 28,
          shine: true,
          padding: const EdgeInsets.fromLTRB(19, 18, 19, 16),
          onTap: onTap,
          semanticLabel: '打开处理器实时详情',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconOrb(icon: Icons.memory_rounded, size: 38),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('处理器 · 实时', style: CoreType.caption(p)),
                        const SizedBox(height: 2),
                        Text(
                          cpu.modelLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: CoreType.cardTitle(p).copyWith(
                            fontSize: 16.5,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: p.textTertiary,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text('实时频率', style: CoreType.label(p)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '峰值活动核心',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: CoreType.caption(p)
                                    .copyWith(fontSize: 10.5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        if (snapshot == null)
                          Text(
                            peakLabel,
                            style: CoreType.displayNumber(p, size: 26)
                                .copyWith(fontSize: 24),
                          )
                        else
                          AnimatedValueText(
                            value: snapshot.peakFreqKhz.toDouble(),
                            format: (value) =>
                                formatFrequencyKhz(value.round()),
                            style: CoreType.displayNumber(p, size: 28),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: <Widget>[
                            MetaChip(label: '代号 ${cpu.codenameLabel}'),
                            MetaChip(label: '$coreCount 核心'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  UsageRing(
                    value: snapshot?.overallUsagePercent ?? 0,
                    size: 106,
                    stroke: 8.5,
                    label: '总占用',
                    percentFontSize: 22,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Text('占用趋势', style: CoreType.caption(p)),
                  const Spacer(),
                  Text('平均 $averageLabel', style: CoreType.caption(p)),
                ],
              ),
              const SizedBox(height: 3),
              Sparkline(values: monitor.history, height: 31),
              if (monitor.errorMessage != null) ...<Widget>[
                const SizedBox(height: 7),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: p.warning,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '采样暂时中断，正在重试',
                        style: CoreType.caption(p)
                            .copyWith(color: p.warning, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _QuickStatsRow extends StatelessWidget {
  const _QuickStatsRow({
    required this.report,
    required this.onOpenKernel,
    required this.onOpenDevice,
  });

  final SystemReport report;
  final VoidCallback onOpenKernel;
  final VoidCallback onOpenDevice;

  @override
  Widget build(BuildContext context) {
    final android = report.android;
    final hasOs = android.osName.isNotEmpty;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _QuickCard(
              icon: Icons.terminal_rounded,
              label: '内核版本',
              title: report.kernel.releaseLabel,
              subtitle: report.kernel.buildDateLabel,
              onTap: onOpenKernel,
              semanticLabel: '打开内核信息',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuickCard(
              icon: Icons.auto_awesome_rounded,
              label: '系统版本',
              title: hasOs ? android.osLabel : android.androidLabel,
              subtitle: hasOs
                  ? '${android.androidLabel} · ${android.sdkLabel}'
                  : android.sdkLabel,
              onTap: onOpenDevice,
              semanticLabel: '打开设备与系统信息',
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.semanticLabel,
  });

  final IconData icon;
  final String label;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return GlassCard(
      radius: 24,
      blurSigma: 18,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconOrb(icon: icon, size: 36),
          const SizedBox(height: 13),
          Text(label, style: CoreType.caption(p)),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: CoreType.cardTitle(p).copyWith(
              fontSize: 14.5,
              height: 1.28,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: CoreType.caption(p).copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _PartitionSummaryCard extends StatelessWidget {
  const _PartitionSummaryCard({
    required this.state,
    required this.onTap,
    required this.onRetry,
  });

  final SectionState<List<PartitionInfo>> state;
  final VoidCallback onTap;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final List<PartitionInfo>? items = state.value;
    final String? error = state.error;
    final bool loading = state.loading;

    Widget body;
    if (items == null) {
      if (error != null) {
        body = InlineError(
          message: error,
          onRetry: () {
            onRetry();
          },
          compact: true,
          title: '分区信息读取失败',
        );
      } else {
        body = Row(
          children: <Widget>[
            const IconOrb(icon: Icons.storage_rounded, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                loading ? '正在读取分区表…' : '尚未读取分区信息',
                style: CoreType.body(p),
              ),
            ),
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        );
      }
    } else {
      final total = items.length;
      final mounted = items.where((item) => item.mounted).length;
      final critical = items
          .where((item) => item.health == PartitionHealth.critical)
          .length;
      final warning = items
          .where((item) => item.health == PartitionHealth.warning)
          .length;
      final logical = items.where((item) => item.kind == PartitionKind.logical).length;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const IconOrb(icon: Icons.storage_rounded, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('分区', style: CoreType.caption(p)),
                    const SizedBox(height: 3),
                    Text('$total 个分区', style: CoreType.cardTitle(p).copyWith(fontSize: 18)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.textTertiary),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              MetaChip(label: '$mounted 已挂载'),
              MetaChip(label: '$logical 逻辑分区'),
              if (critical > 0)
                StatusBadge(
                  label: '$critical 异常',
                  color: p.critical,
                  icon: Icons.error_rounded,
                )
              else if (warning > 0)
                StatusBadge(
                  label: '$warning 注意',
                  color: p.warning,
                  icon: Icons.warning_amber_rounded,
                )
              else
                StatusBadge(
                  label: '健康状态正常',
                  color: p.good,
                  icon: Icons.verified_user_rounded,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '选择任意分区，可查看占用、健康评估并备份为原始镜像。',
            style: CoreType.caption(p),
          ),
        ],
      );
    }

    if (items == null) {
      if (error != null) return body;
      return GlassCard(
        radius: 28,
        blurSigma: 20,
        padding: const EdgeInsets.all(18),
        child: body,
      );
    }

    return GlassCard(
      radius: 28,
      blurSigma: 20,
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      semanticLabel: '打开分区列表',
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    p.accent.withValues(alpha: 0.14),
                    p.accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          body,
        ],
      ),
    );
  }
}
