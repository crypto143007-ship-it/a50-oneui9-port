package com.ultimaterom.updater;

import android.app.*;
import android.content.*;
import android.net.Uri;
import android.os.*;
import android.view.*;
import android.widget.*;
import android.database.Cursor;
import java.io.File;

public class MainActivity extends Activity {
    private TextView status; private Button action; private ProgressBar bar;
    private Ota ota; private long dlId = -1;
    private final Handler ui = new Handler(Looper.getMainLooper());

    private File zipFile() {
        // app-specific folder: no storage permission needed, and recovery sees it under /sdcard/Android/data/...
        return new File(getExternalFilesDir(null), ota.file);
    }

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        LinearLayout l = new LinearLayout(this); l.setOrientation(LinearLayout.VERTICAL);
        l.setBackgroundColor(0xFF121212);
        int pad = (int) (20 * getResources().getDisplayMetrics().density); l.setPadding(pad, pad * 2, pad, pad);
        TextView title = new TextView(this); title.setText("Ultimate ROM"); title.setTextSize(24);
        TextView cur = new TextView(this); cur.setTextSize(15);
        cur.setText("Installed: …");
        new Thread(() -> { String t = "Installed: v" + Ota.prop("ro.ur.version") + "  •  security patch " + Ota.prop("ro.build.version.security_patch");
            ui.post(() -> cur.setText(t)); }).start();
        status = new TextView(this); status.setTextSize(15); status.setPadding(0, pad, 0, pad);
        bar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal); bar.setMax(1000); bar.setVisibility(View.GONE);
        action = new Button(this); action.setText("Check for updates"); action.setOnClickListener(v -> onAction());
        for (TextView t : new TextView[]{title, cur, status}) t.setTextColor(0xFFEEEEEE);
        action.setTextColor(0xFF000000); action.setBackgroundColor(0xFF64B5F6);
        
        l.addView(title); l.addView(cur); l.addView(bar); l.addView(action); l.addView(status);
        addTweaks(l, pad);
        ScrollView root = new ScrollView(this); root.setBackgroundColor(0xFF121212); root.addView(l);
        setContentView(root);
        if (Build.VERSION.SDK_INT >= 33) requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 1);
        ui.post(() -> { try { CheckJob.schedule(this); } catch (Exception ignored) {} check(); });
    }

    private void onAction() {
        if (ota == null || ota.versionCode <= Ota.installedCode()) { check(); return; }
        File f = zipFile();
        if (complete(f)) verify(f); else download(f);
    }

    private void check() {
        action.setEnabled(false); status.setText("Checking…");
        new Thread(() -> {
            try {
                Ota o = Ota.fetch(); ui.post(() -> show(o));
            } catch (Exception e) {
                ui.post(() -> { status.setText("Could not check for updates:\n" + e.getMessage()); action.setText("Try again"); action.setEnabled(true); });
            }
        }).start();
    }

    private void show(Ota o) {
        ota = o; action.setEnabled(true);
        if (o.versionCode > Ota.installedCode()) {
            status.setText("New version v" + o.version + " (" + o.date + ")\nSecurity patch: " + o.patch +
                "\nSize: " + (o.size / 1048576) + " MB\n\n" + o.changelog);
            int st = dlStatus();
            if (st == DownloadManager.STATUS_RUNNING || st == DownloadManager.STATUS_PENDING || st == DownloadManager.STATUS_PAUSED) {
                watch(zipFile());                       // download still going: show its progress again
            } else {
                action.setText(complete(zipFile()) ? "Verify & install" : "Download");
            }
        } else {
            status.setText("You're up to date.");
            action.setText("Check again");
        }
    }

    private SharedPreferences prefs() { return getSharedPreferences("ota", MODE_PRIVATE); }
    private boolean complete(File f) { return ota != null && ota.size > 0 && f.exists() && f.length() == ota.size; }
    private int dlStatus() {
        long id = prefs().getLong("dl", -1); if (id < 0) return -1;
        DownloadManager dm = (DownloadManager) getSystemService(DOWNLOAD_SERVICE);
        try (Cursor c = dm.query(new DownloadManager.Query().setFilterById(id))) {
            return (c != null && c.moveToFirst()) ? c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) : -1;
        }
    }

    private void download(File f) {
        DownloadManager dm = (DownloadManager) getSystemService(DOWNLOAD_SERVICE);
        long old = prefs().getLong("dl", -1); if (old >= 0) dm.remove(old);   // never two downloads into one file
        if (f.exists()) f.delete();
        DownloadManager.Request r = new DownloadManager.Request(Uri.parse(ota.url))
            .setTitle("Ultimate ROM v" + ota.version).setDestinationInExternalFilesDir(this, null, f.getName())
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED);
        prefs().edit().putLong("dl", dm.enqueue(r)).apply();
        watch(f);
    }

    /** Follow the saved download until it finishes (also after leaving and reopening the app). */
    private void watch(File f) {
        DownloadManager dm = (DownloadManager) getSystemService(DOWNLOAD_SERVICE);
        long id = prefs().getLong("dl", -1);
        action.setEnabled(false); bar.setVisibility(View.VISIBLE); status.setText("Downloading v" + ota.version + "…");
        ui.post(new Runnable() { public void run() {
            if (isFinishing() || isDestroyed()) return;
            int st = -1; long got = 0;
            try (Cursor c = dm.query(new DownloadManager.Query().setFilterById(id))) {
                if (c != null && c.moveToFirst()) {
                    got = c.getLong(c.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR));
                    st = c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS));
                }
            }
            if (ota.size > 0) bar.setProgress((int) (got * 1000 / ota.size));
            if (st == DownloadManager.STATUS_SUCCESSFUL && complete(f)) { prefs().edit().remove("dl").apply(); verify(f); return; }
            if (st == DownloadManager.STATUS_FAILED || st == -1 || (st == DownloadManager.STATUS_SUCCESSFUL && !complete(f))) {
                prefs().edit().remove("dl").apply();
                status.setText("Download failed or incomplete. Tap to try again."); action.setText("Download");
                action.setEnabled(true); bar.setVisibility(View.GONE); return;
            }
            ui.postDelayed(this, 1000);
        }});
    }

    private void verify(File f) {
        action.setEnabled(false); bar.setVisibility(View.VISIBLE); status.setText("Checking file (MD5)…");
        new Thread(() -> {
            try {
                String m = Ota.md5(f, done -> ui.post(() -> bar.setProgress((int) (done * 1000 / Math.max(1, f.length())))));
                ui.post(() -> {
                    bar.setVisibility(View.GONE);
                    if (!m.equals(ota.md5)) { status.setText("MD5 mismatch — file is damaged. Download again."); f.delete(); action.setText("Download"); action.setEnabled(true); return; }
                    confirmInstall(f);
                });
            } catch (Exception e) { ui.post(() -> { status.setText("Verify failed: " + e.getMessage()); action.setEnabled(true); }); }
        }).start();
    }

    private void confirmInstall(File f) {
        new AlertDialog.Builder(this).setTitle("Install v" + ota.version + "?")
            .setMessage("The phone will reboot to recovery and install the update.\nYour current install options (root, apps) are kept. To change them, install the zip by hand from recovery.\n\nBack up first. This needs root.")
            .setPositiveButton("Reboot & install", (d, w) -> install(f))
            .setNegativeButton("Later", (d, w) -> { status.setText("Downloaded and verified. Install any time."); action.setText("Verify & install"); action.setEnabled(true); })
            .show();
    }

    private void install(File f) {
        // TWRP-based recoveries (SHRP, OrangeFox, PBRP) read OpenRecoveryScript on boot
        String path = "/sdcard/Android/data/" + getPackageName() + "/files/" + f.getName();
        // ur_ota flag: installer skips the AROMA menu and reuses the saved install options
        String cmd = "mkdir -p /cache/recovery && echo 'install " + path + "' > /cache/recovery/openrecoveryscript && echo 1 > /cache/recovery/ur_ota && (cp -f /data/ur_choices /cache/ur_choices 2>/dev/null; true) && sync && reboot recovery";
        status.setText("Rebooting to recovery…");
        new Thread(() -> {
            int rc = Ota.su(cmd);
            if (rc != 0) ui.post(() -> { status.setText("Root was denied (" + rc + ").\nAllow UR Updater in your root manager, or flash manually:\n" + path); action.setEnabled(true); });
        }).start();
    }

    /** Ultimate Settings section: animation speed, CPU profile, memory profile. */
    private void addTweaks(LinearLayout l, int pad) {
        TextView h = new TextView(this); h.setText("Ultimate Settings"); h.setTextSize(22); h.setTextColor(0xFFEEEEEE);
        h.setPadding(0, pad * 2, 0, pad / 2); l.addView(h);
        addChoice(l, "Animation speed", Tweaks.ANIM, "anim", 1, i -> Tweaks.animCmd(i));
        addChoice(l, "CPU profile", Tweaks.CPU, "cpu", 1, i -> Tweaks.cpuCmd(i));
        addChoice(l, "Memory profile", Tweaks.MEM, "mem", 1, i -> Tweaks.memCmd(i));
        TextView n = new TextView(this); n.setTextColor(0xFF999999); n.setTextSize(13); n.setPadding(0, pad, 0, 0);
        n.setText("Changes apply right away (root needed) and are re-applied after every reboot.");
        l.addView(n);

        Button br = new Button(this); br.setText("Send bug report"); br.setTextColor(0xFF000000); br.setBackgroundColor(0xFFFFB74D);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(-1, -2); lp.topMargin = pad * 2; br.setLayoutParams(lp);
        br.setOnClickListener(v -> askBugReport());
        l.addView(br);
    }

    private void askBugReport() {
        EditText e = new EditText(this); e.setHint("What went wrong? What were you doing?"); e.setMinLines(3);
        new AlertDialog.Builder(this).setTitle("Send bug report")
            .setMessage("Sends recent system logs and ROM info to the Ultimate ROM developer. "
                + "Emails, phone numbers, IMEI and Wi-Fi names are removed first, but logs can still contain app names and other details. Only send if you're OK with that.")
            .setView(e)
            .setPositiveButton("Send", (d, w) -> {
                String note = e.getText().toString();
                Toast.makeText(this, "Collecting logs…", Toast.LENGTH_SHORT).show();
                new Thread(() -> {
                    String msg;
                    try { msg = "Report sent! Your report ID: " + BugReport.run(this, note) + "\nPost this ID in the Telegram group with your bug."; }
                    catch (Exception ex) { msg = "Could not send report: " + ex.getMessage(); }
                    String m = msg;
                    ui.post(() -> new AlertDialog.Builder(this).setTitle("Bug report").setMessage(m).setPositiveButton("OK", null).show());
                }).start();
            })
            .setNegativeButton("Cancel", null).show();
    }

    private void addChoice(LinearLayout l, String label, String[] items, String key, int def, java.util.function.IntFunction<String> cmd) {
        TextView t = new TextView(this); t.setText(label); t.setTextColor(0xFFBBBBBB); t.setTextSize(15);
        t.setPadding(0, 24, 0, 4); l.addView(t);
        RadioGroup g = new RadioGroup(this); g.setOrientation(RadioGroup.HORIZONTAL);
        int sel = Tweaks.prefs(this).getInt(key, def);
        for (int i = 0; i < items.length; i++) {
            RadioButton r = new RadioButton(this); r.setText(items[i]); r.setTextColor(0xFFEEEEEE); r.setId(1000 + i);
            g.addView(r); if (i == sel) r.setChecked(true);
        }
        g.setOnCheckedChangeListener((grp, id) -> {
            int i = id - 1000; Tweaks.prefs(this).edit().putInt(key, i).apply();
            new Thread(() -> {
                int rc = Ota.su(cmd.apply(i));
                ui.post(() -> Toast.makeText(this, rc == 0 ? label + ": " + items[i] : "Root denied - allow Ultimate ROM in your root manager", Toast.LENGTH_SHORT).show());
            }).start();
        });
        l.addView(g);
    }
}
