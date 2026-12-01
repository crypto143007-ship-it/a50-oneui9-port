#!/system/bin/sh
# Early boot (post-fs-data): skip the setup wizards unless "Samsung setup wizard" was picked
# in the installer. Replaces the fixed ro.setupwizard.mode=DISABLED / persist.sys.setupwizard=FINISH
# that used to be in build.prop (those made the wizard skip every step even when chosen).
C=/data/ur_choices; [ -f $C ] || C=/cache/ur_choices; [ -f $C ] && . $C
if [ "$setupwiz" != 1 ]; then
  setprop ro.setupwizard.mode DISABLED
  setprop persist.sys.setupwizard FINISH
fi
