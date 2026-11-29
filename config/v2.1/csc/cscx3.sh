#!/bin/bash
# Extract S26 FE OXM CSC (optics/prism) to ~/csc_oxm - run: bash cscx3.sh
set -e
W=~/csc_oxm && rm -rf $W && mkdir -p $W && cd $W
unzip -o -j ~/Downloads/CSC_OXM_S741BOXM2AZI5_*.tar.md5.zip >/dev/null
tar -xf CSC_OXM_*.tar.md5
for p in optics prism; do
  lz4 -dfq $p.img.lz4 $p.img
  file -b $p.img | grep -qi sparse && { simg2img $p.img $p.raw && mv $p.raw $p.img; }
  mkdir -p $p && fsck.erofs --extract=$W/$p $p.img >/dev/null 2>&1 || debugfs -R "rdump / $W/$p" $p.img >/dev/null 2>&1
  echo "$p: $(find $p -type f | wc -l) files"
done
L=$(ls optics/configs/carriers/single); echo "== $(echo $L | wc -w) carriers:"; echo $L
echo "== default language for a few:"
for c in BTU XAC XEU DBT XEF OXM; do
  f=$(grep -rlsE "<(DefLanguage|DefLanguageNoSIM)>" prism/etc/carriers/single/$c optics/configs/carriers/single/$c 2>/dev/null | head -1)
  [ -n "$f" ] && echo "$c: $(grep -ohE '<DefLanguage(NoSIM)?>[^<]*' $f | head -2 | tr '\n' ' ')" || echo "$c: (not in this CSC)"
done
