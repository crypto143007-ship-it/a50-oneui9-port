#!/bin/bash
# Test module: wraps /system/bin/dnsmasq to record the exact args netd uses + its stderr.
# After hotspot fails:  adb shell su -c "cat /data/local/tmp/dnsmasq.*"
# Remove the module afterwards (APatch) - debugging only.
set -e
M=$(mktemp -d); mkdir -p $M/system/bin
cp ${S:-~/s26fe/sys17/system/system}/bin/dnsmasq $M/system/bin/dnsmasq.real   # tree copy (phone copy may be the wrapper)
cat > $M/system/bin/dnsmasq <<'W'
#!/system/bin/sh
echo "$(date) uid=$(id -u) ctx=$(cat /proc/self/attr/current) args: $*" >> /data/local/tmp/dnsmasq.args
exec /system/bin/dnsmasq.real "$@" 2>>/data/local/tmp/dnsmasq.err
W
chmod 755 $M/system/bin/*
printf 'id=ur_dnsmasq_trace\nname=UR dnsmasq trace (debug)\nversion=v1\nversionCode=1\nauthor=Ultimate ROM\ndescription=debug only\n' > $M/module.prop
rm -f ~/UR_dnsmasq_trace.zip; (cd $M && zip -qr ~/UR_dnsmasq_trace.zip .); rm -rf $M
adb push ~/UR_dnsmasq_trace.zip /sdcard/Download/ >/dev/null
adb shell su -c "'touch /data/local/tmp/dnsmasq.args /data/local/tmp/dnsmasq.err; chmod 666 /data/local/tmp/dnsmasq.*; /data/adb/apd module install /sdcard/Download/UR_dnsmasq_trace.zip'" | tail -2
echo "Installed. Reboot, try Wi-Fi sharing hotspot, then: adb shell su -c \"cat /data/local/tmp/dnsmasq.*\""
