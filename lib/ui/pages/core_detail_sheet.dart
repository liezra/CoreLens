import 'package:material_ui/material_ui.dart';

import '../../core/cpu_core_names.dart';
import '../../core/formatters.dart';
import '../../models/system_report.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/animations.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

Future<void> showCoreDetailSheet(
  BuildContext context, {
  required AppController controller,
  required CpuCoreMeta meta,
  String? clusterLabel,
}) {
  final p = CorePalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: p.sheetBarrier,
    builder: (context) => CoreDetailSheet(
      controller: controller,
      meta: meta,
      clusterLabel: clusterLabel,
    ),
  );
}

class CoreDetailSheet extends StatelessWidget {
  const CoreDetailSheet({
    super.key,
    required this.controller,
    required this.meta,
    this.clusterLabel,
  });

  final AppController controller;
  final CpuCoreMeta meta;
  final String? clusterLabel;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
      child: ListenableBuilder(
        listenable: controller.cpu,
        builder: (context, _) {
          final snapshot = controller.cpu.snapshot;
          final live = snapshot?.coreAt(meta.index);
          final online = live?.online ?? true;
          final usage = live?.usagePercent ?? 0;
          final freq = live?.freqKhz ?? 0;
          final tone = online ? p.good : p.textTertiary;
          return GlassCard(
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
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            p.accent.withValues(alpha: online ? 0.24 : 0.10),
                            p.accentAlt.withValues(alpha: online ? 0.16 : 0.06),
                          ],
                        ),
                        border: Border.all(
                          color: p.accent.withValues(alpha: online ? 0.28 : 0.12),
                        ),
                      ),
                      child: Text(
                        '${meta.index}',
                        style: TextStyle(
                          color: online ? p.textPrimary : p.textTertiary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          fontFeatures: kTabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '核心 ${meta.index}',
                            style: CoreType.cardTitle(p).copyWith(fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            clusterLabel == null
                                ? (online ? '在线 · 实时采样' : '离线')
                                : '$clusterLabel · ${online ? '在线' : '离线'}',
                            style: CoreType.caption(p),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: live == null ? '等待采样' : (online ? '在线' : '离线'),
                      color: live == null ? p.textTertiary : tone,
                      icon: Icons.circle,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    UsageRing(
                      value: usage,
                      size: 112,
                      stroke: 8.5,
                      label: '核心占用',
                      percentFontSize: 22,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('实时频率', style: CoreType.label(p)),
                          const SizedBox(height: 5),
                          AnimatedValueText(
                            value: freq.toDouble(),
                            format: (value) => online
                                ? formatFrequencyKhz(value.round())
                                : '离线',
                            style: CoreType.displayNumber(p, size: 27),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '最高 ${meta.maxFrequencyLabel}',
                            style: CoreType.caption(p),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (controller.cpu.errorMessage != null) ...<Widget>[
                  const SizedBox(height: 12),
                  StaleNotice(
                    message: controller.cpu.errorMessage!,
                    onRetry: controller.cpu.restart,
                  ),
                ],
                const SizedBox(height: 14),
                InfoList(
                  children: <Widget>[
                    InfoRow(
                      label: '最高频率',
                      value: meta.maxFrequencyLabel,
                      valueStyle: CoreType.mono(
                        p,
                        color: p.textPrimary,
                        weight: FontWeight.w600,
                      ),
                    ),
                    InfoRow(
                      label: '最低频率',
                      value: meta.minFrequencyLabel,
                      valueStyle: CoreType.mono(
                        p,
                        color: p.textPrimary,
                        weight: FontWeight.w600,
                      ),
                    ),
                    InfoRow(
                      label: '调频器',
                      value: meta.governorLabel,
                      mono: true,
                      valueColor: p.textPrimary,
                    ),
                    InfoRow(
                      label: 'CPU Part',
                      value: cpuPartDisplay(meta.cpuPart, meta.cpuImplementer),
                      mono: true,
                      valueColor: p.textPrimary,
                    ),
                    InfoRow(
                      label: '在线状态',
                      value: live == null ? '等待采样' : (online ? '在线' : '离线'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '占用率来自两次 /proc/stat 采样之间的时间占比；频率来自 cpufreq 的实时读数。',
                  style: CoreType.caption(p),
                ),
                const SizedBox(height: 18),
                GhostButton(
                  label: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
