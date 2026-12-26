# CoreLens v1.0.3 — 透明玻璃 Dock、去暗纹与分区加载修复

这是针对真机反馈的又一次修复：降低 Dock 的白色填充、保留 24 dp 背景模糊；移除卡片上会产生黑色斜线暗纹的静态高光条；重构分区枚举脚本，解决 Root 命令执行超时、分区页加载不出来的问题。

## 下载

| 资产 | 大小 | 说明 |
| --- | --- | --- |
| `CoreLens-1.0.3-arm64-v8a.apk` | 约 17.4 MB | **推荐**；绝大多数现代 Android / HyperOS 4 手机 |
| `CoreLens-1.0.3-universal.apk` | 约 49.6 MB | 包含 `arm64-v8a`、`armeabi-v7a`、`x86_64` |

**SHA-256**

```text
fd57cfdc16049e20c70d0ae2b8a0338530905b9bc3ede77d1cf7e66002c9040f  CoreLens-1.0.3-arm64-v8a.apk
cb3d97e83a836d4913cc72be374bb491a0bf9d163671b7e63be72e9213461a46  CoreLens-1.0.3-universal.apk
```

发布签名证书 SHA-256：`85:56:60:84:65:6D:30:B4:92:D4:8F:30:77:5F:53:DB:58:60:51:02:D2:C5:92:8A:85:1F:EB:E8:43:A4:F9:B2`（与 v1.0.0 / v1.0.1 / v1.0.2 相同）。

- 包名：`com.corelens.app` · 版本：`1.0.3`（versionCode arm64=2004 / universal=4）
- 最低 Android 8.0（API 26）· 目标 SDK 36
- Release 版无 `INTERNET` 权限
- 使用同一发布证书，可直接覆盖安装旧版本

## 本版本修复

- **Dock 更透明、保留真实模糊**
  - 浅色胶囊填充不透明度从约 30–50% 降到约 13–28%，深色从约 6–18% 降到约 4–10%；背景模糊提升到 24 dp，内容从 Dock 下方经过时可以看到真实的背景模糊与透色。
  - 保留 Miuix `GlassNavigationBar` 风格的 54 dp 胶囊、24 dp 横向边距、滑动选中指示器和精确垂直居中的 25 dp 图标；仍为仅图标、无文字标签。
- **移除卡片斜线暗纹**
  - 删除了卡片上的静态斜向高光层（它虽然使用白色半透明渐变，但与全屏背景和卡片底色叠加后，会在设备页、概览页和处理器页主卡片上呈现为两条斜向暗纹）。
  - 卡片现在只保留平滑的半透明渐变与棱镜描边；同时继续不绘制投影，避免黑色下缘。
- **分区页 Root 超时修复**
  - 旧脚本的逐条目实现会为每个分区启动多次短命进程（`cat`、`sed`、`head`、`basename` 以及单独的 `blkid`），在 by-name/mapper 条目较多的设备上可能超过 40 秒并触发 Root 命令超时。
  - 新脚本：
    - 按真实设备路径去重，每个设备只读取一次；
    - 用 shell 内建 `read` 读取 sysfs 属性，不再逐项调用 `cat`；
    - `blkid` 合并为一次批量调用，并通过新增的 `@@CL:BLKID@@` 输出段合并文件系统类型；
    - 为 `df`、`blkid`、`blockdev` 增加 shell 超时保护，并为分区命令总超时提供 60 秒余量；
    - 分区解析器支持批量 `blkid` 结果，并对已挂载分区优先使用 `/proc/mounts` 的实时文件系统类型。
  - 该修复已通过 POSIX shell 语法检查、批量文件系统解析测试以及脚本结构的性能回归检查；不同机型仍要求 Root 管理器能在 60 秒内完成命令执行。

## 验证结果

- `flutter analyze`：无问题。
- **63 个自动化测试全部通过**。
- **视觉预览**：8 组预览测试通过，12 张截图已用无斜向高光条、透明模糊 Dock 的新外观重新生成。
- 两个 Release APK 均通过 `apksigner verify`，v2 签名有效；版本名 `1.0.3`、versionCode 2004/4、minSdk 26、targetSdk 36、无 `INTERNET` 权限，且均包含两张 Dock 资源。
- CPU 直接读取路径此前已在开发机 Linux 上验证；Android 厂商 SELinux 差异仍通过 `su` 回退处理。

## 安装

1. 下载 `CoreLens-1.0.3-arm64-v8a.apk`（或 universal）。
2. 允许「安装未知应用」后安装；已安装旧版本时可直接覆盖升级。
3. 在 SukiSU 弹窗中允许 CoreLens 的 Root 请求。
4. 进入「分区」页观察是否仍出现 Root 命令超时。

## 已知限制（如实说明）

- 当前环境没有 Redmi K70 或其他真机/模拟器，**无法直接复测你设备上的分区加载**；超时修复基于对旧脚本开销的定位、脚本结构测试和解析器测试。若新版本仍然超时，请提供分区页显示的错误文本或 SukiSU 管理器日志，便于继续定位。
- 当前环境同样无法实测真机上的 GPU 帧率和功耗；本轮只做材质与脚本层面的确定性优化。
- 内核未启用 `CONFIG_IKCONFIG_PROC` 且没有可读配置文件时，无法显示 CONFIG 列表。
- 分区健康评估受限于内核向用户态暴露的信息；「正常」仅表示未发现异常信号。
- 原始分区镜像可能包含高度敏感数据；应用不提供恢复功能，已挂载分区的热备份也**不保证文件系统一致性**。写回分区有变砖风险，请自行备份并确认风险。

完整说明：[README](https://github.com/liezra/CoreLens/tree/v1.0.3/README.md) ·
[隐私说明](https://github.com/liezra/CoreLens/tree/v1.0.3/PRIVACY.md) ·
[更新日志](https://github.com/liezra/CoreLens/tree/v1.0.3/CHANGELOG.md) ·
[截图](https://github.com/liezra/CoreLens/tree/v1.0.3/docs/screenshots)

![CoreLens v1.0.3 设备一览](https://raw.githubusercontent.com/liezra/CoreLens/v1.0.3/docs/screenshots/01_overview.png)
