#!/bin/bash
# Kernel-trace what netd's dnsmasq child does (fork / exec / exit) for 15 s. Turn the hotspot on while it runs.
cat > /tmp/ts.sh <<'P'
T=/sys/kernel/tracing; [ -d $T/events ] || T=/sys/kernel/debug/tracing
[ -d $T/events ] || mount -t debugfs none /sys/kernel/debug 2>/dev/null; [ -d $T/events ] || T=/sys/kernel/debug/tracing
[ -d $T/events/sched ] || { echo "no tracefs ($T)"; exit 1; }
echo 0 > $T/tracing_on; echo > $T/trace; echo 8192 > $T/buffer_size_kb
for e in sched_process_fork sched_process_exec sched_process_exit; do echo 1 > $T/events/sched/$e/enable; done
[ -d $T/events/signal ] && echo 1 > $T/events/signal/signal_deliver/enable
N=$(pidof netd); echo "netd pid $N - turn the hotspot on now"
echo 1 > $T/tracing_on; sleep 15; echo 0 > $T/tracing_on
for e in sched_process_fork sched_process_exec sched_process_exit; do echo 0 > $T/events/sched/$e/enable; done
[ -d $T/events/signal ] && echo 0 > $T/events/signal/signal_deliver/enable
grep -E "parent_pid=$N |netd-|dnsmasq|filename=/system/bin/dnsmasq" $T/trace | grep -vE 'parent_comm=netd child_comm=netd.*(Binder|binder)' | head -40
echo "--- done"
P
adb push /tmp/ts.sh /data/local/tmp/ts.sh >/dev/null && adb shell su -c "sh /data/local/tmp/ts.sh"
