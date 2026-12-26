import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
    );
  }

  void _handlePageChanged(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AuroraBackground(
      child: Stack(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                AnimatedBuilder(
                  animation: widget.controller,
                  builder: (context, _) => _AppTopBar(
                    controller: widget.controller,
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _handlePageChanged,
                    children: <Widget>[
                      OverviewPage(
                        controller: widget.controller,
                        onOpenTab: _selectTab,
                      ),
                      CpuPage(controller: widget.controller),
                      KernelPage(controller: widget.controller),
                      DevicePage(controller: widget.controller),
                      PartitionsPage(controller: widget.controller),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 10 + bottomInset,
            child: _GlassBottomNav(
              currentIndex: _index,
              onSelected: _selectTab,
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
    final loading = controller.isRefreshing;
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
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
              unawaited(controller.refreshAll());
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

  const _NavDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.outline,
  });
}

const List<_NavDestination> _destinations = <_NavDestination>[
  _NavDestination(
    id: 'overview',
    label: '概览',
    icon: Icons.dashboard_rounded,
    outline: Icons.dashboard_outlined,
  ),
  _NavDestination(
    id: 'cpu',
    label: '处理器',
    icon: Icons.memory_rounded,
    outline: Icons.memory_outlined,
  ),
  _NavDestination(
    id: 'kernel',
    label: '内核',
    icon: Icons.terminal_rounded,
    outline: Icons.terminal_outlined,
  ),
  _NavDestination(
    id: 'device',
    label: '设备',
    icon: Icons.smartphone_rounded,
    outline: Icons.smartphone_outlined,
  ),
  _NavDestination(
    id: 'partitions',
    label: '分区',
    icon: Icons.storage_rounded,
    outline: Icons.storage_outlined,
  ),
];

class _GlassBottomNav extends StatelessWidget {
  const _GlassBottomNav({
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 31,
      blurSigma: 26,
      padding: const EdgeInsets.all(7),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < _destinations.length; i++)
            Expanded(
              child: _NavItem(
                key: ValueKey<String>('nav-${_destinations[i].id}'),
                destination: _destinations[i],
                selected: i == currentIndex,
                onTap: () => onSelected(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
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
    return Pressable(
      onTap: onTap,
      haptic: false,
      scale: 0.94,
      semanticLabel: '切换到${destination.label}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: p.accentGradient,
                )
              : null,
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: p.accent.withValues(alpha: 0.34),
                    blurRadius: 16,
                    offset: const Offset(0, 7),
                    spreadRadius: -6,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              selected ? destination.icon : destination.outline,
              size: 22,
              color: selected ? Colors.white : p.textSecondary,
            ),
            const SizedBox(height: 3),
            Text(
              destination.label,
              maxLines: 1,
              style: TextStyle(
                color: selected ? Colors.white : p.textSecondary,
                fontSize: 10.2,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                height: 1.05,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
