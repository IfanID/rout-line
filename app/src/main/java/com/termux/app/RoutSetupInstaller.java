// ROT -->
// Sinkronisasi aset rout-setup dari APK ke prefix Termux (bukan home) dan pasang perintah "update rout"
package com.termux.app;

import android.content.Context;
import android.content.pm.PackageManager;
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
    static final String INSTALL_DIR_PATH = TermuxConstants.TERMUX_PREFIX_DIR_PATH + "/var/lib/routline-setup";
    static final String SCRIPT_PATH = INSTALL_DIR_PATH + "/termux.sh";
    static final String MARKER_PATH = INSTALL_DIR_PATH + "/.done";
    static final String VERSION_PATH = INSTALL_DIR_PATH + "/.apk-version";
    private static final String UPDATE_BIN_PATH = TermuxConstants.TERMUX_BIN_PREFIX_DIR_PATH + "/update";
    private static final String UPDATE_MARKER = "# Routline: update-rout";

    private RoutSetupInstaller() {}

    static boolean isDone() {
        return new File(MARKER_PATH).exists();
    }

    static boolean syncAssetsIfNeeded(Context context) {
        try {
            cleanupLegacyHomeFiles();

            File dir = new File(INSTALL_DIR_PATH);
            File versionFile = new File(VERSION_PATH);
            String currentVersion = getApkVersion(context);
            String savedVersion = readText(versionFile);
            File script = new File(SCRIPT_PATH);

            if (!script.isFile() || !currentVersion.equals(savedVersion)) {
                if (!dir.isDirectory() && !dir.mkdirs()) {
                    Logger.logError(LOG_TAG, "Gagal membuat direktori " + INSTALL_DIR_PATH);
                    return false;
                }
                if (!extractAssets(context, dir)) return false;
                writeText(versionFile, currentVersion);
                Os.chmod(versionFile.getAbsolutePath(), 0644);
                Logger.logInfo(LOG_TAG, "Aset setup disinkronkan dari APK.");
            }

            installUpdateCommand();
            return script.isFile();
        } catch (Exception e) {
            Logger.logErrorExtended(LOG_TAG, "Gagal sinkronisasi aset setup: " + e);
            return false;
        }
    }

    private static boolean extractAssets(Context context, File dir) throws Exception {
        AssetManager assets = context.getAssets();
        String[] names = assets.list(ASSET_DIR);
        if (names == null || names.length == 0) {
            Logger.logError(LOG_TAG, "Aset " + ASSET_DIR + " tidak ditemukan.");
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
    }

    private static void installUpdateCommand() throws Exception {
        File binDir = new File(TermuxConstants.TERMUX_BIN_PREFIX_DIR_PATH);
        if (!binDir.isDirectory()) return;

        File target = new File(UPDATE_BIN_PATH);
        if (target.isFile()) {
            String existing = readText(target);
            if (existing != null && !existing.contains(UPDATE_MARKER)) {
                File backup = new File(UPDATE_BIN_PATH + ".bak");
                if (!backup.exists() && !target.renameTo(backup)) return;
            }
        }

        String content = "#!/data/data/com.termux/files/usr/bin/bash\n"
            + UPDATE_MARKER + "\n"
            + "if [[ \"${1:-}\" != \"rout\" ]]; then\n"
            + "  echo \"Pakai: update rout\" >&2\n"
            + "  exit 1\n"
            + "fi\n"
            + "script=\"" + SCRIPT_PATH + "\"\n"
            + "if [[ ! -f \"$script\" ]]; then\n"
            + "  echo \"Buka Routline dulu agar aset setup tersedia.\" >&2\n"
            + "  exit 1\n"
            + "fi\n"
            + "exec bash \"$script\"\n";
        writeText(target, content);
        Os.chmod(target.getAbsolutePath(), 0755);
    }

    private static void cleanupLegacyHomeFiles() {
        File legacyDir = new File(TermuxConstants.TERMUX_HOME_DIR_PATH + "/.rout-setup");
        if (legacyDir.exists()) deleteRecursive(legacyDir);
        File legacyMarker = new File(TermuxConstants.TERMUX_HOME_DIR_PATH + "/.rout-setup-done");
        if (legacyMarker.exists()) legacyMarker.delete();
    }

    private static void deleteRecursive(File file) {
        File[] children = file.listFiles();
        if (children != null) {
            for (File child : children) deleteRecursive(child);
        }
        file.delete();
    }

    private static String getApkVersion(Context context) throws PackageManager.NameNotFoundException {
        return String.valueOf(context.getPackageManager()
            .getPackageInfo(context.getPackageName(), 0).lastUpdateTime);
    }

    private static String readText(File file) {
        if (!file.isFile()) return null;
        try (java.io.FileInputStream in = new java.io.FileInputStream(file)) {
            byte[] buf = new byte[(int) Math.min(file.length(), 65536)];
            int len = in.read(buf);
            return len > 0 ? new String(buf, 0, len, java.nio.charset.StandardCharsets.UTF_8) : "";
        } catch (Exception e) {
            return null;
        }
    }

    private static void writeText(File file, String text) throws Exception {
        try (FileOutputStream out = new FileOutputStream(file)) {
            out.write(text.getBytes(java.nio.charset.StandardCharsets.UTF_8));
        }
    }

}
// ROT <-- aset setup otomatis Routline
