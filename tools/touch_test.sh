#!/bin/bash
# Live-test the A50 touch-boost tune (no reflash). Writes improved input_booster values to the phone.
# Stock: touch boosts big cluster to only 1.14GHz, no memory boost. This raises big->1.79GHz + adds MIF.
# Revert by rebooting (these are runtime-only). Run: bash tools/touch_test.sh
adb shell su -c '
for v in "1 1794000 806000 1539000 0 1 0" "2 1794000 806000 1539000 0 1 0" "3 1144000 806000 845000 0 1 0"; do echo "$v" > /sys/class/input_booster/touch; done
for v in "1 2002000 806000 1539000 0 1 0" "2 1144000 806000 845000 0 1 0"; do echo "$v" > /sys/class/input_booster/multitouch; done
echo "applied. touch now:"; cat /sys/class/input_booster/touch 2>/dev/null; echo "multitouch:"; cat /sys/class/input_booster/multitouch 2>/dev/null'
