# Changelog

## [1.0.4] - 2026-12-27

### Added

- **Backed-up filter and markers** — the partition scan now lists
  `CoreLens_<partition>_<timestamp>.img` files in
  `Download/CoreLens/Backups`, counts them per partition, and exposes a
  **已备份** filter chip, a summary count and per-card backup tags. A verified
  backup immediately increments the count without leaving the page.
- **UFS / eMMC detection and storage chip health** — resolves the primary
  flash device from `by-name/userdata` (following device-mapper slaves),
  classifies it as UFS or eMMC, reads the chip model, and shows health data:
  UFS `health_descriptor` or legacy health files, eMMC `life_time` /
  `pre_eol_info`, and device state. The card displays lifespan estimates,
  pre-EOL state and an overall health badge, or an explicit “无数据” message
  when the kernel exposes nothing.
- **Normal IME for search** — enabled input suggestions on the shared search
  field. Android maps `enableSuggestions: false` to the visible-password text
  variation, which MIUI/HyperOS and other OEM keyboards can treat as a secure
  keyboard; the kernel-config and partition search fields now open the normal
  keyboard.

### Fixed

- The partition filter row now wraps instead of hiding the last chip off
  screen, keeping all five filters (including the new 已备份 option) visible.

### Tests

- 67 tests now cover the storage-chip parser, UFS/eMMC/no-data states, backup
  filename counting, the backed-up filter and card tags, the storage chip
  card, and the normal-keyboard input flags. 14 screenshots were regenerated,
  including a filtered backed-up view.

## [1.0.3] - 2026-12-26

### Fixed

- **Dock glass was too opaque** — lowered the baked light/dark capsule fill
  opacity again so the local `BackdropFilter` (24 dp) is clearly visible, while
  keeping the clean Miuix rim, selection indicator and icon geometry.
- **Dark diagonal streaks on cards** — removed the static diagonal glint
  overlay (`_GlassSheen`) from every card. The texture only used white, but
  the full-screen background gradient made its edges read as two dark diagonal
  lines, especially on the overview and processor hero cards. Cards now use a
  smooth translucent gradient plus prismatic rim only.
- **Partitions page timed out** — the root shell scan previously spawned
  roughly a thousand short-lived processes (`cat`, `sed`, `head`, `basename`,
  and one `blkid` per directory entry), which could exceed the 40 s command
  timeout on devices with many by-name/mapper entries.
  - The scan now resolves unique block devices, reads sysfs attributes with
    shell builtins, batches filesystem probing through a single bounded
    `blkid`, and wraps `df`/`blkid`/`blockdev` with a shell timeout.
  - Partition `blkid` output is parsed as an optional `@@CL:BLKID@@` section.
  - The command timeout is raised to 60 s as a safety margin.

### Tests

- 63 tests now cover batched `blkid` filesystem detection and guard against
  per-attribute subprocess spawning and unbounded df/blkid calls.

## [1.0.2] - 2026-12-26

### Fixed

- **Dock rebuilt after Miuix `GlassNavigationBar`** — 54 dp full-round glass
  capsule with a sliding selected indicator, 25 dp icons and primary-colour
  selection. The old text-less compact layout is preserved (no labels).
  The selected dot was removed, so every icon is exactly centred vertically
  and the middle icon is centred horizontally in the capsule.
- **Cleaner material** — removed the baked drop shadow, dark bottom shading,
  light "clouds" and dark inner tint from the dock texture. Page cards also
  no longer draw drop shadows. The light/dark dock assets are regenerated as
  clean translucent capsules with a light rim.
- **Smoother page switching and recents gesture** — tapping a dock tab now
  jumps directly to the destination instead of animating through every
  intermediate page. Main page cards use lightweight translucent gradients
  without runtime backdrop blur (only modal sheets and the compact dock keep
  a small local blur), significantly reducing GPU work during page swipes
  and the Android overview animation.
- **CPU sampling pauses cleanly for recents/background** — `inactive` (the
  state Android enters while opening the task switcher) now pauses sampling
  without clearing visible values or notifying listeners, so no value
  animations or panel rebuilds run during the system transition. Resuming
  restarts sampling; leaving the processor tab still clears temporary data.

### Tests

- 61 tests now include dock icon-centring geometry checks and an app-lifecycle
  test for silent CPU pause/resume.

## [1.0.1] - 2026-12-26

### Changed

- **Startup is lighter** — only the static device/kernel report is loaded at
  launch. Kernel config and partitions are scanned the first time their screen
  is opened, then cached for the session.
- **CPU is sampled only when the process tab is visible and the app is in the
  foreground**. Sampling runs every 2.5 seconds instead of 1.5 seconds, and
  `cpu0`–`cpuN` CPU time / cpufreq are read directly when the app process has
  permission; the root shell is used as a fallback.
- **The top-bar refresh button reloads only the active tab** (report,
  CPU re-seed or partition scan) instead of all sections.
- **Less motion and fewer descriptions** — the background is now static, the
  card sheen no longer animates, numeric transitions are shorter, and page
  subtitles and explanatory footers were removed. The overview keeps a static
  processor card; live values live on the processor tab.
- **More transparent glass** — lower-opacity light/dark card fills, richer
  ambient light, unified 24 dp blur with `BackdropGroup` sharing, and a static
  prismatic sheen.
- **Image-based compact dock** — the label-less five-icon dock now uses
  generated 4× frosted-glass bitmaps (`assets/images/dock_glass_*.png`) instead
  of a live glass container.

### Added

- **Direct CPU reader** (`lib/services/cpu_direct_reader.dart`) with a testable
  fallback contract, `AppSection`-aware controller state, and lazy-scan tests.
- Dock asset generator: `tool/branding/generate_dock_assets.py`.

### Tests

- 59 automated tests now cover lazy config/partition loading, CPU
  visibility/foreground gating, session caching, active-tab refresh and direct
  CPU reads with su fallback.

## [1.0.0] - 2026-12-26

### Added

- **Root gate** — automatic SukiSU Ultra / KernelSU root request at launch,
  denial guidance, manual retry, and a root-detail sheet (manager / version /
  UID). Also detects APatch, Magisk and generic `su`.
- **Processor** — model, manufacturer, platform codename, architecture, live
  peak / average frequency, overall usage, 36-point usage sparkline and
  per-core frequency / usage rows. Tap a core for max/min frequency, governor,
  online state and decoded ARM CPU Part name.
- **Kernel** — running kernel release, build date, builder, compiler string,
  architecture, build number and an expandable raw `/proc/version`.
- **Kernel config** — parses the running kernel's build-time config
  (`/proc/config.gz`, with `/boot/config-*` and `/proc/config` fallbacks),
  shows built-in / module / value / disabled entries, lets you search and
  filter, and tap any entry to copy its name.
- **Device & Android** — market name, model, device codename, SoC codename,
  HyperOS / Android version, API level, security patch, build ID, fingerprint
  and bootloader / verified-boot / dm-verity state.
- **Partitions** — enumerates `by-name` physical partitions and
  `device-mapper` logical partitions, deduplicates aliases, adds mounted dm
  devices missing from `mapper`, and shows filesystem type, mount point,
  read-only flag, usage and a best-effort health evaluation.
- **Backup** — raw `.img` backup of any partition to
  `Download/CoreLens/Backups` with free-space preflight, live progress,
  speed / elapsed time, cancellation, `dd` exit checking, exact-size
  verification and partial-file cleanup.
- **HyperOS 4-inspired Soft Light Glass UI** — ambient animated pastel light,
  backdrop-blurred glass with prismatic edges, moving specular sheen, breathing
  root-request lens, animated values, usage ring, sparkline, staggered reveals,
  press-scale feedback and automatic light/dark themes.
- **Privacy-first** — release manifest has no `INTERNET` permission; no
  analytics, ads or telemetry.
- **Tooling & docs** — parser/service/widget test suites, shell-script syntax
  tests, deterministic demo backend, visual preview tool, generated adaptive
  launcher icon, README, privacy note and MIT license.
