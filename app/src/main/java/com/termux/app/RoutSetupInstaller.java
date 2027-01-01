// ROT -->
// Menyiapkan aset rout-setup di home agar termux.sh bisa dijalankan otomatis saat app dibuka
package com.termux.app;

import android.content.Context;
import android.content.res.AssetManager;
import android.system.Os;

import com.termux.shared.logger.Logger;
import com.termux.shared.termux.TermuxConstants;

import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;

final class RoutSetupInstaller {

    private static final String LOG_TAG = "RoutSetupInstaller";
    private static final String ASSET_DIR = "rout-setup";
    static final String INSTALL_DIR_PATH = TermuxConstants.TERMUX_HOME_DIR_PATH + "/.rout-setup";
    static final String SCRIPT_PATH = INSTALL_DIR_PATH + "/termux.sh";
    static final String MARKER_PATH = TermuxConstants.TERMUX_HOME_DIR_PATH + "/.rout-setup-done";

    private RoutSetupInstaller() {}

    static boolean isDone() {
        return new File(MARKER_PATH).exists();
    }

    static boolean prepareIfNeeded(Context context) {
        if (isDone()) return false;
        try {
            AssetManager assets = context.getAssets();
            String[] names = assets.list(ASSET_DIR);
            if (names == null || names.length == 0) {
                Logger.logError(LOG_TAG, "Aset " + ASSET_DIR + " tidak ditemukan.");
                return false;
            }

            File dir = new File(INSTALL_DIR_PATH);
            if (!dir.isDirectory() && !dir.mkdirs()) {
                Logger.logError(LOG_TAG, "Gagal membuat direktori " + INSTALL_DIR_PATH);
                return false;
            }

            for (String name : names) {
                File dest = new File(dir, name);
                try (InputStream in = assets.open(ASSET_DIR + "/" + name);
                     FileOutputStream out = new FileOutputStream(dest)) {
                    byte[] buffer = new byte[8192];
                    int read;
                    while ((read = in.read(buffer)) != -1) out.write(buffer, 0, read);
                }
                Os.chmod(dest.getAbsolutePath(), name.endsWith(".sh") ? 0755 : 0644);
            }
            return true;
        } catch (Exception e) {
            Logger.logErrorExtended(LOG_TAG, "Gagal menyiapkan aset setup: " + e);
            return false;
        }
    }

}
// ROT <-- aset setup otomatis Routline
