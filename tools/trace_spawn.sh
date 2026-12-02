#!/bin/bash
# Kernel-trace what netd's dnsmasq child does (fork / exec / exit) for 15 s. Turn the hotspot on while it runs.
cat > /tmp/ts.sh <<'P'
T=/sys/kernel/tracing; [ -d $T/events ] || T=/sys/kernel/debug/tracing
[ -d $T/events ] || mount -t debugfs none /sys/kernel/debug 2>/dev/null; [ -d $T/events ] || T=/sys/kernel/debug/tracing
[ -d $T/events/sched ] || { echo "no tracefs ($T)"; exit 1; }
echo 0 > $T/tracing_on; echo > $T/trace; echo 8192 > $T/buffer_size_kb
for e in sched_process_fork sched_process_exec sched_process_exit; do echo 1 > $T/events/sched/$e/enable; done
[ -d $T/events/signal ] && echo 1 > $T/events/signal/signal_deliver/enable
for e in sys_enter sys_exit; do echo "common_pid > $$" > $T/events/raw_syscalls/$e/filter; echo 1 > $T/events/raw_syscalls/$e/enable; done
N=$(pidof netd); echo "netd pid $N - turn the hotspot on now"
echo 1 > $T/tracing_on; sleep 15; echo 0 > $T/tracing_on
for e in sched_process_fork sched_process_exec sched_process_exit; do echo 0 > $T/events/sched/$e/enable; done
[ -d $T/events/signal ] && echo 0 > $T/events/signal/signal_deliver/enable
for e in sys_enter sys_exit; do echo 0 > $T/events/raw_syscalls/$e/enable; echo 0 > $T/events/raw_syscalls/$e/filter; done
C=$(grep -oE "comm=(netd|binder:${N}_[0-9]+) pid=[0-9]+ child_comm=[^ ]+ child_pid=[0-9]+" $T/trace | grep -oE "child_pid=[0-9]+" | cut -d= -f2 | tr '\n' ' ' | sed 's/ *$//; s/ /|/g')
grep -E "sched_process_(exec|exit)|signal_deliver|sys_(enter|exit)" $T/trace | grep -E "(-| pid=| old_pid=)($C)( |\]|$)" | sed -E 's/^ +//; s/ +/ /g' | grep -vE "NR 134 |NR 135 " | cut -c1-160 | tail -60
echo "--- done"
P
adb push /tmp/ts.sh /data/local/tmp/ts.sh >/dev/null && adb shell su -c "sh /data/local/tmp/ts.sh"
