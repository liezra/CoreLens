import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/kernel_config.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/animations.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/glass_search_field.dart';

class KernelConfigPage extends StatefulWidget {
  const KernelConfigPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<KernelConfigPage> createState() => _KernelConfigPageState();
}

class _KernelConfigPageState extends State<KernelConfigPage> {
  late final TextEditingController _searchController = TextEditingController();
  KernelConfigFilter _filter = KernelConfigFilter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(widget.controller.ensureKernelConfigLoaded());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleQueryChanged(String value) {
    setState(() => _query = value);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = KernelConfigFilter.all;
    });
  }

  Future<void> _copyName(String name) async {
    await Clipboard.setData(ClipboardData(text: name));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '已复制 $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          duration: const Duration(milliseconds: 1400),
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final controller = widget.controller;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyleFor(p),
      child: Scaffold(
        backgroundColor: p.scene.first,
        body: AuroraBackground(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final state = controller.kernelConfig;
                final config = state.value;
                final available = config != null && config.available;
                final entries = available
                    ? config.entries
                    : const <KernelConfigEntry>[];
                final filtered = available
                    ? filterKernelConfig(entries, _query, filter: _filter)
                    : const <KernelConfigEntry>[];
                final subtitle = available
                    ? '${config.sourceLabel} · 显示 ${filtered.length} / ${config.total} 项'
                    : config != null
                    ? '编译时配置不可用'
                    : state.error != null
                    ? '读取失败'
                    : '正在读取…';

                return Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 20, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const GlassBackButton(),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  'KERNEL CONFIG',
                                  style: CoreType.eyebrow(p),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '内核编译配置',
                                  style: CoreType.pageTitle(p).copyWith(
                                    fontSize: 25,
                                    letterSpacing: -0.65,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: CoreType.caption(p),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (config != null && state.error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: StaleNotice(
                          message: '刷新失败，当前显示缓存数据：${state.error}',
                          onRetry: controller.retryConfig,
                        ),
                      ),
                    if (available) ...<Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 15, 20, 0),
                        child: GlassSearchField(
                          controller: _searchController,
                          hintText: '搜索 ${config.total} 项配置…',
                          onChanged: _handleQueryChanged,
                          onClear: _clearSearch,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: <Widget>[
                            _ConfigFilterChip(
                              key: const ValueKey<String>('config-filter-all'),
                              label: '全部',
                              count: config.total,
                              selected: _filter == KernelConfigFilter.all,
                              onTap: () => setState(
                                () => _filter = KernelConfigFilter.all,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ConfigFilterChip(
                              key: const ValueKey<String>(
                                'config-filter-enabled',
                              ),
                              label: '已启用',
                              count: config.enabledCount,
                              selected: _filter == KernelConfigFilter.enabled,
                              onTap: () => setState(
                                () => _filter = KernelConfigFilter.enabled,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ConfigFilterChip(
                              key: const ValueKey<String>(
                                'config-filter-disabled',
                              ),
                              label: '未启用',
                              count: config.disabledCount,
                              selected: _filter == KernelConfigFilter.disabled,
                              onTap: () => setState(
                                () => _filter = KernelConfigFilter.disabled,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Expanded(
                      child: _buildBody(
                        context: context,
                        p: p,
                        state: controller.kernelConfig,
                        config: config,
                        filtered: filtered,
                        available: available,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required CorePalette p,
    required dynamic state,
    required KernelConfigResult? config,
    required List<KernelConfigEntry> filtered,
    required bool available,
  }) {
    if (config == null) {
      if (state.error != null) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: InlineError(
            title: '内核配置读取失败',
            message: state.error as String,
            onRetry: widget.controller.retryConfig,
          ),
        );
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: const <Widget>[LoadingBlock(label: '正在读取内核配置…', lines: 2)],
      );
    }

    if (!config.available) {
      final loading = state.loading as bool;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: GlassCard(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
          child: EmptyState(
            icon: Icons.tune_rounded,
            title: '当前内核未导出编译配置',
            message: config.message ?? '无法读取当前内核的 CONFIG 选项。',
            bottom: GhostButton(
              label: loading ? '正在重新读取…' : '重新读取',
              icon: Icons.refresh_rounded,
              expanded: false,
              onPressed: loading
                  ? null
                  : () {
                      widget.controller.retryConfig();
                    },
            ),
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: GlassCard(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: '没有匹配的配置项',
            message: '试试更短的 CONFIG 名称或切换上方筛选条件。',
            bottom: GhostButton(
              label: '清除搜索与筛选',
              icon: Icons.refresh_rounded,
              expanded: false,
              onPressed: _resetFilters,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: filtered.length,
      separatorBuilder: (context, index) => const SizedBox(height: 7),
      itemBuilder: (context, index) {
        final entry = filtered[index];
        return _ConfigEntryTile(
          entry: entry,
          query: _query,
          onTap: () {
            _copyName(entry.name);
          },
        );
      },
    );
  }
}

class _ConfigFilterChip extends StatelessWidget {
  const _ConfigFilterChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Pressable(
      onTap: onTap,
      haptic: true,
      semanticLabel: '筛选：$label',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          color: selected ? null : p.chip,
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: p.accentGradient,
                )
              : null,
          border: Border.all(
            color: selected ? Colors.transparent : p.chipBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : p.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.22)
                    : p.accent.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: selected ? Colors.white : p.accent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  fontFeatures: kTabularFigures,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfigEntryTile extends StatelessWidget {
  const _ConfigEntryTile({
    required this.entry,
    required this.query,
    required this.onTap,
  });

  final KernelConfigEntry entry;
  final String query;
  final VoidCallback onTap;

  Color _stateColor(CorePalette p) {
    switch (entry.state) {
      case KernelConfigState.builtIn:
        return p.good;
      case KernelConfigState.module:
        return p.accent;
      case KernelConfigState.value:
        return p.accentAlt;
      case KernelConfigState.disabled:
        return p.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final color = _stateColor(p);
    return GlassCard(
      blurSigma: 0,
      radius: 16,
      padding: const EdgeInsets.fromLTRB(13, 10, 11, 10),
      onTap: onTap,
      semanticLabel: '复制 ${entry.name}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _HighlightedConfigName(
                  name: entry.name,
                  query: query,
                  color: p.textPrimary,
                  highlightColor: p.accent,
                ),
                if (entry.state != KernelConfigState.disabled) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    '= ${entry.rawValue}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CoreType.mono(
                      p,
                      size: 11,
                      color: p.textSecondary,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: color.withValues(alpha: 0.24)),
            ),
            child: Text(
              entry.state.label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightedConfigName extends StatelessWidget {
  const _HighlightedConfigName({
    required this.name,
    required this.query,
    required this.color,
    required this.highlightColor,
  });

  final String name;
  final String query;
  final Color color;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final style = CoreType.mono(
      p,
      size: 12.5,
      color: color,
      weight: FontWeight.w600,
    );
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return Text(
        name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }

    final lower = name.toLowerCase();
    final spans = <InlineSpan>[];
    var start = 0;
    while (start < name.length) {
      final index = lower.indexOf(needle, start);
      if (index < 0) {
        spans.add(TextSpan(text: name.substring(start)));
        break;
      }
      if (index > start) {
        spans.add(TextSpan(text: name.substring(start, index)));
      }
      final end = index + needle.length;
      spans.add(
        TextSpan(
          text: name.substring(index, end),
          style: TextStyle(color: highlightColor, fontWeight: FontWeight.w800),
        ),
      );
      start = end;
    }
    return Text.rich(
      TextSpan(children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}
