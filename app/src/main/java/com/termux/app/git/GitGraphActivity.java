// ROT -->
// Layar Git Graph: riwayat commit semua branch dalam bentuk ASCII graph monospace
package com.termux.app.git;

import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.widget.Button;
import android.widget.TextView;

import androidx.appcompat.app.AppCompatActivity;

import com.termux.R;

import java.io.File;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class GitGraphActivity extends AppCompatActivity {

    public static final String EXTRA_REPO = "repo_path";

    private final ExecutorService mExecutor = Executors.newSingleThreadExecutor();
    private final Handler mMainHandler = new Handler(Looper.getMainLooper());
    private TextView mGraphText;
    private TextView mStatusText;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_git_graph);

        mGraphText = findViewById(R.id.git_graph_text);
        mStatusText = findViewById(R.id.git_graph_status);
        Button backButton = findViewById(R.id.git_graph_back);
        Button refreshButton = findViewById(R.id.git_graph_refresh);

        backButton.setOnClickListener(v -> finish());
        refreshButton.setOnClickListener(v -> refresh());
        refresh();
    }

    private void refresh() {
        final String repo = getIntent().getStringExtra(EXTRA_REPO);
        if (repo == null || repo.isEmpty()) {
            mStatusText.setText(R.string.git_not_repo);
            return;
        }
        mStatusText.setText(R.string.git_loading);
        mExecutor.execute(() -> {
            GitCommandRunner.Result result = GitCommandRunner.run(
                new File(repo),
                "log", "--all", "--decorate", "--graph",
                "--date=short",
                "--pretty=format:%h%d %ad %an %s",
                "--color=never",
                "-n", "300");
            mMainHandler.post(() -> {
                if (isFinishing() || isDestroyed()) return;
                if (!result.isSuccess()) {
                    mStatusText.setText(result.errorMessage());
                    mGraphText.setText("");
                    return;
                }
                String output = result.stdout.trim();
                if (output.isEmpty()) {
                    mStatusText.setText(R.string.git_graph_empty);
                    mGraphText.setText("");
                } else {
                    mStatusText.setVisibility(View.GONE);
                    mGraphText.setText(output);
                }
            });
        });
    }

    @Override
    protected void onDestroy() {
        mExecutor.shutdownNow();
        super.onDestroy();
    }
}
// ROT <-- layar Git Graph Routline
