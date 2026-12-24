package app.underfall.game;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Base64;
import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.security.spec.X509EncodedKeySpec;
import java.util.function.IntConsumer;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Which copy of the game to run, and fetching newer ones. The built-in copy is always there to fall back on. */
final class Game {
    /** Raise when the page needs something new from the app; an update asking for more than this is refused. */
    static final int SHELL = 6;
    private static final int MAX = 8 << 20;

    private final Context ctx;
    private final SharedPreferences p;
    private final File now, next, prev;
    private String running = BuildConfig.GAME_VER;
    /** A newer app, once its signature was checked: {name, sha256}. */
    private volatile String[] app;

    Game(Context c) {
        ctx = c;
        p = c.getSharedPreferences("game", Context.MODE_PRIVATE);
        now = new File(c.getFilesDir(), "game.html");
        next = new File(c.getFilesDir(), "next.html");
        prev = new File(c.getFilesDir(), "prev.html");
    }

    /** The page to show. Moves a waiting update in first, and drops one that twice failed to start. */
    synchronized byte[] open() throws IOException {
        if (next.exists() && p.contains("nextVer")) {
            // keep the version that works now, in case the new one does not
            if (now.exists() && now.renameTo(prev)) p.edit().putString("prevVer", p.getString("ver", "")).putString("prevSha", p.getString("sha", "")).commit();
            if (next.renameTo(now)) p.edit().putString("ver", p.getString("nextVer", "")).putString("sha", p.getString("nextSha", ""))
                .remove("nextVer").remove("nextSha").putInt("tries", 0).commit();
        }
        String v = p.getString("ver", "");
        if (now.exists() && newer(v, BuildConfig.GAME_VER)) {
            int tries = p.getInt("tries", 0);
            byte[] b = read(new FileInputStream(now));
            if (tries < 2 && sha(b).equals(p.getString("sha", ""))) {
                p.edit().putInt("tries", tries + 1).commit();
                arrive(v);
                return b;
            }
            now.delete();
            SharedPreferences.Editor e = p.edit().putString("bad", v).putInt("tries", 0);
            boolean back = prev.exists() && prev.renameTo(now);
            if (back) e.putString("ver", p.getString("prevVer", "")).putString("sha", p.getString("prevSha", ""));
            else e.remove("ver").remove("sha");
            e.remove("prevVer").remove("prevSha").commit();
            if (back) return open();
        }
        arrive(BuildConfig.GAME_VER);
        return read(ctx.getAssets().open("game.html"));
    }

    /** Runs before the page loads. When the version differs from last time, the save is copied first, so no update can lose progress. */
    private void arrive(String v) {
        running = v;
        String last = p.getString("last", "");
        if (last.equals(v)) return;
        backup(last);
        p.edit().putString("last", v).commit();
    }

    /** Copies the current save to the front of the backups; the newest 5 are kept. */
    synchronized void backup(String from) {
        String s = ctx.getSharedPreferences("save", Context.MODE_PRIVATE).getString("save", null);
        if (s == null) return;
        try {
            JSONArray old = new JSONArray(backups()), a = new JSONArray();
            if (old.length() > 0 && s.equals(old.getJSONObject(0).getString("s"))) return;
            a.put(new JSONObject().put("t", System.currentTimeMillis()).put("v", from).put("s", s));
            for (int i = 0; i < old.length() && i < 4; i++) a.put(old.get(i));
            ctx.getSharedPreferences("backups", Context.MODE_PRIVATE).edit().putString("list", a.toString()).commit();
        } catch (JSONException e) { /* an unreadable list is left alone */ }
    }

    String backups() { return ctx.getSharedPreferences("backups", Context.MODE_PRIVATE).getString("list", "[]"); }

    /** The page drew its first frame, so this version works. */
    synchronized void started() { if (p.getInt("tries", 0) != 0) p.edit().putInt("tries", 0).apply(); }

    /** Looks for an update and downloads it. Returns {state, version} in the words the Settings page knows. */
    synchronized String[] check() {
        if (BuildConfig.UPDATE_URL.isEmpty() || BuildConfig.UPDATE_KEY.isEmpty()) return new String[]{"off", ""};
        try {
            JSONObject m = latest();
            String v = m.getString("v"), sha = m.getString("sha256");
            int shell = m.getInt("shell");
            if (!v.matches("\\d+(\\.\\d+){0,3}")) return new String[]{"fail", ""};
            if (!signed("underfall\n" + v + "\n" + sha + "\n" + shell, m.getString("sig"))) return new String[]{"fail", ""};
            app = app(m.optJSONObject("app"));
            if (!newer(v, running) || v.equals(p.getString("bad", ""))) return new String[]{"same", ""};
            if (shell > SHELL) return new String[]{"shell", v};
            if (next.exists() && v.equals(p.getString("nextVer", ""))) return new String[]{"new", v, news(read(new FileInputStream(next)))};
            byte[] b = fetch(BuildConfig.UPDATE_URL + "game-" + v + ".html");
            if (!sha(b).equals(sha)) return new String[]{"fail", ""};
            File t = new File(ctx.getFilesDir(), "part.html");
            try (FileOutputStream o = new FileOutputStream(t)) { o.write(b); o.getFD().sync(); }
            if (!t.renameTo(next)) return new String[]{"fail", ""};
            p.edit().putString("nextVer", v).putString("nextSha", sha).commit();
            return new String[]{"new", v, news(b)};
        } catch (Exception e) {
            return new String[]{"fail", ""};
        }
    }

    private static boolean signed(String text, String sig) throws GeneralSecurityException {
        Signature s = Signature.getInstance("SHA256withECDSA");
        s.initVerify(KeyFactory.getInstance("EC").generatePublic(new X509EncodedKeySpec(Base64.decode(BuildConfig.UPDATE_KEY, 0))));
        s.update(text.getBytes(StandardCharsets.UTF_8));
        return s.verify(Base64.decode(sig, 0));
    }

    /** The newer app named in the version file, or null. */
    private static String[] app(JSONObject a) {
        try {
            if (a == null || a.getInt("code") <= BuildConfig.VERSION_CODE) return null;
            String name = a.getString("name"), sha = a.getString("sha256");
            boolean ok = name.matches("\\d+(\\.\\d+){0,3}") && signed("underfall-app\n" + a.getInt("code") + "\n" + name + "\n" + sha, a.getString("sig"));
            return ok ? new String[]{name, sha} : null;
        } catch (Exception e) { return null; }
    }

    String appName() { String[] a = app; return a == null ? "" : a[0]; }

    /** Downloads the newer app and checks it is exactly the signed one. Android then also checks that it has the same owner as this app. */
    byte[] appFile(IntConsumer percent) throws IOException {
        String[] a = app;
        if (a == null) throw new IOException("no app update");
        byte[] b = fetch(BuildConfig.UPDATE_URL + "underfall-" + a[0] + ".apk", percent);
        if (!sha(b).equals(a[1])) throw new IOException("wrong file");
        return b;
    }

    /** GitHub's plain file address can be 5 minutes old, its live service at most 1. The plain one is only the spare, for when the live one is busy. */
    private static JSONObject latest() throws IOException, JSONException {
        try {
            return new JSONObject(new String(fetch(BuildConfig.UPDATE_LIVE), StandardCharsets.UTF_8));
        } catch (IOException | JSONException e) {
            return new JSONObject(new String(fetch(BuildConfig.UPDATE_URL + "latest.json"), StandardCharsets.UTF_8));
        }
    }

    /** The "what's new" lines, taken out of the game file itself after its signature was checked. */
    private static String news(byte[] page) {
        Matcher m = Pattern.compile("const NEWS=(\\[.*?\\]);").matcher(new String(page, StandardCharsets.UTF_8));
        try { return m.find() ? new JSONArray(m.group(1)).toString() : "[]"; } catch (JSONException e) { return "[]"; }
    }

    private static byte[] fetch(String address) throws IOException { return fetch(address, null); }

    private static byte[] fetch(String address, IntConsumer percent) throws IOException {
        HttpURLConnection c = (HttpURLConnection) new URL(address).openConnection();
        c.setRequestProperty("Accept", "application/vnd.github.raw+json, */*");
        c.setRequestProperty("User-Agent", "game-updater");
        c.setConnectTimeout(8000);
        c.setReadTimeout(15000);
        c.setUseCaches(false);
        try {
            if (c.getResponseCode() != 200) throw new IOException("http " + c.getResponseCode());
            return read(c.getInputStream(), percent, c.getContentLength());
        } finally { c.disconnect(); }
    }

    private static byte[] read(InputStream in) throws IOException { return read(in, null, 0); }

    private static byte[] read(InputStream in, IntConsumer percent, int size) throws IOException {
        try (InputStream i = in) {
            ByteArrayOutputStream o = new ByteArrayOutputStream(1 << 17);
            byte[] b = new byte[1 << 15];
            for (int n; (n = i.read(b)) > 0; ) {
                o.write(b, 0, n);
                if (o.size() > MAX) throw new IOException("too big");
                if (percent != null && size > 0) percent.accept(Math.min(100, (int) (100L * o.size() / size)));
            }
            return o.toByteArray();
        }
    }

    private static String sha(byte[] b) {
        try {
            StringBuilder s = new StringBuilder();
            for (byte x : MessageDigest.getInstance("SHA-256").digest(b)) s.append(String.format("%02x", x));
            return s.toString();
        } catch (NoSuchAlgorithmException e) { throw new IllegalStateException(e); }
    }

    /** true when version a is higher than b, comparing number by number (0.10 is above 0.9) */
    static boolean newer(String a, String b) {
        String[] x = a.split("\\."), y = b.split("\\.");
        for (int i = 0; i < Math.max(x.length, y.length); i++) {
            int m = i < x.length && !x[i].isEmpty() ? Integer.parseInt(x[i]) : 0, n = i < y.length && !y[i].isEmpty() ? Integer.parseInt(y[i]) : 0;
            if (m != n) return m > n;
        }
        return false;
    }
}
