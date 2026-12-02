package com.ultimaterom.updater;

import android.app.AlertDialog;
import android.service.quicksettings.Tile;
import android.service.quicksettings.TileService;
import android.widget.Toast;

/** Quick settings tile: reboot to recovery (asks first). Needs root. */
public class RecoveryTile extends TileService {
    @Override public void onStartListening() {
        Tile t = getQsTile();
        if (t != null) { t.setState(Tile.STATE_INACTIVE); t.setLabel("Recovery"); t.updateTile(); }
    }

    @Override public void onClick() {
        unlockAndRun(() -> showDialog(new AlertDialog.Builder(this)
            .setTitle("Reboot to recovery?")
            .setMessage("The phone will restart into recovery.")
            .setPositiveButton("Reboot", (d, w) -> reboot())
            .setNegativeButton("Cancel", null).create()));
    }

    private void reboot() {
        new Thread(() -> {
            int rc = Ota.su("sync; reboot recovery");
            if (rc != 0) new android.os.Handler(android.os.Looper.getMainLooper()).post(() ->
                Toast.makeText(this, "Root denied - allow Ultimate ROM in your root manager", Toast.LENGTH_LONG).show());
        }).start();
    }
}
