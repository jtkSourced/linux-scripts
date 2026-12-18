#!/usr/bin/env bash
# Threshold-based health check. Exit code: 0 OK, 1 warnings, 2 critical.
# Usage: ./healthcheck.sh [-q]   (-q prints only problems)
# Thresholds can be overridden via env: DISK_WARN DISK_CRIT MEM_WARN SWAP_WARN LOAD_FACTOR TEMP_WARN TEMP_CRIT
DISK_WARN=${DISK_WARN:-85}; DISK_CRIT=${DISK_CRIT:-95}
MEM_WARN=${MEM_WARN:-90}; SWAP_WARN=${SWAP_WARN:-50}
LOAD_FACTOR=${LOAD_FACTOR:-1.5}
TEMP_WARN=${TEMP_WARN:-80}; TEMP_CRIT=${TEMP_CRIT:-95}
QUIET=0; [ "${1:-}" = "-q" ] && QUIET=1

status=0
ok()   { [ $QUIET -eq 1 ] || printf '[ OK ]  %s\n' "$*"; }
warn() { printf "[WARN]  %s\n" "$*"; [ $status -lt 1 ] && status=1; return 0; }
crit() { printf "[CRIT]  %s\n" "$*"; status=2; return 0; }

# Disk usage
while read -r pcent target fstype; do
  p=${pcent%\%}
  if   [ "$p" -ge "$DISK_CRIT" ]; then crit "Disk $target at ${p}%"
  elif [ "$p" -ge "$DISK_WARN" ]; then warn "Disk $target at ${p}%"
  else ok "Disk $target at ${p}%"; fi
done < <(df --output=pcent,target,fstype -x tmpfs -x devtmpfs -x squashfs -x overlay -x efivarfs 2>/dev/null | tail -n +2)

# Inodes
while read -r pcent target; do
  [ "$pcent" = "-" ] && continue
  p=${pcent%\%}
  [ "$p" -ge 90 ] && warn "Inodes on $target at ${p}%"
done < <(df -i --output=ipcent,target -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | tail -n +2)

# Read-only filesystems
ro=$(findmnt -rno TARGET,FSTYPE,OPTIONS | awk '$3 ~ /(^|,)ro(,|$)/ && $2 ~ /^(ext[234]|xfs|btrfs|ntfs|fuseblk|vfat|f2fs)$/ {print $1}')
if [ -n "$ro" ]; then for m in $ro; do warn "Mounted read-only: $m"; done; else ok "No unexpected read-only mounts"; fi

# Memory / swap
read -r mt ma < <(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print t,a}' /proc/meminfo)
mp=$(( 100 * (mt - ma) / mt ))
[ "$mp" -ge "$MEM_WARN" ] && warn "Memory used ${mp}%" || ok "Memory used ${mp}%"
read -r st sf < <(awk '/SwapTotal/{t=$2}/SwapFree/{f=$2}END{print t,f}' /proc/meminfo)
if [ "$st" -gt 0 ]; then sp=$(( 100 * (st - sf) / st )); [ "$sp" -ge "$SWAP_WARN" ] && warn "Swap used ${sp}%" || ok "Swap used ${sp}%"; fi

# Load
cpus=$(nproc); load=$(cut -d' ' -f1 /proc/loadavg)
if awk -v l="$load" -v c="$cpus" -v f="$LOAD_FACTOR" 'BEGIN{exit !(l > c*f)}'; then warn "Load $load on $cpus CPUs"; else ok "Load $load on $cpus CPUs"; fi

# Temperatures
for z in /sys/class/thermal/thermal_zone*/temp; do
  [ -r "$z" ] || continue
  t=$(( $(cat "$z") / 1000 )); n=$(cat "$(dirname "$z")/type")
  if   [ "$t" -ge "$TEMP_CRIT" ]; then crit "Temp $n ${t}°C"
  elif [ "$t" -ge "$TEMP_WARN" ]; then warn "Temp $n ${t}°C"
  else ok "Temp $n ${t}°C"; fi
done

# Failed systemd units
if command -v systemctl >/dev/null; then
  failed=$(systemctl --failed --no-legend --plain 2>/dev/null | awk '{print $1}')
  if [ -n "$failed" ]; then for u in $failed; do warn "Failed unit: $u"; done; else ok "No failed systemd units"; fi
fi

# Kernel errors / OOM / filesystem errors this boot
if command -v journalctl >/dev/null; then
  oom=$(journalctl -k -b --no-pager 2>/dev/null | grep -ciE 'out of memory|oom-kill')
  [ "$oom" -gt 0 ] && warn "OOM killer events this boot: $oom" || ok "No OOM events"
  fserr=$(journalctl -b --no-pager 2>/dev/null | grep -ciE 'EXT4-fs error|I/O error|ntfs-3g.*(no FILE magic|corrupt)|blk_update_request')
  [ "$fserr" -gt 0 ] && warn "Filesystem/IO error log lines this boot: $fserr" || ok "No filesystem/IO errors logged"
fi

# Pending reboot / updates
[ -f /var/run/reboot-required ] && warn "Reboot required"
exit $status
