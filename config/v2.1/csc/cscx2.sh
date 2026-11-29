#!/bin/bash
# Step 2: unsparse + extract optics/prism/omr - run: bash cscx2.sh
cd ~/csc || exit 1
command -v simg2img >/dev/null || sudo apt install -y android-sdk-libsparse-utils >/dev/null
[ -f omr.img.lz4 ] && lz4 -dfq omr.img.lz4 omr.img
for p in optics prism omr; do
  [ -f $p.img ] || continue
  file -b $p.img | grep -qi sparse && { simg2img $p.img $p.raw && mv $p.raw $p.img; }
  T=$(file -b $p.img | cut -c1-50); echo "$p.img: $T"
  rm -rf $p && mkdir $p
  if echo "$T" | grep -qi erofs; then
    fsck.erofs --extract=$PWD/$p $p.img >/dev/null 2>&1
  else
    debugfs -R "rdump / $PWD/$p" $p.img >/dev/null 2>&1
  fi
  echo "   $p: $(find $p -type f | wc -l) files"
done
echo "== carriers =="; find optics prism omr -maxdepth 4 -type d -iname "*carrier*" | head -5
ls optics/configs/carriers/single 2>/dev/null | tr '\n' ' ' | cut -c1-500; echo
find optics prism omr -name "customer_carrier_feature.json" | head -3
