// ROT -->
package com.termux.app.git;

import org.junit.Test;

import java.util.List;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

public class GitStatusParserTest {

    private static String join(String... parts) {
        return String.join("\0", parts) + "\0";
    }

    @Test
    public void parsesBranchAndSections() {
        String out = join(
            "# branch.oid 9bfdac91420b233d0f9d01e2de7252aba732e854",
            "# branch.head main",
            "# branch.upstream origin/main",
            "# branch.ab +2 -1",
            "1 .M N... 100644 100644 100644 aaa bbb del.txt",
            "1 M. N... 100644 100644 100644 aaa bbb staged.txt",
            "? untracked.txt",
            "2 R. N... 100644 100644 100644 aaa bbb R100 new name.txt",
            "old name.txt");
        GitStatus status = GitStatusParser.parse(out);

        assertFalse(status.detached);
        assertFalse(status.initial);
        assertEquals("main", status.branch);
        assertEquals("origin/main", status.upstream);
        assertEquals(2, status.ahead);
        assertEquals(1, status.behind);
        assertEquals(4, status.changes.size());

        List<GitStatus.Change> staged = status.stagedChanges();
        List<GitStatus.Change> unstaged = status.unstagedChanges();
        List<GitStatus.Change> untracked = status.untrackedChanges();
        assertEquals(2, staged.size());
        assertEquals("staged.txt", staged.get(0).path);
        assertEquals("new name.txt", staged.get(1).path);
        assertEquals("old name.txt", staged.get(1).origPath);
        assertEquals("old name.txt → new name.txt", staged.get(1).displayPath());
        assertEquals(1, unstaged.size());
        assertEquals("del.txt", unstaged.get(0).path);
        assertEquals(1, untracked.size());
        assertEquals("untracked.txt", untracked.get(0).path);
    }

    @Test
    public void parsesInitialDetachedAndConflict() {
        String out = join(
            "# branch.oid (initial)",
            "# branch.head master",
            "u UU N... 100644 100644 100644 100644 aaa bbb ccc conflict.txt");
        GitStatus status = GitStatusParser.parse(out);
        assertTrue(status.initial);
        assertTrue(status.changes.get(0).unmerged);
        assertEquals("conflict.txt", status.changes.get(0).path);

        GitStatus detached = GitStatusParser.parse(join(
            "# branch.oid abc",
            "# branch.head (detached)"));
        assertTrue(detached.detached);
    }
}
// ROT <-- test parser status git Routline
