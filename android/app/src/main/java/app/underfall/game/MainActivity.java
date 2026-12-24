package app.underfall.game;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.*;
import android.content.pm.PackageInstaller;
import android.net.Uri;
import android.os.*;
import android.view.*;
import android.webkit.*;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.concurrent.*;

/** A full-screen page and a few services for it: saving, clipboard and updates. */
public final class MainActivity extends Activity {
    /** A name that can never exist on the internet; the app answers it itself. */
    private static final String HOST = "underfall.invalid", HOME = "https://" + HOST + "/";

    private final ExecutorService work = Executors.newSingleThreadExecutor();
    private WebView web;
    private Game game;
    private SharedPreferences save;
    private volatile boolean drawn;
    private volatile int loads, good;
    private volatile int top;
    private long lastCheck = -1;
    private volatile boolean failed;

    @SuppressLint("SetJavaScriptEnabled")
    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        game = new Game(this);
        save = getSharedPreferences("save", MODE_PRIVATE);
        if (Build.VERSION.SDK_INT >= 30 && getDisplay() != null && getDisplay().getCutout() != null)
            top = getDisplay().getCutout().getSafeInsetTop();

        WebView.setWebContentsDebuggingEnabled(BuildConfig.DEBUG);
        web = new WebView(this);
        web.setBackgroundColor(getColor(R.color.night));
        web.setOverScrollMode(View.OVER_SCROLL_NEVER);
        web.setVerticalScrollBarEnabled(false);
        web.setHapticFeedbackEnabled(false);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setTextZoom(100);
        web.addJavascriptInterface(new Bridge(), "UF");
        web.setWebViewClient(new Client());
        // ask for the screen's fastest mode, so taps show sooner
        float hz = 60;
        Display d = getSystemService(android.hardware.display.DisplayManager.class).getDisplay(Display.DEFAULT_DISPLAY);
        if (d != null) for (Display.Mode m : d.getSupportedModes()) hz = Math.max(hz, m.getRefreshRate());
        WindowManager.LayoutParams lp = getWindow().getAttributes();
        lp.preferredRefreshRate = hz;
        getWindow().setAttributes(lp);
        setContentView(web);
        hideBars();

        // keep the splash until the game has drawn, so there is no blank flash (but never longer than 2.5 s)
        long t0 = SystemClock.uptimeMillis();
        web.getViewTreeObserver().addOnPreDrawListener(new ViewTreeObserver.OnPreDrawListener() {
            @Override public boolean onPreDraw() {
                if (!drawn && SystemClock.uptimeMillis() - t0 < 2500) { web.postInvalidateDelayed(16); return false; }
                web.getViewTreeObserver().removeOnPreDrawListener(this);
                return true;
            }
        });
        IntentFilter f = new IntentFilter(INSTALL);
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(installed, f, RECEIVER_NOT_EXPORTED); else registerReceiver(installed, f);
        web.loadUrl(HOME);
    }

    private static final String INSTALL = "app.underfall.game.INSTALL";

    /** What Android says about installing the new app: first that it wants to ask, then how it went. On success this app is closed and replaced. */
    private final BroadcastReceiver installed = new BroadcastReceiver() {
        @SuppressWarnings("deprecation") @Override public void onReceive(Context c, Intent i) {
            int st = i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
            if (st == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                Intent ask = i.getParcelableExtra(Intent.EXTRA_INTENT);
                if (ask != null) { tellApp("ask", ""); startActivity(ask); }
            } else if (st != PackageInstaller.STATUS_SUCCESS) tellApp(st == PackageInstaller.STATUS_FAILURE_ABORTED ? "cancel" : "bad", "");
        }
    };

    private void tellApp(String state, String x) {
        runOnUiThread(() -> { if (!isDestroyed()) web.evaluateJavascript("window.ufApp&&ufApp('" + state + "','" + x + "')", null); });
    }

    private void installApp() {
        work.execute(() -> {
            byte[] b;
            try {
                tellApp("down", "0");
                b = game.appFile(n -> tellApp("down", "" + n));
            } catch (IOException e) { tellApp("fail", ""); return; }
            try {
                PackageInstaller pi = getPackageManager().getPackageInstaller();
                for (PackageInstaller.SessionInfo old : pi.getMySessions()) pi.abandonSession(old.getSessionId());
                PackageInstaller.SessionParams q = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
                q.setAppPackageName(getPackageName());
                q.setSize(b.length);
                try (PackageInstaller.Session s = pi.openSession(pi.createSession(q))) {
                    try (java.io.OutputStream o = s.openWrite("app", 0, b.length)) { o.write(b); s.fsync(o); }
                    int mutable = Build.VERSION.SDK_INT >= 31 ? android.app.PendingIntent.FLAG_MUTABLE : 0; // Android adds its answer to this message
                    s.commit(android.app.PendingIntent.getBroadcast(this, 2, new Intent(INSTALL).setPackage(getPackageName()),
                        android.app.PendingIntent.FLAG_UPDATE_CURRENT | mutable).getIntentSender());
                }
            } catch (IOException | RuntimeException e) { tellApp("bad", ""); }
        });
    }

    /** A version that has not drawn anything after 6 s is broken: load again, and Game goes back to the last good one. */
    private void watch(int load) {
        web.postDelayed(() -> { if (!isDestroyed() && load == loads && good != load) web.reload(); }, 6000);
    }

    private void hideBars() {
        if (Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            WindowInsetsController c = getWindow().getInsetsController();
            if (c != null) {
                c.hide(WindowInsets.Type.systemBars());
                c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
            }
        } else getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }

    @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) hideBars(); }
    @Override protected void onPause() { web.onPause(); Reminder.set(this, save.getInt("remind", 0)); super.onPause(); }
    @Override protected void onResume() { super.onResume(); Reminder.clear(this); web.onResume(); if (drawn) lookForUpdate(false); }
    @Override protected void onDestroy() { unregisterReceiver(installed); work.shutdown(); web.destroy(); super.onDestroy(); }

    /** Back closes an open screen first; on the dig screen it leaves the app running in the background. */
    @SuppressWarnings("deprecation") @SuppressLint({"GestureBackNavigation", "MissingSuperCall"})
    @Override public void onBackPressed() {
        web.evaluateJavascript("!!(window.ufBack&&ufBack())", r -> { if (!"true".equals(r)) moveTaskToBack(true); });
    }

    /** On opening and on coming back, at most every 15 minutes (1 minute after a failed try); the button in Settings always checks. */
    private void lookForUpdate(boolean asked) {
        long t = SystemClock.elapsedRealtime();
        if (!asked && lastCheck >= 0 && t - lastCheck < (failed ? 60_000 : 900_000)) return;
        lastCheck = t;
        work.execute(() -> {
            String[] r = game.check();
            failed = r[0].equals("fail");
            runOnUiThread(() -> { if (!isDestroyed()) web.evaluateJavascript("window.ufUp&&ufUp('" + r[0] + "','" + r[1] + "'," + (r.length > 2 ? r[2] : "[]") + ")", null); });
            if (!game.appName().isEmpty()) tellApp("new", game.appName());
        });
    }

    private boolean mayNotify() { return getSystemService(android.app.NotificationManager.class).areNotificationsEnabled(); }

    @Override public void onRequestPermissionsResult(int code, String[] p, int[] r) {
        super.onRequestPermissionsResult(code, p, r);
        web.evaluateJavascript("window.ufNote&&ufNote(" + mayNotify() + ")", null);
    }

    /** What the game page can call as UF.something(). */
    private final class Bridge {
        @JavascriptInterface public String load() { return save.getString("save", null); }
        @JavascriptInterface public void save(String t) { if (t != null && t.length() < 200_000) save.edit().putString("save", t).apply(); }
        @JavascriptInterface public String backups() { return game.backups(); }
        @JavascriptInterface public void backup(String v) { game.backup(v == null ? "" : v); }
        /** The page's own vibrate() is played as a faint touch tick on some phones; this asks for full strength. */
        @JavascriptInterface public void buzz(int ms) {
            Vibrator v = getSystemService(Vibrator.class);
            if (v == null || ms < 1) return;
            VibrationEffect e = VibrationEffect.createOneShot(Math.min(ms, 200), 255);
            if (Build.VERSION.SDK_INT >= 33) v.vibrate(e, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA));
            else v.vibrate(e, new android.media.AudioAttributes.Builder().setUsage(android.media.AudioAttributes.USAGE_GAME).build());
        }
        /** Hours until the "storage is full" reminder, counted from leaving the game. 0 turns it off. */
        @JavascriptInterface public void remind(int hours) { save.edit().putInt("remind", Math.max(0, Math.min(hours, 72))).apply(); }
        /** True if notifications are allowed; otherwise asks, and the page hears the answer through ufNote. */
        @JavascriptInterface public boolean askNote() {
            if (mayNotify()) return true;
            runOnUiThread(() -> {
                if (Build.VERSION.SDK_INT >= 33) requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 1);
                else web.evaluateJavascript("window.ufNote&&ufNote(false)", null);
            });
            return false;
        }
        @JavascriptInterface public String app() { return BuildConfig.VERSION_NAME; }
        @JavascriptInterface public void install() { installApp(); }
        @JavascriptInterface public int top() { return Math.round(top / getResources().getDisplayMetrics().density); }
        @JavascriptInterface public void copy(String t) { runOnUiThread(() -> getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("Underfall save", t))); }
        @JavascriptInterface public void check() { runOnUiThread(() -> lookForUpdate(true)); }
        @JavascriptInterface public void apply() { runOnUiThread(() -> web.reload()); }
        @JavascriptInterface public void ready(String v) { drawn = true; good = loads; runOnUiThread(() -> { game.started(); lookForUpdate(false); }); }
    }

    private final class Client extends WebViewClient {
        @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest q) {
            Uri u = q.getUrl();
            if (HOST.equals(u.getHost())) try {
                if ("/".equals(u.getPath())) { watch(++loads); return new WebResourceResponse("text/html", "utf-8", new ByteArrayInputStream(game.open())); }
            } catch (IOException e) { /* falls through to an empty answer */ }
            // the two font hosts are the only outside addresses the page may use
            else if ("fonts.googleapis.com".equals(u.getHost()) || "fonts.gstatic.com".equals(u.getHost())) return null;
            return new WebResourceResponse("text/plain", "utf-8", 404, "Not found", null, new ByteArrayInputStream(new byte[0]));
        }
        @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest q) { return !HOST.equals(q.getUrl().getHost()); }
        @Override public boolean onRenderProcessGone(WebView v, RenderProcessGoneDetail d) { recreate(); return true; }
    }
}
