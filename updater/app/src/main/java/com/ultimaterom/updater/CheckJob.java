package com.ultimaterom.updater;

import android.app.*;
import android.app.job.*;
import android.content.*;

/** Checks once a day (on any network) and shows a notification when a newer version is out. */
public class CheckJob extends JobService {
    static void schedule(Context c) {
        JobScheduler js = c.getSystemService(JobScheduler.class);
        if (js.getPendingJob(1) != null) return;
        js.schedule(new JobInfo.Builder(1, new ComponentName(c, CheckJob.class))
            .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY).setPeriodic(24L * 3600 * 1000).setPersisted(true).build());
    }
    @Override public boolean onStartJob(JobParameters p) {
        new Thread(() -> {
            try {
                Ota o = Ota.fetch();
                if (o.isNewer()) notify(o);
                for (Ota k : o.kernels) if (k.isNewer()) notify(k);
            } catch (Exception ignored) {}
            jobFinished(p, false);
        }).start();
        return true;
    }
    @Override public boolean onStopJob(JobParameters p) { return true; }

    private void notify(Ota o) {
        NotificationManager nm = getSystemService(NotificationManager.class);
        nm.createNotificationChannel(new NotificationChannel("ota", "ROM updates", NotificationManager.IMPORTANCE_DEFAULT));
        PendingIntent pi = PendingIntent.getActivity(this, 0, new Intent(this, MainActivity.class), PendingIntent.FLAG_IMMUTABLE);
        nm.notify(o.kernel ? 2 : 1, new Notification.Builder(this, "ota").setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(o.label() + " is available")
            .setContentText(o.kernel ? "Kernel update (small download, settings kept). Tap to update." : "Security patch " + o.patch + ". Tap to update.")
            .setContentIntent(pi).setAutoCancel(true).build());
    }
}
