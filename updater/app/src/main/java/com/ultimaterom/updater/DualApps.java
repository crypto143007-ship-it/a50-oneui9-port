package com.ultimaterom.updater;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.*;

/**
 * Dual Messenger for any app. Samsung keeps cloned apps in user 95 (the
 * "Dual apps" profile); Settings only offers a short whitelist, but with root
 * any installed app can be added to or removed from that profile.
 */
public class DualApps {
    public static final int DUAL_USER = 95;

    /** Run a root command and return its output (null if root was denied). */
    static String suOut(String cmd) {
        try {
            Process p = Runtime.getRuntime().exec(new String[]{"su", "-c", cmd});
            StringBuilder sb = new StringBuilder();
            try (BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()))) {
                String l; while ((l = r.readLine()) != null) sb.append(l).append('\n');
            }
            return p.waitFor() == 0 ? sb.toString() : null;
        } catch (Exception e) { return null; }
    }

    /** true if the Dual apps profile exists (made the first time Dual Messenger is used). */
    static boolean profileExists() {
        String out = suOut("pm list users");
        return out != null && out.contains("{" + DUAL_USER + ":");
    }

    /** Packages currently cloned into the Dual apps profile. */
    static Set<String> cloned() {
        Set<String> s = new HashSet<>();
        String out = suOut("pm list packages --user " + DUAL_USER);
        if (out != null) for (String l : out.split("\n")) if (l.startsWith("package:")) s.add(l.substring(8).trim());
        return s;
    }

    /** Apps with a launcher icon (name -> package), sorted by name, this app excluded. */
    static LinkedHashMap<String, String> launchable(Context c) {
        PackageManager pm = c.getPackageManager();
        TreeMap<String, String> m = new TreeMap<>(String.CASE_INSENSITIVE_ORDER);
        Intent i = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER);
        for (ResolveInfo ri : pm.queryIntentActivities(i, 0)) {
            String pkg = ri.activityInfo.packageName;
            if (pkg.equals(c.getPackageName())) continue;
            m.put(ri.loadLabel(pm) + "\u0000" + pkg, pkg);
        }
        LinkedHashMap<String, String> out = new LinkedHashMap<>();
        for (Map.Entry<String, String> e : m.entrySet()) out.put(e.getKey().split("\u0000")[0], e.getValue());
        return out;
    }

    /** Clone (true) or remove (false) one app in the Dual apps profile. Returns true on success. */
    static boolean set(String pkg, boolean on) {
        if (!pkg.matches("[A-Za-z0-9._]+")) return false;
        String out = suOut(on ? "pm install-existing --user " + DUAL_USER + " " + pkg
                              : "pm uninstall --user " + DUAL_USER + " " + pkg);
        return out != null && !out.toLowerCase().contains("fail");
    }
}
