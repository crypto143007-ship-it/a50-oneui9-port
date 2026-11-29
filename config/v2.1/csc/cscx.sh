#!/bin/bash
# Extract S26 FE CSC (optics/prism) - run on laptop: bash cscx.sh
set -e
W=~/csc && mkdir -p $W && cd $W
unzip -o -j ~/Downloads/S741BXXS2AZI3_S741BOWO2AZI3_S741BXXS2AZI3_ZTO.zip "CSC_OWO_*.tar.md5" -d $W >/dev/null
tar -xf CSC_OWO_*.tar.md5
ls -1
for p in optics prism; do
  [ -f $p.img.lz4 ] && lz4 -dfq $p.img.lz4 $p.img
  [ -f $p.img ] || { echo "no $p.img"; continue; }
  T=$(file -b $p.img | cut -c1-60); echo "$p.img: $T"
  rm -rf $p && mkdir $p
  if echo "$T" | grep -qi erofs; then
    fsck.erofs --extract=$W/$p $p.img >/dev/null 2>&1 || extract.erofs -i $p.img -x -o $p >/dev/null 2>&1
  else
    simg2img $p.img $p.raw 2>/dev/null && mv $p.raw $p.img || true
    debugfs -R "rdump / $W/$p" $p.img >/dev/null 2>&1 || 7z x -o$p $p.img >/dev/null
  fi
  echo "$p: $(find $p -type f | wc -l) files"
done
echo "== carrier folders =="; ls optics/configs/carriers/ 2>/dev/null | head; ls optics/configs/carriers/single 2>/dev/null | tr '\n' ' ' | cut -c1-400; echo
find optics -name "customer_carrier_feature.json" | head -3
