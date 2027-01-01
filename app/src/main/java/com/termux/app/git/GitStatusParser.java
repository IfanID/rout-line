// ROT -->
// Parser porcelain v2 -z: aman untuk spasi, unicode, rename, conflict, dan untracked
package com.termux.app.git;

public final class GitStatusParser {

    private GitStatusParser() {}

    public static GitStatus parse(String output) {
        GitStatus status = new GitStatus();
        if (output == null || output.isEmpty()) return status;

        String[] tokens = output.split("\0", -1);
        for (int i = 0; i < tokens.length; i++) {
            String line = tokens[i];
            if (line.isEmpty()) continue;

            if (line.startsWith("# ")) {
                parseHeader(status, line.substring(2));
            } else if (line.startsWith("1 ")) {
                String[] p = line.split(" ", 9);
                if (p.length >= 9) {
                    status.changes.add(new GitStatus.Change(p[1], p[8], null, false, false));
                }
            } else if (line.startsWith("2 ")) {
                String[] p = line.split(" ", 10);
                String origPath = (i + 1 < tokens.length) ? tokens[++i] : null;
                if (p.length >= 10) {
                    status.changes.add(new GitStatus.Change(p[1], p[9], origPath, false, false));
                }
            } else if (line.startsWith("u ")) {
                String[] p = line.split(" ", 11);
                if (p.length >= 11) {
                    status.changes.add(new GitStatus.Change(p[1], p[10], null, false, true));
                }
            } else if (line.startsWith("? ")) {
                status.changes.add(new GitStatus.Change("??", line.substring(2), null, true, false));
            }
        }
        return status;
    }

    private static void parseHeader(GitStatus status, String header) {
        if (header.startsWith("branch.oid ")) {
            String value = header.substring("branch.oid ".length());
            if ("(initial)".equals(value)) {
                status.initial = true;
            } else {
                status.oid = value;
            }
        } else if (header.startsWith("branch.head ")) {
            String value = header.substring("branch.head ".length());
            if ("(detached)".equals(value)) {
                status.detached = true;
            } else {
                status.branch = value;
            }
        } else if (header.startsWith("branch.upstream ")) {
            status.upstream = header.substring("branch.upstream ".length());
            status.hasUpstream = true;
        } else if (header.startsWith("branch.ab ")) {
            String[] parts = header.substring("branch.ab ".length()).trim().split(" ");
            for (String part : parts) {
                try {
                    if (part.startsWith("+")) status.ahead = Integer.parseInt(part.substring(1));
                    else if (part.startsWith("-")) status.behind = Integer.parseInt(part.substring(1));
                } catch (NumberFormatException ignored) {
                }
            }
        }
    }
}
// ROT <-- parser status git Routline
