# CoreLens v1.0.1 — 更轻、更透、更安静

这是一次以性能和资源占用为核心的修复版：启动时不再扫描内核配置和分区，CPU 实时采样只在处理器页可见且应用位于前台时运行；同时精简页面说明，增强柔光玻璃的透明感，并把底部导航换成图片式紧凑玻璃 Dock。

## 下载

| 资产 | 大小 | 说明 |
| --- | --- | --- |
| `CoreLens-1.0.1-arm64-v8a.apk` | 约 17.6 MB | **推荐**；绝大多数现代 Android / HyperOS 4 手机 |
| `CoreLens-1.0.1-universal.apk` | 约 49.8 MB | 包含 `arm64-v8a`、`armeabi-v7a`、`x86_64` |

**SHA-256**

```text
14e44b55e6b5459c3236a48f27bd85642fabc30727ef71af1f7b9736f2aca5ea  CoreLens-1.0.1-arm64-v8a.apk
232b21b078533d50d0a90dee5d2a87cbb444627a2904ef9b7ca60b2850765792  CoreLens-1.0.1-universal.apk
```

发布签名证书 SHA-256：`85:56:60:84:65:6D:30:B4:92:D4:8F:30:77:5F:53:DB:58:60:51:02:D2:C5:92:8A:85:1F:EB:E8:43:A4:F9:B2`（与 v1.0.0 相同）。

- 包名：`com.corelens.app` · 版本：`1.0.1`（versionCode arm64=2002 / universal=2）
- 最低 Android 8.0（API 26）· 目标 SDK 36
- Release 版无 `INTERNET` 权限
- 与 v1.0.0 使用同一发布证书，可直接覆盖安装

## 本版本修复与改进

- **启动更轻**：启动时只读取设备/内核静态报告；内核配置和分区不再于启动阶段扫描。
- **按需扫描一次**：内核配置在首次进入配置搜索时读取，分区在首次进入分区页时读取，之后在本次会话内复用缓存。切换标签页不会重新扫描。
- **CPU 采样更克制**：只有「处理器」标签页可见且应用在前台时才启动采样；离开页面或切到后台立即停止并释放临时数据。采样间隔从 1.5 秒调整为 2.5 秒。
- **减少 Root 进程开销**：CPU 采样优先由应用进程直接读取 `/proc/stat` 与 cpufreq sysfs；当 SELinux/权限不允许时自动回退到 `su`，并继续使用同一套解析与回退逻辑。
- **刷新按钮只刷新当前页**：概览/内核/设备重新读取静态报告，处理器页重新开始采样，分区页重新扫描分区；不再无差别刷新全部数据。
- **去掉持续动画**：背景极光改为静态，卡片扫光改为静态高光，数值、占用环与占用条动画缩短到约 0.3–0.4 秒；保留入场、按压与 Root 申请页镜头动画。
- **玻璃更透明**：降低浅色/深色玻璃填充的不透明度，增强环境光颜色；所有非 dense 玻璃统一 24 dp 模糊，并通过 `BackdropGroup` 共享 backdrop capture。
- **图片式 Dock**：底部改为仅图标、无文字标签的紧凑悬浮 pill，材质由生成的 4× 玻璃图片（浅色/深色两张）提供，并带有静态高光、柔和阴影与选中圆点。
- **界面文案精简**：移除页面副标题、解释性页脚与重复说明，保留数据标签、错误信息与必要安全提示；概览页改为静态处理器卡片，实时数值集中在处理器页。
- **可维护性**：新增 `AppSection` 可见性状态、`CpuDirectReader` 抽象与懒加载测试；新增 Dock 图片生成脚本。

## 验证结果

- `flutter analyze`：无问题。
- **59 个自动化测试全部通过**：解析器、Shell 脚本语法、Root/备份服务、AppController 懒加载/节流/前台策略、直接 CPU 读取与 `su` 回退、Widget 交互与完整备份流程。
- **视觉预览**：8 组预览测试全部通过，生成 12 张真实字体渲染截图；浅色/深色 Dock 图片均在首张截图中正确加载。
- 两个 Release APK 均通过 `apksigner verify`，v2 签名有效；均打包了浅色/深色 Dock 图片资源，且无 `INTERNET` 权限。
- CPU 直接读取路径在开发机的 Linux `/proc/stat` 与 sysfs 上成功读取；Android 上的 SELinux 差异未在真机验证。

## 安装

1. 下载 `CoreLens-1.0.1-arm64-v8a.apk`（或 universal）。
2. 允许「安装未知应用」后安装；若已安装 v1.0.0 可直接覆盖升级。
3. 在 SukiSU 弹窗中允许 CoreLens 的 Root 请求。
4. 进入「处理器」页后开始实时采样；内核配置与分区将在首次打开对应页面时各自扫描一次。

## 已知限制（如实说明）

- 当前开发环境没有真机或可运行的 HyperOS 4 模拟器，因此 **SukiSU 授权弹窗、真实 `su` 调用、厂商 sysfs/SELinux 差异、真机分区备份未在真机上验证**。相关路径由确定性 Fake 后端、解析器夹具、Shell 脚本语法检查与桌面 Linux 直接读取测试覆盖。
- 真机上的功耗、帧率和流畅度尚未实测；本次优化针对已定位的持续动画、后台采样和启动并发扫描问题。
- 内核未启用 `CONFIG_IKCONFIG_PROC` 且没有可读配置文件时，无法显示 CONFIG 列表。
- 分区健康评估受限于内核向用户态暴露的信息；「正常」仅表示未发现异常信号。
- 原始镜像可能包含高度敏感数据；应用不提供恢复功能，已挂载分区的热备份也**不保证文件系统一致性**。写回分区有变砖风险，请自行备份并确认风险。

完整说明：[README](https://github.com/liezra/CoreLens/tree/v1.0.1/README.md) ·
[隐私说明](https://github.com/liezra/CoreLens/tree/v1.0.1/PRIVACY.md) ·
[更新日志](https://github.com/liezra/CoreLens/tree/v1.0.1/CHANGELOG.md) ·
[截图](https://github.com/liezra/CoreLens/tree/v1.0.1/docs/screenshots)

![CoreLens 概览](https://raw.githubusercontent.com/liezra/CoreLens/v1.0.1/docs/screenshots/01_overview.png)
