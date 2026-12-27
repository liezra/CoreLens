# CoreLens v1.0.4 — 已备份筛选、UFS/eMMC 与存储芯片健康、普通键盘搜索

这是针对真机使用反馈的功能更新：分区页新增「已备份」筛选与备份次数标记；新增 UFS/eMMC 类型判断与存储芯片健康卡片；修复搜索框被部分 OEM 键盘当作安全键盘的问题。

## 下载

| 资产 | 大小 | 说明 |
| --- | --- | --- |
| `CoreLens-1.0.4-arm64-v8a.apk` | 约 17.4 MB | **推荐**；绝大多数现代 Android / HyperOS 4 手机 |
| `CoreLens-1.0.4-universal.apk` | 约 49.6 MB | 包含 `arm64-v8a`、`armeabi-v7a`、`x86_64` |

**SHA-256**

```text
90cc2a9986d0e086c0c6ae5c508ec813d9fac49ee0e8eccbdf760c66dbae04f6  CoreLens-1.0.4-arm64-v8a.apk
a75019a1d1bf02d582cb0bcfa6e63f770a4ebe5da5b2eab80052d330f540e865  CoreLens-1.0.4-universal.apk
```

发布签名证书 SHA-256：`85:56:60:84:65:6D:30:B4:92:D4:8F:30:77:5F:53:DB:58:60:51:02:D2:C5:92:8A:85:1F:EB:E8:43:A4:F9:B2`（与 v1.0.0 / v1.0.1 / v1.0.2 / v1.0.3 相同）。

- 包名：`com.corelens.app` · 版本：`1.0.4`（versionCode arm64=2005 / universal=5）
- 最低 Android 8.0（API 26）· 目标 SDK 36
- Release 版无 `INTERNET` 权限
- 使用同一发布证书，可直接覆盖安装旧版本

## 本版本更新

- **已备份分区筛选与标记**
  - 分区扫描会读取 `/storage/emulated/0/Download/CoreLens/Backups/` 中的 `CoreLens_<分区名>_<时间戳>.img`，按分区统计备份次数。
  - 筛选栏新增「已备份」选项，概览卡显示已备份分区数量；每个分区卡片新增绿色「已备份 ×N」标签。
  - 备份流程通过大小校验后立即更新计数，无需重新扫描；重新扫描/顶部刷新会以磁盘上的实际镜像文件为准。
  - 分区筛选由横向滚动改为自动换行，五个筛选项（含「已备份」）都能直接看到。
- **UFS / eMMC 类型判断**
  - 从 `by-name/userdata` 解析主存储的物理设备，能沿 `device-mapper` slave 链找到底层 `mmcblk*` / `sd*`，再判断为 eMMC 或 UFS；找不到时用 `mmc_host`、`ufshcd` 等 sysfs 属性兜底。
  - 读取 UFS 芯片型号（`/sys/class/block/sdX/device/model`）或 eMMC 名称（`device/name`）。
- **存储芯片健康卡片**
  - 分区页新增存储芯片卡，显示类型（UFS / eMMC）、芯片型号与「正常 / 注意 / 异常」健康徽标。
  - UFS 优先读取 `health_descriptor` 的 `life_time_estimation_a/b` 与 `eol_info`，并兼容旧内核的多行 `health` 文件；eMMC 读取 `life_time`、`pre_eol_info`，另读取控制器 `state`。
  - 展示寿命估算 A/B、EOL（寿命耗尽预警）与设备状态；若内核未暴露相关数据，会明确显示「无数据」和原因，而不是误报「正常」。
- **搜索框改用普通键盘**
  - 根因是 Flutter 在 `enableSuggestions: false` 时会把 Android 输入类型设为可见密码变体（`TYPE_TEXT_VARIATION_VISIBLE_PASSWORD`），部分 MIUI/HyperOS 或其他 OEM 输入法会将其识别为隐私/安全键盘。
  - 共享搜索框现已启用输入建议，内核配置搜索与分区搜索都会调用普通输入法键盘；仍不启用自动纠错，避免搜索分区名时被改写。

## 验证结果

- `flutter analyze`：无问题。
- **67 个自动化测试全部通过**（新增存储芯片解析、备份计数、已备份筛选/标签、普通键盘输入属性等测试）。
- **视觉预览**：8 组预览测试通过，14 张截图已重新生成，其中包括筛选后的已备份视图（`07b_partitions_backed_up.png`）。
- 两个 Release APK 均通过 `apksigner verify`，版本名 `1.0.4`、versionCode 2005/5、minSdk 26、targetSdk 36、无 `INTERNET` 权限；签名证书与前几个版本一致。
- 分区扫描脚本继续通过 POSIX `sh -n` 检查，并新增对 `@@CL:STORAGE@@`、`@@CL:BACKUPS@@` 输出段的回归检查。

## 安装

1. 下载 `CoreLens-1.0.4-arm64-v8a.apk`（或 universal）。
2. 允许「安装未知应用」后安装；已安装旧版本时可直接覆盖升级。
3. 在 SukiSU 弹窗中允许 CoreLens 的 Root 请求。
4. 打开「分区」页查看顶部的存储芯片卡、筛选栏中的「已备份」，以及搜索框弹出的普通键盘。

## 已知限制（如实说明）

- 当前环境没有真机或模拟器，**无法在真实设备上复测 UFS/eMMC 识别、健康数据路径与普通键盘切换**。实现依据 Linux UFS/eMMC sysfs 接口与 Flutter Android 输入类型映射，并通过夹具、解析器和 Widget 测试覆盖；不同厂商可能改动 sysfs 路径或输入法行为。
- UFS 健康数据依赖 `health_descriptor` 目录或旧内核 `health` 文件；部分内核可能完全不暴露这些属性，此时卡片会显示「无数据」。
- UFS/eMMC 判断与健康数据主要来自 sysfs 文本，不等同于厂商诊断工具或 SMART 结论。
- 若此前使用的备份文件名被手动修改成其他格式，将不会被计入已备份数量；应用只识别自身生成的 `CoreLens_<分区>_<时间戳>.img`。
- 分区热备份不保证文件系统一致性；应用不提供恢复功能。原始分区镜像可能包含高度敏感数据，写回分区有变砖风险，请自行备份并确认风险。

完整说明：[README](https://github.com/liezra/CoreLens/tree/v1.0.4/README.md) ·
[隐私说明](https://github.com/liezra/CoreLens/tree/v1.0.4/PRIVACY.md) ·
[更新日志](https://github.com/liezra/CoreLens/tree/v1.0.4/CHANGELOG.md) ·
[截图](https://github.com/liezra/CoreLens/tree/v1.0.4/docs/screenshots)

![CoreLens v1.0.4 分区页与已备份筛选](https://raw.githubusercontent.com/liezra/CoreLens/v1.0.4/docs/screenshots/07b_partitions_backed_up.png)
