rm -f /tmp/ur_choices
if [ "$UR_OTA" = 1 ] && { [ -f /cache/ur_choices ] || [ -f /data/ur_choices ]; }; then
    # Update from UR Updater: keep the options from the last install
    cp /cache/ur_choices /tmp/ur_choices 2>/dev/null || cp /data/ur_choices /tmp/ur_choices
    ui_print "  OTA update: using your saved install options"
elif [ -f /tmp/aroma/ur.prop ]; then
    # Touch choices from AROMA-Next
    ui_print "  Install options picked in the touch installer"
    R=$(grep '^root=' /tmp/aroma/ur.prop | cut -d= -f2)
    for k in gmail maps youtube photos bixby weather voice opencam shelter setupwiz; do
        v=$(grep "^$k=" /tmp/aroma/ur.prop | cut -d= -f2); echo "$k=${v:-0}" >> /tmp/ur_choices
    done
    for k in apatch sukisu ksu; do
        if [ "$R" = "$k" ]; then echo "$k=1" >> /tmp/ur_choices; else echo "$k=0" >> /tmp/ur_choices; fi
    done
    sed 's/^/     /' /tmp/ur_choices | while read l; do ui_print "$l"; done
else
