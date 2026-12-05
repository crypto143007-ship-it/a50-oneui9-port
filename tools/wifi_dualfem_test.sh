#!/bin/bash
# Build a TEST module with a DUAL-FEM wifi hcf set, to try on a dual-FEM A50 (e.g. A505W Canadian).
# Default source is the A50s (A507FN) dual-fem set; override with SRC=<dir of real A505W hcf files>.
#   bash tools/wifi_dualfem_test.sh            # A507FN dual-fem (what we have)
#   SRC=~/a505w_wifi bash tools/wifi_dualfem_test.sh   # real A505W files once the tester sends them
set -e
SRC=${SRC:-~/a50s_stock/fs/etc/wifi}
T=$(mktemp -d); mkdir -p $T/system/vendor/etc/wifi
for f in mx140_wlan.hcf mx140_wlan_t.hcf mx140_t_wlan.hcf mx140_t_wlan_t.hcf mx140_bt.hcf; do
  [ -f "$SRC/$f" ] && cp "$SRC/$f" $T/system/vendor/etc/wifi/ && echo "add $f ($(strings "$SRC/$f" 2>/dev/null | grep -m1 -oE 'LEMAN_S620_[A-Z0-9_]*'))"
done
printf 'id=ur_wifi_dualfem_test\nname=UR Wi-Fi dual-FEM test\nversion=v1\nversionCode=1\nauthor=Ultimate ROM\ndescription=dual-FEM wifi hcf test\n' > $T/module.prop
rm -f ~/UR_wifi_dualfem_test.zip; (cd $T && zip -qr ~/UR_wifi_dualfem_test.zip .); rm -rf $T
echo "OK -> ~/UR_wifi_dualfem_test.zip"
