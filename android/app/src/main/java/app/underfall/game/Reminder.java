package app.underfall.game;

import android.app.*;
import android.content.*;
import java.util.Calendar;

/** One quiet notification when away storage is full. Set on leaving the game, cancelled on coming back. */
public final class Reminder extends BroadcastReceiver {
    private static final int ID = 1;

    private static PendingIntent alarm(Context c) {
        return PendingIntent.getBroadcast(c, 0, new Intent(c, Reminder.class), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }

    static void set(Context c, int hours) {
        if (hours < 1) return;
        // the exact minute does not matter, so this needs no special alarm permission
        c.getSystemService(AlarmManager.class).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, awake(System.currentTimeMillis() + hours * 3_600_000L), alarm(c));
    }

    /** Between 10 pm and 8 am it waits until 8 am. Android may add up to an hour, hence 10 and not 11. */
    static long awake(long t) {
        Calendar d = Calendar.getInstance();
        d.setTimeInMillis(t);
        int h = d.get(Calendar.HOUR_OF_DAY);
        if (h >= 8 && h < 22) return t;
        if (h >= 22) d.add(Calendar.DATE, 1);
        d.set(Calendar.HOUR_OF_DAY, 8); d.set(Calendar.MINUTE, 0); d.set(Calendar.SECOND, 0);
        return d.getTimeInMillis();
    }

    static void clear(Context c) {
        c.getSystemService(AlarmManager.class).cancel(alarm(c));
        c.getSystemService(NotificationManager.class).cancel(ID);
        c.getSystemService(NotificationManager.class).cancel(ID + 1);
    }

    @Override public void onReceive(Context c, Intent i) {
        // Android closes an app to update it and does not reopen it, so offer the way back
        if (Intent.ACTION_MY_PACKAGE_REPLACED.equals(i.getAction())) note(c, ID + 1, "updates", "Updates", "Underfall is updated", "Tap to keep digging.");
        else note(c, ID, "storage", "Storage is full", "Your storage is full", "Collect your gold, bolts and XP.");
    }

    private static void note(Context c, int id, String channel, String name, String title, String text) {
        NotificationManager m = c.getSystemService(NotificationManager.class);
        m.createNotificationChannel(new NotificationChannel(channel, name, NotificationManager.IMPORTANCE_DEFAULT));
        PendingIntent open = PendingIntent.getActivity(c, 1, new Intent(c, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_IMMUTABLE);
        m.notify(id, new Notification.Builder(c, channel).setSmallIcon(R.drawable.icon_note).setColor(0xFFFFB84D)
            .setContentTitle(title).setContentText(text).setContentIntent(open).setAutoCancel(true).build());
    }
}
