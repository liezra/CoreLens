# Changelog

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
