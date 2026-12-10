#!/bin/sh
# Run on the handheld, after installing the matching preview binary.
set -eu
model="${1:-}"
case "$model:${2:-}" in
    SmartPro:|SmartPro:vulkan) backend='3 (VULKAN)' ;;
    SmartProS:|SmartProS:vulkan) backend='3 (VULKAN)' ;;
    SmartProS:opengl) backend='0 (OPENGL)' ;;
    *) echo "Usage: sh apply-preview-settings.sh SmartPro [vulkan] or SmartProS [vulkan|opengl]"; exit 1 ;;
esac
[ "$(id -u)" = 0 ] || { echo "Run as root on the handheld."; exit 1; }
root=/mnt/SDCARD
helper="$root/spruce/scripts/emu/lib/ppsspp_functions.sh"
default="$root/Emu/PSP/default_configs/SYSTEM/ppsspp-$model.ini"
live="$root/Saves/.config/ppsspp/PSP/SYSTEM/ppsspp-$model.ini"
[ -f "$helper" ] && [ -f "$default" ] || { echo "Expected spruceOS 4.7.x layout not found."; exit 1; }
[ "$(grep -c '^run_ppsspp() {' "$helper")" = 1 ] || { echo "Unexpected launcher layout. No changes made."; exit 1; }
if pidof PPSSPPSDL_TrimUI >/dev/null 2>&1 || pidof PPSSPPSDL_SmartProS >/dev/null 2>&1; then
    echo "Exit PPSSPP before running this script."; exit 1
fi
backup="$root/PPSSPP-preview3-backup-$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$backup"
cp -p "$helper" "$backup/ppsspp_functions.sh"
cp -p "$default" "$backup/default-$model.ini"
if [ -f "$live" ]; then cp -p "$live" "$backup/live-$model.ini"; fi
echo "Backups: $backup"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Preserve unrelated settings, control mappings, firmware and saves.
patch_ini() {
    awk -v backend="$backend" '
    function flush( k) {
        for(k in vals) if(!(k in seen)) print k " = " vals[k]
        for(k in vals) delete vals[k]
        for(k in seen) delete seen[k]
    }
    /^\[/ {
        flush()
        section=$0; sub(/\r$/, "", section)
        if(section=="[CPU]") vals["CPUSpeed"]="0"
        if(section=="[Graphics]") {
            vals["GraphicsBackend"]=backend
            vals["InternalResolution"]="1"
            vals["FrameSkip"]="0"
            vals["AutoFrameSkip"]="False"
            vals["VerticalSync"]="True"
            vals["LowLatencyPresent"]="False"
            vals["RenderDuplicateFrames"]="True"
            vals["SkipBufferEffects"]="False"
        }
        print; next
    }
    {
        k=$0
        if(index(k,"=")) {
            sub(/=.*/,"",k); gsub(/^[ \t]+|[ \t]+$/,"",k)
            if(k in vals) {
                if(!(k in seen)) print k " = " vals[k]
                seen[k]=1; next
            }
        }
        print
    }
    END { flush() }
    ' "$1" > "$2"
}
for f in "$default" "$live"; do
    [ -f "$f" ] || continue
    grep -q '^\[CPU\]' "$f" && grep -q '^\[Graphics\]' "$f" || { echo "Unexpected config layout: $f"; exit 1; }
done
patch_ini "$default" "$tmp/default"
if [ -f "$live" ]; then patch_ini "$live" "$tmp/live"; fi
if grep -q 'PPSSPP_PREVIEW2_SHM' "$helper"; then
    echo "Shared-memory hook already installed."
elif grep -Eq 'mount -o remount,size=256M (/dev/shm|/tmp/shm)' "$helper"; then
    echo "Existing shared-memory workaround detected. Retaining it."
    echo "Check it covers your model; see README for the manual commands."
else
    cat > "$tmp/hook" <<'HOOK'
    # PPSSPP_PREVIEW2_SHM
    case "$PLATFORM" in
        SmartPro) _ppsspp_shm=/tmp/shm ;;
        SmartProS) _ppsspp_shm=/dev/shm ;;
        *) _ppsspp_shm= ;;
    esac
    if [ -n "$_ppsspp_shm" ]; then
        _ppsspp_kb=$(df -k "$_ppsspp_shm" 2>/dev/null | awk 'END {print $2}')
        case "$_ppsspp_kb" in
            ''|*[!0-9]*) ;;
            *) if [ "$_ppsspp_kb" -lt 262144 ]; then
                   mount -o remount,size=256M "$_ppsspp_shm" || echo "PPSSPP shared-memory remount failed" >&2
               fi ;;
        esac
    fi
HOOK
    awk -v hook="$tmp/hook" '{print} /^run_ppsspp\(\) \{/ {while ((getline line < hook)>0) print line; close(hook)}' "$helper" > "$tmp/helper"
    sh -n "$tmp/helper"
    cp "$tmp/helper" "$helper"
fi
cp "$tmp/default" "$default"
if [ -f "$tmp/live" ]; then cp "$tmp/live" "$live"; fi
echo "Settings applied for $model. Restart PPSSPP normally."
echo "If you installed a diagnostic launcher, restore the original App/PPSSPP/launch.sh from your backup."
echo "Restore the saved files from $backup to undo these changes."
