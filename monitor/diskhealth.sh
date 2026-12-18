#!/usr/bin/env bash
# Drive health: SMART/NVMe status and NTFS dirty-flag check. Needs root for SMART.
# Usage: sudo ./diskhealth.sh
set -u
[ "$EUID" -eq 0 ] || { echo "Re-running with sudo..."; exec sudo "$0" "$@"; }

if command -v smartctl >/dev/null; then
  for d in /dev/nvme?n1 /dev/sd?; do
    [ -b "$d" ] || continue
    echo "== $d =="
    smartctl -H "$d" | grep -E 'overall-health|SMART Health'
    if [[ $d == *nvme* ]]; then
      smartctl -A "$d" | grep -E 'Critical Warning|Temperature:|Available Spare:|Percentage Used|Media and Data Integrity Errors|Error Information Log Entries|Unsafe Shutdowns|Power On Hours|Data Units (Read|Written)'
    else
      smartctl -A "$d" | grep -E 'Reallocated_Sector|Current_Pending|Offline_Uncorrectable|UDMA_CRC|Temperature|Power_On_Hours'
    fi
    echo
  done
else
  echo "smartctl not found: install with 'sudo apt install smartmontools'"
fi

echo "== NTFS volumes =="
for dev in $(lsblk -rno PATH,FSTYPE | awk '$2=="ntfs"{print $1}'); do
  if command -v ntfsinfo >/dev/null; then
    dirty=$(ntfsinfo -m "$dev" 2>/dev/null | grep -i 'Volume Flags\|dirty' | head -2 | tr '\n' ' ')
  fi
  mp=$(findmnt -no TARGET,OPTIONS "$dev" 2>/dev/null)
  echo "$dev  ${mp:-(not mounted)}  ${dirty:-}"
done
