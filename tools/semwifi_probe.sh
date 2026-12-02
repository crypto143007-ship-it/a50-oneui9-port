#!/bin/bash
# Show how Samsung's wifi service decides supportWifiAp5GBasedOnCountry() (pulls jars from the phone).
W=/tmp/semwifi; mkdir -p $W; cd $W
S=${S:-~/s26fe/sys17/system/system}
for j in $(adb shell "ls /apex/com.android.wifi/javalib/*.jar /apex/com.android.wifi/javalib/* 2>/dev/null" | tr -d '\r' | sort -u); do
  b=$(basename $j); [ -f $b ] || adb pull $j $b >/dev/null 2>&1; echo "pulled $b $(stat -c %s $b 2>/dev/null)"
done
for b in $(ls $S/framework/*.jar) $(ls $W/*.jar 2>/dev/null); do
  unzip -p $b '*.dex' 2>/dev/null | grep -aq 'supportWifiAp5GBasedOnCountry' && { cp -n $b $W/ 2>/dev/null; HIT="$HIT $(basename $b)"; }
done
echo "jars with it:$HIT"
for b in $HIT; do
  [ -d d_$b ] || java -jar ~/softap/apktool.jar d -r -f -o d_$b $b >/dev/null 2>&1
  for f in $(grep -rl 'method.*supportWifiAp5GBasedOnCountry()Z' d_$b); do
    echo "== ${f#*/smali*/}"
    sed -n '/method.*supportWifiAp5GBasedOnCountry()Z/,/end method/p' $f | grep -E 'invoke|const|if-|sget|iget|return' | head -30
  done
done
