import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_section.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/core_logo.dart';
import '../widgets/glass.dart';
import 'cpu_page.dart';
import 'device_page.dart';
import 'kernel_page.dart';
import 'overview_page.dart';
import 'partitions_page.dart';
import 'root_info_sheet.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final PageController _pageController = PageController();
  late final List<Widget> _pages;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _pages = <Widget>[
      OverviewPage(controller: widget.controller, onOpenTab: _selectTab),
      CpuPage(controller: widget.controller),
      KernelPage(controller: widget.controller),
      DevicePage(controller: widget.controller),
      PartitionsPage(controller: widget.controller),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode both dock variants once so switching themes never flashes an
    // icon-only dock while the asset is loaded.
    unawaited(
      precacheImage(
        const AssetImage('assets/images/dock_glass_light.png'),
        context,
      ),
    );
    unawaited(
      precacheImage(
        const AssetImage('assets/images/dock_glass_dark.png'),
        context,
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
    widget.controller.activateSection(_destinations[index].section);
    // Jumping avoids building/rendering every intermediate page during the
    // transition, which was a major source of frame drops while swiping.
    _pageController.jumpToPage(index);
  }

  void _handlePageChanged(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    widget.controller.activateSection(_destinations[index].section);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomGap = bottomInset > 0 ? bottomInset + 8 : 28.0;
    return AuroraBackground(
      child: Stack(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                AnimatedBuilder(
                  animation: widget.controller,
                  builder: (context, _) =>
                      _AppTopBar(controller: widget.controller),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _handlePageChanged,
                    children: _pages,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: bottomGap,
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: _GlassDock(currentIndex: _index, onSelected: _selectTab),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppTopBar extends StatelessWidget {
  const _AppTopBar({required this.controller});

  final AppController controller;

  String _shortManager(String? manager) {
    final lower = (manager ?? '').toLowerCase();
    if (lower.contains('sukisu')) return 'SukiSU';
    if (lower.contains('kernelsu')) return 'KernelSU';
    if (lower.contains('apatch')) return 'APatch';
    if (lower.contains('magisk')) return 'Magisk';
    return 'Root';
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final loading = controller.isActiveSectionLoading;
    final manager = _shortManager(controller.grant?.manager);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Row(
        children: <Widget>[
          const CoreLensMark(size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'CoreLens',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.1,
              ),
            ),
          ),
          Pressable(
            onTap: () {
              unawaited(showRootInfoSheet(context, controller));
            },
            haptic: true,
            semanticLabel: '查看 Root 授权信息',
            child: GlassPill(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6.5,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: p.good,
                      shape: BoxShape.circle,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: p.good.withValues(alpha: 0.55),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 82),
                    child: Text(
                      manager,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 9),
          RefreshButton(
            loading: loading,
            onRefresh: () {
              HapticFeedback.selectionClick();
              unawaited(controller.refreshActiveSection());
            },
          ),
        ],
      ),
    );
  }
}

class _NavDestination {
  final String id;
  final String label;
  final IconData icon;
  final IconData outline;
  final AppSection section;

  const _NavDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.outline,
    required this.section,
  });
}

const List<_NavDestination> _destinations = <_NavDestination>[
  _NavDestination(
    id: 'overview',
    label: '概览',
    icon: Icons.dashboard_rounded,
    outline: Icons.dashboard_outlined,
    section: AppSection.overview,
  ),
  _NavDestination(
    id: 'cpu',
    label: '处理器',
    icon: Icons.memory_rounded,
    outline: Icons.memory_outlined,
    section: AppSection.cpu,
  ),
  _NavDestination(
    id: 'kernel',
    label: '内核',
    icon: Icons.terminal_rounded,
    outline: Icons.terminal_outlined,
    section: AppSection.kernel,
  ),
  _NavDestination(
    id: 'device',
    label: '设备',
    icon: Icons.smartphone_rounded,
    outline: Icons.smartphone_outlined,
    section: AppSection.device,
  ),
  _NavDestination(
    id: 'partitions',
    label: '分区',
    icon: Icons.storage_rounded,
    outline: Icons.storage_outlined,
    section: AppSection.partitions,
  ),
];

class _GlassDock extends StatelessWidget {
  const _GlassDock({required this.currentIndex, required this.onSelected});

  static const double height = 54;
  static const double _contentPadding = 8;
  static const double _indicatorInset = 3;
  static const double _indicatorOverhang = 5;

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final asset = p.isDark
        ? 'assets/images/dock_glass_dark.png'
        : 'assets/images/dock_glass_light.png';
    final indicatorColor = p.isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.06);
    return SizedBox(
      key: const ValueKey<String>('glass-dock'),
      width: double.infinity,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final count = _destinations.length;
              final slotWidth =
                  (constraints.maxWidth - _contentPadding * 2) / count;
              final indicatorWidth = slotWidth + _indicatorOverhang * 2;
              final indicatorLeft =
                  _contentPadding -
                  _indicatorOverhang +
                  currentIndex * slotWidth;
              return Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Image.asset(
                      asset,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                      gaplessPlayback: true,
                    ),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    left: indicatorLeft,
                    top: _indicatorInset,
                    width: indicatorWidth,
                    height: height - _indicatorInset * 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: indicatorColor,
                        borderRadius: BorderRadius.circular(height / 2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: _contentPadding,
                    ),
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < count; i++)
                          Expanded(
                            child: _DockItem(
                              key: ValueKey<String>(
                                'nav-${_destinations[i].id}',
                              ),
                              destination: _destinations[i],
                              selected: i == currentIndex,
                              onTap: () => onSelected(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final foreground = selected ? p.accent : p.textSecondary;
    return Pressable(
      onTap: onTap,
      haptic: false,
      scale: 0.9,
      semanticLabel: '切换到${destination.label}',
      selected: selected,
      child: Tooltip(
        message: destination.label,
        waitDuration: const Duration(milliseconds: 500),
        child: SizedBox(
          height: _GlassDock.height,
          child: Center(
            child: Icon(
              selected ? destination.icon : destination.outline,
              size: 25,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}
