# CoreLens

<p align="center">
  <img src="docs/branding/icon_master.png" width="112" alt="CoreLens icon" />
</p>

<p align="center">
  <strong>看见内核之下。</strong><br/>
  HyperOS 4「柔光玻璃 / 高级材质」风格的 Android 处理器、内核、设备与分区透视工具。
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50.4-02569B?logo=flutter&amp;logoColor=white" />
  <img alt="Android" src="https://img.shields.io/badge/Android-8.0%2B%20(API%2026%2B)-3DDC84?logo=android&amp;logoColor=white" />
  <img alt="Root" src="https://img.shields.io/badge/Root-SukiSU%20Ultra-6B8CFF" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-blue" />
</p>

> **CoreLens** — See beneath the glass. A Flutter/Android device, kernel and
> partition lens with a HyperOS 4 *Soft Light Glass* inspired UI, unlocked with
> SukiSU / KernelSU root.

> 所有截图均为 Flutter 界面在确定性演示数据（`FakeRootBackend`）上的真实渲染，
> 不是真机抓图；设备信息为演示数据，不代表任何实际设备。

<p align="center">
  <img src="docs/screenshots/01_overview.png" width="300" alt="CoreLens 概览" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/10_overview_dark.png" width="300" alt="CoreLens 深色模式" />
</p>

---

## 功能一览

| 模块 | 内容 |
| --- | --- |
| **Root 授权（SukiSU）** | 启动后自动调用 `su` 向 SukiSU Ultra 申请授权；显示等待指引，被拒绝/超时时提供原因和重新申请按钮；授权后显示管理器、版本与 UID 0。识别 SukiSU Ultra（`com.sukisu.ultra`）、KernelSU、APatch、Magisk 与通用 `su`。 |
| **处理器** | SoC 型号、厂商、平台代号、指令集/ABI、核心数；概览页只显示静态规格，**点按处理器卡片进入「处理器」页**后才会开始实时采样（仅在该标签页可见且应用位于前台时运行，约 2.5 秒/次）：实时峰值/平均频率、整体占用与 36 点占用趋势。每个核心显示在线状态、实时频率、占用率与使用条，**点按单个核心**可查看最高/最低频率、当前调频器（governor）、在线状态及解码后的 ARM CPU Part 型号。 |
| **内核** | 运行中内核版本、架构、构建号、编译时间、编译者、完整编译器字符串；可展开查看原始 `/proc/version`。 |
| **内核编译配置** | 首次进入配置搜索时读取一次并缓存。解析 `/proc/config.gz`（并尝试 `/boot/config-*`、`/proc/config`），显示编译时 CONFIG 的「内置 / 模块 / 已设置 / 未启用」状态；支持实时搜索与「全部 / 已启用 / 未启用」筛选，点按配置项复制名称。 |
| **Android 与设备** | Android 版本、API 级别、安全补丁、HyperOS 版本号（如 `HyperOS 4.0 · OS4.0.100.1.XFRCNXM`）、构建指纹；设备市场名称、型号、设备代号、平台代号、品牌、制造商、产品名称、硬件平台。 |
| **启动与安全** | `ro.boot.verifiedbootstate`、Bootloader 锁定状态、`vbmeta.device_state`、`dm-verity` 模式。 |
| **分区** | 首次进入分区标签页时扫描一次并缓存。枚举 `by-name` 物理分区与 `device-mapper` 逻辑分区；按真实设备节点去重并优先使用 mapper 名称；补充已挂载但不在 mapper 中的 dm 设备；显示文件系统、物理/逻辑、挂载点、大小、已用/可用、只读属性、挂载选项与设备节点。扫描 `Download/CoreLens/Backups` 中的备份镜像，提供「已备份」筛选与卡片标签。 |
| **分区健康** | 综合文件系统错误计数（ext4 `errors_count`）、eMMC `life_time` / `pre_eol_info`、存储控制器健康与状态属性（内核暴露时）以及挂载/只读信息，给出「正常 / 注意 / 异常」与说明。 |
| **存储芯片** | 从 `by-name/userdata` 解析主存储设备（包括 device-mapper slave 链），按 `mmcblk*` → eMMC、`sd*` → UFS 判断类型，并用 `mmc_host` / `ufshcd` 属性兜底。显示芯片型号、UFS/eMMC 类型与健康徽标，以及内核暴露的寿命估算（UFS `health_descriptor` / legacy health、eMMC `life_time`）、EOL 和设备状态；未暴露时明确显示「无数据」。 |
| **分区备份** | 点按任意分区，底部面板显示详情与「开始备份」；通过 `su` + `dd` 将整个分区备份为原始 `.img` 到 `Download/CoreLens/Backups/`。包含剩余空间预检（额外预留 32 MB）、实时进度/速度/耗时、取消、`dd` 退出码检查、精确大小校验、失败/取消时清理不完整文件。备份成功后立即更新该分区的「已备份」标记与数量。 |
| **HyperOS 4 柔光玻璃 UI** | 静态柔光极光、低不透明度半透明渐变卡片、棱镜色渐变描边；主界面卡片不再使用实时模糊、投影或斜向高光条，仅弹窗与 Dock 保留局部模糊。底部是 Miuix `GlassNavigationBar` 风格的 54 dp 透明玻璃胶囊 Dock：左右 24 dp 边距、滑动选中指示器、25 dp 图标，保留仅图标无文字标签的紧凑布局；胶囊使用较低的填充不透明度与真实背景模糊。Root 申请页保留镜头动画；数值、占用环和趋势线有短促平滑过渡，错峰入场和按压缩放反馈保留。自动跟随系统深色模式。 |
| **隐私** | Release APK **没有 `INTERNET` 权限**，无统计、广告、崩溃上报或网络代码；不申请存储权限，所有数据只在本机处理。CPU 采样优先由应用进程直接读取 procfs/sysfs，其余系统读取与备份写入通过本机 Root shell 完成。 |

## 截图

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/00_requesting.png" width="220" alt="Root 授权" /><br/><sub>启动时向 SukiSU 申请 Root 授权</sub></td>
    <td align="center"><img src="docs/screenshots/02_cpu.png" width="220" alt="处理器实时脉冲" /><br/><sub>处理器：高频与整体占用脉冲</sub></td>
    <td align="center"><img src="docs/screenshots/03_cpu_cores.png" width="220" alt="各核心" /><br/><sub>每个核心的频率与占用</sub></td>
    <td align="center"><img src="docs/screenshots/05_kernel_config.png" width="220" alt="内核配置搜索" /><br/><sub>内核 CONFIG 搜索</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/04_kernel.png" width="220" alt="内核" /><br/><sub>内核版本 / 编译信息</sub></td>
    <td align="center"><img src="docs/screenshots/06_device.png" width="220" alt="设备" /><br/><sub>设备型号、代号与系统</sub></td>
    <td align="center"><img src="docs/screenshots/07_partitions.png" width="220" alt="分区" /><br/><sub>全部分区、存储芯片与已备份筛选</sub></td>
    <td align="center"><img src="docs/screenshots/08_partition_sheet.png" width="220" alt="分区详情" /><br/><sub>分区详情、健康评估与备份</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/09_partition_backup.png" width="220" alt="备份完成" /><br/><sub>备份完成并通过大小校验</sub></td>
    <td align="center"><img src="docs/screenshots/11_cpu_dark.png" width="220" alt="深色模式" /><br/><sub>深色模式下的核心列表</sub></td>
    <td align="center" colspan="2"></td>
  </tr>
</table>

更多截图（包含 `06b_device_details.png`、`07b_partitions_backed_up.png` 等）位于
[`docs/screenshots`](docs/screenshots)。

所有主界面截图底部都可见新的 Miuix 风格 Dock：54 dp 玻璃胶囊、无文字标签，
选中项由滑动胶囊指示器和主题色图标标记（旧版的底部圆点已移除）。

## 下载

前往 **[GitHub Releases](https://github.com/liezra/CoreLens/releases/latest)** 下载：

| 资产 | 适用设备 |
| --- | --- |
| `CoreLens-1.0.4-arm64-v8a.apk` | **推荐**。绝大多数 HyperOS 4 / 现代 Android 手机（`arm64-v8a`），体积更小。 |
| `CoreLens-1.0.4-universal.apk` | 同时包含 `arm64-v8a`、`armeabi-v7a`、`x86_64`，兼容性最好。 |

**v1.0.4 SHA-256**

```text
90cc2a9986d0e086c0c6ae5c508ec813d9fac49ee0e8eccbdf760c66dbae04f6  CoreLens-1.0.4-arm64-v8a.apk
a75019a1d1bf02d582cb0bcfa6e63f770a4ebe5da5b2eab80052d330f540e865  CoreLens-1.0.4-universal.apk
```

发布签名证书 SHA-256：`85:56:60:84:65:6D:30:B4:92:D4:8F:30:77:5F:53:DB:58:60:51:02:D2:C5:92:8A:85:1F:EB:E8:43:A4:F9:B2`。
APK 使用发布密钥签名；仓库不包含该密钥。

### 安装与首次授权

1. 下载 APK 并允许文件管理器「安装未知应用」。
2. 安装并打开 **CoreLens**。
3. 启动后会立即弹出 **SukiSU** 的 Root 授权请求，请选择「允许」。稍等几秒，设备信息会填充到界面。
4. 若没有看到弹窗：打开 **SukiSU 管理器 → 超级用户**，允许 CoreLens，然后回到 CoreLens 点击「重新申请授权」。
5. 启动后只读取设备与内核静态信息；进入「处理器」页后开始实时采样，约 0.3 秒内出数，之后约每 2.5 秒更新一次。
6. 内核配置与分区在首次打开时各自扫描一次并缓存；右上角刷新按钮只重新读取当前标签页。

**系统要求：** Android 8.0+（API 26+），已通过 SukiSU Ultra（主要适配目标）、KernelSU、APatch 或 Magisk 获得可用的 `su`。没有 Root 的设备只能停留在授权说明页。

## 使用说明

### 处理器
- 底部导航选择「处理器」。顶部卡片展示 SoC、代号和指令集。
- 「实时脉冲」卡片显示整体占用环、最高活动核心频率、平均频率、在线核心数与占用趋势。
- 「各核心」列表按核心编号排序；点按任意核心打开详情底部面板，查看最高/最低频率、调频器、在线状态和 CPU Part。
- CPU Part 名称来自 Linux 内核 `arch/arm64/include/asm/cputype.h` 的 ARM MIDR 表；未识别的 part（例如部分厂商自定义核心）会保留十六进制编号并尽量显示厂商。
- 实时采样只在「处理器」页可见且应用处于前台时运行；离开该页或切到后台会停止。进入最近任务/后台时只静默暂停并保留画面上的最后读数，避免系统过渡动画期间重建界面；返回时重新采样。采样优先直接读取 `/proc/stat` 与 cpufreq sysfs，SELinux 拒绝时自动回退到 `su`。

### 内核与 config
- 底部导航选择「内核」。顶部卡片显示版本，向下滚动可见「编译信息」与原始 `/proc/version`（可展开）。
- 在「编译信息」下方点击「搜索内核编译配置…」进入全屏配置页；首次进入时读取配置，之后本次会话内复用缓存。输入关键词（如 `SUSFS`、`KSU`、`BPF`）即可实时过滤。
- 内核配置与分区搜索框均使用普通输入法键盘（启用输入建议，不设置密码输入类型），避免部分 HyperOS / OEM 键盘把搜索框误判为安全键盘。
- 配置来源：优先 `/proc/config.gz`；若内核未启用 `CONFIG_IKCONFIG_PROC` 而不可用，会明确提示，并尝试 `/boot/config-*` 与 `/proc/config`。
- 点按任意配置行可复制 `CONFIG_*` 名称。

### 分区与备份
- 底部导航选择「分区」；首次进入时扫描分区并缓存。可按名称、文件系统、挂载点搜索，并按「全部 / 已挂载 / 已备份 / 物理 / 逻辑」筛选。
- 页面顶部显示存储芯片卡片：UFS/eMMC 类型判断、芯片型号、健康状态，以及内核暴露的寿命估算、EOL 与设备状态。
- 点按分区卡片打开底部面板，查看占用、健康评估、文件系统、类型、设备节点、挂载选项等。
- 「开始备份」会检查剩余空间并写入：
  `/storage/emulated/0/Download/CoreLens/Backups/CoreLens_<分区名>_<时间戳>.img`
- 备份过程可取消；完成后会校验镜像字节数与分区大小一致，并显示保存路径。该分区会立即显示「已备份」标记；切换标签页不会丢失，重新扫描会以备份目录中的实际文件为准。
- **大分区需要同等可用空间**：例如 238 GB 的 `userdata` 需要约 238 GB + 32 MB 的空闲空间，通常无法写回同一台手机；`super` 等大分区也可能如此。此时应用会拒绝开始并说明所需空间。请改用外部存储/电脑方案或先清理空间。
- 已挂载分区属于**热备份**，镜像可能包含尚未落盘的数据；应用只负责生成原始镜像，**不提供恢复功能**，写回需在 Recovery 或 Root 下自行完成。
- 健康评估是尽力而为：许多内核不向用户态暴露 SMART/寿命信息；「正常」只表示在可观察信号中未发现异常，不等同于厂商诊断结论。

## 性能与采样策略

- **启动只读取静态报告**：设备、内核与处理器型号等信息读取一次；内核配置与分区不会在后台启动。
- **懒加载并缓存**：内核配置在首次进入配置搜索时扫描，分区在首次进入分区页时扫描；之后在本次会话内复用，切换标签页不会重扫。失败或配置不可用时可使用页面内重试。
- **按可见性采样 CPU**：只有「处理器」页可见且应用处于前台时才启动采样；离开标签页会停止并清空临时历史，切到后台或最近任务时静默停止、保留最后画面，不触发数值动画或面板重建。采样间隔为 2.5 秒，优先直接读取 procfs/sysfs，无权限时才回退到 `su`。
- **顶部刷新只作用于当前页**：概览/内核/设备重读静态报告，处理器页重新开始采样，分区页重新扫描分区。
- **切换标签直接跳转**：点按 Dock 时直接跳到目标页，不再动画经过中间的每一个标签页。
- **分区扫描更轻**：枚举设备节点时去重，sysfs 属性改用 shell 内建 `read` 读取，`blkid` 合并为一次批量调用，并为 `df`/`blkid`/`blockdev` 加上 shell 超时；分区命令总超时提高为 60 秒。
- **静态背景与轻量材质**：移除了持续运行的极光动画、卡片的斜向高光带、卡片投影和页面卡片的实时背景模糊；只有弹窗与 Dock 保留局部模糊，大幅减少翻页和进入最近任务时的 GPU 工作量。
- **更短的过渡**：数值、占用环与占用条动画缩短到约 0.3–0.4 秒，避免长时间重绘。

## 设计说明

CoreLens 的视觉方向参考 HyperOS 4 的「柔光玻璃」语言：

- **环境光晕**：静态的蓝、紫、桃、薄荷色光斑位于所有内容之下，作为半透明卡片的背景色来源。
- **柔光玻璃材质**：更低不透明度的半透明渐变填充和带棱镜色边缘的 1 px 渐变描边；取消了黑色投影、涂抹感以及会产生暗纹的斜向高光条，主界面卡片不再进行实时背景模糊。
- **层次**：异形圆角、大卡片与列表卡片不同的填充浓度。弹窗的玻璃面板和 Dock 各自只保留一个局部模糊层。
- **Miuix 风格 Dock**：底部悬浮栏是响应式的 54 dp 全圆角玻璃胶囊（左右 24 dp 边距，最大 400 dp），使用 `tool/branding/generate_dock_assets.py` 生成的浅色/深色 4× 透明玻璃图片，并叠加一层 24 dp 的局部背景模糊。选中指示器是胶囊内 48 dp 高的滑动圆角块；图标使用 25 dp 尺寸并精确垂直居中。Dock 保留仅图标、无文字标签的紧凑设计，选中项使用主题色图标（旧的底部圆点已移除）。
- **克制的动效**：Root 申请页保留呼吸/旋转镜头、数值数字平滑滚动、占用环与趋势线插值、错峰入场、按压缩放和触感反馈；标签切换直接跳转；同时尊重系统「减少动画」。
- **自动深色模式**：跟随系统切换，独立设计暗色环境光和深色玻璃。

> CoreLens 与小米 / HyperOS 官方无隶属关系。这里没有使用 HyperOS 的私有材质 API 或系统资源；「柔光玻璃」视觉是用 Flutter 自行实现的风格化近似，并非系统原生「高级材质」的逐像素复刻。

## 隐私与安全

- Release APK 不声明 `INTERNET` 权限；没有分析/广告/遥测依赖，也不发起任何网络请求。
- 静态报告、内核配置、分区与备份通过本机 `su` 执行只读命令；CPU 实时采样优先由应用进程直接读取 `/proc/stat` 与 cpufreq sysfs，无法读取时回退到 `su`。备份通过 `su` 调用 `dd` 写入 Downloads 目录。
- 原始分区镜像可能包含**高度敏感数据**（账号、密钥、通信内容、调制解调器数据等），且卸载应用不会删除这些文件。请自行加密、转移或删除。
- 解锁 Bootloader、刷入自定义内核和使用 Root 均存在风险；对分区执行写回操作可能导致设备无法启动。请先备份重要数据并确认自己了解相关风险。
- 完整说明见 [PRIVACY.md](PRIVACY.md)。

## 从源码构建

### 环境

- Flutter **3.50.4 stable**（Dart 3.14.4）
- JDK 17
- Android SDK Platform 36、Build-Tools 35/36（Flutter Gradle 模板要求）
- 本工程使用 Gradle 9.5.0、Android Gradle Plugin 9.3.1（由 Flutter 3.50.4 模板生成）

```bash
git clone https://github.com/liezra/CoreLens.git
cd CoreLens
flutter pub get
flutter test
flutter build apk --release
```

产物位于 `build/app/outputs/flutter-apk/app-release.apk`。

按 ABI 拆分的 APK：

```bash
flutter build apk --release --split-per-abi
# build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
# build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk
# build/app/outputs/flutter-apk/app-x86_64-release.apk
```

### Release 签名（可选）

仓库不包含签名密钥。默认情况下，如果没有配置签名，Gradle 会退回调试签名（仅便于本地构建/安装，不建议用于对外分发）。

```bash
# 1) 生成自己的密钥（示例，请替换为你自己的口令并妥善保存）
keytool -genkeypair -v -keystore android/app/corelens-release.jks \
  -alias corelens -keyalg RSA -keysize 4096 -validity 10000

# 2) 配置签名
cp android/key.properties.example android/key.properties
# 编辑 android/key.properties：storePassword、keyPassword、storeFile
```

`android/key.properties` 与 `*.jks` 已被 `.gitignore` 忽略，切勿提交。

### 特殊环境说明

- 本工程的 `android/settings.gradle.kts` 使用官方 Google Maven 镜像
  `https://dl.google.com/dl/android/maven2/`，并显式用 UTF-8 读取
  `local.properties`，以兼容中文项目/SDK 路径。
- 若在非 ASCII 路径下构建时 Flutter 自带 Gradle 插件报路径乱码，属于 Flutter
  工具链问题；将项目或 SDK 移到纯 ASCII 路径通常可解决。

## 验证与测试

本仓库包含 **67 个自动化测试**（全部通过）以及一套视觉预览生成工具：

- **解析器与数据测试**：CPU `/proc/stat` 采样合并与离线核心、内核 config
  解析/搜索/不可用状态、系统属性/CPUINFO/内核版本解析、分区列表/健康评估/
  重复项/合成 dm 设备、批量 `blkid` 文件系统类型合并、UFS/eMMC 存储芯片与
  健康数据解析、备份文件名计数、格式化与 CPU Part 映射。
- **Shell 脚本语法测试**：Root 授权、系统信息、CPU 采样、内核配置、分区枚举
  与备份取消脚本均用 `sh -n` 校验；分区扫描还检查批量 `blkid`、shell 内建读取
  和外部命令超时约束，避免恢复为逐分区启动大量子进程，并校验存储芯片探测
  与备份目录清单输出。
- **服务测试**：Root 后端、AppController 授权/拒绝重试/刷新、懒加载与一次性
  缓存、CPU 仅处理器页/前台采样、离开页面与后台静默暂停（保留最后读数）、
  当前页刷新、直接 CPU 读取优先与 `su` 回退、备份空间检查、成功/取消/失败、
  大小不一致校验、清理不完整镜像、`dd` 退出码处理、备份计数与已备份状态更新。
- **Widget 测试**：启动授权流程、Root 信息面板、五个标签页、静态概览处理器卡、
  进入处理器页后才启动采样、内核 config 首次打开加载与搜索/筛选、核心详情、
  分区首次扫描/搜索/筛选、存储芯片卡片与「已备份」筛选/标签、搜索框的普通
  键盘输入属性、完整的分区备份流程、Dock 图标的居中几何检查，
  以及最近任务/后台进入时的 CPU 静默暂停与恢复；并在 390 × 844 逻辑视口、
  无界面测试字体下检查溢出。
- **视觉预览**：`tool/screenshots/screenshot_test.dart` 使用 Noto Sans SC /
  Noto Sans Mono / Material Icons 字体和演示数据生成 `docs/screenshots/*.png`
  （8 组预览、14 张截图）。
  参见 [tool/screenshots/README.md](tool/screenshots/README.md)。

```bash
flutter analyze
flutter test
# 可选：重新生成文档截图（需要字体，见 tool/screenshots/README.md）
flutter test tool/screenshots/screenshot_test.dart
# 可选：重新生成 Dock 玻璃图片（需要 Pillow）
python3 tool/branding/generate_dock_assets.py
```

### 已知限制（如实说明）

- 当前开发环境没有可直接运行的 HyperOS 4 真机/模拟器，因此 **SukiSU 授权弹窗、
  真实 `su` 调用、内核 sysfs 差异、UFS/eMMC 芯片探测、普通键盘切换和实际分区
  备份未在真机上验证**。这些路径通过确定性 Fake 后端、解析器夹具与 Shell 语法
  检查覆盖；不同设备的内核、SELinux 策略和 Root 管理器版本可能需要小幅适配。
- 内核未启用 `CONFIG_IKCONFIG_PROC` 且没有可读配置文件时，无法显示 CONFIG 列表；
  应用会明确提示而不是伪造数据。
- 存储芯片类型依赖标准 sysfs 路径（`/sys/class/block`、`mmc_host`、
  `ufshcd`、`health_descriptor` 等）；厂商改动这些路径时可能显示「未知」或
  「无数据」，此时应用不会猜测健康结论。
- 健康状态依赖内核暴露的错误计数/闪存寿命/存储健康属性；UFS 与部分 eMMC 设备
  可能只暴露很少信息。
- 分区热备份不保证文件系统一致性；应用不提供恢复功能。
- CPU 直接读取路径在开发机的 Linux `/proc/stat` 与 sysfs 上验证通过；不同 Android
  厂商的 SELinux 策略可能直接拒绝应用进程读取，此时会自动回退 `su`。真机上的
  功耗与帧率改进尚未实测。
- 仅支持竖屏。

## 项目结构

```text
lib/
  main.dart                 应用入口、竖屏锁定与 edge-to-edge
  app.dart                  MaterialApp、主题与控制器注入
  theme.dart                柔光玻璃调色板、字体层级、明暗主题
  core/                     格式化、CPU 核心名称映射、应用信息
  models/                   系统报告、CPU 采样、内核配置、分区、存储芯片等不可变模型
  services/
    root_backend.dart       su 授权请求、命令执行、进程抽象
    shell_commands.dart     只读 Shell 脚本与备份终止脚本
    system_report_parser.dart
    cpu_parsers.dart / cpu_monitor.dart
    cpu_direct_reader.dart  直接读取 /proc/stat 与 cpufreq（失败回退 su）
    kernel_config_parser.dart
    partition_parser.dart   by-name/mapper 合并、挂载/df 解析、健康评估
    backup_service.dart     空间预检、dd 备份、进度/取消/校验
    app_controller.dart     授权流程、按区段懒加载与 CPU 可见性控制
  ui/
    pages/                  授权门、主壳层、概览、处理器、内核、配置、设备、分区
    widgets/                玻璃卡片、静态极光背景、动画控件、搜索框、按钮等
test/                       单元/服务/Widget 测试与测试夹具、Fake 后端
tool/
  branding/generate_icons.py  图标与自适应图标层生成（Pillow）
  branding/generate_dock_assets.py  Dock 浅/深色玻璃图片生成（Pillow）
  screenshots/                 视觉预览与文档截图生成
assets/images/               Dock 玻璃图片资源（4× 分辨率）
android/                    Android 工程（Kotlin DSL、资源、签名示例）
docs/                       截图与品牌资源
```

## 许可

[MIT](LICENSE) © 2026 liezra

## 致谢

- [Flutter](https://flutter.dev/) 与 Flutter `material_ui` 组件库
- [SukiSU Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra) / KernelSU
- Linux 内核 ARM64 `cputype.h` 的 CPU Part 命名表
- [Noto Sans SC / Noto Sans Mono](https://fonts.google.com/noto)（仅用于视觉预览）
- HyperOS 4「柔光玻璃」材质带来的视觉灵感（本项目与小米无隶属关系）
