#!/bin/bash
# List floating features that are in an old floating_feature.xml but not in the ROM's.
# Usage: bash tools/ffold.sh /path/to/old_floating_feature.xml
O=${1:?give the old floating_feature.xml path}
python3 - "$O" ~/s26fe/sys17/system/system/etc/floating_feature.xml <<'PY'
import re, sys
def load(f): return dict(re.findall(r'<SEC_FLOATING_FEATURE_(\w+)>([^<]*)</', open(f, errors='ignore').read()))
o, c = load(sys.argv[1]), load(sys.argv[2])
only = sorted(o.keys() - c.keys())
print(f"old {len(o)} | rom {len(c)} | only in old: {len(only)}")
for k in only: print(f"  + {k} = {o[k][:60]}")
PY
