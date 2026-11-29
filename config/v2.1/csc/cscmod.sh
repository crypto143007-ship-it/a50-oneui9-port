#!/bin/bash
# Build a SukiSU test module: S26 FE CSC (optics/prism) + diagnostics. Run on laptop: bash cscmod.sh
set -e
cd ~/csc && rm -rf mod && mkdir -p mod
cp -a optics prism mod/
cat > mod/module.prop <<'P'
id=ur_csc_test
name=UR CSC test (S26 FE optics/prism)
version=1
versionCode=1
author=shumway66
description=Test: mounts S26 FE CSC on /optics and /prism, logs carrier info to /data/local/tmp/csc_diag.txt
P
cat > mod/post-fs-data.sh <<'P'
MODDIR=${0%/*}
mount -o bind $MODDIR/optics /optics
mount -o bind $MODDIR/prism /prism
P
cat > mod/service.sh <<'P'
O=/data/local/tmp/csc_diag.txt
sleep 60
{
echo "== mps_code: $(cat /efs/imei/mps_code.dat 2>&1)"
echo "== efs imei dir:"; ls /efs/imei 2>&1
echo "== props:"; getprop | grep -iE "sales|carrierid|omc|csc|mdc\." 
echo "== /optics:"; ls /optics/configs/carriers/single 2>&1 | tr '\n' ' '
echo; echo "== carrier-feature lines in 20s:"
logcat -c; sleep 20; logcat -d | grep -cE "FeatureUtil|SemCarrierFeature"
logcat -d | grep -E "SemCarrierFeature|FeatureUtil|OmcService|OMC" | head -15
} > $O 2>&1
chmod 644 $O
P
cd mod && rm -f ~/ur_csc_test.zip && zip -qr ~/ur_csc_test.zip . && ls -lh ~/ur_csc_test.zip
adb push ~/ur_csc_test.zip /sdcard/Download/ && echo "pushed to phone Download folder"
