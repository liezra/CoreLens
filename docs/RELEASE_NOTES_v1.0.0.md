# CoreLens v1.0.0 — 看见内核之下

HyperOS 4「柔光玻璃」风格的 Android 处理器、内核、设备与分区透视工具。
启动即向 **SukiSU** 申请 Root 权限，把内核与存储的细节放进一层会呼吸的玻璃里。

## 下载

| 资产 | 大小 | 说明 |
| --- | --- | --- |
| `CoreLens-1.0.0-arm64-v8a.apk` | 约 17 MB | **推荐**；绝大多数现代 Android / HyperOS 4 手机 |
| `CoreLens-1.0.0-universal.apk` | 约 48 MB | 包含 `arm64-v8a`、`armeabi-v7a`、`x86_64` |

**SHA-256**

```text
c914918188b6188aa1bdf040e6ddfa24fc8e584f2a7327e27b6030443bfae304  CoreLens-1.0.0-arm64-v8a.apk
600164174aa884c9180420f6a743dd9c6b74972c73a4e0cd4dfa25b09788cef6  CoreLens-1.0.0-universal.apk
```

发布签名证书 SHA-256：`85:56:60:84:65:6D:30:B4:92:D4:8F:30:77:5F:53:DB:58:60:51:02:D2:C5:92:8A:85:1F:EB:E8:43:A4:F9:B2`

- 包名：`com.corelens.app` · 版本：`1.0.0`
- 最低 Android 8.0（API 26）· 目标 SDK 36
- Release 版无 `INTERNET` 权限

## 安装

1. 下载 `CoreLens-1.0.0-arm64-v8a.apk`（或 universal）。
2. 允许「安装未知应用」后安装并打开。
3. 在 SukiSU 弹窗中允许 CoreLens 的 Root 请求。
4. 若未出现弹窗：SukiSU 管理器 → 超级用户 → 允许 CoreLens，再回到应用点击「重新申请授权」。

## 本版本亮点

- **Root 门禁**：SukiSU Ultra / KernelSU 授权引导、失败原因、重试与管理器详情面板。
- **处理器**：型号、厂商、平台代号、架构；实时峰值/平均频率、整体占用与趋势线；
  逐核心频率/占用，点按核心查看最高/最低频率、调频器与 ARM CPU Part。
- **内核**：版本、编译时间、编译者、编译器、架构；可展开原始 `/proc/version`。
- **内核配置**：解析 `/proc/config.gz`（含备用路径），搜索/筛选 CONFIG 状态，点按复制。
- **Android 与设备**：HyperOS / Android / API / 安全补丁、版本号、指纹、设备型号与代号、
  Bootloader / 启动验证 / dm-verity 状态。
- **分区**：by-name 物理分区 + device-mapper 逻辑分区，文件系统/挂载点/占用/只读属性；
  基于错误计数、闪存寿命与设备状态的健康评估。
- **原始镜像备份**：保存到 `Download/CoreLens/Backups/*.img`，带空间预检、实时进度、取消、
  退出码和精确大小校验，失败/取消会清理残留文件。
- **HyperOS 4 柔光玻璃 UI**：环境色极光、真实背景模糊、棱镜边缘、流动高光、呼吸镜头、
  数值/占用环插值、错峰入场和按压反馈；自动深色模式。

## 说明

- 当前开发环境没有真机或可运行的 HyperOS 4 模拟器，因此 SukiSU 授权弹窗、真实
  `su` 命令和真实分区备份未在真机上验证。仓库通过确定性 Root 后端、输入夹具、Shell
  语法检查、53 个自动化测试和 8 组真实字体渲染的视觉预览进行验证。
- 原始备份需要与分区等大的可用空间；`userdata` / `super` 等大分区通常无法写入同一台手机。
  热备份可能包含尚未落盘的数据，应用不提供恢复功能。
- 分区健康评估受限于内核向用户态暴露的信息；「正常」仅表示未发现异常信号。

完整说明：[README](https://github.com/liezra/CoreLens/tree/v1.0.0/README.md) ·
[隐私说明](https://github.com/liezra/CoreLens/tree/v1.0.0/PRIVACY.md) ·
[更新日志](https://github.com/liezra/CoreLens/tree/v1.0.0/CHANGELOG.md) ·
[截图](https://github.com/liezra/CoreLens/tree/v1.0.0/docs/screenshots)

![CoreLens 概览](https://raw.githubusercontent.com/liezra/CoreLens/v1.0.0/docs/screenshots/01_overview.png)
