#!/bin/bash
# Find what SELinux blocks when Chrome starts its renderers. Run on the laptop: bash tools/chrome_diag.sh
# Needs the phone on adb + root, unlocked. Live-only: a reboot undoes everything. Ends PERMISSIVE.
H=$(cd "$(dirname "$0")" && pwd); L=/tmp/chrome_diag; rm -rf $L; mkdir -p $L
root(){ adb shell "su -c '$1'"; }
[ "$(root 'id -u' | tr -d '\r')" = 0 ] || { echo "NO ROOT - re-patch in APatch, then run this again"; exit 1; }
summ(){ grep -h "avc:" "$@" | grep denied | sed -E 's/.*denied +\{ ([^}]*)\}.*(scontext=[^ ]+ tcontext=[^ ]+ tclass=[^ ]+)( permissive=[01])?.*/\1 \2\3/; s/:s0[^ ]*//g; s/\r//' | sort | uniq -c | sort -rn; }
open(){ adb shell am force-stop com.android.chrome; sleep 1; adb logcat -c
  adb shell am start -a android.intent.action.VIEW -d https://example.com com.android.chrome >/dev/null; sleep 25
  adb logcat -d > $L/$1.log; root dmesg > $L/$1.k; }
res(){ echo "renderers started: $(grep -c 'Start proc.*andboxedProcessService' $L/$1.log)  app zygote failures: $(grep -c 'AppZygote: Error connecting' $L/$1.log)"
  grep -E "AppZygote: (Error|java|Caused)|zygote_next: |E SELinux|setcontext" $L/$1.log | cut -c1-200 | uniq | head -${2:-12}
  root "ps -A | grep -E \"zygote_n|chrome\"" | tr -d "\r"; }

root 'setenforce 1'
echo "=== 1. as booted: $(root getenforce) ==="
echo "test rules in the flashed policy:"; root 'grep typepermissive /system/etc/selinux/plat_sepolicy.cil'
root dmesg > $L/boot.k; grep -E "init:.*zygote_next" $L/boot.k | cut -c1-180 | tail -6
open enforcing; res enforcing
echo "=== 2. enforcing, hidden denials shown ==="
adb push $H/avc_reveal.sh /data/local/tmp/ >/dev/null 2>&1
root 'sh /data/local/tmp/avc_reveal.sh' | tee $L/reveal.txt
if grep -q "^LOADED" $L/reveal.txt; then echo "mode: $(root getenforce)"
else echo "(policy did not load - testing with the normal one)"; root 'setenforce 1; getenforce'; fi
open reveal; res reveal
echo "--- denials, zygote/chrome related"; summ $L/reveal.log $L/reveal.k > $L/den.txt
grep -E "zygote|isolated_app|webview" $L/den.txt | head -40
echo "--- other denials"; grep -vE "zygote|isolated_app|webview" $L/den.txt | head -15
echo "=== 3. permissive, zygote_next NOT restarted ==="
root 'setenforce 0; getenforce'; open permissive; res permissive 6
echo "=== done - does example.com show on the phone now? ==="
