// ROT -->
// Model hasil parse git status --porcelain=v2 --branch -z
package com.termux.app.git;

import java.util.ArrayList;
import java.util.List;

public final class GitStatus {

    public static final class Change {
        public final char indexStatus;
        public final char worktreeStatus;
        public final String path;
        public final String origPath;
        public final boolean untracked;
        public final boolean unmerged;

        Change(String xy, String path, String origPath, boolean untracked, boolean unmerged) {
            this.indexStatus = xy != null && xy.length() > 0 ? xy.charAt(0) : '.';
            this.worktreeStatus = xy != null && xy.length() > 1 ? xy.charAt(1) : this.indexStatus;
            this.path = path;
            this.origPath = origPath;
            this.untracked = untracked;
            this.unmerged = unmerged;
        }

        public boolean isStaged() {
            return !untracked && !unmerged && indexStatus != '.' && indexStatus != ' ';
        }

        public boolean isUnstaged() {
            return untracked || unmerged || worktreeStatus != '.' && worktreeStatus != ' ';
        }

        public String displayPath() {
            if (origPath != null && !origPath.isEmpty()) return origPath + " → " + path;
            return path;
        }
    }

    public String oid = "";
    public String branch = "";
    public String upstream = "";
    public boolean detached = false;
    public boolean initial = false;
    public boolean hasUpstream = false;
    public int ahead = -1;
    public int behind = -1;
    public final List<Change> changes = new ArrayList<>();

    public List<Change> stagedChanges() {
        List<Change> list = new ArrayList<>();
        for (Change c : changes) if (c.isStaged()) list.add(c);
        return list;
    }

    public List<Change> unstagedChanges() {
        List<Change> list = new ArrayList<>();
        for (Change c : changes) if (!c.untracked && c.isUnstaged()) list.add(c);
        return list;
    }

    public List<Change> untrackedChanges() {
        List<Change> list = new ArrayList<>();
        for (Change c : changes) if (c.untracked) list.add(c);
        return list;
    }
}
// ROT <-- model status git Routline
