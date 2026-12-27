#!/bin/bash
# Take ArcSoft's object capture engine out of an official Samsung firmware and check it is the version tested on the A50.
#   bash tools/stock_engine.sh <firmware .zip or AP_....tar.md5>     nothing is mounted or flashed; needs about 30 GB free while it runs
IN=$1; OUT=~/stock_engine; W=~/stock_engine_tmp
die(){ echo "!! STOPPED: $*"; rm -rf "$W"; exit 1; }
[ -f "$IN" ] || { echo "usage: bash tools/stock_engine.sh <firmware file>"; exit 1; }
for t in lz4 debugfs simg2img unzip; do command -v $t >/dev/null || die "missing $t: sudo apt install lz4 android-sdk-libsparse-utils e2fsprogs unzip"; done
[ "$(df -Pk ~ | awk 'NR==2{print int($4/1048576)}')" -ge ${NEED_GB:-30} ] || die "less than 30 GB free on the laptop"
rm -rf "$W"; mkdir -p "$W" "$OUT"; IN=$(readlink -f "$IN"); cd "$W" || exit 1
case "$IN" in *.zip) n=$(unzip -Z1 "$IN" | grep -m1 '^AP_'); [ -n "$n" ] || die "no AP file in that zip"; echo "unzipping $n"; unzip -q "$IN" "$n" || die "unzip failed"; AP=$W/$n;; *) AP=$IN; n=$(basename "$IN");; esac
m=$(tar tf "$AP" 2>/dev/null | grep -E '^(super|system)\.img(\.ext4)?(\.lz4)?$' | sort -r | tail -1); s=$(tar tf "$AP" 2>/dev/null | grep -m1 -E '^super\.img'); m=${s:-$m}; [ -n "$m" ] || die "no system in $n"
echo "unpacking $m (a few minutes)"; tar xf "$AP" "$m" || die "tar failed"; case "$IN" in *.zip) rm -f "$AP";; esac
case "$m" in *.lz4) lz4 -dfq "$m" img || die "lz4 failed"; rm -f "$m";; *) mv "$m" img;; esac
file -b img | grep -qi sparse && { simg2img img raw && mv raw img || die "simg2img failed"; }
if [ -n "$s" ]; then for p in system system_a; do [ -f $p.img ] || python3 ~/lpunpack_py/lpunpack.py --partition=$p img "$W" >/dev/null 2>&1; done
  [ -s system.img ] || mv system_a.img system.img 2>/dev/null; [ -s system.img ] || die "could not get system out of super"; rm -f img; else mv img system.img; fi
get(){ if file -b system.img | grep -qi erofs; then [ -d fs ] || fsck.erofs --extract=fs system.img >/dev/null 2>&1; cp "fs/$1" "$2" 2>/dev/null; else debugfs -R "dump /$1 $2" system.img >/dev/null 2>&1; fi; [ -s "$2" ]; }
get system/build.prop bp || die "cannot read the system partition ($(file -b system.img | cut -c1-60))"
v=$(grep -m1 -E '^ro.(system.)?build.version.incremental=' bp | cut -d= -f2); echo "firmware: $v"; ok=1
for x in libobjectcapture.arcsoft.so:7fd20d4d libobjectcapture_jni.arcsoft.so:2ac12879; do f=${x%:*}; get system/lib64/$f $f || { echo "  $f: not in this firmware"; ok=0; continue; }
  h=$(md5sum $f | cut -c1-8); [ $h = ${x#*:} ] && echo "  $f: $h MATCH" || { echo "  $f: $h different"; ok=0; }; done
if [ $ok = 1 ]; then cp libobjectcapture*.so "$OUT/"; echo "$n | $v" > "$OUT/source.txt"; echo "== CLEAR: official Samsung files, saved in ~/stock_engine - the build will use these"; elif [ -s libobjectcapture.arcsoft.so ] && [ -s libobjectcapture_jni.arcsoft.so ]; then
  K=~/stock_engine_try/$v; mkdir -p "$K"; cp libobjectcapture*.so "$K/"; echo "$n | $v" > "$K/source.txt"; echo "== different version, saved in ~/stock_engine_try/$v - test it with: bash tools/clock_engine.sh ~/stock_engine_try/$v"
else echo "== no match in this firmware"; fi
cd ~; rm -rf "$W"
