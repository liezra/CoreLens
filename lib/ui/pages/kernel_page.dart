import 'package:material_ui/material_ui.dart';

import '../../models/system_report.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../page_route.dart';
import '../widgets/animations.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/glass_search_field.dart';
import 'kernel_config_page.dart';

class KernelPage extends StatefulWidget {
  const KernelPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<KernelPage> createState() => _KernelPageState();
}

class _KernelPageState extends State<KernelPage>
    with AutomaticKeepAliveClientMixin<KernelPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = CorePalette.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom + 112;
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final report = controller.report.value;
        final reportError = controller.report.error;
        return ListView(
          key: const ValueKey<String>('kernel-list'),
          padding: EdgeInsets.fromLTRB(20, 6, 20, bottom),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: <Widget>[
            const PageHeading(
              eyebrow: 'KERNEL',
              title: '内核',
              subtitle: '查看当前运行内核的版本、编译者与编译时间，并检索编译时启用的 CONFIG 选项。',
            ),
            const SizedBox(height: 20),
            if (report != null && reportError != null) ...<Widget>[
              StaleNotice(
                message: '内核信息刷新失败：$reportError',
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
              else ...<Widget>[
                const LoadingBlock(label: '正在读取内核版本与编译信息…', lines: 2),
                const SizedBox(height: 14),
                const LoadingBlock(label: '正在解压 /proc/config.gz…', lines: 1),
              ]
            else ...<Widget>[
              Reveal.staggered(
                0,
                _KernelHero(kernel: report.kernel),
                key: const ValueKey<String>('kernel-hero'),
              ),
              const SizedBox(height: 14),
              Reveal.staggered(
                1,
                _KernelDetailsCard(kernel: report.kernel),
                key: const ValueKey<String>('kernel-details'),
              ),
              const SizedBox(height: 14),
              Reveal(
                key: const ValueKey<String>('kernel-config'),
                delay: const Duration(milliseconds: 130),
                child: _KernelConfigSection(
                  controller: controller,
                  onOpen: () {
                    Navigator.of(context).push(
                      glassRoute<void>(
                        KernelConfigPage(controller: controller),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: p.textTertiary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '内核信息读取自 /proc/version、uname 与 /proc/config.gz',
                      textAlign: TextAlign.center,
                      style: CoreType.caption(p).copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _KernelHero extends StatelessWidget {
  const _KernelHero({required this.kernel});

  final KernelInfo kernel;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final build = kernel.buildNumber.isEmpty ? '—' : kernel.buildNumber;
    return GlassCard(
      radius: 30,
      shine: true,
      padding: const EdgeInsets.all(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            right: -28,
            top: -30,
            child: IgnorePointer(
              child: Icon(
                Icons.terminal_rounded,
                size: 144,
                color: p.accent.withValues(alpha: p.isDark ? 0.10 : 0.07),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconOrb(icon: Icons.terminal_rounded, size: 46),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'LINUX KERNEL',
                          style: CoreType.caption(p).copyWith(
                            fontSize: 10.5,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          kernel.releaseLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: CoreType.cardTitle(p).copyWith(
                            fontSize: 19.5,
                            letterSpacing: -0.35,
                            height: 1.2,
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
                  MetaChip(
                    label: '架构 ${kernel.architectureLabel}',
                    icon: Icons.code_rounded,
                    color: p.accent,
                  ),
                  MetaChip(
                    label: '构建 $build',
                    icon: Icons.layers_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '编译时间 ${kernel.buildDateLabel}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: CoreType.caption(p),
                    ),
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

class _KernelDetailsCard extends StatelessWidget {
  const _KernelDetailsCard({required this.kernel});

  final KernelInfo kernel;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final monoValue = CoreType.mono(
      p,
      size: 11.8,
      color: p.textPrimary,
      weight: FontWeight.w500,
    );
    return GlassCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const IconOrb(icon: Icons.description_rounded, size: 36),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  '编译信息',
                  style: CoreType.cardTitle(p).copyWith(fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          InfoList(
            children: <Widget>[
              InfoRow(
                label: '内核版本',
                value: kernel.releaseLabel,
                labelWidth: 78,
                mono: true,
                selectable: true,
                valueStyle: monoValue,
              ),
              InfoRow(
                label: '架构',
                value: kernel.architectureLabel,
                labelWidth: 78,
                valueStyle: CoreType.value(p),
              ),
              InfoRow(
                label: '编译时间',
                value: kernel.buildDateLabel,
                labelWidth: 78,
                valueStyle: CoreType.value(p).copyWith(fontSize: 13),
              ),
              InfoRow(
                label: '编译者',
                value: kernel.builderLabel,
                labelWidth: 78,
                mono: true,
                selectable: true,
                valueStyle: monoValue,
              ),
              InfoRow(
                label: '编译器',
                value: kernel.compilerLabel,
                labelWidth: 78,
                valueStyle: CoreType.mono(
                  p,
                  size: 11.2,
                  color: p.textPrimary,
                  weight: FontWeight.w500,
                ).copyWith(height: 1.5),
              ),
              InfoRow(
                label: '构建版本',
                value: kernel.unameVersionLabel,
                labelWidth: 78,
                selectable: true,
                valueStyle: monoValue,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _RawTextPanel(
            title: '原始 /proc/version',
            text: kernel.fullVersionLabel,
          ),
        ],
      ),
    );
  }
}

class _RawTextPanel extends StatefulWidget {
  const _RawTextPanel({required this.title, required this.text});

  final String title;
  final String text;

  @override
  State<_RawTextPanel> createState() => _RawTextPanelState();
}

class _RawTextPanelState extends State<_RawTextPanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final style = CoreType.mono(
      p,
      size: 11,
      color: p.textSecondary,
      weight: FontWeight.w500,
    ).copyWith(height: 1.55);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: p.codeBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.article_rounded,
                size: 15,
                color: p.textSecondary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  widget.title,
                  style: CoreType.caption(p).copyWith(fontSize: 11.5),
                ),
              ),
              Pressable(
                onTap: () => setState(() => _expanded = !_expanded),
                haptic: true,
                semanticLabel: _expanded ? '收起原始信息' : '展开原始信息',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    _expanded ? '收起' : '展开',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (_expanded)
            SelectableText(widget.text, style: style)
          else
            Text(
              widget.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
        ],
      ),
    );
  }
}

class _KernelConfigSection extends StatelessWidget {
  const _KernelConfigSection({
    required this.controller,
    required this.onOpen,
  });

  final AppController controller;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final state = controller.kernelConfig;
    final config = state.value;

    if (config == null) {
      if (state.error != null) {
        return InlineError(
          title: '内核配置读取失败',
          message: state.error!,
          onRetry: controller.retryConfig,
        );
      }
      return const LoadingBlock(label: '正在读取内核编译配置…', lines: 1);
    }

    if (!config.available) {
      return GlassCard(
        radius: 28,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
        child: EmptyState(
          icon: Icons.tune_rounded,
          title: '当前内核未导出编译配置',
          message: config.message ?? '无法读取当前内核的 CONFIG 选项。',
          bottom: GhostButton(
            label: state.loading ? '正在重新读取…' : '重新读取',
            icon: Icons.refresh_rounded,
            expanded: false,
            onPressed: state.loading
                ? null
                : () {
                    controller.retryConfig();
                  },
          ),
        ),
      );
    }

    final enabledFraction =
        config.total == 0 ? 0.0 : config.enabledCount / config.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.error != null) ...<Widget>[
          StaleNotice(
            message: '内核配置刷新失败：${state.error}',
            onRetry: controller.retryConfig,
          ),
          const SizedBox(height: 10),
        ],
        GlassCard(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconOrb(icon: Icons.tune_rounded, size: 38),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('编译时内核配置', style: CoreType.caption(p)),
                        const SizedBox(height: 3),
                        Text(
                          '${config.total} 项配置',
                          style: CoreType.cardTitle(p).copyWith(fontSize: 17),
                        ),
                      ],
                    ),
                  ),
                  if (state.loading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 15),
              AnimatedUsageBar(fraction: enabledFraction, height: 7),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Text(
                    '已启用 ${config.enabledCount}',
                    style: CoreType.caption(p).copyWith(
                      color: p.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '未启用 ${config.disabledCount}',
                    style: CoreType.caption(p),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: <Widget>[
                  MetaChip(
                    label: '内置 ${config.builtInCount}',
                    icon: Icons.check_circle_rounded,
                    color: p.good,
                  ),
                  MetaChip(
                    label: '模块 ${config.moduleCount}',
                    icon: Icons.layers_rounded,
                    color: p.accentAlt,
                  ),
                  MetaChip(
                    label: '禁用 ${config.disabledCount}',
                    icon: Icons.block_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SearchLauncher(
                hintText: '搜索 ${config.total} 项内核配置…',
                onTap: onOpen,
              ),
              const SizedBox(height: 10),
              Text(
                '配置来源 ${config.sourceLabel}，可直接按 CONFIG 名称搜索启用状态。',
                style: CoreType.caption(p).copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
