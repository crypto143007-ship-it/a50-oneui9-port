package com.ultimaterom.updater;

import android.app.*;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.IBinder;
import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Resumable downloader. Writes to <file>.part and, after any break (Wi-Fi drop, server
 * hiccup, app closed), continues with an HTTP Range request from where it stopped instead
 * of starting over. Keeps retrying while there is no connection. Runs as a foreground
 * service so it carries on with the app closed.
 */
public class DownloadService extends Service {
    public static final int RUNNING = 0, DONE = 1, FAILED = 2, WAITING = 3;
    /** key -> {bytes done, total, state} for the UI to poll */
    public static final Map<String, long[]> PROGRESS = new ConcurrentHashMap<>();
    private static final Map<String, Thread> WORKERS = new ConcurrentHashMap<>();
    private static int nextId = 100;

    public static void start(Context c, String key, String url, File dest, long size, String title) {
        Intent i = new Intent(c, DownloadService.class).putExtra("key", key).putExtra("url", url)
            .putExtra("dest", dest.getAbsolutePath()).putExtra("size", size).putExtra("title", title);
        c.startForegroundService(i);
    }
    public static boolean active(String key) { return WORKERS.containsKey(key); }
    public static File part(File dest) { return new File(dest.getPath() + ".part"); }

    @Override public IBinder onBind(Intent i) { return null; }

    @Override public int onStartCommand(Intent in, int flags, int startId) {
        NotificationManager nm = getSystemService(NotificationManager.class);
        nm.createNotificationChannel(new NotificationChannel("dl", "Downloads", NotificationManager.IMPORTANCE_LOW));
        Notification n = note("Starting download…", 0, true);
        startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC);
        if (in == null) { stopIfIdle(); return START_NOT_STICKY; }
        String key = in.getStringExtra("key");
        if (key == null || WORKERS.containsKey(key)) return START_NOT_STICKY;
        int id = ++nextId;
        Thread t = new Thread(() -> run(key, in.getStringExtra("url"), new File(in.getStringExtra("dest")),
                                        in.getLongExtra("size", 0), in.getStringExtra("title"), id));
        WORKERS.put(key, t); t.start();
        return START_REDELIVER_INTENT;   // if Android kills us, the download is restarted - and resumes
    }

    private void run(String key, String url, File dest, long size, String title, int nid) {
        NotificationManager nm = getSystemService(NotificationManager.class);
        File part = part(dest);
        long[] p = {part.length(), size, RUNNING};
        PROGRESS.put(key, p);
        int wait = 5;
        try {
            while (true) {
                long have = part.length();
                if (size > 0 && have >= size) break;
                HttpURLConnection con = null;
                try {
                    con = (HttpURLConnection) new URL(url).openConnection();
                    con.setConnectTimeout(15000); con.setReadTimeout(30000);
                    if (have > 0) con.setRequestProperty("Range", "bytes=" + have + "-");
                    int code = con.getResponseCode();
                    if (code == 416 && size > 0 && have >= size) break;            // already complete
                    if (code == 404 || code == 403 || code == 410) { p[2] = FAILED; break; }
                    if (code >= 400) throw new IOException("HTTP " + code);
                    boolean append = code == 206;
                    if (!append) have = 0;                                          // server sent the whole file
                    p[2] = RUNNING; wait = 5;
                    try (InputStream is = new BufferedInputStream(con.getInputStream(), 1 << 18);
                         FileOutputStream os = new FileOutputStream(part, append)) {
                        byte[] b = new byte[1 << 18]; int r; long last = 0;
                        while ((r = is.read(b)) > 0) {
                            os.write(b, 0, r); have += r; p[0] = have;
                            long now = System.currentTimeMillis();
                            if (now - last > 1500) {
                                last = now;
                                nm.notify(nid, note(title, size > 0 ? (int) (have * 100 / size) : 0, false));
                            }
                        }
                    }
                    if (size <= 0 || part.length() >= size) break;
                } catch (IOException e) {
                    // no connection / dropped: wait and resume from the partial file
                    p[2] = WAITING;
                    nm.notify(nid, note(title + " - waiting for connection", size > 0 ? (int) (part.length() * 100 / size) : 0, false));
                    try { Thread.sleep(wait * 1000L); } catch (InterruptedException ie) { p[2] = FAILED; break; }
                    wait = Math.min(wait * 2, 60);
                } finally { if (con != null) con.disconnect(); }
            }
            if (p[2] != FAILED) {
                if (dest.exists()) dest.delete();
                if (part.renameTo(dest)) { p[0] = dest.length(); p[2] = DONE; } else p[2] = FAILED;
            }
        } finally {
            nm.cancel(nid);
            if (p[2] == DONE) nm.notify(nid, note(title + " - downloaded", 100, false));
            WORKERS.remove(key);
            stopIfIdle();
        }
    }

    private void stopIfIdle() { if (WORKERS.isEmpty()) { stopForeground(STOP_FOREGROUND_REMOVE); stopSelf(); } }

    private Notification note(String text, int pct, boolean indeterminate) {
        Intent open = new Intent(this, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent pi = PendingIntent.getActivity(this, 0, open, PendingIntent.FLAG_IMMUTABLE);
        return new Notification.Builder(this, "dl").setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle("Ultimate ROM").setContentText(text).setContentIntent(pi).setOnlyAlertOnce(true)
            .setProgress(100, pct, indeterminate).build();
    }
}
