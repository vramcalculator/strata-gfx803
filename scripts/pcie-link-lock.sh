#!/usr/bin/env bash
# Keeps an RX 400 / RX 500 card's PCIe link at full speed. These cards can stay at 2.5 GT/s for a whole run, which slows Strata down.
#   ./pcie-link-lock.sh status     what the link does now (no root needed)
#   sudo ./pcie-link-lock.sh on    hold the fastest link until "off" or a restart
#   sudo ./pcie-link-lock.sh off   back to the driver's automatic control
set -u
SYS="${PCIE_LOCK_SYS:-/sys/class/drm}"   # another folder only for testing this script
cmd="${1:-status}"; found=0; rc=0
case "$cmd" in status|on|off) ;; *) sed -n '2,5p' "$0"; exit 2;; esac
show() { cat "$1" 2>/dev/null || echo "unknown"; }
for d in "$SYS"/card*/device; do
  [ "$(cat "$d/vendor" 2>/dev/null)" = 0x1002 ] && [ -f "$d/pp_dpm_pcie" ] || continue
  case "$(cat "$d/device" 2>/dev/null)" in 0x67[c-f]?|0x6fdf|0x698?|0x699?) ;; *) continue;; esac   # Polaris 10 / 11 / 12 / 20 / 30
  found=1; lvl="$d/power_dpm_force_performance_level"
  if [ "$cmd" != status ] && [ ! -w "$lvl" ]; then echo "This needs root: sudo $0 $cmd"; exit 1; fi
  if [ "$cmd" = on ]; then
    top=$(grep -oE '^[0-9]+' "$d/pp_dpm_pcie" | tail -1)
    if [ -z "$top" ]; then echo "The driver lists no link speeds: nothing changed."; rc=1
    elif ! { echo manual > "$lvl"; } 2>/dev/null; then echo "The driver refused manual control: nothing changed."; rc=1
    elif ! { echo "$top" > "$d/pp_dpm_pcie"; } 2>/dev/null; then
      { echo auto > "$lvl"; } 2>/dev/null; echo "The driver refused the link setting: back to automatic control."; rc=1
    fi
  elif [ "$cmd" = off ]; then { echo auto > "$lvl"; } 2>/dev/null || { echo "The driver refused the setting."; rc=1; }; fi
  echo "$(basename "$(readlink -f "$d")"): control $(show "$lvl"), link $(show "$d/current_link_speed") x$(show "$d/current_link_width") (highest $(show "$d/max_link_speed"))"
  sed 's/^/  /' "$d/pp_dpm_pcie"
done
[ $found = 1 ] || { echo "No RX 400 / RX 500 card found."; exit 1; }
exit $rc
