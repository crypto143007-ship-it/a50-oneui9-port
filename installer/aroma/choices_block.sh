rm -f /tmp/ur_choices
if [ -f /tmp/aroma/ur.prop ]; then
    # Touch choices from AROMA-Next
    ui_print "  Install options picked in the touch installer"
    R=$(grep '^root=' /tmp/aroma/ur.prop | cut -d= -f2)
    for k in gmail maps youtube photos bixby weather voice opencam shelter; do
        v=$(grep "^$k=" /tmp/aroma/ur.prop | cut -d= -f2); echo "$k=${v:-0}" >> /tmp/ur_choices
    done
    for k in apatch sukisu ksu; do
        if [ "$R" = "$k" ]; then echo "$k=1" >> /tmp/ur_choices; else echo "$k=0" >> /tmp/ur_choices; fi
    done
    sed 's/^/     /' /tmp/ur_choices | while read l; do ui_print "$l"; done
else
