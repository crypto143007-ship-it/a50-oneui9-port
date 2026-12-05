#!/bin/bash
# v2.4 (#10): hide the second "Files" icon (Android DocumentsUI). Android 17 doesn't let shell/root
# change components of protected Google apps, but the system user (1000) may - so an init service
# running as system does it after boot. The file picker (DocumentsUI itself) keeps working.
# Run on the laptop: bash config/v2.4/hidefiles.sh
set -e
S=${S:-~/s26fe/sys17/system/system}; R=$S/etc/init/ur_perf.rc
grep -q 'ur_hidefiles' "$R" || cat >> "$R" <<'RC'

service ur_hidefiles /system/bin/sh -c "pm disable --user 0 com.google.android.documentsui/com.android.documentsui.LauncherActivity"
    user system
    group system
    oneshot
    disabled
    seclabel u:r:shell:s0

on property:sys.boot_completed=1
    start ur_hidefiles
RC
grep -n 'ur_hidefiles' "$R"
