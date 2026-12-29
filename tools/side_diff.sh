#!/bin/bash
# What does the phone change when "Digital assistant" is picked for the power button? Compares all settings before and after. Only reads; no root.
#   bash tools/side_diff.sh
[ "$(adb shell getprop ro.ur.version </dev/null 2>/dev/null | tr -d '\r')" ] || { echo "!! plug in the A50 only"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }; W=$(mktemp -d); trap 'rm -rf $W' EXIT
snap(){ { for t in global secure system; do sh_ settings list $t | sed "s/^/$t /"; done; sh_ dumpsys window policy | grep -iE "PressOnPower|sidekey|side_key" | sed 's/^ */policy /'; } | sort > $W/$1; }
read -rp ">> 1) On the phone set Press and hold to 'Power off menu', then press Enter here: " _; sleep 1; snap off
read -rp ">> 2) Now set it to 'Digital assistant', then press Enter here: " _; sleep 1; snap on
echo "== changed (- power off menu, + Digital assistant)"; diff $W/off $W/on | grep -E '^[<>]' | sed 's/^</-/; s/^>/+/' | grep -viE "token|account|@|time|brightness|timestamp|Phenotype" | cut -c1-260
echo "== done"
