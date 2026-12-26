import 'package:material_ui/material_ui.dart';

import '../../services/app_controller.dart';
import '../../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

Future<void> showRootInfoSheet(
  BuildContext context,
  AppController controller,
) {
  final p = CorePalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: p.sheetBarrier,
    builder: (context) => RootInfoSheet(controller: controller),
  );
}

class RootInfoSheet extends StatelessWidget {
  const RootInfoSheet({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final grant = controller.grant;
    final version = grant?.version?.trim() ?? '';
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
      child: GlassCard(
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
                const IconOrb(icon: Icons.verified_user_rounded, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Root 权限已授权',
                        style: CoreType.cardTitle(p).copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '通过 SukiSU 的 su 接口获得 UID 0',
                        style: CoreType.caption(p),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            InfoList(
              children: <Widget>[
                InfoRow(
                  label: '授权管理器',
                  value: (grant?.manager ?? '—').isEmpty
                      ? '—'
                      : grant!.manager,
                ),
                if (version.isNotEmpty)
                  InfoRow(label: '管理器版本', value: version, mono: true),
                const InfoRow(label: 'Root UID', value: '0'),
                const InfoRow(label: '调用方式', value: 'su -c', mono: true),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'CoreLens 仅在读取系统信息、内核配置和分区时调用 su 执行只读命令。'
              '授权由 SukiSU 管理器完全控制，可随时撤销。',
              style: CoreType.caption(p),
            ),
            const SizedBox(height: 18),
            GhostButton(
              label: '完成',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
