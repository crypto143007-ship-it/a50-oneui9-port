#!/bin/bash
# v2.5: auto-select the Wi-Fi radio config (hcf) by real hardware model at boot.
# A50 ships two FEM hardware variants: single-FEM (SM-A505F/G, config LEMAN_S620_A50 - our default)
# and dual-FEM (SM-A505W Canada, config LEMAN_S620_A50_DUALFEM). One stock hcf only fits one of them.
# vendor.img is EROFS (read-only), so we can't swap files at flash time; instead an init service
# bind-mounts the dual-FEM hcf over /vendor/etc/wifi for dual-FEM models (ro.boot.em.model from the
# bootloader = the REAL hardware, unaffected by our S741B spoof). Single-FEM models keep the default.
# Run on the laptop:  SRC=~/a505w_wifi bash config/v2.5/wifi_variant.sh
#   SRC must hold the real A505W dual-FEM files (mx140_wlan.hcf etc, config LEMAN_S620_A50_DUALFEM).
set -e
S=${S:-~/s26fe/sys17/system/system}; R=$S/etc/init/ur_perf.rc
D=$S/etc/ur_wifi/dualfem; mkdir -p "$D"
FILES="mx140_wlan.hcf mx140_wlan_t.hcf mx140_t_wlan.hcf mx140_t_wlan_t.hcf mx140_bt.hcf"
if [ -n "$SRC" ]; then
  n=0; for f in $FILES; do
    if [ -f "$SRC/$f" ]; then install -m 0644 "$SRC/$f" "$D/$f"; n=$((n+1))
      echo "staged $f ($(strings "$SRC/$f" 2>/dev/null | grep -m1 -oE 'LEMAN_S620_[A-Z0-9_]*'))"; fi
  done; echo "staged $n dual-FEM file(s) into etc/ur_wifi/dualfem/"
  [ "$n" = 0 ] && echo "WARNING: no files found in SRC=$SRC - mechanism installed but inactive"
else
  echo "No SRC given - installing the mechanism only; drop A505W files into $D later and re-run addcfg."
fi
# selector script (runs as root at post-fs-data, before Wi-Fi loads)
cat > "$S/etc/ur_wifi_variant.sh" <<'SH'
#!/system/bin/sh
# UR Wi-Fi variant: bind dual-FEM hcf over /vendor for dual-FEM A50 models. Single-FEM = no-op.
M=$(getprop ro.boot.em.model)
D=/system/etc/ur_wifi/dualfem
case "$M" in
  SM-A505W)   # Canadian A50 - dual-FEM. Add other confirmed dual-FEM models here as reports come in.
    for f in mx140_wlan.hcf mx140_wlan_t.hcf mx140_t_wlan.hcf mx140_t_wlan_t.hcf mx140_bt.hcf; do
      [ -f "$D/$f" ] && mount -o bind "$D/$f" "/vendor/etc/wifi/$f" && log -t ur_wifi "bound $f for $M"
    done
    ;;
esac
SH
chmod 0755 "$S/etc/ur_wifi_variant.sh"
grep -q 'ur_wifi_variant' "$R" || cat >> "$R" <<'RC'

on post-fs-data
    exec u:r:shell:s0 root root -- /system/bin/sh /system/etc/ur_wifi_variant.sh
RC
# fs_config: list the new files
python3 ~/addcfg.py etc/ur_wifi_variant.sh >/dev/null 2>&1 || true
python3 ~/addcfg.py etc/ur_wifi >/dev/null 2>&1 || true
python3 ~/addcfg.py etc/ur_wifi/dualfem >/dev/null 2>&1 || true
for f in $FILES; do [ -f "$D/$f" ] && python3 ~/addcfg.py etc/ur_wifi/dualfem/$f >/dev/null 2>&1 || true; done
echo "init hook:"; grep -n ur_wifi_variant "$R"
