// ROT -->
// Menjalankan git lokal lewat ProcessBuilder tanpa shell agar argumen aman
package com.termux.app.git;

import com.termux.shared.termux.TermuxConstants;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;

public final class GitCommandRunner {

    public static final class Result {
        public final int exitCode;
        public final String stdout;
        public final String stderr;
        public final boolean timedOut;

        Result(int exitCode, String stdout, String stderr, boolean timedOut) {
            this.exitCode = exitCode;
            this.stdout = stdout;
            this.stderr = stderr;
            this.timedOut = timedOut;
        }

        public boolean isSuccess() {
            return !timedOut && exitCode == 0;
        }

        public String errorMessage() {
            if (timedOut) return "Perintah git timeout";
            String err = stderr != null ? stderr.trim() : "";
            if (!err.isEmpty()) return err;
            String out = stdout != null ? stdout.trim() : "";
            return out.isEmpty() ? ("git gagal (exit " + exitCode + ")") : out;
        }
    }

    private static final long TIMEOUT_MS = 15000;

    private GitCommandRunner() {}

    public static boolean isGitInstalled() {
        return new File(TermuxConstants.TERMUX_BIN_PREFIX_DIR_PATH, "git").canExecute();
    }

    public static Result run(File workingDirectory, String... args) {
        return execute(workingDirectory, null, args);
    }

    public static Result runWithInput(File workingDirectory, String stdin, String... args) {
        return execute(workingDirectory, stdin, args);
    }

    private static Result execute(File workingDirectory, String stdin, String... args) {
        List<String> command = new ArrayList<>();
        command.add(TermuxConstants.TERMUX_BIN_PREFIX_DIR_PATH + "/git");
        command.add("-C");
        command.add(workingDirectory.getAbsolutePath());
        command.add("--no-pager");
        command.addAll(Arrays.asList(args));

        Process process;
        try {
            ProcessBuilder builder = new ProcessBuilder(command);
            Map<String, String> env = builder.environment();
            env.put("HOME", TermuxConstants.TERMUX_HOME_DIR_PATH);
            env.put("PREFIX", TermuxConstants.TERMUX_PREFIX_DIR_PATH);
            env.put("PATH", TermuxConstants.TERMUX_BIN_PREFIX_DIR_PATH + ":/system/bin");
            env.put("TMPDIR", TermuxConstants.TERMUX_PREFIX_DIR_PATH + "/tmp");
            env.put("LC_ALL", "C");
            env.put("LANG", "C");
            env.put("GIT_TERMINAL_PROMPT", "0");
            env.put("GIT_OPTIONAL_LOCKS", "0");
            process = builder.start();
        } catch (Exception e) {
            return new Result(-1, "", e.getMessage() != null ? e.getMessage() : "gagal menjalankan git", false);
        }

        if (stdin != null) {
            try (OutputStream os = process.getOutputStream()) {
                os.write(stdin.getBytes(StandardCharsets.UTF_8));
            } catch (Exception ignored) {
            }
        } else {
            try {
                process.getOutputStream().close();
            } catch (Exception ignored) {
            }
        }

        final ByteArrayOutputStream outBuf = new ByteArrayOutputStream();
        final ByteArrayOutputStream errBuf = new ByteArrayOutputStream();
        Thread outThread = new Thread(() -> copyStream(process.getInputStream(), outBuf));
        Thread errThread = new Thread(() -> copyStream(process.getErrorStream(), errBuf));
        outThread.start();
        errThread.start();

        boolean timedOut = false;
        long deadline = System.currentTimeMillis() + TIMEOUT_MS;
        while (true) {
            try {
                process.exitValue();
                break;
            } catch (IllegalThreadStateException e) {
                if (System.currentTimeMillis() > deadline) {
                    timedOut = true;
                    process.destroy();
                    break;
                }
                try {
                    Thread.sleep(50);
                } catch (InterruptedException ie) {
                    Thread.currentThread().interrupt();
                    process.destroy();
                    break;
                }
            }
        }

        int exitCode = -1;
        try {
            exitCode = process.exitValue();
        } catch (IllegalThreadStateException ignored) {
        }
        try { outThread.join(1000); } catch (InterruptedException ignored) {}
        try { errThread.join(1000); } catch (InterruptedException ignored) {}

        return new Result(exitCode,
            new String(outBuf.toByteArray(), StandardCharsets.UTF_8),
            new String(errBuf.toByteArray(), StandardCharsets.UTF_8),
            timedOut);
    }

    private static void copyStream(InputStream in, ByteArrayOutputStream out) {
        try (InputStream input = in) {
            byte[] buf = new byte[8192];
            int n;
            while ((n = input.read(buf)) != -1) out.write(buf, 0, n);
        } catch (Exception ignored) {
        }
    }
}
// ROT <-- runner git Routline
