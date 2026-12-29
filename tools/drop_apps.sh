#!/bin/bash
# Apps no longer included in the ROM (from 2.7.2). Moves them out of the ROM tree into ~/s26fe/removed/apps/. Runs on every build; safe to repeat.
#   bash tools/drop_apps.sh [tree]          bash tools/drop_apps.sh list   (names only, used by check_build.sh)
APPS="Gmail2 Bixby BixbyWakeup BixbyInterpreter YourPhone_P1_5"; VOICES="SamsungTTSVoice_en_US_l03 SamsungTTSVoice_en_GB_f00"
[ "$1" = list ] && { echo $APPS $VOICES; exit 0; }
S=${1:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config; K=${KEEP:-~/s26fe/removed/apps}
[ -f "$S/build.prop" ] || { echo "!! STOPPED: $S is not the ROM tree"; exit 1; }
where(){ for d in app priv-app system_ext/app system_ext/priv-app product/app product/priv-app; do [ -d "$S/$d/$1" ] && echo "$d/$1"; done; }
G=$(find "$S" -maxdepth 4 -type d \( -iname '*GoogleTTS*' -o -iname '*SpeechServices*' \) | head -1)
if [ -n "$G" ]; then APPS="$APPS $VOICES"; elif [ -n "$(for v in $VOICES; do where $v; done)" ]; then echo "drop apps: !! Google's voice is not in the ROM, so the Samsung voice stays"; fi
n=0; t=0
for a in $APPS; do for p in $(where $a); do
  m=$(du -sm "$S/$p" | cut -f1); [ -e "$K/$a" ] && k="$K/$a.$(date +%s)" || k="$K/$a"; mkdir -p "$K" && mv "$S/$p" "$k" || { echo "!! STOPPED: could not move $p"; exit 1; }
  for c in "$C/system_fs_config" "$C/system_file_contexts"; do [ -f "$c" ] && sed -i -E "\#/$p(/|\(|[[:space:]]|\$)#d" "$c"; done
  echo "drop apps: removed $p ($m MB)"; n=$((n+1)); t=$((t+m)); done; done
[ $n = 0 ] && echo "drop apps: nothing left to remove" || echo "drop apps: $n removed, $t MB before packing"
o=$(find "$S" -maxdepth 4 -type d \( -iname '*bixby*' -o -iname '*yourphone*' -o -iname '*linktowindows*' \) | sed "s#^$S/##" | paste -sd' '); [ -n "$o" ] && echo "drop apps: similar names still in: $o"; exit 0
