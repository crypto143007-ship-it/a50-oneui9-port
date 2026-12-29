#!/bin/bash
# Stock S26 FE Google app as a system app. Android's assistant service only accepts a system app that is also the default assistant (tools/gms_assistant.sh);
# without both, the power button's "Digital assistant" stops working at every restart. Runs on every build; safe to repeat; stops the build on any problem.
S=${1:-~/s26fe/sys17/system/system}; C=$(cd "$S/../.." && pwd)/config; K=${STOCK17:-~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17}; D=$S/app/Velvet
die(){ echo "!! STOPPED: $*"; exit 1; }
[ -f "$S/build.prop" ] || die "$S is not the ROM tree"
if [ ! -s "$D/Velvet.apk" ]; then
  V=$(ls -d $K/product/priv-app/Velvet $K/product/app/Velvet $K/system/system/*app/Velvet 2>/dev/null | head -1); [ -n "$V" ] || die "Velvet (the Google app) not found in the stock files"
  [ "$(ls "$V"/*.apk 2>/dev/null | wc -l)" = 1 ] || die "expected one apk in $V"
  mkdir -p "$D" && cp "$V"/*.apk "$D/Velvet.apk.new" && mv "$D/Velvet.apk.new" "$D/Velvet.apk" && chmod 0644 "$D/Velvet.apk" || die "copying the Google app failed (disk full?)"
  echo "google app: added ($(du -sm "$D" | cut -f1) MB before packing)"
fi
# owner, mode and SELinux label lines, or the image build fails
has(){ grep -q "app/Velvet " "$C/system_fs_config" && grep -q "app/Velvet/Velvet.apk " "$C/system_fs_config" && grep -qE "app/Velvet/Velvet(\\\\)?\.apk " "$C/system_file_contexts"; }
has || { A=${ADDCFG:-~/addcfg.py}; [ -f "$A" ] || die "$A not found"; python3 "$A" app/Velvet >/dev/null || die "addcfg.py failed"; }
has || die "no config lines for app/Velvet - paste this: $(grep -h "app/Velvet" "$C"/system_f* | paste -sd'|')"
echo "google app: in place"
