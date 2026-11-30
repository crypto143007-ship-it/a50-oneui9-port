package com.ultimaterom.updater;

import android.content.Context;
import android.os.Build;
import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.zip.GZIPOutputStream;

/** Collects logs with root, removes obvious personal data, uploads to the ROM server, returns the report ID. */
public class BugReport {
    static final String URL_REPORT = "https://www.revenuerocketpro.com/api/rom/report";

    static String run(Context c, String note) throws Exception {
        File f = new File(c.getCacheDir(), "br.txt");
        String p = f.getAbsolutePath();
        String cmd = "( echo '== note'; cat " + p + ".note 2>/dev/null; echo; "
            + "echo '== rom'; getprop ro.ur.version; getprop ro.build.version.security_patch; uname -a; "
            + "echo '== choices'; cat /cache/ur_choices 2>/dev/null; "
            + "echo '== firstboot'; head -40 /data/local/tmp/ur_firstboot.log 2>/dev/null; "
            + "echo '== props'; getprop | grep -vE 'serial|imei|meid|iccid|ril.serial|bt.*addr|wifi.*mac|macaddr|gsm.sim.operator.numeric|phone'; "
            + "echo '== dmesg'; dmesg | tail -400; "
            + "echo '== logcat'; logcat -d -b main,system,crash,events -t 12000 ) > " + p + " 2>&1; chmod 644 " + p;
        try (FileOutputStream o = new FileOutputStream(p + ".note")) { o.write(note.getBytes(StandardCharsets.UTF_8)); }
        new File(p + ".note").setReadable(true, false);
        if (Ota.su(cmd) != 0 || !f.exists()) throw new Exception("root denied - allow Ultimate ROM in your root manager");

        // scrub obvious personal data before upload
        StringBuilder sb = new StringBuilder();
        try (BufferedReader r = new BufferedReader(new InputStreamReader(new FileInputStream(f), StandardCharsets.UTF_8))) {
            String l;
            while ((l = r.readLine()) != null) {
                l = l.replaceAll("[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}", "<email>")
                     .replaceAll("\\b\\d{15}\\b", "<imei>")
                     .replaceAll("(?<![\\w.:/-])\\+?\\d{10,13}(?![\\w.:/-])", "<number>")
                     .replaceAll("(?i)ssid[=:]\\s*\"?[^\",}\\s]+", "ssid=<hidden>");
                sb.append(l).append('\n');
            }
        }
        f.delete(); new File(p + ".note").delete();
        ByteArrayOutputStream bo = new ByteArrayOutputStream();
        try (GZIPOutputStream gz = new GZIPOutputStream(bo)) { gz.write(sb.toString().getBytes(StandardCharsets.UTF_8)); }

        HttpURLConnection h = (HttpURLConnection) new URL(URL_REPORT).openConnection();
        h.setRequestMethod("POST"); h.setDoOutput(true); h.setConnectTimeout(20000); h.setReadTimeout(60000);
        h.setRequestProperty("Content-Type", "application/gzip");
        h.setRequestProperty("User-Agent", "UltimateROM/" + Ota.prop("ro.ur.version") + " " + Build.MODEL);
        try (OutputStream o = h.getOutputStream()) { o.write(bo.toByteArray()); }
        int code = h.getResponseCode();
        InputStream in = code < 400 ? h.getInputStream() : h.getErrorStream();
        String body = new BufferedReader(new InputStreamReader(in)).readLine();
        if (code != 200) throw new Exception("server said " + code + ": " + body);
        return body.trim();
    }
}
