enum RootPhase { requesting, granted, denied }

/// Result of asking the root manager (SukiSU Ultra / KernelSU / etc.) for
/// `uid=0`.
class RootGrant {
  final bool granted;
  final String manager;
  final String? version;
  final String? message;
  final int uid;

  const RootGrant.granted({
    this.manager = 'Root (su)',
    this.version,
    this.uid = 0,
  })  : granted = true,
        message = null;

  const RootGrant.denied(this.message)
      : granted = false,
        manager = '',
        version = null,
        uid = -1;
}
