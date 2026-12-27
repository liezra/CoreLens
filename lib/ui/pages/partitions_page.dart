import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/partition_info.dart';
import '../../models/storage_chip.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/animations.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/glass_search_field.dart';
import 'partition_sheet.dart';

enum _PartitionFilter { all, mounted, backedUp, physical, logical }

class PartitionsPage extends StatefulWidget {
  const PartitionsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<PartitionsPage> createState() => _PartitionsPageState();
}

class _PartitionsPageState extends State<PartitionsPage>
    with AutomaticKeepAliveClientMixin<PartitionsPage> {
  late final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _PartitionFilter _filter = _PartitionFilter.all;

  @override
  bool get wantKeepAlive => true;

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
      _filter = _PartitionFilter.all;
    });
  }

  bool _matchesFilter(PartitionInfo item, AppController controller) {
    switch (_filter) {
      case _PartitionFilter.all:
        return true;
      case _PartitionFilter.mounted:
        return item.mounted;
      case _PartitionFilter.backedUp:
        return controller.isBackedUp(item);
      case _PartitionFilter.physical:
        return item.kind == PartitionKind.physical;
      case _PartitionFilter.logical:
        return item.kind == PartitionKind.logical;
    }
  }

  bool _matchesQuery(PartitionInfo item) {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    return item.name.toLowerCase().contains(needle) ||
        item.fsTypeLabel.toLowerCase().contains(needle) ||
        item.mountPoint.toLowerCase().contains(needle) ||
        item.kindLabel.toLowerCase().contains(needle) ||
        item.health.label.toLowerCase().contains(needle);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = CorePalette.of(context);
    final controller = widget.controller;
    final bottom = MediaQuery.paddingOf(context).bottom + 100;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.partitions;
        final all = state.value;
        final error = state.error;

        if (all == null) {
          return ListView(
            key: const ValueKey<String>('partitions-list'),
            padding: EdgeInsets.fromLTRB(20, 6, 20, bottom),
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            children: <Widget>[
              const PageHeading(eyebrow: 'STORAGE', title: '分区'),
              const SizedBox(height: 20),
              if (error != null)
                InlineError(message: error, onRetry: controller.retryPartitions)
              else
                const LoadingBlock(label: '正在读取分区信息…', lines: 3),
            ],
          );
        }

        final filtered = all
            .where(
              (item) => _matchesFilter(item, controller) && _matchesQuery(item),
            )
            .toList(growable: false);
        final mounted = all.where((item) => item.mounted).length;
        final backedUp = all.where(controller.isBackedUp).length;
        final physical = all
            .where((item) => item.kind == PartitionKind.physical)
            .length;
        final logical = all.length - physical;

        final filters = <_FilterSpec>[
          _FilterSpec(_PartitionFilter.all, '全部', all.length),
          _FilterSpec(_PartitionFilter.mounted, '已挂载', mounted),
          _FilterSpec(_PartitionFilter.backedUp, '已备份', backedUp),
          _FilterSpec(_PartitionFilter.physical, '物理', physical),
          _FilterSpec(_PartitionFilter.logical, '逻辑', logical),
        ];

        return ListView(
          key: const ValueKey<String>('partitions-list'),
          padding: EdgeInsets.fromLTRB(20, 6, 20, bottom),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: <Widget>[
            const PageHeading(eyebrow: 'STORAGE', title: '分区'),
            const SizedBox(height: 20),
            if (error != null) ...<Widget>[
              StaleNotice(
                message: '分区刷新失败，当前显示上一次结果：$error',
                onRetry: controller.retryPartitions,
              ),
              const SizedBox(height: 14),
            ],
            Reveal.staggered(
              0,
              _PartitionSummaryCard(partitions: all, backedUp: backedUp),
              key: const ValueKey<String>('partitions-summary'),
            ),
            if (controller.storageChip != null) ...<Widget>[
              const SizedBox(height: 14),
              Reveal.staggered(
                1,
                _StorageChipCard(chip: controller.storageChip!),
                key: const ValueKey<String>('partitions-storage-chip'),
              ),
            ],
            const SizedBox(height: 14),
            Reveal.staggered(
              2,
              GlassSearchField(
                controller: _searchController,
                hintText: '搜索分区…',
                onChanged: _handleQueryChanged,
                onClear: _clearSearch,
              ),
              key: const ValueKey<String>('partitions-search'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final spec in filters)
                  _PartitionFilterChip(
                    key: ValueKey<String>(
                      'partitions-filter-${spec.filter.name}',
                    ),
                    spec: spec,
                    selected: spec.filter == _filter,
                    onTap: () {
                      setState(() => _filter = spec.filter);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 11),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: <Widget>[
                  Text(
                    '显示 ${filtered.length} / ${all.length} 个分区',
                    style: CoreType.caption(p),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: GlassCard(
                  radius: 28,
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: '没有匹配的分区',
                    message: '试试更短的关键词，或切换上方筛选条件。',
                    bottom: GhostButton(
                      label: '清除搜索与筛选',
                      icon: Icons.refresh_rounded,
                      expanded: false,
                      onPressed: _resetFilters,
                    ),
                  ),
                ),
              )
            else
              for (var i = 0; i < filtered.length; i++) ...<Widget>[
                Reveal(
                  key: ValueKey<String>(
                    'partition-${filtered[i].kind.name}-${filtered[i].devicePath}',
                  ),
                  delay: Duration(milliseconds: 22 * i.clamp(0, 8).toInt()),
                  slide: 0.03,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _PartitionCard(
                      key: ValueKey<String>(
                        'partition-card-${filtered[i].kind.name}-${filtered[i].devicePath}',
                      ),
                      partition: filtered[i],
                      backupCount: controller.backupCountFor(filtered[i]),
                      onTap: () {
                        showPartitionSheet(
                          context,
                          controller: controller,
                          partition: filtered[i],
                        );
                      },
                    ),
                  ),
                ),
              ],
          ],
        );
      },
    );
  }
}

class _FilterSpec {
  final _PartitionFilter filter;
  final String label;
  final int count;

  const _FilterSpec(this.filter, this.label, this.count);
}

class _PartitionSummaryCard extends StatelessWidget {
  const _PartitionSummaryCard({
    required this.partitions,
    required this.backedUp,
  });

  final List<PartitionInfo> partitions;
  final int backedUp;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final mounted = partitions.where((item) => item.mounted).length;
    final physical = partitions
        .where((item) => item.kind == PartitionKind.physical)
        .length;
    final logical = partitions.length - physical;
    final critical = partitions
        .where((item) => item.health == PartitionHealth.critical)
        .length;
    final warning = partitions
        .where((item) => item.health == PartitionHealth.warning)
        .length;

    return GlassCard(
      radius: 30,
      padding: const EdgeInsets.all(19),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            right: -26,
            top: -30,
            child: IgnorePointer(
              child: Icon(
                Icons.storage_rounded,
                size: 130,
                color: p.accent.withValues(alpha: p.isDark ? 0.10 : 0.07),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconOrb(icon: Icons.storage_rounded, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'STORAGE MAP',
                          style: CoreType.caption(p)
                              .copyWith(fontSize: 10.5, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${partitions.length} 个分区',
                          style: CoreType.cardTitle(p)
                              .copyWith(fontSize: 19, letterSpacing: -0.35),
                        ),
                      ],
                    ),
                  ),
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
                      label: '未发现异常',
                      color: p.good,
                      icon: Icons.check_circle_rounded,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: <Widget>[
                  MetaChip(label: '$mounted 已挂载', icon: Icons.link_rounded),
                  MetaChip(label: '$backedUp 已备份', icon: Icons.backup_rounded),
                  MetaChip(
                    label: '$physical 物理分区',
                    icon: Icons.sd_storage_rounded,
                  ),
                  MetaChip(label: '$logical 逻辑分区', icon: Icons.layers_rounded),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PartitionFilterChip extends StatelessWidget {
  const _PartitionFilterChip({
    super.key,
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final _FilterSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Pressable(
      onTap: onTap,
      haptic: true,
      semanticLabel: '筛选：${spec.label}',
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
              spec.label,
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
                '${spec.count}',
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

class _StorageChipCard extends StatelessWidget {
  const _StorageChipCard({required this.chip});

  final StorageChipInfo chip;

  IconData _healthIcon(PartitionHealth health) {
    switch (health) {
      case PartitionHealth.good:
        return Icons.check_circle_rounded;
      case PartitionHealth.warning:
        return Icons.warning_amber_rounded;
      case PartitionHealth.critical:
        return Icons.error_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final tone = chip.hasHealthData
        ? healthColor(p, chip.health)
        : p.textSecondary;
    final healthIcon = chip.hasHealthData
        ? _healthIcon(chip.health)
        : Icons.help_outline_rounded;
    final isUfs = chip.type == StorageChipType.ufs;

    return GlassCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      semanticLabel: '存储芯片 ${chip.typeLabel} ${chip.title} ${chip.healthLabel}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconOrb(
                icon: isUfs ? Icons.memory_rounded : Icons.sd_storage_rounded,
                size: 42,
                color: isUfs ? p.accent : p.accentAlt,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '存储芯片',
                      style: CoreType.caption(p)
                          .copyWith(fontSize: 10.5, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      chip.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CoreType.cardTitle(p).copyWith(
                        fontSize: 16.5,
                        letterSpacing: -0.2,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${chip.typeLabel} · ${chip.type.description}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CoreType.caption(p).copyWith(fontSize: 10.8),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: chip.healthLabel,
                color: tone,
                icon: healthIcon,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!chip.hasHealthData)
            Text(
              chip.healthNote,
              style: CoreType.caption(p).copyWith(fontSize: 11.2, height: 1.35),
            )
          else ...<Widget>[
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: <Widget>[
                if (chip.lifeLabel.isNotEmpty)
                  MetaChip(
                    label: '寿命 ${chip.lifeLabel}',
                    icon: Icons.hourglass_bottom_rounded,
                  ),
                if (chip.preEolLabel.isNotEmpty)
                  MetaChip(
                    label: 'EOL ${chip.preEolLabel}',
                    icon: Icons.flag_rounded,
                  ),
                if (chip.deviceHealthLabel.isNotEmpty)
                  MetaChip(
                    label: '健康 ${chip.deviceHealthLabel}',
                    icon: Icons.favorite_rounded,
                  ),
                if (chip.deviceStateLabel.isNotEmpty)
                  MetaChip(
                    label: '状态 ${chip.deviceStateLabel}',
                    icon: Icons.sensors_rounded,
                  ),
              ],
            ),
            if (chip.health != PartitionHealth.good) ...<Widget>[
              const SizedBox(height: 9),
              Text(
                chip.healthNote,
                style: CoreType.caption(p)
                    .copyWith(fontSize: 11.2, height: 1.35),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _PartitionCard extends StatelessWidget {
  const _PartitionCard({
    super.key,
    required this.partition,
    required this.backupCount,
    required this.onTap,
  });

  final PartitionInfo partition;
  final int backupCount;
  final VoidCallback onTap;

  IconData _healthIcon(PartitionHealth health) {
    switch (health) {
      case PartitionHealth.good:
        return Icons.check_circle_rounded;
      case PartitionHealth.warning:
        return Icons.warning_amber_rounded;
      case PartitionHealth.critical:
        return Icons.error_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final item = partition;
    final tone = healthColor(p, item.health);
    final icon = item.kind == PartitionKind.logical
        ? Icons.layers_rounded
        : Icons.sd_storage_rounded;
    final iconColor = item.kind == PartitionKind.logical
        ? p.accentAlt
        : p.accent;
    final totalUsedLabel =
        '已用 ${formatBytes(item.usedBytes)} / '
        '${formatBytes(item.dfTotalBytes ?? item.sizeBytes)}';

    return GlassCard(
      dense: true,
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      onTap: onTap,
      semanticLabel: '${item.name} 分区详情',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          IconOrb(icon: icon, size: 40, color: iconColor),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CoreType.cardTitle(p).copyWith(
                          fontSize: 15.2,
                          letterSpacing: -0.15,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StatusBadge(
                      label: item.health.label,
                      color: tone,
                      icon: _healthIcon(item.health),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: p.textTertiary,
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: <Widget>[
                    _PartitionTag(label: item.fsTypeLabel, accent: true),
                    if (backupCount > 0) _BackupTag(count: backupCount),
                    _PartitionTag(label: item.kind.shortLabel),
                    _PartitionTag(
                      label: item.mounted ? item.mountPoint : '未挂载',
                      mono: item.mounted,
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                if (item.mounted) ...<Widget>[
                  AnimatedUsageBar(
                    fraction: item.usageFraction ?? 0,
                    height: 6,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          totalUsedLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CoreType.caption(p).copyWith(fontSize: 10.8),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${item.usagePercent}%',
                        style: CoreType.caption(p).copyWith(
                          fontSize: 11,
                          color: p.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ] else
                  Text(
                    '大小 ${formatBytes(item.sizeBytes)}',
                    style: CoreType.caption(p).copyWith(fontSize: 10.8),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupTag extends StatelessWidget {
  const _BackupTag({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final label = count > 1 ? '已备份 ×$count' : '已备份';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 3),
      decoration: BoxDecoration(
        color: p.good.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: p.good.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.check_circle_rounded, size: 10.5, color: p.good),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: p.good,
              fontSize: 10.2,
              fontWeight: FontWeight.w700,
              height: 1.15,
              letterSpacing: 0.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _PartitionTag extends StatelessWidget {
  const _PartitionTag({
    required this.label,
    this.accent = false,
    this.mono = false,
  });

  final String label;
  final bool accent;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final color = accent ? p.accent : p.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 3),
      decoration: BoxDecoration(
        color: accent ? p.accent.withValues(alpha: 0.10) : p.chip,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: accent
              ? p.accent.withValues(alpha: 0.18)
              : p.chipBorder.withValues(alpha: 0.55),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: mono
            ? CoreType.mono(
                p,
                size: 10,
                color: p.textSecondary,
                weight: FontWeight.w600,
              ).copyWith(height: 1.15)
            : TextStyle(
                color: color,
                fontSize: 10.2,
                fontWeight: FontWeight.w700,
                height: 1.15,
                letterSpacing: 0.05,
              ),
      ),
    );
  }
}
