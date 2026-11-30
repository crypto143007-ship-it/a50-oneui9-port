package com.ultimaterom.updater;
import android.content.*;
public class BootReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context c, Intent i) { CheckJob.schedule(c); Tweaks.applyAtBoot(c); }
}
