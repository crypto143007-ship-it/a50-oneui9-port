package com.ultimaterom.updater;

import org.json.JSONObject;
import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;

/** Update info + helpers. update.json lives in the a50-oneui9-port repo. */
public class Ota {
    public static final String JSON_URL =
        "https://raw.githubusercontent.com/shumway66/a50-oneui9-port/master/ota/update.json";

    public String version, date, patch, url, md5, changelog, file;
    public int versionCode; public long size;

    public static Ota fetch() throws Exception {
        HttpURLConnection c = (HttpURLConnection) new URL(JSON_URL + "?t=" + System.currentTimeMillis()).openConnection();
        c.setConnectTimeout(15000); c.setReadTimeout(15000);
        StringBuilder sb = new StringBuilder();
        try (BufferedReader r = new BufferedReader(new InputStreamReader(c.getInputStream()))) {
            String l; while ((l = r.readLine()) != null) sb.append(l).append('\n');
        }
        JSONObject j = new JSONObject(sb.toString());
        Ota o = new Ota();
        o.version = j.getString("version"); o.versionCode = j.getInt("versionCode");
        o.date = j.optString("date"); o.patch = j.optString("security_patch");
        o.url = j.getString("url"); o.md5 = j.getString("md5").toLowerCase();
        o.size = j.optLong("size"); o.changelog = j.optString("changelog");
        o.file = j.optString("filename", "Ultimate_Rom_" + o.version + ".zip");
        return o;
    }

    /** Installed ROM version from build.prop (ro.ur.versioncode / ro.ur.version). */
    public static String prop(String k) {
        try {
            // android.os.SystemProperties is hidden; read it by reflection (no process spawn)
            Class<?> sp = Class.forName("android.os.SystemProperties");
            String v = (String) sp.getMethod("get", String.class).invoke(null, k);
            return v == null ? "" : v.trim();
        } catch (Exception e) { return ""; }
    }
    public static int installedCode() {
        try { return Integer.parseInt(prop("ro.ur.versioncode")); } catch (Exception e) { return 0; }
    }

    public static String md5(File f, java.util.function.LongConsumer progress) throws Exception {
        MessageDigest d = MessageDigest.getInstance("MD5");
        byte[] b = new byte[1 << 20]; long done = 0;
        try (InputStream in = new FileInputStream(f)) {
            int n; while ((n = in.read(b)) > 0) { d.update(b, 0, n); done += n; if (progress != null) progress.accept(done); }
        }
        StringBuilder sb = new StringBuilder();
        for (byte x : d.digest()) sb.append(String.format("%02x", x));
        return sb.toString();
    }

    /** Run a command as root (SukiSU / KernelSU / APatch su). Returns exit code. */
    public static int su(String cmd) {
        try {
            Process p = Runtime.getRuntime().exec(new String[]{"su", "-c", cmd});
            return p.waitFor();
        } catch (Exception e) { return -1; }
    }
}
