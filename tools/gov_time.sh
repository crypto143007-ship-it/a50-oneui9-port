#!/bin/bash
# How long the CPU has spent at each speed since boot, and how much of that was at top speed. Only reads.   bash tools/gov_time.sh
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "!! phone not connected (adb)"; exit 1; }
sh_(){ adb shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
D=/sys/devices/system/cpu/cpufreq; echo "ROM $(sh_ getprop ro.ur.version)   kernel $(sh_ uname -r)   up $(sh_ cat /proc/uptime | awk '{printf "%.1f h", $1/3600}')"
for p in 0 4; do F=$D/policy$p/stats/time_in_state; T=$(sh_ cat $F); [ -n "$T" ] || T=$(sh_ "su -c 'cat $F'")
  echo "== $([ $p = 0 ] && echo small || echo big) cores: $(sh_ cat $D/policy$p/scaling_governor)"
  echo "$T" | awk 'NF==2{f[NR]=$1;t[NR]=$2;s+=$2;if($1>m){m=$1;mt=$2};n=NR} END{if(!s){print "  could not read the times";exit} printf "  AT TOP SPEED: %.0f%% of awake time\n",100*mt/s; for(i=1;i<=n;i++) if(t[i]/s>=0.01) printf "  %5d MHz  %3.0f%%\n",f[i]/1000,100*t[i]/s}'
done
echo "== limits"; for p in 0 4; do ls=$(sh_ "ls $D/policy$p/energy_adaptive $D/energy_adaptive 2>/dev/null; for f in $D/policy$p/energy_adaptive/*; do echo \$f \$(cat \$f 2>/dev/null); done" | grep / | sed 's#.*/##' | paste -sd'|'); echo "  policy$p: $ls"; done
