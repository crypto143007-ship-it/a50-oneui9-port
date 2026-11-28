#!/bin/bash
# modemswap.sh save | fresh | m21   — flip the vendor modem set, then rebuild
V=~/cmp/v17; F=~/cmp/modem_bak_fresh; M=~/cmp/modem_m21_set
cd "$V" || exit 1
LIST=$(cd "$F" && find . -type f | sed 's|^\./||')
case "$1" in
 save)  rm -rf "$M"; mkdir -p "$M"; : > "$M/.absent"
        for f in $LIST; do if [ -e "$f" ]; then cp --parents "$f" "$M/"; else echo "$f" >> "$M/.absent"; fi; done
        echo "saved current (M21) modem set: $(find "$M" -type f ! -name .absent | wc -l) files, absent: $(wc -l < "$M/.absent")";;
 fresh) [ -d "$M" ] || { echo "run 'save' first"; exit 1; }
        for f in $LIST; do mkdir -p "$(dirname "$f")"; cp -f "$F/$f" "$f"; done
        echo "switched to OLD (Fresh) modem set ($(echo "$LIST" | wc -l) files)"; ~/Documents/build_rom.sh vendor;;
 m21)   [ -d "$M" ] || { echo "no saved M21 set"; exit 1; }
        (cd "$M" && find . -type f ! -name .absent | sed 's|^\./||') | while read f; do cp -f "$M/$f" "$f"; done
        while read f; do [ -n "$f" ] && rm -f "$f"; done < "$M/.absent"
        echo "switched back to M21 modem set"; ~/Documents/build_rom.sh vendor;;
 *) echo "usage: $0 save | fresh | m21";;
esac
