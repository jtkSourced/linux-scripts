#!/usr/bin/env bash
# System information overview. Usage: ./sysinfo.sh
set -u
hr() { printf '\n== %s ==\n' "$1"; }

hr "Host"
echo "Hostname : $(hostname)"
echo "OS       : $(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-unknown}")"
echo "Kernel   : $(uname -r) ($(uname -m))"
echo "Uptime   : $(uptime -p)"
echo "Boot     : $(uptime -s)"
echo "Load avg : $(cut -d' ' -f1-3 /proc/loadavg)"

hr "CPU"
lscpu | grep -E 'Model name|^CPU\(s\)|Thread|Core|MHz|Max MHz' | sed 's/  */ /g'

hr "Memory"
free -h

hr "Disks"
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS -e7
echo
df -hT -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null

hr "Mounts that are read-only"
findmnt -rno TARGET,FSTYPE,OPTIONS | awk '$3 ~ /(^|,)ro(,|$)/ && $2 !~ /squashfs|iso9660|tmpfs|cgroup|proc|sysfs|devtmpfs|securityfs|bpf|tracefs|debugfs|configfs|fusectl|efivarfs/ {print $1, "("$2")"}'

hr "Network"
ip -brief addr
echo
ip route show default

hr "Listening ports"
ss -tulnH 2>/dev/null | awk '{print $1, $5}' | sort -u | head -30

hr "Top 5 by CPU"
ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -6
hr "Top 5 by memory"
ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -6

hr "Logged-in users"
who

hr "Temperatures"
if command -v sensors >/dev/null; then sensors 2>/dev/null | grep -E '°C' | head -15
else for z in /sys/class/thermal/thermal_zone*/temp; do
  [ -r "$z" ] && echo "$(cat "$(dirname "$z")/type"): $(( $(cat "$z") / 1000 ))°C"; done; fi
