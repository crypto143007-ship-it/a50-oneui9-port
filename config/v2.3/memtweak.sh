#!/bin/bash
# v2.3: full port of lecilo2605's A50 Balanced Multitask v11.0 (v2.2 only had part of it)
# Run on the laptop: bash config/v2.3/memtweak.sh
#   - all of the module's props go into system build.prop (replacing the v2.2 UR_PERF block)
#   - props the vendor build.prop also sets are changed there too (vendor wins over system)
#   - ur_mem.sh = the module's service.sh: runs 10 s after boot, then restarts LMKD
set -e
H=$(cd "$(dirname "$0")" && pwd)
S=${S:-~/s26fe/sys17/system/system}; B=$S/build.prop; R=$S/etc/init/ur_perf.rc
VB=${VB:-~/cmp/v17/build.prop}
[ -f "$B" ] || { echo "missing $B"; exit 1; }

# 1. system build.prop: replace the old block with all module props
sed -i '/# UR_PERF_START/,/# UR_PERF_END/d' "$B"
{ echo "# UR_PERF_START - lecilo2605 A50 Balanced Multitask v11.0 (128-process, tuned DHA, no Chimera kills)"
  grep -E '^[a-z]' "$H/lecilo_system.prop"
  echo "# UR_PERF_END"; } >> "$B"

# 2. vendor build.prop: same values for any key it also sets
if [ -f "$VB" ]; then
  n=0
  while IFS='=' read -r k v; do
    if grep -q "^$k=" "$VB"; then sed -i "s|^$k=.*|$k=$v|" "$VB"; n=$((n+1)); fi
  done < <(grep -E '^[a-z]' "$H/lecilo_system.prop")
  echo "vendor build.prop: $n values updated"
else
  echo "WARNING: vendor build.prop not found at $VB - set VB=/path/to/vendor/build.prop and re-run"
fi

# 3. boot script + init service (runs after boot like the module's service.sh)
install -m 0755 "$H/ur_mem.sh" "$S/etc/ur_mem.sh"
grep -q "start ur_mem" "$R" || sed -i 's/^on property:sys.boot_completed=1$/&\n    start ur_mem/' "$R"
grep -q "^service ur_mem" "$R" || cat >> "$R" <<'RC'

service ur_mem /system/bin/sh /system/etc/ur_mem.sh
    user root
    group root system
    seclabel u:r:shell:s0
    disabled
    oneshot
RC
python3 ~/addcfg.py etc/ur_mem.sh 2>/dev/null || echo "note: run addcfg for etc/ur_mem.sh if your tree needs fs_config entries"
echo "system build.prop: $(sed -n '/# UR_PERF_START/,/# UR_PERF_END/p' "$B" | grep -c '=') props"
grep -n "ur_mem" "$R"
