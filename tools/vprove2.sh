#!/bin/bash
# vprove2.sh  VENDOR  FRESH  STOCK1 [STOCK2 ...]
# Classifies the suspect vendor files: STOCK (clean) / FRESH (kang) / OTHER (neither)
V="$1"; F="$2"; shift 2
[ -d "$V" ] || { echo "vendor not found: $V"; exit 1; }
[ -d "$F" ] || { echo "fresh dir not found: $F"; exit 1; }

SIDX=$(mktemp); FIDX=$(mktemp)
for S in "$@"; do [ -d "$S" ] && find "$S" -type f -exec md5sum {} + 2>/dev/null >> "$SIDX"; done
find "$F" -type f -exec md5sum {} + 2>/dev/null > "$FIDX"
echo "stock indexed: $(wc -l < "$SIDX")   fresh indexed: $(wc -l < "$FIDX")"
echo

PAT='tee/|trustlet|midas|rild|secril|/ril|bluetooth|/bt|/hw/android.hardware.bluetooth|vintf|manifest|compatibility|sensorndkbridge'
s=0; fr=0; o=0
while IFS= read -r f; do
  h=$(md5sum "$f" | cut -d' ' -f1); rel=${f#$V/}
  if grep -q "^$h " "$SIDX"; then s=$((s+1))
  elif grep -q "^$h " "$FIDX"; then echo "FRESH   $rel"; fr=$((fr+1))
  else echo "OTHER   $rel"; o=$((o+1)); fi
done < <(find "$V" -type f | grep -iE "$PAT")
echo
echo "stock(clean)=$s   FRESH(kang)=$fr   OTHER(neither)=$o"
rm -f "$SIDX" "$FIDX"
