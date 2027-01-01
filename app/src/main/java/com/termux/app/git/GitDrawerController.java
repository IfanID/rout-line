// ROT -->
// Panel Source Control kanan: status, staging area, untracked, commit message, dan graph
package com.termux.app.git;

import android.content.Intent;
import android.graphics.Typeface;
import android.os.Handler;
import android.os.Looper;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.Gravity;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.BaseAdapter;
import android.widget.EditText;
import android.widget.ListView;
import android.widget.TextView;
import android.widget.Toast;

import androidx.drawerlayout.widget.DrawerLayout;

import com.google.android.material.button.MaterialButton;
import com.termux.R;
import com.termux.app.TermuxActivity;
import com.termux.terminal.TerminalSession;

import java.io.File;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class GitDrawerController {

    private final TermuxActivity mActivity;
    private final DrawerLayout mDrawer;
    private final EditText mCommitMessage;
    private final MaterialButton mCommitButton;
    private final MaterialButton mRefreshButton;
    private final MaterialButton mGraphButton;
    private final TextView mBranchText;
    private final TextView mMessageText;
    private final ListView mChangesList;
    private final GitChangesAdapter mAdapter;
    private final ExecutorService mExecutor = Executors.newSingleThreadExecutor();
    private final Handler mMainHandler = new Handler(Looper.getMainLooper());
    private final DrawerLayout.SimpleDrawerListener mDrawerListener;

    private final List<Row> mRows = new ArrayList<>();
    private int mGeneration = 0;
    private String mRepoRoot = null;
    private GitStatus mStatus = null;
    private boolean mBusy = false;

    public GitDrawerController(TermuxActivity activity) {
        mActivity = activity;
        mDrawer = activity.getDrawer();
        View drawer = activity.findViewById(R.id.right_drawer);
        mCommitMessage = drawer.findViewById(R.id.git_commit_message);
        mCommitButton = drawer.findViewById(R.id.git_commit_button);
        mRefreshButton = drawer.findViewById(R.id.git_refresh_button);
        mGraphButton = drawer.findViewById(R.id.git_graph_button);
        mBranchText = drawer.findViewById(R.id.git_branch_text);
        mMessageText = drawer.findViewById(R.id.git_message_text);
        mChangesList = drawer.findViewById(R.id.git_changes_list);
        mAdapter = new GitChangesAdapter();
        mChangesList.setAdapter(mAdapter);
        mDrawerListener = new DrawerLayout.SimpleDrawerListener() {
            @Override
            public void onDrawerOpened(View drawerView) {
                if (drawerView.getId() == R.id.right_drawer) refresh();
            }
        };
    }

    public void attach() {
        mDrawer.addDrawerListener(mDrawerListener);
        mRefreshButton.setOnClickListener(v -> refresh());
        mCommitButton.setOnClickListener(v -> commit());
        mGraphButton.setOnClickListener(v -> openGraph());
        mCommitMessage.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {}
            @Override public void afterTextChanged(Editable s) { updateCommitButton(); }
        });
        updateCommitButton();
    }

    public void detach() {
        mDrawer.removeDrawerListener(mDrawerListener);
        mExecutor.shutdownNow();
    }

    private void refresh() {
        final int generation = ++mGeneration;
        final String noSession = mActivity.getString(R.string.git_no_session);
        final String notInstalled = mActivity.getString(R.string.git_not_installed);
        final String notRepo = mActivity.getString(R.string.git_not_repo);
        setMessage(mActivity.getString(R.string.git_loading), false);
        mExecutor.execute(() -> {
            LoadResult result = loadStatus(noSession, notInstalled, notRepo);
            mMainHandler.post(() -> {
                if (generation != mGeneration) return;
                applyResult(result);
                updateCommitButton();
            });
        });
    }

    private LoadResult loadStatus(String noSession, String notInstalled, String notRepo) {
        if (!GitCommandRunner.isGitInstalled()) return LoadResult.error(notInstalled);

        File cwd = resolveCwd();
        if (cwd == null) return LoadResult.error(noSession);

        GitCommandRunner.Result rootResult = GitCommandRunner.run(cwd, "rev-parse", "--show-toplevel");
        if (!rootResult.isSuccess()) return LoadResult.error(notRepo);
        String root = rootResult.stdout.trim();
        if (root.isEmpty()) return LoadResult.error(notRepo);
        File repo = new File(root);

        GitCommandRunner.Result statusResult = GitCommandRunner.run(repo,
            "status", "--porcelain=v2", "--branch", "-z");
        if (!statusResult.isSuccess()) return LoadResult.error(statusResult.errorMessage());

        return LoadResult.success(root, GitStatusParser.parse(statusResult.stdout));
    }

    private File resolveCwd() {
        TerminalSession session = mActivity.getCurrentSession();
        if (session == null) return null;
        int pid = session.getPid();
        if (pid > 0) {
            try {
                String path = new File("/proc/" + pid + "/cwd").getCanonicalPath();
                File dir = new File(path);
                if (dir.isDirectory()) return dir;
            } catch (Exception ignored) {
            }
        }
        String cwd = session.getCwd();
        if (cwd != null && !cwd.isEmpty()) {
            File dir = new File(cwd);
            if (dir.isDirectory()) return dir;
        }
        return null;
    }

    private void applyResult(LoadResult result) {
        if (result.error != null) {
            mRepoRoot = null;
            mStatus = null;
            mRows.clear();
            mAdapter.notifyDataSetChanged();
            mBranchText.setText("");
            setMessage(result.error, true);
            return;
        }

        mRepoRoot = result.repoRoot;
        mStatus = result.status;
        String branch = mStatus.detached ? "(detached)" : mStatus.branch;
        if (mStatus.initial) branch += " (initial)";
        if (mStatus.hasUpstream) {
            branch += " → " + mStatus.upstream;
            if (mStatus.ahead >= 0) branch += " ↑" + mStatus.ahead;
            if (mStatus.behind >= 0) branch += " ↓" + mStatus.behind;
        }
        mBranchText.setText(branch);

        List<GitStatus.Change> staged = mStatus.stagedChanges();
        List<GitStatus.Change> unstaged = mStatus.unstagedChanges();
        List<GitStatus.Change> untracked = mStatus.untrackedChanges();

        mRows.clear();
        if (!staged.isEmpty()) {
            mRows.add(Row.header("Staging Area (" + staged.size() + ")"));
            for (GitStatus.Change c : staged) mRows.add(Row.file(c, true));
        }
        if (!unstaged.isEmpty()) {
            mRows.add(Row.header("Changes (" + unstaged.size() + ")"));
            for (GitStatus.Change c : unstaged) mRows.add(Row.file(c, false));
        }
        if (!untracked.isEmpty()) {
            mRows.add(Row.header("Untracked Files (" + untracked.size() + ")"));
            for (GitStatus.Change c : untracked) mRows.add(Row.file(c, false));
        }
        mAdapter.notifyDataSetChanged();

        if (mRows.isEmpty()) {
            setMessage(mActivity.getString(R.string.git_no_changes), true);
        } else {
            mMessageText.setVisibility(View.GONE);
            mChangesList.setVisibility(View.VISIBLE);
        }
    }

    private void setMessage(String text, boolean visible) {
        mMessageText.setText(text);
        mMessageText.setVisibility(visible ? View.VISIBLE : View.GONE);
        if (visible) {
            mChangesList.setVisibility(View.GONE);
        } else {
            mChangesList.setVisibility(View.VISIBLE);
        }
    }

    private void updateCommitButton() {
        boolean hasMessage = mCommitMessage.getText() != null
            && mCommitMessage.getText().toString().trim().length() > 0;
        boolean hasStaged = mStatus != null && !mStatus.stagedChanges().isEmpty();
        mCommitButton.setEnabled(!mBusy && mRepoRoot != null && hasMessage && hasStaged);
        mCommitButton.setAlpha(mCommitButton.isEnabled() ? 1f : 0.5f);
    }

    private void commit() {
        if (mBusy || mRepoRoot == null) return;
        String message = mCommitMessage.getText().toString().trim();
        if (message.isEmpty()) return;
        mBusy = true;
        updateCommitButton();
        final String repoRoot = mRepoRoot;
        final String stdin = message + "\n";
        mExecutor.execute(() -> {
            GitCommandRunner.Result result = GitCommandRunner.runWithInput(
                new File(repoRoot), stdin, "commit", "-F", "-");
            mMainHandler.post(() -> {
                mBusy = false;
                if (result.isSuccess()) {
                    mCommitMessage.setText("");
                    refresh();
                } else {
                    showToast(result.errorMessage());
                    updateCommitButton();
                }
            });
        });
    }

    private void stage(GitStatus.Change change) {
        runMutation("add", "-A", "--", change.path);
    }

    private void unstage(GitStatus.Change change) {
        if (change.origPath != null && !change.origPath.isEmpty()) {
            runMutation("restore", "--staged", "--", change.path, change.origPath);
        } else {
            runMutation("restore", "--staged", "--", change.path);
        }
    }

    private void runMutation(String... args) {
        if (mBusy || mRepoRoot == null) return;
        mBusy = true;
        updateCommitButton();
        final String repoRoot = mRepoRoot;
        mExecutor.execute(() -> {
            GitCommandRunner.Result result = GitCommandRunner.run(new File(repoRoot), args);
            mMainHandler.post(() -> {
                mBusy = false;
                if (!result.isSuccess()) showToast(result.errorMessage());
                refresh();
            });
        });
    }

    private void openGraph() {
        if (mRepoRoot == null) {
            showToast(mActivity.getString(R.string.git_not_repo));
            return;
        }
        Intent intent = new Intent(mActivity, GitGraphActivity.class);
        intent.putExtra(GitGraphActivity.EXTRA_REPO, mRepoRoot);
        mActivity.startActivity(intent);
        mDrawer.closeDrawer(Gravity.END);
    }

    private void showToast(String message) {
        Toast.makeText(mActivity, message, Toast.LENGTH_LONG).show();
    }

    private static final class LoadResult {
        final String repoRoot;
        final GitStatus status;
        final String error;

        private LoadResult(String repoRoot, GitStatus status, String error) {
            this.repoRoot = repoRoot;
            this.status = status;
            this.error = error;
        }

        static LoadResult success(String repoRoot, GitStatus status) {
            return new LoadResult(repoRoot, status, null);
        }

        static LoadResult error(String error) {
            return new LoadResult(null, null, error);
        }
    }

    private static final class Row {
        static final int TYPE_HEADER = 0;
        static final int TYPE_FILE = 1;

        final int type;
        final String title;
        final GitStatus.Change change;
        final boolean staged;

        private Row(int type, String title, GitStatus.Change change, boolean staged) {
            this.type = type;
            this.title = title;
            this.change = change;
            this.staged = staged;
        }

        static Row header(String title) {
            return new Row(TYPE_HEADER, title, null, false);
        }

        static Row file(GitStatus.Change change, boolean staged) {
            return new Row(TYPE_FILE, null, change, staged);
        }
    }

    private final class GitChangesAdapter extends BaseAdapter {
        @Override public int getCount() { return mRows.size(); }
        @Override public Object getItem(int position) { return mRows.get(position); }
        @Override public long getItemId(int position) { return position; }

        @Override public int getViewTypeCount() { return 2; }
        @Override public int getItemViewType(int position) {
            return mRows.get(position).type;
        }

        @Override
        public View getView(int position, View convertView, ViewGroup parent) {
            Row row = mRows.get(position);
            LayoutInflater inflater = LayoutInflater.from(mActivity);
            if (row.type == Row.TYPE_HEADER) {
                TextView view = convertView instanceof TextView
                    ? (TextView) convertView
                    : (TextView) inflater.inflate(R.layout.item_git_header, parent, false);
                view.setText(row.title);
                return view;
            }

            View view = convertView;
            if (view == null || view.getId() == R.id.git_section_title) {
                view = inflater.inflate(R.layout.item_git_change, parent, false);
            }
            TextView statusView = view.findViewById(R.id.git_change_status);
            TextView pathView = view.findViewById(R.id.git_change_path);
            TextView actionView = view.findViewById(R.id.git_change_action);

            GitStatus.Change change = row.change;
            char statusChar;
            if (row.staged) {
                statusChar = change.indexStatus;
            } else if (change.untracked) {
                statusChar = 'U';
            } else if (change.unmerged) {
                statusChar = '!';
            } else {
                statusChar = change.worktreeStatus;
            }
            statusView.setText(String.valueOf(statusChar));
            statusView.setTypeface(Typeface.MONOSPACE, Typeface.BOLD);
            pathView.setText(change.displayPath());

            if (row.staged) {
                actionView.setText("−");
                actionView.setContentDescription(mActivity.getString(R.string.git_action_unstage));
                actionView.setOnClickListener(v -> unstage(change));
            } else {
                actionView.setText("+");
                actionView.setContentDescription(mActivity.getString(R.string.git_action_stage));
                actionView.setOnClickListener(v -> stage(change));
            }
            return view;
        }
    }
}
// ROT <-- panel Source Control kanan Routline
