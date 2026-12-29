#!/bin/bash
# Stock product partition settings (build.prop lines) that our ROM does not have. No phone needed. Read-only.
S=${S:-~/s26fe/sys17/system/system}; K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}
P=$(find $K/product -name "*.prop" 2>/dev/null); [ -n "$P" ] || { echo "!! no product build.prop in $K"; exit 1; }
O=$(find $S -maxdepth 4 -name "*.prop" -not -path "*/ur_csc/*" 2>/dev/null)
echo "== in stock product, not in ours"; grep -hE "^[a-z][A-Za-z0-9_.-]*=" $P | tr -d '\r' | sort -u | while IFS= read -r l; do k=${l%%=*}; o=$(grep -hF "$k=" $O | grep -m1 "^$k="); [ "$o" = "$l" ] || echo "  $l${o:+     (ours: ${o#*=})}"; done | grep -vE "ro.product.(build|product)\.|build.(date|id|tags|type|user|host|fingerprint)" | cut -c1-170
