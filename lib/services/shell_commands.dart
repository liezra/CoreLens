/// Root shell programs used by CoreLens. Every script is POSIX `sh` and always
/// ends with `exit 0` unless it is the root-grant probe. Scripts take no
/// arguments, which keeps them safe from shell injection.
class ShellCommands {
  ShellCommands._();

  /// Public Downloads folder shared with [BackupService.destinationDir].
  static const String backupDirectory =
      '/storage/emulated/0/Download/CoreLens/Backups';

  static const String rootGrant = r'''
if [ "$(id -u)" != "0" ]; then
  echo "uid=$(id -u)"
  exit 1
fi
echo "uid=0"
label=""
ver=""
if [ -d /data/adb/ksu ]; then
  label="KernelSU / SukiSU"
  if command -v pm >/dev/null 2>&1 && pm path com.sukisu.ultra >/dev/null 2>&1; then
    label="SukiSU Ultra"
  fi
  if [ -x /data/adb/ksu/bin/ksud ]; then
    ver="$(/data/adb/ksu/bin/ksud -V 2>/dev/null | head -n 1)"
  fi
  if [ -n "$ver" ] && echo "$ver" | grep -qi "sukisu"; then
    label="SukiSU Ultra"
  fi
  if [ -z "$ver" ] && command -v dumpsys >/dev/null 2>&1; then
    ver="$(dumpsys package com.sukisu.ultra 2>/dev/null | sed -n "s/.*versionName=//p" | head -n 1)"
  fi
  if [ -z "$ver" ] && [ -r /data/adb/ksu/version ]; then
    ver="$(head -n 1 /data/adb/ksu/version 2>/dev/null)"
  fi
elif [ -d /data/adb/ap ]; then
  label="APatch"
  if [ -r /data/adb/ap/version ]; then
    ver="$(head -n 1 /data/adb/ap/version 2>/dev/null)"
  fi
elif [ -d /data/adb/magisk ]; then
  label="Magisk"
  if [ -r /data/adb/magisk/util_functions.sh ]; then
    ver="$(grep -m 1 "^MAGISK_VER=" /data/adb/magisk/util_functions.sh 2>/dev/null | cut -d= -f2 | tr -d "\"")"
  fi
fi
[ -z "$label" ] && label="Root (su)"
echo "mgr=$label"
echo "ver=$ver"
exit 0
''';

  static const String systemReport = r'''
echo '@@CL:PROPS@@'
for k in ro.product.manufacturer ro.product.brand ro.product.model ro.product.marketname ro.product.device ro.product.name ro.product.board ro.board.platform ro.hardware ro.boot.hardware ro.soc.model ro.soc.manufacturer ro.product.cpu.abi ro.product.cpu.abilist ro.build.version.release ro.build.version.release_or_codename ro.build.version.sdk ro.build.version.security_patch ro.build.id ro.build.display.id ro.build.version.incremental ro.build.fingerprint ro.mi.os.version.name ro.mi.os.version.code ro.mi.os.version.incremental ro.mi.os.bigversion ro.mi.os.smallversion ro.miui.ui.version.name ro.miui.ui.version.code ro.boot.verifiedbootstate ro.boot.flash.locked ro.boot.vbmeta.device_state ro.boot.veritymode; do
  printf '%s=%s\n' "$k" "$(getprop "$k" 2>/dev/null)"
done
echo '@@CL:CPUINFO@@'
cat /proc/cpuinfo 2>/dev/null
echo ''
echo '@@CL:UNAME_S@@'
uname -s 2>/dev/null
echo '@@CL:UNAME_R@@'
uname -r 2>/dev/null
echo '@@CL:UNAME_V@@'
uname -v 2>/dev/null
echo '@@CL:UNAME_M@@'
uname -m 2>/dev/null
echo '@@CL:VERSION@@'
cat /proc/version 2>/dev/null
echo ''
echo '@@CL:SOC@@'
for f in /sys/devices/soc0/machine /sys/devices/soc0/family /sys/devices/soc0/soc_id /sys/firmware/devicetree/base/model; do
  if [ -r "$f" ]; then
    printf '%s=' "$f"
    tr -d '\000' < "$f" 2>/dev/null
    echo
  fi
done
echo '@@CL:CORES@@'
for d in /sys/devices/system/cpu/cpu[0-9]*; do
  [ -d "$d" ] || continue
  n=${d##*cpu}
  minf=$(cat "$d/cpufreq/cpuinfo_min_freq" 2>/dev/null)
  maxf=$(cat "$d/cpufreq/cpuinfo_max_freq" 2>/dev/null)
  gov=$(cat "$d/cpufreq/scaling_governor" 2>/dev/null)
  printf 'CORE|%s|%s|%s|%s\n' "$n" "${minf:-0}" "${maxf:-0}" "$gov"
done
echo '@@CL:END@@'
exit 0
''';

  static const String cpuSample = r'''
cat /proc/stat 2>/dev/null
echo '@@CL:CPU_FREQ@@'
for d in /sys/devices/system/cpu/cpu[0-9]*; do
  [ -d "$d" ] || continue
  n=${d##*cpu}
  on=$(cat "$d/online" 2>/dev/null)
  [ -z "$on" ] && on=1
  f=$(cat "$d/cpufreq/scaling_cur_freq" 2>/dev/null)
  [ -z "$f" ] && f=$(cat "$d/cpufreq/cpuinfo_cur_freq" 2>/dev/null)
  [ -z "$f" ] && f=0
  printf 'CORE|%s|%s|%s\n' "$n" "$on" "$f"
done
exit 0
''';

  static const String kernelConfig = r'''
read_config_gz() {
  if command -v gzip >/dev/null 2>&1; then
    gzip -dc "$1" 2>/dev/null
    return $?
  fi
  if command -v toybox >/dev/null 2>&1; then
    toybox gzip -dc "$1" 2>/dev/null
    return $?
  fi
  if [ -x /system/bin/toybox ]; then
    /system/bin/toybox gzip -dc "$1" 2>/dev/null
    return $?
  fi
  return 127
}
if [ -r /proc/config.gz ]; then
  read_config_gz /proc/config.gz
  rc=$?
  echo ''
  echo '@@CL:CONFIG@@source=proc.gz'
  echo "@@CL:CONFIG@@rc=$rc"
elif [ -r "/boot/config-$(uname -r)" ]; then
  cat "/boot/config-$(uname -r)" 2>/dev/null
  rc=$?
  echo ''
  echo '@@CL:CONFIG@@source=boot'
  echo "@@CL:CONFIG@@rc=$rc"
elif [ -r /proc/config ]; then
  cat /proc/config 2>/dev/null
  rc=$?
  echo ''
  echo '@@CL:CONFIG@@source=proc'
  echo "@@CL:CONFIG@@rc=$rc"
else
  echo '@@CL:CONFIG@@source=none'
  echo '@@CL:CONFIG@@rc=1'
fi
exit 0
''';

  static const String _partitionsTemplate = r'''
UNIQUE=""
BLKID_CMD=""
BLOCKDEV_CMD=""
TIMEOUT_CMD=""
if command -v timeout >/dev/null 2>&1; then
  TIMEOUT_CMD="timeout"
elif [ -x /system/bin/toybox ] && /system/bin/toybox timeout 1 true >/dev/null 2>&1; then
  TIMEOUT_CMD="/system/bin/toybox timeout"
fi
if command -v blkid >/dev/null 2>&1; then
  BLKID_CMD="blkid"
elif [ -x /system/bin/toybox ]; then
  BLKID_CMD="/system/bin/toybox blkid"
elif [ -x /data/adb/ksu/bin/busybox ]; then
  BLKID_CMD="/data/adb/ksu/bin/busybox blkid"
elif [ -x /data/adb/magisk/busybox ]; then
  BLKID_CMD="/data/adb/magisk/busybox blkid"
fi
if command -v blockdev >/dev/null 2>&1; then
  BLOCKDEV_CMD="blockdev"
elif [ -x /system/bin/toybox ]; then
  BLOCKDEV_CMD="/system/bin/toybox blockdev"
fi
echo '@@CL:MOUNTS@@'
while read -r src mnt fs opts rest; do
  case "$src" in
    /dev/block/*)
      canon=$(readlink -f "$src" 2>/dev/null)
      [ -z "$canon" ] && canon="$src"
      printf 'M|%s|%s|%s|%s|%s\n' "$src" "$canon" "$mnt" "$fs" "$opts"
      ;;
  esac
done < /proc/mounts
echo '@@CL:DF@@'
if [ -n "$TIMEOUT_CMD" ]; then
  $TIMEOUT_CMD 8 df -kP 2>/dev/null || true
else
  df -kP 2>/dev/null || df -k 2>/dev/null || true
fi
echo '@@CL:ENTRIES@@'
for dir in /dev/block/by-name /dev/block/bootdevice/by-name /dev/block/platform/*/by-name; do
  [ -d "$dir" ] || continue
  for f in "$dir"/*; do
    [ -e "$f" ] || continue
    name=${f##*/}
    real=$(readlink -f "$f" 2>/dev/null)
    [ -z "$real" ] && real="$f"
    printf 'E|P|%s|%s|%s\n' "$name" "$f" "$real"
    case " $UNIQUE " in
      *" $real "*) ;;
      *) UNIQUE="$UNIQUE $real" ;;
    esac
  done
done
if [ -d /dev/block/mapper ]; then
  for f in /dev/block/mapper/*; do
    [ -e "$f" ] || continue
    name=${f##*/}
    real=$(readlink -f "$f" 2>/dev/null)
    [ -z "$real" ] && real="$f"
    printf 'E|L|%s|%s|%s\n' "$name" "$f" "$real"
    case " $UNIQUE " in
      *" $real "*) ;;
      *) UNIQUE="$UNIQUE $real" ;;
    esac
  done
fi
echo '@@CL:FILES@@'
for real in $UNIQUE; do
  base=${real##*/}
  size=""
  ro=""
  err=""
  life=""
  eol=""
  health=""
  state=""
  [ -r "/sys/class/block/$base/size" ] && IFS= read -r size < "/sys/class/block/$base/size"
  if [ -z "$size" ] && [ -n "$BLOCKDEV_CMD" ]; then
    if [ -n "$TIMEOUT_CMD" ]; then
      sizeb=$($TIMEOUT_CMD 2 $BLOCKDEV_CMD --getsize64 "$real" 2>/dev/null)
    else
      sizeb=$($BLOCKDEV_CMD --getsize64 "$real" 2>/dev/null)
    fi
    [ -n "$sizeb" ] && size=$((sizeb / 512))
  fi
  [ -r "/sys/class/block/$base/ro" ] && IFS= read -r ro < "/sys/class/block/$base/ro"
  [ -r "/sys/fs/ext4/$base/errors_count" ] && IFS= read -r err < "/sys/fs/ext4/$base/errors_count"
  parent_path=$(readlink -f "/sys/class/block/$base/.." 2>/dev/null)
  parent=${parent_path##*/}
  if [ -n "$parent" ]; then
    pdir="/sys/class/block/$parent/device"
    [ -r "$pdir/life_time" ] && IFS= read -r life < "$pdir/life_time"
    [ -r "$pdir/pre_eol_info" ] && IFS= read -r eol < "$pdir/pre_eol_info"
    [ -r "$pdir/health" ] && IFS= read -r health < "$pdir/health"
    [ -r "$pdir/state" ] && IFS= read -r state < "$pdir/state"
  fi
  printf 'F|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$real" "$size" "$ro" "$err" "$life" "$eol" "" "$health" "$state" "$base"
done
echo '@@CL:STORAGE@@'
chip_type="unknown"
primary=""
resolve_storage_device() {
  _node="$1"
  _depth=0
  while [ -n "$_node" ] && [ "$_depth" -lt 6 ]; do
    case "$_node" in
      mmcblk*|sd*)
        _parent=$(readlink -f "/sys/class/block/$_node/.." 2>/dev/null)
        _candidate=${_parent##*/}
        if [ -n "$_candidate" ] && [ -d "/sys/class/block/$_candidate" ]; then
          primary="$_candidate"
          return 0
        fi
        ;;
    esac
    _next=""
    for _slave in "/sys/class/block/$_node/slaves"/*; do
      [ -e "$_slave" ] || continue
      _next=${_slave##*/}
      break
    done
    [ -n "$_next" ] || return 1
    _node="$_next"
    _depth=$((_depth + 1))
  done
  return 1
}
for link in /dev/block/by-name/userdata /dev/block/bootdevice/by-name/userdata /dev/block/platform/*/by-name/userdata; do
  [ -e "$link" ] || continue
  real=$(readlink -f "$link" 2>/dev/null)
  [ -z "$real" ] && real="$link"
  node=${real##*/}
  if resolve_storage_device "$node"; then break; fi
done
if [ -z "$primary" ]; then
  for d in /sys/class/block/mmcblk*; do
    [ -d "$d" ] || continue
    name=${d##*/}
    case "${name#mmcblk}" in
      *[!0-9]*) continue ;;
    esac
    primary="$name"
    break
  done
fi
if [ -z "$primary" ]; then
  for d in /sys/class/block/sd*; do
    [ -d "$d" ] || continue
    name=${d##*/}
    case "${name#sd}" in
      *[!a-z]*) continue ;;
    esac
    [ -d "$d/device" ] || continue
    primary="$name"
    break
  done
fi
if [ -n "$primary" ]; then
  case "$primary" in
    mmcblk*) chip_type="emmc" ;;
    sd*) chip_type="ufs" ;;
  esac
fi
if [ "$chip_type" = "unknown" ]; then
  for f in /sys/class/mmc_host/mmc*/mmc*:*/type; do
    [ -r "$f" ] || continue
    IFS= read -r host_type < "$f"
    if [ "$host_type" = "MMC" ]; then
      chip_type="emmc"
      break
    fi
  done
fi
if [ "$chip_type" = "unknown" ]; then
  for f in /sys/class/scsi_host/host*/proc_name; do
    [ -r "$f" ] || continue
    IFS= read -r proc_name < "$f"
    case "$proc_name" in
      *ufshcd*)
        chip_type="ufs"
        break
        ;;
    esac
  done
fi
chip_name=""
chip_health=""
chip_state=""
if [ -n "$primary" ]; then
  if [ "$chip_type" = "emmc" ]; then
    for f in "/sys/class/block/$primary/device/name" "/sys/class/block/$primary/device/type"; do
      [ -r "$f" ] || continue
      IFS= read -r value < "$f"
      [ -n "$value" ] || continue
      chip_name="$value"
      break
    done
  else
    for f in "/sys/class/block/$primary/device/model" "/sys/class/block/$primary/device/name"; do
      [ -r "$f" ] || continue
      IFS= read -r value < "$f"
      [ -n "$value" ] || continue
      chip_name="$value"
      break
    done
  fi
fi
chip_life=""
chip_eol=""
ufs_health_from_dir() {
  hd="$1"
  [ -d "$hd" ] || return 1
  _la=""
  _lb=""
  _eo=""
  [ -r "$hd/life_time_estimation_a" ] && IFS= read -r _la < "$hd/life_time_estimation_a"
  [ -r "$hd/life_time_estimation_b" ] && IFS= read -r _lb < "$hd/life_time_estimation_b"
  [ -r "$hd/eol_info" ] && IFS= read -r _eo < "$hd/eol_info"
  if [ -n "$_la$_lb$_eo" ]; then
    chip_life="$_la $_lb"
    chip_eol="$_eo"
    return 0
  fi
  return 1
}
ufs_health_from_file() {
  hf="$1"
  [ -r "$hf" ] || return 1
  _la=""
  _lb=""
  _eo=""
  while IFS= read -r _line; do
    case "$_line" in
      *bDeviceLifeTimeEstA*=*) _la=${_line#*=} ;;
      *bDeviceLifeTimeEstB*=*) _lb=${_line#*=} ;;
      *bPreEOLInfo*=*) _eo=${_line#*=} ;;
    esac
  done < "$hf"
  if [ -n "$_la$_lb$_eo" ]; then
    chip_life="$_la $_lb"
    chip_eol="$_eo"
    return 0
  fi
  return 1
}
if [ "$chip_type" = "ufs" ]; then
  if [ -n "$primary" ]; then
    pdir="/sys/class/block/$primary/device"
    [ -r "$pdir/state" ] && IFS= read -r chip_state < "$pdir/state"
  fi
  for hd in \
    "/sys/class/block/$primary/device/health_descriptor" \
    /sys/bus/platform/devices/*.ufs/health_descriptor \
    /sys/bus/platform/devices/*.ufshc/health_descriptor \
    /sys/bus/platform/drivers/ufshcd/*/health_descriptor \
    /sys/devices/platform/soc*/*.ufs/health_descriptor \
    /sys/devices/platform/soc*/*.ufshc/health_descriptor \
    /sys/devices/soc*/*ufshc*/health_descriptor; do
    [ -d "$hd" ] || continue
    if ufs_health_from_dir "$hd"; then break; fi
  done
  if [ -z "$chip_life$chip_eol" ]; then
    for hf in \
      "/sys/class/block/$primary/device/health" \
      /sys/bus/platform/devices/*.ufs/health \
      /sys/bus/platform/devices/*.ufshc/health \
      /sys/bus/platform/drivers/ufshcd/*/health \
      /sys/devices/platform/soc*/*ufshc*/health \
      /sys/devices/platform/soc*/*.ufs/health \
      /sys/devices/soc*/*ufshc*/health; do
      [ -r "$hf" ] || continue
      if ufs_health_from_file "$hf"; then break; fi
    done
  fi
elif [ "$chip_type" = "emmc" ]; then
  if [ -n "$primary" ]; then
    pdir="/sys/class/block/$primary/device"
    [ -r "$pdir/life_time" ] && IFS= read -r chip_life < "$pdir/life_time"
    [ -r "$pdir/pre_eol_info" ] && IFS= read -r chip_eol < "$pdir/pre_eol_info"
    [ -r "$pdir/state" ] && IFS= read -r chip_state < "$pdir/state"
    [ -r "$pdir/health" ] && IFS= read -r chip_health < "$pdir/health"
  fi
fi
printf 'TYPE=%s\n' "$chip_type"
printf 'NAME=%s\n' "$chip_name"
printf 'LIFE=%s\n' "$chip_life"
printf 'EOL=%s\n' "$chip_eol"
printf 'HEALTH=%s\n' "$chip_health"
printf 'STATE=%s\n' "$chip_state"
echo '@@CL:BLKID@@'
if [ -n "$BLKID_CMD" ] && [ -n "$UNIQUE" ]; then
  if [ -n "$TIMEOUT_CMD" ]; then
    $TIMEOUT_CMD 12 $BLKID_CMD $UNIQUE 2>/dev/null || true
  else
    $BLKID_CMD $UNIQUE 2>/dev/null || true
  fi
fi
echo '@@CL:BACKUPS@@'
for f in __BACKUP_DIR__/*.img; do
  [ -e "$f" ] || continue
  printf 'B|%s\n' "${f##*/}"
done
echo '@@CL:END@@'
exit 0
''';

  static final String partitions = _partitionsTemplate.replaceAll(
    '__BACKUP_DIR__',
    shellQuote(backupDirectory),
  );

  /// Used by [BackupTask.cancel]. `__PIDFILE__` is replaced with a
  /// shell-quoted PID file path. The cmdline guard avoids killing an unrelated
  /// process if the original dd has already exited and its PID was reused.
  static const String backupKillTemplate = r'''
pid=$(cat __PIDFILE__ 2>/dev/null)
if [ -n "$pid" ]; then
  kill -TERM "$pid" 2>/dev/null
  sleep 1
  if [ -r "/proc/$pid/cmdline" ]; then
    args=$(tr '\000' ' ' < "/proc/$pid/cmdline" 2>/dev/null)
    case "$args" in
      dd\ *) kill -KILL "$pid" 2>/dev/null ;;
    esac
  fi
fi
true
''';
}

/// Quotes a value for safe interpolation into a POSIX shell command.
String shellQuote(String value) {
  return "'${value.replaceAll("'", "'\\''")}'";
}
