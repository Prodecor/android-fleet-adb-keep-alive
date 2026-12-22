#!/usr/bin/env bash
# Exempt listed apps from battery optimization on all connected ADB devices.
# Usage: ./disable-battery-opt.sh [--dry-run] [--undo] [packages-file]
set -euo pipefail
ADB="${ADB:-adb}"
DRY=0; UNDO=0; FILE="${PACKAGES_FILE:-packages.txt}"
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    --undo) UNDO=1 ;;
    -h|--help) sed -n '2,3p' "$0"; exit 0 ;;
    *) FILE="$a" ;;
  esac
done
[ -f "$FILE" ] || { echo "Package file not found: $FILE (copy packages.example.txt)"; exit 1; }
mapfile -t PKGS < <(grep -vE '^\s*(#|$)' "$FILE" | tr -d '\r' | awk '{print $1}')
[ "${#PKGS[@]}" -gt 0 ] || { echo "No packages in $FILE"; exit 1; }
if [ -n "${DEVICES:-}" ]; then read -r -a DEVS <<< "$DEVICES"
else mapfile -t DEVS < <("$ADB" devices | awk 'NR>1 && $2=="device"{print $1}'); fi
[ "${#DEVS[@]}" -gt 0 ] || { echo "No authorized devices found."; exit 1; }
run() { if [ "$DRY" = 1 ]; then echo "  [dry-run] $ADB $*"; else "$ADB" "$@" >/dev/null 2>&1 || echo "  warn: $* failed"; fi; }
for d in "${DEVS[@]}"; do
  echo "== $d"
  for p in "${PKGS[@]}"; do
    if [ "$UNDO" = 1 ]; then
      run -s "$d" shell dumpsys deviceidle whitelist "-$p"
      run -s "$d" shell cmd appops set "$p" RUN_ANY_IN_BACKGROUND default
    else
      run -s "$d" shell dumpsys deviceidle whitelist "+$p"
      run -s "$d" shell cmd appops set "$p" RUN_ANY_IN_BACKGROUND allow
    fi
  done
  if [ "$UNDO" = 1 ]; then run -s "$d" shell settings put global stay_on_while_plugged_in 0
  else run -s "$d" shell settings put global stay_on_while_plugged_in 7; fi
done
echo "Done (${#DEVS[@]} device(s), ${#PKGS[@]} package(s))."
