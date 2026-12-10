#!/bin/sh
# Experimental TG5050 affinity mode, inspired by Mahtab Uddin's PPSSPP runner:
# https://gitlab.com/mahtabctg/tsps_tg5050_sd/-/blob/main/SD-Card/Emus/PPSSPP/ppsspp_runner.py
# Independent spruceOS adaptation. No GE threading changes or clock overrides.
set -eu
root=/mnt/SDCARD
helper="$root/spruce/scripts/emu/lib/ppsspp_functions.sh"
flag="$root/Emu/PSP/.preview-performance"
[ "$(id -u)" = 0 ] || { echo "Run as root."; exit 1; }
case "${1:-}" in
    disable) rm -f "$flag"; echo "Performance mode disabled."; exit 0 ;;
    enable) ;;
    *) echo "Usage: sh enable-performance.sh enable|disable"; exit 1 ;;
esac
[ -f "$helper" ] || { echo "spruceOS launcher not found."; exit 1; }
command -v taskset >/dev/null 2>&1 || { echo "taskset unavailable; no changes."; exit 1; }
# Recognize the TG5050 topology before installing; never change clocks or online CPUs.
[ -d /sys/devices/system/cpu/cpu7 ] || { echo "Eight-core TG5050 required."; exit 1; }
if ! grep -q '^# PPSSPP_PREVIEW_PERF_V1$' "$helper"; then
    [ "$(grep -c '^run_ppsspp() {' "$helper")" = 1 ] || { echo "Unexpected helper layout."; exit 1; }
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    cat > "$tmp/hook" <<'HOOK'
# PPSSPP_PREVIEW_PERF_V1
# Only affect SmartProS and only when explicitly enabled.
ppsspp_preview_perf_exec() {
    if [ "$PLATFORM" = SmartProS ] && [ -f /mnt/SDCARD/Emu/PSP/.preview-performance ] && command -v taskset >/dev/null 2>&1; then
        # Intersect with inherited allowed mask; do not online CPUs or widen affinity.
        _preview_allowed=$(awk '/^Cpus_allowed:/ {print $2}' /proc/self/status)
        _preview_allowed=$(printf '%s\n' "$_preview_allowed" | awk -F, '{print $NF}')
        case "$_preview_allowed" in
            ''|*[!0-9a-fA-F]*) ;;
            *)
                _preview_mask=$((0x$_preview_allowed & 0xf0))
                # At least two allowed CPUs in the target cluster; otherwise use stock scheduling.
                if [ "$_preview_mask" -gt 0 ] && [ "$((_preview_mask & (_preview_mask - 1)))" -ne 0 ]; then
                    _preview_hex=$(printf '%x' "$_preview_mask")
                    if taskset "$_preview_hex" true >/dev/null 2>&1; then
                        echo "PPSSPP experimental CPU affinity: 0x$_preview_hex" >&2
                        taskset "$_preview_hex" "$@"
                        return $?
                    fi
                fi ;;
        esac
    fi
    "$@"
}
HOOK
    awk -v hook="$tmp/hook" '
    /^run_ppsspp\(\) \{/ {while ((getline line < hook)>0) print line; close(hook)}
    /LD_PRELOAD=.*"\$PPSSPPSDL"/ {
        sub(/"\$PPSSPPSDL"/, "ppsspp_preview_perf_exec \"\$PPSSPPSDL\"")
        n++
    }
    {print}
    END {if(n!=2) exit 1}
    ' "$helper" > "$tmp/helper" || { echo "Expected two launch commands; no changes."; exit 1; }
    sh -n "$tmp/helper"
    backup="$helper.performance-backup-$(date +%Y%m%d-%H%M%S)-$$"
    cp -p "$helper" "$backup"
    cp "$tmp/helper" "$helper"
    echo "Original launcher backup: $backup"
fi
touch "$flag"
echo "Experimental Smart Pro S affinity mode enabled. Launch PPSSPP normally."
echo "Disable with: sh /mnt/SDCARD/enable-performance.sh disable"
