package com.ultimaterom.updater;

import android.content.Context;
import android.content.SharedPreferences;

/** Ultimate Settings: ROM tweaks applied with root, re-applied at every boot. */
public class Tweaks {
    public static final String[] ANIM = {"0.5x", "0.75x (default)", "1x (Samsung)"};
    public static final String[] ANIM_VAL = {"0.5", "0.75", "1.0"};
    public static final String[] CPU = {"Battery", "Balanced (default)", "Performance"};
    public static final String[] MEM = {"Battery", "Balanced (default)", "Multitask"};

    static SharedPreferences prefs(Context c) { return c.getSharedPreferences("tweaks", Context.MODE_PRIVATE); }

    static String animCmd(int i) {
        String v = ANIM_VAL[i];
        return "settings put global window_animation_scale " + v + "; settings put global transition_animation_scale " + v
             + "; settings put global animator_duration_scale " + v;
    }

    static String cpuCmd(int i) {
        String p4 = "/sys/devices/system/cpu/cpufreq/policy4", p0 = "/sys/devices/system/cpu/cpufreq/policy0";
        switch (i) {
            case 0:  // Battery: cap big cores at 1.77 GHz, slower ramp-up
                return "echo 1768000 > " + p4 + "/scaling_max_freq; echo 1040000 > " + p4 + "/scaling_min_freq; "
                     + "echo 8000 > " + p4 + "/energy_adaptive/up_rate_limit_us; echo 4000 > " + p0 + "/energy_adaptive/up_rate_limit_us";
            case 2:  // Performance: full speed, fast ramp-up
                return "echo 2314000 > " + p4 + "/scaling_max_freq; echo 1248000 > " + p4 + "/scaling_min_freq; "
                     + "echo 500 > " + p4 + "/energy_adaptive/up_rate_limit_us; echo 500 > " + p0 + "/energy_adaptive/up_rate_limit_us";
            default: // Balanced = kernel defaults
                return "echo 2314000 > " + p4 + "/scaling_max_freq; echo 1040000 > " + p4 + "/scaling_min_freq; "
                     + "echo 4000 > " + p4 + "/energy_adaptive/up_rate_limit_us; echo 4000 > " + p0 + "/energy_adaptive/up_rate_limit_us";
        }
    }

    static String memCmd(int i) {
        String vm = "/proc/sys/vm/";
        switch (i) {
            case 0:  return "echo 60 > " + vm + "swappiness; echo 100 > " + vm + "vfs_cache_pressure";   // Battery: less zram work
            case 2:  return "echo 150 > " + vm + "swappiness; echo 60 > " + vm + "vfs_cache_pressure";   // Multitask: keep more apps
            default: return "echo 100 > " + vm + "swappiness; echo 80 > " + vm + "vfs_cache_pressure";   // Balanced (ROM default)
        }
    }

    static String allCmds(Context c) {
        SharedPreferences p = prefs(c);
        StringBuilder sb = new StringBuilder();
        if (p.contains("cpu")) sb.append(cpuCmd(p.getInt("cpu", 1))).append("; ");
        if (p.contains("mem")) sb.append(memCmd(p.getInt("mem", 1))).append("; ");
        return sb.toString();   // animation is a saved setting, no need to re-apply at boot
    }

    /** Called from BootReceiver: re-apply CPU/memory profiles (kernel values reset on reboot). */
    static void applyAtBoot(Context c) {
        String cmd = allCmds(c);
        if (!cmd.isEmpty()) new Thread(() -> Ota.su(cmd)).start();
    }
}
