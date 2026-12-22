#!/bin/bash
# Absolute shebang and fixed PATH: a dead data mount on PATH must not break this script.
# Clear the NTFS dirty flag and remount read-write for data1 and data2.
# Note: ntfsfix does NOT repair corrupted MFT records; run chkdsk in Windows for that.
set -uo pipefail
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# mountpoint:device
VOLUMES=(
  "/mnt/data1:/dev/nvme0n1p5"
  "/mnt/data2:/dev/nvme0n1p7"
)

if [[ $EUID -ne 0 ]]; then
  exec sudo "$0" "$@"
fi

rc=0
for v in "${VOLUMES[@]}"; do
  MNT=${v%%:*}
  DEV=${v##*:}
  echo "=== $MNT ($DEV) ==="

  # findmnt reads the mount table, so it also sees a mount whose driver has died.
  if findmnt -rn --mountpoint "$MNT" >/dev/null; then
    echo "==> Unmounting"
    if ! umount "$MNT"; then
      echo "Unmount failed; something is using it:" >&2
      fuser -vm "$MNT" >&2 || true
      rc=1
      continue
    fi
  fi

  echo "==> ntfsfix -d"
  if ! ntfsfix -d "$DEV"; then
    echo "ntfsfix failed on $DEV" >&2
    rc=1
  fi

  echo "==> Mounting"
  # Mount through systemd so the ntfs-3g process is not in your login session,
  # where it would be killed at logout.
  if ! systemctl start "$(systemd-escape -p --suffix=mount "$MNT")"; then
    echo "Mount failed for $MNT" >&2
    rc=1
    continue
  fi

  findmnt "$MNT"
  if findmnt -no OPTIONS "$MNT" | grep -qw ro; then
    echo "WARNING: $MNT is still read-only." >&2
    [[ $rc -eq 0 ]] && rc=2
  else
    echo "OK: $MNT mounted read-write."
  fi
  echo
done

if [[ $rc -ne 0 ]]; then
  echo "Some volumes still have problems. Boot Windows, disable Fast Startup (powercfg /h off), run chkdsk /f, then shut down fully." >&2
fi
exit $rc
