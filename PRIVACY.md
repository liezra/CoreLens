# CoreLens 隐私说明

CoreLens 是一个完全在本机运行的设备信息与内核透视工具。

## 我们不做什么

- **不联网。** Release 版 APK 不声明 `INTERNET` 权限，没有网络代码、统计 SDK、广告 SDK 或崩溃上报。
- **不收集、不上传任何数据。** 没有账号、没有云端、没有遥测。
- **不读取与功能无关的数据。** 只读取本说明中列出的系统属性、procfs/sysfs、内核配置和分区信息。

## 数据访问范围

CoreLens 通过 SukiSU Ultra（也兼容 KernelSU / APatch / Magisk）的 `su` 执行只读命令，
并对 CPU 数据优先使用应用进程内的只读文件访问（当应用无权限读取时自动回退到
`su`），访问：

- `getprop` 系统属性，包括设备型号、代号、Android/HyperOS 版本、构建指纹和启动验证状态；
- `/proc/cpuinfo`、`/proc/stat`、`/proc/version`、`/proc/mounts`、cpufreq sysfs，用于处理器与内核信息。实时 CPU 采样只在处理器页可见且应用位于前台时进行；
- `/proc/config.gz`（或 `/boot/config-*`、`/proc/config`），用于显示内核编译配置；
- `/dev/block/by-name`、`/dev/block/mapper`、`/sys/class/block`、`/sys/fs/ext4` 及挂载点，用于分区列表、占用与健康评估；
- 备份时，通过 `su` 调用 `dd` 读取所选分区的原始数据并写入 `Download/CoreLens/Backups`。

所有信息只在本机内存和界面中处理，不会离开设备。设备报告启动时读取一次；内核配置和
分区在首次打开对应页面时读取一次并缓存；实时 CPU 数据在离开处理器页或应用进入后台时停止采样。

## 备份文件

- 备份文件保存在公共下载目录 `/storage/emulated/0/Download/CoreLens/Backups/`。
- 原始分区镜像可能包含**高度敏感的数据**（例如 `persist`、`modem`、`userdata` 中的账号、密钥、通信数据等）。CoreLens 只负责生成文件，不加密、不上传，也不会自动删除。
- 卸载 CoreLens 不会删除已生成的备份文件，请自行妥善保管或删除。
- Release 版不提供恢复功能；写回分区有变砖风险，需由用户在 Recovery 或 Root 环境下自行操作。

## 权限说明

| 权限/能力 | 用途 |
| --- | --- |
| Root（由 SukiSU 管理器授权的 `su`） | 读取 CPU 实时频率、内核配置、分区表和存储健康信息，以及执行分区备份 |
| 网络 | **不申请** |
| 存储 | **不申请**；备份目标目录的创建与写入通过 Root shell 完成 |
| 位置、相机、联系人等 | **不申请** |

Root 授权由 SukiSU 管理器完全控制，可随时撤销。撤销后 CoreLens 只能停留在授权说明页，不会读取任何系统数据。

## 第三方组件

CoreLens 使用 Flutter 与 Flutter 的 `material_ui` 组件库构建，不包含第三方统计、广告或分析组件。

## 联系

如有隐私相关疑问，请在仓库的 GitHub Issues 中提出：
<https://github.com/liezra/CoreLens/issues>
