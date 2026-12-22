#!/usr/bin/env bash
# Multi-device ADB watchdog: relaunches listed apps that are not running.
# Usage: INTERVAL=60 ./keep-alive.sh [packages-file]
set -uo pipefail
ADB="${ADB:-adb}"
INTERVAL="${INTERVAL:-60}"
FILE="${1:-${PACKAGES_FILE:-packages.txt}}"
[ -f "$FILE" ] || { echo "Package file not found: $FILE"; exit 1; }
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }
trap 'log "stopped"; exit 0' INT TERM
log "watchdog started (interval ${INTERVAL}s, file $FILE)"
while true; do
  mapfile -t PKGS < <(grep -vE '^\s*(#|$)' "$FILE" | tr -d '\r' | awk '{print $1}')
  if [ -n "${DEVICES:-}" ]; then read -r -a DEVS <<< "$DEVICES"
  else mapfile -t DEVS < <("$ADB" devices | awk 'NR>1 && $2=="device"{print $1}'); fi
  for d in "${DEVS[@]}"; do
    for p in "${PKGS[@]}"; do
      pid="$("$ADB" -s "$d" shell pidof "$p" 2>/dev/null | tr -d '\r')"
      if [ -z "$pid" ]; then
        log "$d: $p not running -> relaunching"
        "$ADB" -s "$d" shell monkey -p "$p" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 \
          || log "$d: failed to launch $p (installed?)"
      fi
    done
  done
  sleep "$INTERVAL"
done
