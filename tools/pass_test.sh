#!/bin/bash
# Google autofill: is the service in use a real autofill service? If not, switch to the stock one so it can be tried.   undo: bash tools/pass_test.sh undo
G=com.google.android.gms/.autofill.service.AutofillService; K=~/.ur_autofill_before
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null | tr -d '\r'; }
now(){ sh_ settings get secure autofill_service; }
if [ "$1" = undo ]; then [ -s $K ] || { echo "nothing to undo"; exit 0; }; o=$(cat $K); [ "$o" = null ] && sh_ settings delete secure autofill_service >/dev/null || sh_ "settings put secure autofill_service '$o'"; echo "back to: $(now)"; rm -f $K; exit 0; fi
n=$(now); echo "ROM $(sh_ getprop ro.ur.version)   autofill now: $n"
L=$(sh_ "pm query-services -a android.service.autofill.AutofillService --brief" | grep / | tr -d ' '); echo "real autofill services on the phone:"; echo "${L:-none}" | sed 's/^/   /'
full(){ case "$1" in */.*) echo "${1%%/*}/${1%%/*}${1#*/}";; *) echo "$1";; esac; }
f=$(full "$n"); hit=0; for x in $L; do [ "$(full "$x")" = "$f" ] && hit=1; done; g=0; for x in $L; do [ "$(full "$x")" = "$(full $G)" ] && g=1; done
state(){ sh_ dumpsys autofill | grep -E "Service Label|mServiceInfo|Component from settings|Disabled:|Default component" | sed 's/^ */   /' | cut -c1-150 | head -6; }
echo "Android's view:"; state
if [ $hit = 1 ]; then echo "RESULT: the current autofill service is valid, nothing changed"
elif [ $g = 0 ]; then echo "RESULT: current one is NOT valid, and Google's is not on the phone either. Nothing changed"
else [ -s $K ] || echo "$n" > $K; sh_ "settings put secure autofill_service $G"; sleep 2; echo "RESULT: the current one was NOT a real autofill service - switched to: $(now)"; echo "Android's view now:"; state; fi
