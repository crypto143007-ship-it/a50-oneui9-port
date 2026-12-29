#!/bin/bash
# Circle to Search: two stock S26 FE settings lost with the empty product partition. Runs on every build; safe to repeat; stops the build on any problem.
#   1) which app to use (overlay, tools/gms_circle.sh)   2) the property Samsung's Home button code checks, copied unchanged from the stock files
R=$(cd "$(dirname "$0")/.." && pwd); S=${1:-~/s26fe/sys17/system/system}; B=$S/build.prop; Q=ro.com.google.cdb.spa1
K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}/product/etc/build.prop
die(){ echo "!! STOPPED: $*"; exit 1; }
S="$S" bash "$R/tools/gms_circle.sh" check || exit 1
[ -f "$B" ] || die "$B not found"
if ! grep -q "^$Q=." "$B"; then
  L=$(grep -hE "^$Q=." "$K" 2>/dev/null | tr -d '\r' | sort -u); [ "$(echo "$L" | grep -c .)" = 1 ] || die "$Q not found in the stock file $K"
  sed -i -e '$a\' "$B" && echo "$L" >> "$B" || die "writing build.prop"; echo "circle to search: stock property added"
fi
[ "$(grep -c "^$Q=" "$B")" = 1 ] || die "$Q is in build.prop more than once"
echo "circle to search: all in place"
