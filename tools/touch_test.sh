#!/bin/bash
# Live-test the A50 touch-boost tune (no reflash). Writes improved input_booster values to the phone.
# Stock: touch boosts big cluster to only 1.14GHz, no memory boost. This raises big->2.31GHz (max) + max MIF memory boost.
# Revert by rebooting (these are runtime-only). Run: bash tools/touch_test.sh
adb shell su -c '
for v in "1 2314000 1456000 1794000 0 1 0" "2 2314000 1456000 1794000 0 1 0" "3 1534000 1053000 1014000 0 1 0"; do echo "$v" > /sys/class/input_booster/touch; done
for v in "1 2314000 1456000 1794000 0 1 0" "2 1534000 1053000 1014000 0 1 0"; do echo "$v" > /sys/class/input_booster/multitouch; done
echo "applied. touch now:"; cat /sys/class/input_booster/touch 2>/dev/null; echo "multitouch:"; cat /sys/class/input_booster/multitouch 2>/dev/null'
