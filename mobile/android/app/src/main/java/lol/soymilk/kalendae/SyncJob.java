package lol.soymilk.kalendae;

import android.app.job.JobInfo;
import android.app.job.JobParameters;
import android.app.job.JobScheduler;
import android.app.job.JobService;
import android.content.ComponentName;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import io.flutter.FlutterInjector;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.dart.DartExecutor;
import io.flutter.embedding.engine.loader.FlutterLoader;
import io.flutter.plugin.common.MethodChannel;

/** One persisted, network-constrained retry for the SQLite outbox. */
public final class SyncJob extends JobService {
    private static final int ID = 4822;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private FlutterEngine engine;
    private JobParameters current;

    public static void cancel(Context context) {
        context.getSystemService(JobScheduler.class).cancel(ID);
    }

    public static boolean schedule(Context context) {
        JobScheduler scheduler = context.getSystemService(JobScheduler.class);
        // Replacing the same ID coalesces rapid edits and covers edits during a run.
        JobInfo job = new JobInfo.Builder(ID, new ComponentName(context, SyncJob.class))
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                .setPersisted(true)
                .setMinimumLatency(15000)
                .setBackoffCriteria(java.util.concurrent.ThreadLocalRandom.current().nextLong(30000, 60001), JobInfo.BACKOFF_POLICY_EXPONENTIAL)
                .build();
        return scheduler.schedule(job) == JobScheduler.RESULT_SUCCESS;
    }

    @Override public boolean onStartJob(JobParameters params) {
        current = params;
        handler.postDelayed(() -> finish(params, true), 8 * 60 * 1000L);
        try {
            FlutterLoader loader = FlutterInjector.instance().flutterLoader();
            loader.startInitialization(getApplicationContext());
            loader.ensureInitializationCompleteAsync(getApplicationContext(), null, handler,
                    () -> startEngine(params, loader));
        } catch (RuntimeException error) {
            handler.post(() -> finish(params, true));
        }
        return true;
    }

    private void startEngine(JobParameters params, FlutterLoader loader) {
        if (current != params) return;
        try {
            engine = new FlutterEngine(getApplicationContext());
            DartExecutor executor = engine.getDartExecutor();
            new MethodChannel(executor.getBinaryMessenger(), "kalendae/outbox")
                    .setMethodCallHandler((call, result) -> {
                        if (!"finished".equals(call.method)) {
                            result.notImplemented();
                            return;
                        }
                        result.success(null);
                        handler.post(() -> finish(params, Boolean.TRUE.equals(call.arguments)));
                    });
            executor.executeDartEntrypoint(
                    new DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "backgroundSync"));
        } catch (RuntimeException error) {
            finish(params, true);
        }
    }

    private void finish(JobParameters params, boolean retry) {
        if (current != params) return;
        release();
        jobFinished(params, retry);
    }

    private void release() {
        current = null;
        handler.removeCallbacksAndMessages(null);
        if (engine != null) engine.destroy();
        engine = null;
    }

    @Override public boolean onStopJob(JobParameters params) {
        if (current == params) release();
        return true;
    }
}
