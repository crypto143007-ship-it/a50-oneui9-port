#!/bin/bash
# Add AROMA-Next touch installer to the Ultimate ROM zip folder. Run on the laptop: bash aroma_setup.sh
set -e
Z=~/s26fe/zipdir; G=$Z/META-INF/com/google/android; D=~/Downloads
[ -f $G/updater-script ] || { echo "no updater-script in $G"; exit 1; }
# 1) backup the current installer once
[ -d ~/zipdir_META-INF.before_aroma ] || cp -a $Z/META-INF ~/zipdir_META-INF.before_aroma
# 2) get AROMA-Next (base installer package)
cd /tmp && rm -rf ani && mkdir ani && cd ani
curl -fL -o ani.zip https://github.com/Miustone/AROMA-Next-Installer/releases/latest/download/AROMA-Next-Installer.zip
unzip -q ani.zip
A=/tmp/ani/META-INF/com/google/android
ls $A/bin/aroma_installer-arm64 >/dev/null
# 3) our installer becomes update-binary-installer, AROMA's dispatcher becomes update-binary
[ -f $G/update-binary-installer ] || mv $G/update-binary $G/update-binary-installer
cp $A/update-binary $G/update-binary
cp -a $A/bin $G/
rm -rf $G/aroma && cp -a $A/aroma $G/
cp $D/aroma-config $G/aroma-config
# 4) updater-script: use AROMA choices if present, volume keys otherwise
python3 - $G/updater-script $D/choices_block.sh <<'PY'
import sys
f,blk=sys.argv[1],open(sys.argv[2]).read()
s=open(f).read()
if '/tmp/aroma/ur.prop' in s: sys.exit('updater-script already patched')
a='rm -f /tmp/ur_choices\n'; b='ur_ask "KernelSU root (use INSTEAD of APatch)?" ksu\n'
assert a in s and b in s, 'anchor lines not found'
s=s.replace(a,blk,1).replace(b,b+'fi\n',1)
open(f,'w').write(s); print('updater-script patched')
PY
echo "--- META-INF now:"; ls $G; ls $G/bin
