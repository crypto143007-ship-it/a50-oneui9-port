#!/bin/bash
# Show how Samsung's wifi service decides supportWifiAp5GBasedOnCountry() (pulls jars from the phone).
W=/tmp/semwifi; mkdir -p $W; cd $W
for j in $(adb shell "ls /system/framework/*wifi*.jar /apex/com.android.wifi/javalib/*.jar 2>/dev/null"); do
  b=$(basename $j); [ -f $b ] || adb pull -q $j $b >/dev/null 2>&1
  unzip -p $b '*.dex' 2>/dev/null | grep -q supportWifiAp5GBasedOnCountry && HIT="$HIT $b"
done
echo "jars with it:$HIT"
for b in $HIT; do
  [ -d d_$b ] || java -jar ~/softap/apktool.jar d -r -f -o d_$b $b >/dev/null 2>&1
  for f in $(grep -rl 'method.*supportWifiAp5GBasedOnCountry()Z' d_$b); do
    echo "== ${f#*/smali*/}"
    sed -n '/method.*supportWifiAp5GBasedOnCountry()Z/,/end method/p' $f | grep -E 'invoke|const|if-|sget|iget|return' | head -30
  done
done
