#!/bin/bash
# v2.3: make the setup-wizard install option really work (see ur_setupmode.sh).
# Run on the laptop: bash config/v2.3/setupmode.sh
set -e
H=$(cd "$(dirname "$0")" && pwd)
S=${S:-~/s26fe/sys17/system/system}; B=$S/build.prop; R=$S/etc/init/ur_perf.rc
sed -i '/^ro.setupwizard.mode=/d; /^persist.sys.setupwizard=/d' "$B"
install -m 0755 "$H/ur_setupmode.sh" "$S/etc/ur_setupmode.sh"
python3 ~/addcfg.py etc/ur_setupmode.sh >/dev/null 2>&1 || true
grep -q 'ur_setupmode.sh' "$R" || cat >> "$R" <<'RC'

on post-fs-data
    exec u:r:shell:s0 root root -- /system/bin/sh /system/etc/ur_setupmode.sh
RC
echo "build.prop wizard lines left: $(grep -cE '^(ro.setupwizard.mode|persist.sys.setupwizard)=' "$B" || true)"
grep -n 'ur_setupmode' "$R"
