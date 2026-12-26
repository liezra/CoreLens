import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../models/system_report.dart';
import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

class DevicePage extends StatefulWidget {
  const DevicePage({super.key, required this.controller});

  final AppController controller;

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage>
    with AutomaticKeepAliveClientMixin<DevicePage> {
  @override
  bool get wantKeepAlive => true;

  Future<void> _copy(BuildContext context, String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('已复制$label'),
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final bottom = MediaQuery.paddingOf(context).bottom + 112;
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final report = controller.report.value;
        final reportError = controller.report.error;
        return ListView(
          key: const ValueKey<String>('device-list'),
          padding: EdgeInsets.fromLTRB(20, 6, 20, bottom),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: <Widget>[
            const PageHeading(
              eyebrow: 'DEVICE',
              title: '设备',
              subtitle: '从 getprop、procfs 与 sysfs 读取当前设备型号、代号和系统版本信息。',
            ),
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
              else ...<Widget>[
                const LoadingBlock(label: '正在读取设备与系统属性…', lines: 2),
                const SizedBox(height: 14),
                const LoadingBlock(label: '正在读取启动验证状态…', lines: 1),
              ]
            else
              _DeviceContent(
                report: report,
                onCopy: (text, label) => _copy(context, text, label),
              ),
          ],
        );
      },
    );
  }
}

class _DeviceContent extends StatelessWidget {
  const _DeviceContent({required this.report, required this.onCopy});

  final SystemReport report;
  final Future<void> Function(String text, String label) onCopy;

  String _dash(String value) => value.trim().isEmpty ? '—' : value.trim();

  Color? _verifiedColor(CorePalette p, String state) {
    switch (state.trim().toLowerCase()) {
      case 'green':
        return p.good;
      case 'orange':
      case 'yellow':
        return p.warning;
      case 'red':
        return p.critical;
      default:
        return null;
    }
  }

  Color? _bootloaderColor(CorePalette p, String label) {
    if (label == '已解锁') return p.warning;
    if (label == '已锁定') return p.good;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final device = report.device;
    final android = report.android;
    final cpu = report.cpu;
    final hasOs = android.osName.isNotEmpty;
    final versionTag = android.displayId.isNotEmpty
        ? android.displayId
        : android.buildId;
    final focusRing = p.accent;
    final monoSmall = CoreType.mono(
      p,
      size: 11.2,
      color: p.textPrimary,
      weight: FontWeight.w500,
    ).copyWith(height: 1.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Reveal.staggered(
          0,
          _DeviceIdentityCard(report: report),
          key: const ValueKey<String>('device-identity'),
        ),
        const SizedBox(height: 14),
        Reveal.staggered(
          1,
          _InfoCard(
            icon: Icons.auto_awesome_rounded,
            title: '系统',
            children: <Widget>[
              InfoRow(
                label: '系统版本',
                value: hasOs ? android.osLabel : '未检测到 HyperOS / MIUI',
                valueColor: hasOs ? null : p.textSecondary,
              ),
              InfoRow(
                label: '版本号',
                value: _dash(android.osBuild),
                mono: true,
                selectable: hasOs,
                valueStyle: CoreType.mono(
                  p,
                  size: 12,
                  color: p.textPrimary,
                  weight: FontWeight.w600,
                ),
              ),
              InfoRow(label: 'Android', value: android.androidLabel),
              InfoRow(label: 'API 级别', value: android.sdkLabel),
              InfoRow(label: '安全补丁', value: _dash(android.securityPatch)),
              InfoRow(label: '版本标识', value: _dash(versionTag), mono: true),
              InfoRow(
                label: '构建指纹',
                value: _dash(android.fingerprint),
                selectable: true,
                valueStyle: monoSmall,
                labelWidth: 84,
                trailing: _CopyIconButton(
                  label: '构建指纹',
                  onTap: () => onCopy(android.fingerprint, '构建指纹'),
                ),
              ),
            ],
          ),
          key: const ValueKey<String>('device-system'),
        ),
        const SizedBox(height: 14),
        Reveal.staggered(
          2,
          _InfoCard(
            icon: Icons.smartphone_rounded,
            title: '设备',
            children: <Widget>[
              InfoRow(label: '市场名称', value: _dash(device.marketName)),
              InfoRow(label: '设备型号', value: device.modelForDisplay),
              InfoRow(
                label: '设备代号',
                value: device.codenameForDisplay,
                valueColor: focusRing,
                mono: true,
              ),
              InfoRow(label: '品牌', value: _dash(device.brand)),
              InfoRow(label: '制造商', value: _dash(device.manufacturer)),
              InfoRow(label: '产品名称', value: _dash(device.productName)),
              InfoRow(label: '硬件平台', value: _dash(device.hardware), mono: true),
              InfoRow(label: '主板', value: _dash(device.board), mono: true),
            ],
          ),
          key: const ValueKey<String>('device-device'),
        ),
        const SizedBox(height: 14),
        Reveal.staggered(
          3,
          _InfoCard(
            icon: Icons.verified_user_rounded,
            title: '启动与安全',
            children: <Widget>[
              InfoRow(
                label: '启动验证',
                value: android.verifiedBootLabel,
                valueColor: _verifiedColor(p, android.verifiedBootState),
              ),
              InfoRow(
                label: 'Bootloader',
                value: android.bootloaderLabel,
                valueColor: _bootloaderColor(p, android.bootloaderLabel),
              ),
              InfoRow(
                label: 'vbmeta',
                value: _dash(android.vbmetaState),
                mono: true,
              ),
              InfoRow(
                label: 'dm-verity',
                value: android.verityModeLabel,
                mono: true,
              ),
            ],
          ),
          key: const ValueKey<String>('device-boot'),
        ),
        const SizedBox(height: 14),
        Reveal.staggered(
          4,
          _InfoCard(
            icon: Icons.memory_rounded,
            title: '平台',
            children: <Widget>[
              InfoRow(label: 'SoC 型号', value: cpu.modelLabel),
              InfoRow(label: 'SoC 厂商', value: cpu.manufacturerLabel),
              InfoRow(
                label: '平台代号',
                value: cpu.codenameLabel,
                mono: true,
                valueColor: p.accent,
              ),
              InfoRow(label: '指令集', value: cpu.architectureLabel, mono: true),
              InfoRow(
                label: '核心数量',
                value: cpu.coreCount > 0 ? '${cpu.coreCount} 核心' : '—',
              ),
            ],
          ),
          key: const ValueKey<String>('device-platform'),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.lock_rounded, size: 13, color: p.textTertiary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '${AppInfo.name} ${AppInfo.version} · ${AppInfo.packageId}',
                maxLines: 2,
                textAlign: TextAlign.center,
                style: CoreType.caption(p).copyWith(fontSize: 11),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DeviceIdentityCard extends StatelessWidget {
  const _DeviceIdentityCard({required this.report});

  final SystemReport report;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final device = report.device;
    final android = report.android;
    final cpu = report.cpu;
    return GlassCard(
      radius: 30,
      shine: true,
      padding: const EdgeInsets.all(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            right: -30,
            top: -38,
            child: IgnorePointer(
              child: Icon(
                Icons.smartphone_rounded,
                size: 152,
                color: p.accent.withValues(alpha: p.isDark ? 0.10 : 0.07),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconOrb(icon: Icons.smartphone_rounded, size: 50),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'DEVICE',
                          style: CoreType.caption(p).copyWith(
                            fontSize: 10.5,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          device.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: CoreType.cardTitle(p).copyWith(
                            fontSize: 21.5,
                            letterSpacing: -0.5,
                            height: 1.18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(device.brandLabel, style: CoreType.caption(p)),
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
                    label: '设备代号 ${device.codenameForDisplay}',
                    icon: Icons.tag_rounded,
                    color: p.accent,
                  ),
                  MetaChip(
                    label: android.androidLabel,
                    icon: Icons.android_rounded,
                  ),
                  if (cpu.codenameLabel != '—')
                    MetaChip(
                      label: '平台 ${cpu.codenameLabel}',
                      icon: Icons.memory_rounded,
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return GlassCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconOrb(icon: icon, size: 36),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: CoreType.cardTitle(p).copyWith(fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          InfoList(children: children),
        ],
      ),
    );
  }
}

class _CopyIconButton extends StatelessWidget {
  const _CopyIconButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Pressable(
      onTap: onTap,
      haptic: true,
      semanticLabel: '复制$label',
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          Icons.content_copy_rounded,
          size: 15,
          color: p.textTertiary,
        ),
      ),
    );
  }
}
