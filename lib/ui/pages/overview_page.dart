import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/system_report.dart';
import '../../services/app_controller.dart';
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
    final bottom = MediaQuery.paddingOf(context).bottom + 100;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final report = controller.report.value;
        final reportError = controller.report.error;

        return ListView(
          key: const ValueKey<String>('overview-list'),
          padding: EdgeInsets.fromLTRB(20, 6, 20, bottom),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: <Widget>[
            const PageHeading(eyebrow: 'SYSTEM LENS', title: '设备一览'),
            const SizedBox(height: 20),
            if (report != null && reportError != null) ...<Widget>[
              StaleNotice(
                message: '设备信息刷新失败：$reportError',
                onRetry: controller.retryReport,
              ),
              const SizedBox(height: 14),
            ],
            if (report == null)
              if (reportError != null)
                InlineError(
                  message: reportError,
                  onRetry: controller.retryReport,
                )
              else
                const LoadingBlock(label: '正在读取设备信息…', lines: 2)
            else ...<Widget>[
              Reveal.staggered(
                0,
                _DeviceHero(
                  device: report.device,
                  android: report.android,
                  onTap: () => onOpenTab(3),
                ),
                key: const ValueKey<String>('overview-device'),
              ),
              const SizedBox(height: 14),
              Reveal.staggered(
                1,
                _CpuCard(cpu: report.cpu, onTap: () => onOpenTab(1)),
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
            ],
          ],
        );
      },
    );
  }
}

class _DeviceHero extends StatelessWidget {
  const _DeviceHero({
    required this.device,
    required this.android,
    required this.onTap,
  });

  final DeviceInfo device;
  final AndroidInfo android;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final hasOs = android.osName.isNotEmpty;
    return GlassCard(
      radius: 30,
      shine: true,
      padding: const EdgeInsets.all(21),
      onTap: onTap,
      semanticLabel: '打开设备信息',
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(right: -34, top: -44, child: const _DeviceRings()),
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
                  MetaChip(label: device.codename, icon: Icons.tag_rounded),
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
                    p.accent.withValues(alpha: p.isDark ? 0.22 : 0.28),
                    p.accentAlt.withValues(alpha: p.isDark ? 0.10 : 0.14),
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

class _CpuCard extends StatelessWidget {
  const _CpuCard({required this.cpu, required this.onTap});

  final CpuInfo cpu;
  final VoidCallback onTap;

  int _peakFrequencyKhz() {
    var peak = 0;
    for (final core in cpu.cores) {
      if (core.maxKhz > peak) peak = core.maxKhz;
    }
    return peak;
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final peak = _peakFrequencyKhz();
    return GlassCard(
      radius: 28,
      shine: true,
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
      onTap: onTap,
      semanticLabel: '打开处理器',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const IconOrb(icon: Icons.memory_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('处理器', style: CoreType.caption(p)),
                    const SizedBox(height: 3),
                    Text(
                      cpu.modelLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: CoreType.cardTitle(p)
                          .copyWith(fontSize: 17, height: 1.2),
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
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              MetaChip(
                label: '代号 ${cpu.codenameLabel}',
                icon: Icons.tag_rounded,
              ),
              MetaChip(
                label: '${cpu.coreCount} 核心',
                icon: Icons.grid_view_rounded,
              ),
              if (peak > 0)
                MetaChip(
                  label: '最高 ${formatFrequencyKhz(peak)}',
                  icon: Icons.bolt_rounded,
                  color: p.accent,
                ),
            ],
          ),
        ],
      ),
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
            style: CoreType.cardTitle(p)
                .copyWith(fontSize: 14.5, height: 1.28, letterSpacing: -0.1),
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
