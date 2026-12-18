#!/usr/bin/env bash
# Live dashboard: refreshes the health check every N seconds. Usage: ./watch.sh [seconds]
dir=$(dirname "$(readlink -f "$0")")
exec watch -n "${1:-5}" -c "$dir/healthcheck.sh"
