import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/cpu_live.dart';
import '../../models/system_report.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'core_detail_sheet.dart';

class CpuPage extends StatefulWidget {
  const CpuPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<CpuPage> createState() => _CpuPageState();
}

class _CpuPageState extends State<CpuPage>
    with AutomaticKeepAliveClientMixin<CpuPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = CorePalette.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom + 112;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final report = widget.controller.report.value;
        final reportError = widget.controller.report.error;
        return ListView(
          key: const ValueKey<String>('cpu-list'),
          padding: EdgeInsets.fromLTRB(20, 6, 20, bottom),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: <Widget>[
            const PageHeading(
              eyebrow: 'PROCESSOR',
              title: '处理器',
              subtitle: '实时追踪每个核心的频率与占用，点按核心可查看更详细的硬件与调频信息。',
            ),
            const SizedBox(height: 20),
            if (report != null && reportError != null) ...<Widget>[
              StaleNotice(
                message: '设备信息刷新失败：$reportError',
                onRetry: widget.controller.retryReport,
              ),
              const SizedBox(height: 14),
            ],
            if (report == null)
              if (reportError != null)
                InlineError(
                  message: reportError,
                  onRetry: widget.controller.retryReport,
                )
              else ...<Widget>[
                const LoadingBlock(label: '正在读取处理器信息…', lines: 2),
                const SizedBox(height: 14),
                const LoadingBlock(label: '正在等待首次采样…', lines: 1),
              ]
            else ...<Widget>[
              Reveal.staggered(
                0,
                _CpuHero(cpu: report.cpu),
                key: const ValueKey<String>('cpu-hero'),
              ),
              const SizedBox(height: 14),
              ListenableBuilder(
                listenable: widget.controller.cpu,
                builder: (context, _) {
                  final snapshot = widget.controller.cpu.snapshot;
                  final cores = _mergedCores(report.cpu.cores, snapshot);
                  final labels = _clusterLabels(cores);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Reveal(
                        key: const ValueKey<String>('cpu-live'),
                        delay: const Duration(milliseconds: 70),
                        child: _LivePulseCard(
                          controller: widget.controller,
                          snapshot: snapshot,
                          coreCount: cores.length,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SectionTitle(
                        title: '各核心',
                        trailing: snapshot == null
                            ? '等待采样'
                            : '${snapshot.onlineCores} 在线 · ${cores.length} 核心',
                      ),
                      const SizedBox(height: 5),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          '点按任意核心，查看最高/最低频率、调频器与 CPU Part。',
                          style: CoreType.caption(p),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (cores.isEmpty)
                        const EmptyState(
                          icon: Icons.memory_rounded,
                          title: '未发现处理器核心',
                          message: '无法从 sysfs 或 /proc/cpuinfo 读取核心拓扑。',
                        )
                      else
                        for (var i = 0; i < cores.length; i++) ...<Widget>[
                          Reveal(
                            key: ValueKey<String>('cpu-core-${cores[i].index}'),
                            delay: Duration(
                              milliseconds: 30 * i.clamp(0, 10).toInt(),
                            ),
                            slide: 0.035,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: _CoreRow(
                                meta: cores[i],
                                live: snapshot?.coreAt(cores[i].index),
                                clusterLabel: labels[cores[i].index],
                                onTap: () {
                                  showCoreDetailSheet(
                                    context,
                                    controller: widget.controller,
                                    meta: cores[i],
                                    clusterLabel: labels[cores[i].index],
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                    ],
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CpuHero extends StatelessWidget {
  const _CpuHero({required this.cpu});

  final CpuInfo cpu;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return GlassCard(
      radius: 30,
      shine: true,
      padding: const EdgeInsets.all(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            right: -26,
            top: -30,
            child: IgnorePointer(
              child: Icon(
                Icons.developer_board_rounded,
                size: 140,
                color: p.accent.withValues(alpha: p.isDark ? 0.10 : 0.07),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconOrb(icon: Icons.memory_rounded, size: 46),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('SYSTEM ON CHIP', style: CoreType.caption(p).copyWith(fontSize: 10.5, letterSpacing: 0.4)),
                        const SizedBox(height: 4),
                        Text(
                          cpu.modelLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: CoreType.cardTitle(p).copyWith(
                            fontSize: 20.5,
                            letterSpacing: -0.45,
                            height: 1.18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(cpu.manufacturerLabel, style: CoreType.caption(p)),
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
                  MetaChip(
                    label: '代号 ${cpu.codenameLabel}',
                    icon: Icons.tag_rounded,
                    color: p.accent,
                  ),
                  MetaChip(
                    label: cpu.architectureLabel,
                    icon: Icons.code_rounded,
                  ),
                  MetaChip(
                    label: '${cpu.coreCount} 核心',
                    icon: Icons.grid_view_rounded,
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

class _LivePulseCard extends StatelessWidget {
  const _LivePulseCard({
    required this.controller,
    required this.snapshot,
    required this.coreCount,
  });

  final AppController controller;
  final CpuLiveSnapshot? snapshot;
  final int coreCount;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final monitor = controller.cpu;
    final online = snapshot?.onlineCores ?? 0;
    final sampling = monitor.running;
    return GlassCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const IconOrb(icon: Icons.speed_rounded, size: 32),
              const SizedBox(width: 9),
              Text(
                '实时脉冲',
                style: CoreType.cardTitle(p).copyWith(fontSize: 15.5),
              ),
              const Spacer(),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: sampling ? p.good : p.textTertiary,
                  shape: BoxShape.circle,
                  boxShadow: sampling
                      ? <BoxShadow>[
                          BoxShadow(
                            color: p.good.withValues(alpha: 0.5),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                sampling ? '每 1.5 秒采样' : '采样已暂停',
                style: CoreType.caption(p).copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              UsageRing(
                value: snapshot?.overallUsagePercent ?? 0,
                size: 116,
                stroke: 9,
                label: '总占用',
                percentFontSize: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('最高活动频率', style: CoreType.label(p)),
                    const SizedBox(height: 4),
                    if (snapshot == null)
                      Text(
                        '采样中',
                        style: CoreType.displayNumber(p, size: 24),
                      )
                    else
                      AnimatedValueText(
                        value: snapshot!.peakFreqKhz.toDouble(),
                        format: (value) => formatFrequencyKhz(value.round()),
                        style: CoreType.displayNumber(p, size: 27),
                      ),
                    const SizedBox(height: 7),
                    Text(
                      '平均频率 ${snapshot == null ? '—' : formatFrequencyKhz(snapshot!.averageFreqKhz)}',
                      style: CoreType.caption(p).copyWith(fontSize: 11.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '在线核心 $online / $coreCount',
                      style: CoreType.caption(p).copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text('占用趋势', style: CoreType.caption(p)),
              const Spacer(),
              Text(
                monitor.history.isEmpty
                    ? '等待采样'
                    : '最近 ${monitor.history.length} 个采样点',
                style: CoreType.caption(p),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Sparkline(values: monitor.history, height: 35),
          if (monitor.errorMessage != null) ...<Widget>[
            const SizedBox(height: 10),
            StaleNotice(
              message: monitor.errorMessage!,
              onRetry: monitor.restart,
            ),
          ],
        ],
      ),
    );
  }
}

class _CoreRow extends StatelessWidget {
  const _CoreRow({
    required this.meta,
    required this.live,
    required this.clusterLabel,
    required this.onTap,
  });

  final CpuCoreMeta meta;
  final CpuCoreLive? live;
  final String? clusterLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final online = live?.online ?? true;
    final offline = live != null && !online;
    final usage = live?.usagePercent ?? 0;
    final freq = live?.freqKhz ?? 0;
    final maxLabel = meta.maxFrequencyLabel;
    final gov = meta.governorLabel;
    final subtitle = '${maxLabel == '—' ? '最高频率未知' : '最高 $maxLabel'}'
        '${gov == '—' ? '' : ' · $gov'}';
    return GlassCard(
      blurSigma: 0,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: onTap,
      semanticLabel: '核心 ${meta.index} 详情',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  p.accent.withValues(alpha: offline ? 0.08 : 0.24),
                  p.accentAlt.withValues(alpha: offline ? 0.05 : 0.16),
                ],
              ),
              border: Border.all(
                color: p.accent.withValues(alpha: offline ? 0.10 : 0.26),
              ),
            ),
            child: Text(
              '${meta.index}',
              style: TextStyle(
                color: offline ? p.textTertiary : p.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                fontFeatures: kTabularFigures,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      '核心 ${meta.index}',
                      style: TextStyle(
                        color: offline ? p.textTertiary : p.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    if (clusterLabel != null) _MiniTag(label: clusterLabel!),
                    if (offline) _MiniTag(label: '离线', muted: true),
                  ],
                ),
                const SizedBox(height: 7),
                AnimatedUsageBar(
                  fraction: offline ? 0 : usage / 100,
                  height: 6,
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CoreType.caption(p).copyWith(fontSize: 10.8),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (live == null)
                Text(
                  '—',
                  style: TextStyle(
                    color: p.textTertiary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: kTabularFigures,
                  ),
                )
              else
                AnimatedValueText(
                  value: freq.toDouble(),
                  format: (value) =>
                      offline ? '离线' : formatFrequencyKhz(value.round()),
                  style: TextStyle(
                    color: offline ? p.textTertiary : p.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    fontFeatures: kTabularFigures,
                  ),
                ),
              const SizedBox(height: 3),
              if (live == null)
                Text('等待采样', style: CoreType.caption(p).copyWith(fontSize: 10.8))
              else if (offline)
                Text('—', style: CoreType.caption(p).copyWith(fontSize: 10.8))
              else
                AnimatedValueText(
                  value: usage,
                  format: (value) => '${value.round()}% 占用',
                  style: CoreType.caption(p).copyWith(fontSize: 10.8),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, this.muted = false});

  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final color = muted ? p.textTertiary : p.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          height: 1.1,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

List<CpuCoreMeta> _mergedCores(
  List<CpuCoreMeta> metas,
  CpuLiveSnapshot? snapshot,
) {
  final map = <int, CpuCoreMeta>{
    for (final meta in metas) meta.index: meta,
  };
  if (snapshot != null) {
    for (final live in snapshot.cores) {
      map.putIfAbsent(
        live.index,
        () => CpuCoreMeta(
          index: live.index,
          minKhz: 0,
          maxKhz: 0,
          governor: '',
          cpuPart: '',
          cpuImplementer: '',
        ),
      );
    }
  }
  final cores = map.values.toList()..sort((a, b) => a.index.compareTo(b.index));
  return cores;
}

Map<int, String> _clusterLabels(List<CpuCoreMeta> cores) {
  final frequencies = cores
      .map((core) => core.maxKhz)
      .where((freq) => freq > 0)
      .toSet()
      .toList()
    ..sort((a, b) => b.compareTo(a));
  if (frequencies.length < 2) return const <int, String>{};

  final labels = <int, String>{};
  for (final core in cores) {
    if (core.maxKhz <= 0) continue;
    final position = frequencies.indexOf(core.maxKhz);
    if (position < 0) continue;
    if (frequencies.length == 2) {
      labels[core.index] = position == 0 ? '性能核' : '能效核';
    } else if (position == 0) {
      labels[core.index] = '超大核';
    } else if (position == frequencies.length - 1) {
      labels[core.index] = '能效核';
    } else {
      labels[core.index] = '性能核';
    }
  }
  return labels;
}
