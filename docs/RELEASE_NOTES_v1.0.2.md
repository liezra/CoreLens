# CoreLens v1.0.2 — 顺滑翻页与 Miuix 玻璃 Dock

这次更新集中处理三件事：把 Dock 重做成 Miuix 最新 `GlassNavigationBar` 风格的 54 dp 玻璃胶囊并修正图标居中；清除材质的黑色投影与涂抹感；减少翻页和进入最近任务/后台时的渲染与采样开销。

## 下载

| 资产 | 大小 | 说明 |
| --- | --- | --- |
| `CoreLens-1.0.2-arm64-v8a.apk` | 约 17.4 MB | **推荐**；绝大多数现代 Android / HyperOS 4 手机 |
| `CoreLens-1.0.2-universal.apk` | 约 49.6 MB | 包含 `arm64-v8a`、`armeabi-v7a`、`x86_64` |

**SHA-256**

```text
089a24f13e42cb515dc6ef6139ec120f37ded1e4cc0aa88f19ccf9ce831e6ffa  CoreLens-1.0.2-arm64-v8a.apk
24ee97fa8ca4dc620b03e8c35534d36f4fbce1591249bf4eb09778b5865ecce0  CoreLens-1.0.2-universal.apk
```

发布签名证书 SHA-256：`85:56:60:84:65:6D:30:B4:92:D4:8F:30:77:5F:53:DB:58:60:51:02:D2:C5:92:8A:85:1F:EB:E8:43:A4:F9:B2`（与 v1.0.0 / v1.0.1 相同）。

- 包名：`com.corelens.app` · 版本：`1.0.2`（versionCode arm64=2003 / universal=3）
- 最低 Android 8.0（API 26）· 目标 SDK 36
- Release 版无 `INTERNET` 权限
- 使用同一发布证书，可直接覆盖安装 v1.0.0 / v1.0.1

## 本版本修复与改进

- **Dock 参照 Miuix 最新 `GlassNavigationBar`**
  - 54 dp 全圆角玻璃胶囊，左右各 24 dp 屏幕边距，最大 400 dp 宽；在横向空间变化时保持居中与胶囊比例。
  - 选中项使用会滑动的圆角指示器，图标尺寸 25 dp、选中项主题色图标；保留仅图标、不显示文字标签的紧凑布局。
  - 移除了旧版底部小圆点，图标现在在 54 dp 胶囊内精确垂直居中，中间图标与胶囊水平中心对齐；Widget 测试会校验这些几何关系。
  - Dock 自身只保留一个裁切后的局部背景模糊，底部显示内容时仍能透出柔和的背景。
- **材质清理**
  - Dock 图片去掉了原来的黑色投影、底部暗色渐变、白色云斑和黑色内阴影，重新生成干净的浅/深色半透明胶囊与细棱镜描边。
  - 主界面卡片取消投影与页面级 `BackdropFilter`，改用轻量半透明渐变、棱镜描边和静态高光；旧版灰色/黑色下缘不再出现。弹窗仍保留玻璃模糊层。
- **翻页与最近任务流畅度**
  - 点按 Dock 标签改为直接跳转目标页，不再在 520 ms 内渲染并扫过中间的所有标签页。
  - 页面卡片移除实时背景模糊和投影后，滑动/翻页和系统最近任务动画期间的 GPU 工作量明显减少。
  - Android 进入最近任务/后台会触发 `inactive`/`paused`；此时 CPU 采样静默暂停，不清空最后画面、不触发数值动画或面板重建。返回应用后再恢复采样。
  - 进入最近任务时不再播放 CPU 数值回零动画；离开处理器页仍会清空临时历史。
- **测试**
  - 自动化测试从 59 个增加到 **61 个**：新增 Dock 图标居中几何检查，以及应用生命周期进入/退出最近任务时 CPU 静默暂停与恢复的 Widget 测试。
  - Shell 脚本、解析器、懒加载、CPU 直接读取与 `su` 回退、备份流程等回归全部通过。

## 验证结果

- `flutter analyze`：无问题。
- **61 个自动化测试全部通过**。
- **视觉预览**：8 组预览测试全部通过，12 张截图已用新的 Miuix 风格 Dock 和无投影材质重新生成；Dock 图片在截图前已预缓存。
- 两个 Release APK 均通过 `apksigner verify`，v2 签名有效；版本名 `1.0.2`、versionCode 2003/3、minSdk 26、targetSdk 36、无 `INTERNET` 权限，且都包含两张 Dock 图片资源。
- CPU 直接读取路径在开发机 Linux 上验证通过；Android 厂商 SELinux 限制仍通过回退 `su` 处理。

## 安装

1. 下载 `CoreLens-1.0.2-arm64-v8a.apk`（或 universal）。
2. 允许「安装未知应用」后安装；已安装 v1.0.1 时可直接覆盖升级。
3. 在 SukiSU 弹窗中允许 CoreLens 的 Root 请求。

## 已知限制（如实说明）

- 当前开发环境没有真机或可运行的 HyperOS 4 模拟器，因此 **SukiSU 授权弹窗、真实 `su` 调用、不同厂商 SELinux/sysfs 差异和真机分区备份未在真机上验证**。
- 最近任务/后台静默暂停、标签直接跳转、移除页面级模糊与投影等改动针对已定位的卡顿来源，但**真机上的帧率、功耗与持续流畅度尚未实测**。
- 内核未启用 `CONFIG_IKCONFIG_PROC` 且没有可读配置文件时，无法显示 CONFIG 列表。
- 分区健康评估受限于内核向用户态暴露的信息；「正常」仅表示未发现异常信号。
- 原始分区镜像可能包含高度敏感数据；应用不提供恢复功能，已挂载分区的热备份也**不保证文件系统一致性**。写回分区有变砖风险，请自行备份并确认风险。

完整说明：[README](https://github.com/liezra/CoreLens/tree/v1.0.2/README.md) ·
[隐私说明](https://github.com/liezra/CoreLens/tree/v1.0.2/PRIVACY.md) ·
[更新日志](https://github.com/liezra/CoreLens/tree/v1.0.2/CHANGELOG.md) ·
[截图](https://github.com/liezra/CoreLens/tree/v1.0.2/docs/screenshots)

![CoreLens v1.0.2 设备一览](https://raw.githubusercontent.com/liezra/CoreLens/v1.0.2/docs/screenshots/01_overview.png)
