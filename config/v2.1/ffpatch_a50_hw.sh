#!/bin/bash
# Fix S26 FE hardware leftovers in the ROM's floating_feature.xml (laptop tree, for v2.1)
F=~/s26fe/sys17/system/system/etc/floating_feature.xml
[ -f "$F" ] || { echo "not found: $F"; exit 1; }
cp -n "$F" ~/floating_feature.xml.before_hwfix && echo "backup: ~/floating_feature.xml.before_hwfix"
set_ff () {  # key value
  if grep -q "<SEC_FLOATING_FEATURE_$1>" "$F"; then
    sed -i "s|<SEC_FLOATING_FEATURE_$1>[^<]*</SEC_FLOATING_FEATURE_$1>|<SEC_FLOATING_FEATURE_$1>$2</SEC_FLOATING_FEATURE_$1>|" "$F"
    echo "set  $1 = $2"
  else echo "skip $1 (not present)"; fi
}
# 60 Hz panel: no high refresh rate
set_ff LCD_CONFIG_HFR_MODE 0
set_ff LCD_CONFIG_HFR_DEFAULT_REFRESH_RATE 60
set_ff LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE 0
# A50 identity / charger
set_ff SETTINGS_CONFIG_FCC_ID A3LSMA505FN
set_ff SETTINGS_CONFIG_ELECTRIC_RATED_VALUE "DC 9 V; 1.67 A"
# A50 has a notch, not the S26 FE punch hole: drop the punch-hole lock animation
sed -i '/<SEC_FLOATING_FEATURE_LOCKSCREEN_CONFIG_PUNCHHOLE_VI>/d' "$F" && echo "del  LOCKSCREEN_CONFIG_PUNCHHOLE_VI"
# no wireless charging / PowerShare on the A50
for k in WIRELESS_HV WIRELESS_NIGHT_MODE WIRELESS_TX; do set_ff BATTERY_SUPPORT_$k FALSE; done
echo "--- check:"; grep -cE "<SEC_FLOATING" "$F"; xmllint --noout "$F" 2>/dev/null && echo "xml OK" || echo "(xmllint not installed or XML error)"
