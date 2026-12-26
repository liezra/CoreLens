import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/root_grant.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/core_logo.dart';
import '../widgets/glass.dart';
import 'app_shell.dart';

/// Top-level gate: requests root on launch and swaps between the requesting,
/// denied and granted experiences.
class RootGate extends StatefulWidget {
  const RootGate({super.key, required this.controller});

  final AppController controller;

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        widget.controller.setForeground(true);
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        widget.controller.setForeground(false);
        break;
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyleFor(p),
      child: Scaffold(
        backgroundColor: p.scene.first,
        body: AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            final phase = widget.controller.phase;
            final Widget child;
            switch (phase) {
              case RootPhase.requesting:
                child = const RootRequestingView();
                break;
              case RootPhase.denied:
                child = RootDeniedView(controller: widget.controller);
                break;
              case RootPhase.granted:
                child = AppShell(controller: widget.controller);
                break;
            }
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 620),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: KeyedSubtree(
                key: ValueKey<RootPhase>(phase),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

class RootRequestingView extends StatelessWidget {
  const RootRequestingView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return AuroraBackground(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 28, 26, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const _RequestingLens(),
                const SizedBox(height: 20),
                Text(
                  'CoreLens',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 35,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.0,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '看见内核之下',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3.4,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 32),
                GlassCard(
                  shine: true,
                  radius: 30,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: p.accent,
                              backgroundColor: p.track,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '正在申请 Root 权限',
                              style: CoreType.cardTitle(p).copyWith(fontSize: 17),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(
                        '请在 SukiSU 管理器弹出的授权窗口中选择「允许」。'
                        '首次授权通常只需要几秒钟。',
                        style: CoreType.body(p),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.chip,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.chipBorder),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: p.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '若没有看到弹窗，请打开 SukiSU 管理器 → 超级用户，'
                                '手动允许 CoreLens 后重试。',
                                style: CoreType.caption(p),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.lock_rounded, size: 13, color: p.textTertiary),
                    const SizedBox(width: 6),
                    Text('所有信息仅在设备本地读取', style: CoreType.caption(p)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestingLens extends StatefulWidget {
  const _RequestingLens();

  @override
  State<_RequestingLens> createState() => _RequestingLensState();
}

class _RequestingLensState extends State<_RequestingLens>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return SizedBox(
      width: 196,
      height: 196,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final shimmer = 0.5 + 0.5 * math.sin(t * math.pi * 2 * 2);
          final breathe = 1 + 0.035 * math.sin(t * math.pi * 2);
          return Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Transform.scale(
                scale: breathe,
                child: Container(
                  width: 184,
                  height: 184,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        p.accent.withValues(alpha: 0.28 + 0.10 * shimmer),
                        p.accentAlt.withValues(alpha: 0.12),
                        p.accentAlt.withValues(alpha: 0),
                      ],
                      stops: const <double>[0, 0.55, 1],
                    ),
                  ),
                ),
              ),
              Transform.rotate(
                angle: t * math.pi * 2,
                child: CustomPaint(
                  size: const Size.square(180),
                  painter: _OrbitPainter(
                    colorA: p.accent,
                    colorB: p.accentAlt,
                  ),
                ),
              ),
              const CoreLensMark(size: 96),
            ],
          );
        },
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({required this.colorA, required this.colorB});

  final Color colorA;
  final Color colorB;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.455;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint paint(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawArc(rect, 0.28, 1.15, false, paint(colorA.withValues(alpha: 0.70), 2.2));
    canvas.drawArc(rect, 1.78, 0.58, false, paint(colorB.withValues(alpha: 0.52), 1.8));
    canvas.drawArc(rect, 3.55, 0.85, false, paint(colorB.withValues(alpha: 0.32), 1.4));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius + 9),
      4.5,
      0.35,
      false,
      paint(colorA.withValues(alpha: 0.28), 1.3),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) {
    return oldDelegate.colorA != colorA || oldDelegate.colorB != colorB;
  }
}

class RootDeniedView extends StatelessWidget {
  const RootDeniedView({super.key, required this.controller});

  final AppController controller;

  Future<void> _retry() async {
    await controller.retryRoot();
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final message = controller.grant?.message ??
        '未能获取 Root 权限。请在 SukiSU 管理器中允许 CoreLens 后重试。';
    return AuroraBackground(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 28, 26, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const CoreLensMark(size: 86),
                const SizedBox(height: 22),
                Text(
                  '需要 Root 权限',
                  style: CoreType.pageTitle(p),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 9),
                Text(
                  'CoreLens 通过 SukiSU 的 su 读取处理器、内核配置与分区信息。授权完成后即可继续。',
                  style: CoreType.pageSubtitle(p),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                GlassCard(
                  radius: 28,
                  shine: true,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          IconOrb(
                            icon: Icons.key_off_rounded,
                            size: 40,
                            color: p.critical,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '授权未完成',
                                  style: CoreType.cardTitle(p).copyWith(fontSize: 16),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  message,
                                  style: CoreType.caption(p),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: p.divider),
                      const SizedBox(height: 14),
                      const _DeniedStep(
                        index: '1',
                        text: '确认设备已刷入 SukiSU / KernelSU 内核，并已安装对应的管理器应用。',
                      ),
                      const _DeniedStep(
                        index: '2',
                        text: '在 SukiSU 管理器的「超级用户」页面中允许 CoreLens；首次请求的弹窗可能会延迟出现。',
                      ),
                      const _DeniedStep(
                        index: '3',
                        text: '返回本页面，点击下方按钮重新申请授权。',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                GradientButton(
                  label: '重新申请授权',
                  icon: Icons.key_rounded,
                  loading: controller.phase == RootPhase.requesting,
                  onPressed: () {
                    unawaited(_retry());
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'CoreLens 不会绕过 Root 管理器，也不会在未授权时读取系统数据。',
                  style: CoreType.caption(p),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeniedStep extends StatelessWidget {
  const _DeniedStep({required this.index, required this.text});

  final String index;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 21,
            height: 21,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.accent.withValues(alpha: 0.14),
              border: Border.all(color: p.accent.withValues(alpha: 0.22)),
            ),
            child: Text(
              index,
              style: TextStyle(
                color: p.accent,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(text, style: CoreType.caption(p)),
            ),
          ),
        ],
      ),
    );
  }
}
