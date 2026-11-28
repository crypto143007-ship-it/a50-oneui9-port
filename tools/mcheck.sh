#!/bin/bash
# Extract M215F / M315F vendor and check Fresh's modem files against them
extract() {  # $1=zip  $2=outdir
  local ZIP="$1" OUT="$2"
  rm -rf "$OUT"; mkdir -p "$OUT/work" "$OUT/fs"; cd "$OUT/work" || return
  unzip -o "$ZIP" 'AP_*' >/dev/null
  local AP=$(ls AP_*.tar.md5 AP_*.tar 2>/dev/null | head -1); echo "  AP=$AP"
  local V=""
  if tar tf "$AP" | grep -qiE '^vendor\.img.*lz4'; then
    local M=$(tar tf "$AP" | grep -iE '^vendor\.img.*lz4' | head -1); tar xf "$AP" "$M"; lz4 -d -f "$M" vendor.img >/dev/null
    if file vendor.img | grep -qi sparse; then simg2img vendor.img vendor.raw; V=vendor.raw; else V=vendor.img; fi
  else
    local M=$(tar tf "$AP" | grep -iE '^super\.img.*lz4' | head -1); tar xf "$AP" "$M"; lz4 -d -f "$M" super.img >/dev/null
    simg2img super.img super.raw && rm -f super.img "$M"
    for p in vendor vendor_a; do python3 ~/lpunpack_py/lpunpack.py --partition=$p super.raw "$OUT/work" >/dev/null 2>&1; done
    [ -f vendor.img ] || [ -f vendor_a.img ] || python3 ~/lpunpack_py/lpunpack.py super.raw "$OUT/work" >/dev/null 2>&1
    V=$(ls vendor_a.img vendor.img 2>/dev/null | head -1)
    rm -f super.raw
  fi
  echo "  vendor image: $V"
  if file "$V" | grep -qi erofs; then fsck.erofs --extract="$OUT/fs" "$V" 2>/dev/null
  else debugfs -R "rdump / $OUT/fs" "$V" 2>/dev/null; fi
  echo "  files: $(find "$OUT/fs" -type f | wc -l)"
  rm -f "$OUT/work"/*.lz4 "$OUT/work"/AP_* 2>/dev/null
}
for T in M215F M315F; do
  Z=$(ls -t ~/Downloads/*${T}*.zip 2>/dev/null | head -1)
  [ -z "$Z" ] && { echo "== $T: no zip found =="; continue; }
  echo "== $T: $(basename "$Z") =="
  extract "$Z" ~/${T}_stock
  echo "  IRadio versions: $(grep -rhoE '@1\.[0-9]::IRadio' ~/${T}_stock/fs/etc/vintf 2>/dev/null | sort -u | tr '\n' ' ')"
done
echo
echo "=== Fresh modem files vs official M21/M31 (byte match) ==="
cd ~
find ~/M215F_stock/fs ~/M315F_stock/fs -type f -exec md5sum {} + 2>/dev/null > /tmp/m_idx.txt
for f in bin/hw/rild lib64/libsecril-client.so lib64/libsec-ril.so \
         etc/vintf/manifest/vendor.samsung.hardware.radio_manifest_2_31.xml \
         etc/vintf/manifest/vendor.samsung.hardware.sehradio_manifest_2_31.xml; do
  h=$(md5sum < ~/frshvnd/$f 2>/dev/null | cut -c1-32)
  m=$(grep "^$h " /tmp/m_idx.txt | head -1 | awk '{print $2}')
  printf "%-62s %s\n" "$f" "${m:-NO MATCH}"
done
