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
    private final Handler ui = new Handler(Looper.getMainLooper());
    private LinearLayout root; private int pad;
    private TextView status; private Button checkBtn;
    private LinearLayout cards;   // ROM card + one card per kernel

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        root = new LinearLayout(this); root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(0xFF121212);
        pad = (int) (20 * getResources().getDisplayMetrics().density); root.setPadding(pad, pad * 2, pad, pad);
        TextView title = new TextView(this); title.setText("Ultimate ROM"); title.setTextSize(24);
        TextView cur = new TextView(this); cur.setTextSize(15);
        cur.setText("Installed: …");
        new Thread(() -> {
            int kd = Ota.runningKernelDate(); String kid = Ota.runningKernelId();
            String t = "Installed: v" + Ota.prop("ro.ur.version") + "  •  security patch " + Ota.prop("ro.build.version.security_patch")
                + "\nKernel: " + (kid == null ? "not Ultimate Kernel" : "Ultimate Kernel " + (kid.isEmpty() ? "" : kid + " ") + kd);
            ui.post(() -> cur.setText(t)); }).start();
        status = new TextView(this); status.setTextSize(15); status.setPadding(0, pad / 2, 0, pad / 2);
        checkBtn = button("Check for updates", 0xFF64B5F6); checkBtn.setOnClickListener(v -> check());
        for (TextView t : new TextView[]{title, cur, status}) t.setTextColor(0xFFEEEEEE);
        cards = new LinearLayout(this); cards.setOrientation(LinearLayout.VERTICAL);
        root.addView(title); root.addView(cur); root.addView(checkBtn); root.addView(status); root.addView(cards);
        addTweaks(root, pad);
        ScrollView sv = new ScrollView(this); sv.setBackgroundColor(0xFF121212); sv.addView(root);
        setContentView(sv);
        if (Build.VERSION.SDK_INT >= 33) requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 1);
        ui.post(() -> { try { CheckJob.schedule(this); } catch (Exception ignored) {} check(); });
    }

    private Button button(String text, int color) {
        Button b = new Button(this); b.setText(text); b.setTextColor(0xFF000000); b.setBackgroundColor(color);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(-1, -2); lp.topMargin = pad / 2; b.setLayoutParams(lp);
        return b;
    }

    private void check() {
        checkBtn.setEnabled(false); status.setText("Checking…");
        new Thread(() -> {
            try {
                Ota o = Ota.fetch(); ui.post(() -> show(o));
            } catch (Exception e) {
                ui.post(() -> { status.setText("Could not check for updates:\n" + e.getMessage()); checkBtn.setText("Try again"); checkBtn.setEnabled(true); });
            }
        }).start();
    }

    private void show(Ota o) {
        checkBtn.setEnabled(true); checkBtn.setText("Check again"); cards.removeAllViews();
        boolean any = o.isNewer();
        new Card(o);
        if (!o.kernels.isEmpty()) {
            TextView h = new TextView(this); h.setText("Kernels"); h.setTextSize(20); h.setTextColor(0xFFEEEEEE);
            h.setPadding(0, pad * 2, 0, 0); cards.addView(h);
            for (Ota k : o.kernels) { new Card(k); any |= k.isNewer(); }
        }
        if (!o.recoveries.isEmpty()) {
            TextView h = new TextView(this); h.setText("Recoveries"); h.setTextSize(20); h.setTextColor(0xFFEEEEEE);
            h.setPadding(0, pad * 2, 0, 0); cards.addView(h);
            for (Ota r : o.recoveries) new Card(r);
        }
        if (!o.managers.isEmpty()) {
            TextView h = new TextView(this); h.setText("Root managers"); h.setTextSize(20); h.setTextColor(0xFFEEEEEE);
            h.setPadding(0, pad * 2, 0, 0); cards.addView(h);
            for (Ota r : o.managers) new Card(r);
        }
        status.setText(any ? "Update available." : "You're up to date.");
    }

    private SharedPreferences prefs() { return getSharedPreferences("ota", MODE_PRIVATE); }

    /** One update entry (the ROM or a kernel): info text, progress bar, one action button. */
    private class Card {
        final Ota ota; final TextView info; final ProgressBar bar; final Button action;
        final String key;   // one download per entry (DownloadService key)

        Card(Ota o) {
            ota = o; key = o.kernel ? "dl_k_" + o.id : o.recovery ? "dl_r_" + o.id : o.manager ? "dl_m_" + o.id : "dl";
            TextView name = new TextView(MainActivity.this); name.setTextSize(17); name.setTextColor(0xFFEEEEEE);
            name.setPadding(0, pad, 0, 0);
            info = new TextView(MainActivity.this); info.setTextSize(14); info.setTextColor(0xFFBBBBBB);
            bar = new ProgressBar(MainActivity.this, null, android.R.attr.progressBarStyleHorizontal); bar.setMax(1000); bar.setVisibility(View.GONE);
            action = button("Download", 0xFF81C784); action.setOnClickListener(v -> onAction());
            String size = (o.size / 1048576) + " MB";
            if (o.manager) {
                String run = Ota.runningKernelId();
                name.setText(o.name + (run != null && o.id.equalsIgnoreCase(run) ? "  (for your kernel)" : ""));
                info.setText("Version " + o.version + "  •  " + size + "\n" + o.changelog);
            } else if (o.recovery) {
                name.setText(o.name);
                info.setText("Version " + o.version + "  •  " + size + "\n" + o.changelog);
            } else if (o.kernel) {
                name.setText(o.name + (o.isRunning() ? "  (installed)" : ""));
                String head = o.isNewer() ? "New build " + o.version : o.isRunning() && o.versionCode <= Ota.runningKernelDate() ? "Up to date (" + o.version + ")" : "Build " + o.version;
                info.setText(head + "  •  " + size + "\n" + o.changelog);
            } else {
                name.setText("Ultimate ROM");
                info.setText(o.isNewer() ? "New version v" + o.version + " (" + o.date + ")\nSecurity patch: " + o.patch + "\nSize: " + size + "\n\n" + o.changelog
                                         : "v" + o.version + " installed — up to date.");
            }
            cards.addView(name); cards.addView(info); cards.addView(bar);
            // ROM: button only when newer. Kernels: always offered (switch variant / reinstall), labelled accordingly.
            if (o.manager) { action.setText("Install app"); action.setBackgroundColor(0xFF555555); action.setTextColor(0xFFEEEEEE); }
            else if (o.recovery) { action.setText("Install this recovery"); action.setBackgroundColor(0xFF555555); action.setTextColor(0xFFEEEEEE); }
            else if (!o.kernel && !o.isNewer()) return;
            if (o.kernel && !o.isNewer()) { action.setText(o.isRunning() ? "Reinstall" : "Install this kernel"); action.setBackgroundColor(0xFF555555); action.setTextColor(0xFFEEEEEE); }
            cards.addView(action);
            if (DownloadService.active(key)) watch();
            else if (complete()) action.setText("Verify & install");
            else if (DownloadService.part(file()).length() > 0 && ota.size > 0)
                action.setText("Resume download (" + (DownloadService.part(file()).length() * 100 / ota.size) + "%)");
        }

        File file() { return new File(getExternalFilesDir(null), ota.file); }
        boolean complete() { File f = file(); return ota.size > 0 && f.exists() && f.length() == ota.size; }

        void onAction() { if (complete()) verify(); else download(); }

        void download() {
            // app updates before this one used Android's DownloadManager - drop any leftover
            long old = prefs().getLong(key, -1);
            if (old >= 0) { ((DownloadManager) getSystemService(DOWNLOAD_SERVICE)).remove(old); prefs().edit().remove(key).apply(); }
            File f = file(); if (f.exists() && !complete()) f.delete();      // a finished-but-wrong file; the .part is kept to resume
            DownloadService.start(MainActivity.this, key, ota.url, f, ota.size, ota.label());
            watch();
        }

        /** Follow the download (also after leaving and reopening the app). */
        void watch() {
            final long since = System.currentTimeMillis();   // give the service a moment to start
            action.setEnabled(false); action.setText("Downloading…"); bar.setVisibility(View.VISIBLE);
            ui.post(new Runnable() { public void run() {
                if (isFinishing() || isDestroyed()) return;
                long[] p = DownloadService.PROGRESS.get(key);
                long got = p != null ? p[0] : DownloadService.part(file()).length();
                if (ota.size > 0) bar.setProgress((int) (got * 1000 / ota.size));
                int st = p == null ? -1 : (int) p[2];
                if (st == DownloadService.WAITING) action.setText("Waiting for connection… (resumes by itself)");
                else if (st == DownloadService.RUNNING) action.setText("Downloading… " + (ota.size > 0 ? got * 100 / ota.size + "%" : ""));
                if (complete()) { verify(); return; }
                boolean settled = System.currentTimeMillis() - since > 5000;
                if (st == DownloadService.FAILED || (st == DownloadService.DONE && !complete())
                        || (settled && !DownloadService.active(key) && st != DownloadService.RUNNING && st != DownloadService.WAITING)) {
                    action.setText("Download stopped — tap to resume"); action.setEnabled(true); bar.setVisibility(View.GONE); return;
                }
                ui.postDelayed(this, 1000);
            }});
        }

        void verify() {
            File f = file();
            action.setEnabled(false); action.setText("Checking file (MD5)…"); bar.setVisibility(View.VISIBLE);
            new Thread(() -> {
                try {
                    String m = Ota.md5(f, done -> ui.post(() -> bar.setProgress((int) (done * 1000 / Math.max(1, f.length())))));
                    ui.post(() -> {
                        bar.setVisibility(View.GONE); action.setEnabled(true);
                        if (!m.equals(ota.md5)) { f.delete(); action.setText("File damaged — download again"); return; }
                        action.setText("Verify & install"); confirmInstall();
                    });
                } catch (Exception e) { ui.post(() -> { action.setText("Verify failed — tap to retry"); action.setEnabled(true); }); }
            }).start();
        }

        void confirmInstall() {
            if (ota.manager) { installApk(); return; }
            String msg = ota.recovery
                ? "The phone will reboot to your current recovery and flash " + ota.name + " " + ota.version + ".\nIt replaces your recovery. Your ROM, apps and settings are not touched.\n\nThis needs root."
                : ota.kernel
                ? "The phone will reboot to recovery, flash " + ota.name + " " + ota.version + " and boot back up.\nYour ROM, apps and settings are not touched.\n\nThis needs root."
                : "The phone will reboot to recovery and install the update.\nYour current install options (root, apps) are kept. To change them, install the zip by hand from recovery.\n\nBack up first. This needs root.";
            new AlertDialog.Builder(MainActivity.this).setTitle("Install " + ota.label() + "?").setMessage(msg)
                .setPositiveButton("Reboot & install", (d, w) -> install())
                .setNegativeButton("Later", null).show();
        }

        /** Root manager APK: hand it to Android's installer (no root or reboot needed). */
        void installApk() {
            Uri u = ApkProvider.uriFor(MainActivity.this, file());
            Intent i = new Intent(Intent.ACTION_VIEW).setDataAndType(u, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
            try { startActivity(i); }
            catch (Exception e) {
                // fallback with root: pm install
                String path = "/sdcard/Android/data/" + getPackageName() + "/files/" + file().getName();
                new Thread(() -> { int rc = Ota.su("pm install -r '" + path + "'");
                    ui.post(() -> Toast.makeText(MainActivity.this, rc == 0 ? ota.name + " installed" : "Install failed - open " + path + " in Files", Toast.LENGTH_LONG).show()); }).start();
            }
        }

        void install() {
            // TWRP-based recoveries (SHRP, OrangeFox, PBRP) read OpenRecoveryScript on boot
            String path = "/sdcard/Android/data/" + getPackageName() + "/files/" + file().getName();
            String ors = "mkdir -p /cache/recovery && echo 'install " + path + "' > /cache/recovery/openrecoveryscript";
            // ROM only: ur_ota flag makes the installer skip AROMA and reuse saved options.
            // Kernel: make sure no stale flag is left that would affect a later manual ROM flash.
            String cmd = ota.kernel || ota.recovery
                ? ors + " && rm -f /cache/recovery/ur_ota && sync && reboot recovery"
                : ors + " && echo 1 > /cache/recovery/ur_ota && (cp -f /data/ur_choices /cache/ur_choices 2>/dev/null; true) && sync && reboot recovery";
            action.setEnabled(false); action.setText("Rebooting to recovery…");
            new Thread(() -> {
                int rc = Ota.su(cmd);
                if (rc != 0) ui.post(() -> { action.setText("Root denied (" + rc + ") — tap to retry"); action.setEnabled(true);
                    Toast.makeText(MainActivity.this, "Allow Ultimate ROM in your root manager, or flash by hand:\n" + path, Toast.LENGTH_LONG).show(); });
            }).start();
        }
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

        Button da = new Button(this); da.setText("Dual apps (any app)"); da.setTextColor(0xFF000000); da.setBackgroundColor(0xFF81C784);
        LinearLayout.LayoutParams dp = new LinearLayout.LayoutParams(-1, -2); dp.topMargin = pad * 2; da.setLayoutParams(dp);
        da.setOnClickListener(v -> dualApps());
        l.addView(da);

        Button rr = new Button(this); rr.setText("Reboot to recovery"); rr.setTextColor(0xFF000000); rr.setBackgroundColor(0xFFFFB74D);
        LinearLayout.LayoutParams rp = new LinearLayout.LayoutParams(-1, -2); rp.topMargin = pad / 2; rr.setLayoutParams(rp);
        rr.setOnClickListener(v -> new AlertDialog.Builder(this).setTitle("Reboot to recovery?")
            .setMessage("The phone will restart into recovery.\nTip: add the \"Recovery\" tile to your quick panel for one-tap access.")
            .setPositiveButton("Reboot", (d, w) -> new Thread(() -> {
                int rc = Ota.su("sync; reboot recovery");
                if (rc != 0) ui.post(() -> Toast.makeText(this, "Root denied - allow Ultimate ROM in your root manager", Toast.LENGTH_LONG).show());
            }).start())
            .setNegativeButton("Cancel", null).show());
        l.addView(rr);

        Button br = new Button(this); br.setText("Send bug report"); br.setTextColor(0xFF000000); br.setBackgroundColor(0xFFFFB74D);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(-1, -2); lp.topMargin = pad * 2; br.setLayoutParams(lp);
        br.setOnClickListener(v -> askBugReport());
        l.addView(br);

        Button md = new Button(this); md.setText("More from the developer"); md.setTextColor(0xFF000000); md.setBackgroundColor(0xFF90CAF9);
        LinearLayout.LayoutParams mp = new LinearLayout.LayoutParams(-1, -2); mp.topMargin = pad / 2; md.setLayoutParams(mp);
        md.setOnClickListener(v -> new AlertDialog.Builder(this).setTitle("Revenue Rocket Pro")
            .setMessage("Automated crypto trading platform by the Ultimate ROM developer.\n\n"
                + "Trading crypto is risky - you can lose money. Only use funds you can afford to lose.")
            .setPositiveButton("Open website", (d, w) -> {
                try { startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("https://www.revenuerocketpro.com/index.html"))); }
                catch (Exception e) { Toast.makeText(this, "No browser found", Toast.LENGTH_SHORT).show(); }
            })
            .setNegativeButton("Close", null).show());
        l.addView(md);
    }

    /** Dual Messenger for any app: tick apps to clone them into Samsung's Dual apps profile. */
    private void dualApps() {
        Toast.makeText(this, "Loading apps…", Toast.LENGTH_SHORT).show();
        new Thread(() -> {
            if (DualApps.suOut("id") == null) {
                ui.post(() -> Toast.makeText(this, "Root denied - allow Ultimate ROM in your root manager", Toast.LENGTH_LONG).show());
                return;
            }
            if (!DualApps.profileExists()) {
                ui.post(() -> new AlertDialog.Builder(this).setTitle("Dual apps")
                    .setMessage("Turn on Dual Messenger for any one app first (Settings → Advanced features → Dual Messenger). "
                        + "That creates the Dual apps profile; after that you can add any app here.")
                    .setPositiveButton("OK", null).show());
                return;
            }
            java.util.LinkedHashMap<String, String> apps = DualApps.launchable(this);
            java.util.Set<String> on = DualApps.cloned();
            String[] names = apps.keySet().toArray(new String[0]);
            String[] pkgs = apps.values().toArray(new String[0]);
            boolean[] was = new boolean[pkgs.length], now = new boolean[pkgs.length];
            for (int i = 0; i < pkgs.length; i++) was[i] = now[i] = on.contains(pkgs[i]);
            ui.post(() -> new AlertDialog.Builder(this).setTitle("Dual apps - tick to clone")
                .setMultiChoiceItems(names, now, (d, i, c) -> now[i] = c)
                .setPositiveButton("Apply", (d, w) -> new Thread(() -> {
                    int ok = 0, bad = 0;
                    for (int i = 0; i < pkgs.length; i++)
                        if (now[i] != was[i]) { if (DualApps.set(pkgs[i], now[i])) ok++; else bad++; }
                    String m = ok + " app(s) changed" + (bad > 0 ? ", " + bad + " failed" : "")
                        + ". Cloned apps show on the home screen with the Dual Messenger badge.";
                    ui.post(() -> Toast.makeText(this, m, Toast.LENGTH_LONG).show());
                }).start())
                .setNegativeButton("Cancel", null).show());
        }).start();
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
