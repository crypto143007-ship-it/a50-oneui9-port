#!/bin/bash
# v2.6: ship the Recovery QS tile pre-added to the default quick panel.
# Runs ONCE at first boot_completed (after SystemUI has set its default tiles),
# inserts our tile after Hotspot, then sets a flag so it never fights the user
# if they later move or remove it.
# Run on the laptop: bash config/v2.6/qstile_default.sh
set -e
S=${S:-~/s26fe/sys17/system/system}; eval S=$S; R=$S/etc/init/ur_perf.rc
cat > "$S/etc/ur_qstile.sh" <<'SH'
#!/system/bin/sh
# Add Ultimate ROM Recovery tile to the QS panel once, after first boot.
FLAG=/data/.ur_qstile_done
[ -f "$FLAG" ] && exit 0
T=$(settings get secure sysui_qs_tiles 2>/dev/null)
[ -z "$T" ] || [ "$T" = "null" ] && exit 0          # SystemUI not ready yet -> retry next boot
case "$T" in *ultimaterom.updater/.RecoveryTile*) touch "$FLAG"; exit 0 ;; esac
if echo "$T" | grep -q 'Hotspot,'; then
  N=$(echo "$T" | sed 's#Hotspot,#Hotspot,custom(com.ultimaterom.updater/.RecoveryTile),#')
else
  N="${T},custom(com.ultimaterom.updater/.RecoveryTile)"
fi
settings put secure sysui_qs_tiles "$N" && touch "$FLAG" && log -t ur_qstile "Recovery tile added to QS panel"
SH
chmod 0755 "$S/etc/ur_qstile.sh"
grep -q 'ur_qstile.sh' "$R" || cat >> "$R" <<'RC'

on property:sys.boot_completed=1
    exec u:r:shell:s0 root root -- /system/bin/sh /system/etc/ur_qstile.sh
RC
python3 ~/addcfg.py etc/ur_qstile.sh >/dev/null 2>&1 || true
echo "installed ur_qstile.sh + boot hook:"; grep -n ur_qstile "$R"
