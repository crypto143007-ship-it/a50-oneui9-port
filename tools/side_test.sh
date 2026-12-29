#!/bin/bash
# Test the power button switch from ur_firstboot.sh: pretends the button was set to Bixby, runs the switch, and you hold the button. No root.
#   bash tools/side_test.sh
R=$(cd "$(dirname "$0")/.." && pwd); T=/data/local/tmp; I=function_key_config_longpress
[ "$(adb shell getprop ro.ur.version </dev/null 2>/dev/null | tr -d '\r')" ] || { echo "!! plug in the A50 only"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }; now(){ echo "$(sh_ settings get global ${I}_type) $(sh_ settings get global ${I}_selected_item) $(sh_ settings get global ${I}_value)   power_button_long_press=$(sh_ settings get global power_button_long_press)"; }
W=$(mktemp); trap 'rm -f $W' EXIT
sed -n '/^# v2.7.2: Bixby is no longer/,/^fi$/p' "$R/installer/options/ur_firstboot.sh" | sed "s#$T/.ur_side_key#$T/ur_side_flag_test#" > $W; [ -s $W ] || { echo "!! switch not found in ur_firstboot.sh"; exit 1; }
echo "start:       $(now)"; [ "$(sh_ settings get global ${I}_type)" = 1 ] || { echo "!! first set Press and hold to 'Power off menu' in Settings, then run this again"; exit 1; }
run(){ sh_ "rm -f $T/ur_side_flag_test; sh $T/ur_side.sh; rm -f $T/ur_side_flag_test"; }
adb push $W $T/ur_side.sh >/dev/null 2>&1; run; echo "power menu:  $(now)   $([ "$(sh_ settings get global ${I}_type)" = 1 ] && echo 'OK, left alone' || echo '!! WRONG, it was changed')"
sh_ "settings put global ${I}_selected_item long_press_bixby; settings put global ${I}_value com.samsung.android.bixby.agent/test; settings put global ${I}_type 0"
run; echo "from Bixby:  $(now)   $([ "$(sh_ settings get global ${I}_type)" = 2 ] && echo 'OK, switched' || echo '!! WRONG, not switched')"
sh_ "rm -f $T/ur_side.sh"; read -rp ">> Press Enter to restart the phone (the button reads the saved choice at startup): " _; adb reboot; echo "== When it is back on and unlocked, hold the power button. What opens?"
