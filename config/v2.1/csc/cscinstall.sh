#!/bin/bash
# Step B: put the merged CSC into the ROM system tree + init rc that mounts it. Run: bash cscinstall.sh
set -e
S=~/s26fe/sys17/system/system; D=$S/etc/ur_csc; M=~/csc_merged
rm -rf $D && mkdir -p $D/prism
cp -a $M/optics $D/
cp -a $M/prism/etc $M/prism/media $D/prism/
# fixed English default (automatic re-applied the SIM language every boot)
grep -rlE "<DefLanguage>" $D | xargs sed -i -E 's|<DefLanguage>[^<]*<|<DefLanguage>en_US<|; s|<DefLanguageNoSIM>[^<]*<|<DefLanguageNoSIM>en_US<|'
cat > $S/etc/init/ur_csc.rc <<'RC'
# Ultimate ROM: S26 FE CSC (OWO + OXM, EUX fallback). The A50 has no optics/prism partitions.
on post-fs-data
    mount none /system/etc/ur_csc/optics /optics bind
    mount none /system/etc/ur_csc/prism /prism bind
RC
python3 ~/addcfg.py etc/ur_csc
python3 ~/addcfg.py etc/init/ur_csc.rc
echo "ROM CSC: $(du -sh $D | cut -f1) | carriers: $(ls $D/optics/configs/carriers/single | wc -l)"
cat $S/etc/init/ur_csc.rc | tail -2
