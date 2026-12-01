#----- save install options for first boot -----#
is_mounted /cache || mount /cache 2>/dev/null
mkdir -p /cache && cp -f /tmp/ur_choices /cache/ur_choices && chmod 0644 /cache/ur_choices
# second copy in /data (if mounted) - first boot also keeps both copies in sync
{ is_mounted /data || mount /data; } 2>/dev/null && cp -f /tmp/ur_choices /data/ur_choices 2>/dev/null && chmod 0644 /data/ur_choices
rm -f /data/local/tmp/.ur_setup_done 2>/dev/null
ui_print "   - Install options saved"
#------------------------------------------------#
