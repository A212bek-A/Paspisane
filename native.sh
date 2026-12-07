#!/usr/bin/env bash
# Нативная часть Android: виджеты, иконка, уведомления. Запускается из build.yml
set -e
# постоянная подпись: обновления ставятся поверх старого приложения
python3 - <<'PYG'
p = 'android/app/build.gradle'
s = open(p, encoding='utf-8').read()
if 'signingConfigs' not in s:
    assert s.count('    buildTypes {') == 1
    blk = ('    signingConfigs {\n        debug {\n            storeFile file("${rootDir}/../debug.keystore")\n'
           '            storePassword "android"\n            keyAlias "androiddebugkey"\n            keyPassword "android"\n        }\n    }\n')
    s = s.replace('    buildTypes {', blk + '    buildTypes {\n        debug {\n            signingConfig signingConfigs.debug\n        }', 1)
    open(p, 'w', encoding='utf-8').write(s)
PYG
# QR-сканер офлайн (jsQR) кладём рядом с приложением; если не вышло, сборка не ломается
mkdir -p www /tmp/jsq
(cd /tmp/jsq && npm pack jsqr@1.4.0 --silent > /dev/null 2>&1 && tar xzf jsqr-*.tgz) || true
if [ -f /tmp/jsq/package/dist/jsQR.js ]; then
  cp /tmp/jsq/package/dist/jsQR.js www/jsQR.js
  if [ -d android/app/src/main/assets/public ]; then cp /tmp/jsq/package/dist/jsQR.js android/app/src/main/assets/public/jsQR.js; fi
else
  echo "jsQR not downloaded: QR scanner will be unavailable"
fi
R=android/app/src/main/res
D=android/app/src/main/java/com/raspisanie/app
mkdir -p $R/layout $R/xml $R/drawable $R/anim $R/mipmap-anydpi-v26
mkdir -p $R/drawable-nodpi
if [ -f $R/values/colors.xml ]; then sed -i 's|<color name="colorAccent">[^<]*</color>|<color name="colorAccent">#7C5CFF</color>|' $R/values/colors.xml; fi
pip install pillow > /dev/null
python3 - <<'PYI'
from PIL import Image, ImageDraw, ImageFont
import os
OUT = 'android/app/src/main/res/drawable-nodpi/'
fb = None
for f in ['/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']:
    if os.path.exists(f):
        fb = f
        break
def font(n):
    return ImageFont.truetype(fb, n) if fb else ImageFont.load_default()
def card(w, h, r):
    g = Image.new('RGB', (w, h))
    px = g.load()
    a = (176, 124, 52)
    b = (106, 69, 32)
    for y in range(h):
        for x in range(w):
            t = (x / w + y / h) / 2
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
    m = Image.new('L', (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), r, fill=255)
    o = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    o.paste(g, (0, 0), m)
    return o
WH = (255, 255, 255)
SO = (238, 226, 208)
GO = (255, 233, 168)
im = card(800, 400, 0)
d = ImageDraw.Draw(im)
d.text((40, 58), 'Следующий урок', font=font(24), fill=SO)
d.text((40, 96), 'Алгебра', font=font(48), fill=WH)
d.rounded_rectangle((40, 166, 168, 204), 19, fill=(150, 104, 52))
d.text((60, 172), 'каб. 3', font=font(22), fill=WH)
d.text((40, 226), '8:30 – 9:10', font=font(50), fill=WH)
d.text((40, 296), 'Завтра', font=font(30), fill=GO)
d.rounded_rectangle((470, 50, 770, 350), 36, fill=(160, 114, 62))
d.text((496, 70), 'Дальше', font=font(22), fill=SO)
d.text((496, 112), 'Геометрия', font=font(26), fill=WH)
d.text((496, 146), '9:20 · каб. 101', font=font(21), fill=SO)
d.text((496, 200), 'Английский', font=font(26), fill=WH)
d.text((496, 234), '10:20 · каб. 407', font=font(21), fill=SO)
d.text((496, 288), 'История', font=font(26), fill=WH)
im.save(OUT + 'w_prev_big.png')
sm = card(360, 360, 0)
d = ImageDraw.Draw(sm)
d.text((34, 60), 'Следующий урок', font=font(24), fill=SO)
d.text((34, 108), 'Алгебра', font=font(46), fill=WH)
d.text((34, 190), '8:30 – 9:10', font=font(44), fill=WH)
d.text((34, 262), 'Завтра', font=font(30), fill=GO)
sm.save(OUT + 'w_prev_mini.png')
PYI
cat > $R/drawable/w_panel.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="#28888888" />
    <corners android:radius="20dp" />
</shape>
XML
cat > $R/drawable/w_chip.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="#30888888" />
    <corners android:radius="99dp" />
</shape>
XML
cat > $R/anim/w_in.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<set xmlns:android="http://schemas.android.com/apk/res/android" android:interpolator="@android:anim/decelerate_interpolator">
    <translate android:fromYDelta="35%" android:toYDelta="0%" android:duration="480" />
    <alpha android:fromAlpha="0.0" android:toAlpha="1.0" android:duration="480" />
</set>
XML
cat > $R/anim/w_out.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<set xmlns:android="http://schemas.android.com/apk/res/android" android:interpolator="@android:anim/accelerate_interpolator">
    <translate android:fromYDelta="0%" android:toYDelta="-35%" android:duration="380" />
    <alpha android:fromAlpha="1.0" android:toAlpha="0.0" android:duration="380" />
</set>
XML
cat > $R/layout/widget_page.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:gravity="center_vertical">
    <TextView android:id="@+id/w_l1" android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:textSize="11sp" android:textStyle="bold" />
    <TextView android:id="@+id/w_title" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:maxLines="2" android:ellipsize="end" android:textSize="19sp" android:textStyle="bold" />
    <TextView android:id="@+id/w_room" android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:background="@drawable/w_chip" android:paddingLeft="9dp" android:paddingRight="9dp"
        android:paddingTop="1dp" android:paddingBottom="1dp" android:maxLines="1" android:textSize="11sp" />
    <TextView android:id="@+id/w_time" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_marginTop="6dp" android:maxLines="1" android:textSize="24sp" android:textStyle="bold" />
    <TextView android:id="@+id/w_when" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:maxLines="1" android:ellipsize="end" android:textSize="14sp" android:textStyle="bold" />
    <Chronometer android:id="@+id/w_cd" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:visibility="gone" android:maxLines="1" android:textSize="14sp" android:textStyle="bold" />
</LinearLayout>
XML
cat > $R/layout/widget_item.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="vertical" android:paddingBottom="7dp">
    <TextView android:id="@+id/it_t" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:maxLines="1" android:ellipsize="end" android:textSize="12sp" android:textStyle="bold" />
    <TextView android:id="@+id/it_s" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:maxLines="1" android:ellipsize="end" android:textSize="11sp" />
</LinearLayout>
XML
cat > $R/layout/widget_next.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/widget_root" android:layout_width="match_parent" android:layout_height="match_parent">
    <ImageView android:id="@+id/w_bgimg" android:layout_width="match_parent" android:layout_height="match_parent" android:scaleType="fitXY" />
    <LinearLayout android:layout_width="match_parent" android:layout_height="match_parent"
        android:orientation="horizontal" android:padding="12dp">
        <ViewFlipper android:id="@+id/w_flip" android:layout_width="0dp" android:layout_height="match_parent"
            android:layout_weight="1.15" android:inAnimation="@anim/w_in" android:outAnimation="@anim/w_out" />
        <LinearLayout android:layout_width="0dp" android:layout_height="match_parent"
            android:layout_weight="0.85" android:layout_marginLeft="10dp" android:orientation="vertical"
            android:padding="10dp" android:background="@drawable/w_panel">
            <TextView android:id="@+id/w_l2" android:layout_width="wrap_content" android:layout_height="wrap_content"
                android:text="Дальше" android:textSize="11sp" android:textStyle="bold" />
            <ListView android:id="@+id/w_list" android:layout_width="match_parent" android:layout_height="0dp"
                android:layout_weight="1" android:layout_marginTop="4dp" android:divider="@null"
                android:dividerHeight="0dp" android:scrollbars="none" />
            <TextView android:id="@+id/w_empty" android:layout_width="match_parent" android:layout_height="wrap_content"
                android:layout_marginTop="4dp" android:text="Больше уроков нет" android:textSize="12sp" android:visibility="gone" />
        </LinearLayout>
    </LinearLayout>
</FrameLayout>
XML
cat > $R/xml/widget_next_info.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="250dp" android:minHeight="110dp"
    android:minResizeWidth="200dp" android:minResizeHeight="90dp"
    android:targetCellWidth="4" android:targetCellHeight="2"
    android:updatePeriodMillis="1800000"
    android:initialLayout="@layout/widget_next"
    android:previewImage="@drawable/w_prev_big"
    android:resizeMode="horizontal|vertical"
    android:widgetCategory="home_screen" />
XML
cat > $R/drawable/ic_bg_grad.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient android:startColor="#6A55FF" android:centerColor="#B042FF" android:endColor="#FF6F61" android:angle="315" />
</shape>
XML
cat > $R/drawable/ic_fg_cal.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#FFFFFF" android:pathData="M39,34h30a7,7 0 0 1 7,7v30a7,7 0 0 1 -7,7H39a7,7 0 0 1 -7,-7V41a7,7 0 0 1 7,-7z" />
    <path android:fillColor="#5B47FF" android:pathData="M32,41a7,7 0 0 1 7,-7h30a7,7 0 0 1 7,7v6H32z" />
    <path android:fillColor="#FFFFFF" android:pathData="M40.5,28h5v13h-5z" />
    <path android:fillColor="#FFFFFF" android:pathData="M62.5,28h5v13h-5z" />
    <path android:fillColor="#D5CFFF" android:pathData="M38,56h12v4H38z" />
    <path android:fillColor="#D5CFFF" android:pathData="M38,64h12v4H38z" />
    <path android:fillColor="#FF6F61" android:pathData="M58,58h10a2,2 0 0 1 2,2v8a2,2 0 0 1 -2,2H58a2,2 0 0 1 -2,-2v-8a2,2 0 0 1 2,-2z" />
</vector>
XML
for N in ic_launcher ic_launcher_round; do
cat > $R/mipmap-anydpi-v26/$N.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_bg_grad" />
    <foreground android:drawable="@drawable/ic_fg_cal" />
    <monochrome android:drawable="@drawable/ic_fg_cal" />
</adaptive-icon>
XML
done
cat > $D/NextWidget.java <<'JAVA'
package com.raspisanie.app;

import android.app.AlarmManager;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.BitmapFactory;
import android.graphics.BitmapShader;
import android.graphics.Color;
import android.graphics.Matrix;
import android.util.Base64;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Shader;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.SystemClock;
import android.util.TypedValue;
import android.text.TextUtils;
import android.view.View;
import android.widget.RemoteViews;
import androidx.core.graphics.ColorUtils;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONObject;

public class NextWidget extends AppWidgetProvider {
    static final String TICK = "com.raspisanie.app.TICK";
    static final String SEP = "\u0001";
    static final String[] WHEN = {"В воскресенье", "В понедельник", "Во вторник", "В среду", "В четверг", "В пятницу", "В субботу"};
    static final String[] PHR = {"На сегодня всё", "Уроки закончились", "Можно отдыхать", "Хорошо поработал, отдыхай", "Домой и отдыхать", "Занятия закончены", "Ура, уроки позади"};

    static long monday(Calendar c) {
        Calendar x = (Calendar) c.clone();
        x.set(Calendar.HOUR_OF_DAY, 0); x.set(Calendar.MINUTE, 0); x.set(Calendar.SECOND, 0); x.set(Calendar.MILLISECOND, 0);
        x.add(Calendar.DAY_OF_MONTH, -((x.get(Calendar.DAY_OF_WEEK) + 5) % 7));
        return x.getTimeInMillis();
    }
    static long at(Calendar day, String t) {
        Calendar x = (Calendar) day.clone();
        String[] p = t.split(":");
        x.set(Calendar.HOUR_OF_DAY, Integer.parseInt(p[0])); x.set(Calendar.MINUTE, Integer.parseInt(p[1]));
        x.set(Calendar.SECOND, 0); x.set(Calendar.MILLISECOND, 0);
        return x.getTimeInMillis();
    }
    static String fmt(String t) { return t.startsWith("0") ? t.substring(1) : t; }

    static final String[] GEN = {"воскресенья", "понедельника", "вторника", "среды", "четверга", "пятницы", "субботы"};

    static String donePhrase(Calendar now, int d) {
        Calendar tc = (Calendar) now.clone();
        tc.add(Calendar.DAY_OF_MONTH, d);
        String fu = d == 1 ? "Свободен до завтра" : d == 2 ? "Свободен до послезавтра" : "Свободен до " + GEN[tc.get(Calendar.DAY_OF_WEEK) - 1];
        int n = PHR.length + 1, k = now.get(Calendar.DAY_OF_YEAR) % n;
        return k == PHR.length ? fu : PHR[k];
    }

    static String keyOf(Calendar c) {
        return String.format(java.util.Locale.US, "%04d-%02d-%02d", c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH));
    }
    static boolean inHol(JSONArray hol, String k) {
        if (hol == null) return false;
        for (int i = 0; i < hol.length(); i++) {
            JSONObject h = hol.optJSONObject(i);
            if (h != null && h.optString("a").compareTo(k) <= 0 && k.compareTo(h.optString("b")) <= 0) return true;
        }
        return false;
    }

    static RemoteViews page(Context c, String[] s, int main, int sec, int whenC, long cdAt, String cdFmt) {
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_page);
        v.setTextViewText(R.id.w_l1, s[0]);
        v.setTextViewText(R.id.w_title, s[1]);
        v.setTextViewTextSize(R.id.w_title, TypedValue.COMPLEX_UNIT_SP, s[1].length() > 22 ? 13f : s[1].length() > 16 ? 15f : s[1].length() > 12 ? 17f : 19f);
        v.setTextViewText(R.id.w_room, s[2]);
        v.setViewVisibility(R.id.w_room, s[2].isEmpty() ? View.GONE : View.VISIBLE);
        v.setTextViewText(R.id.w_time, s[3]);
        v.setTextViewText(R.id.w_when, s[4]);
        v.setTextColor(R.id.w_l1, sec);
        v.setTextColor(R.id.w_title, main);
        v.setTextColor(R.id.w_room, main);
        v.setTextColor(R.id.w_time, main);
        v.setTextColor(R.id.w_when, whenC);
        if (cdAt > System.currentTimeMillis() && Build.VERSION.SDK_INT >= 24) {
            v.setViewVisibility(R.id.w_when, View.GONE);
            v.setViewVisibility(R.id.w_cd, View.VISIBLE);
            v.setChronometer(R.id.w_cd, SystemClock.elapsedRealtime() + (cdAt - System.currentTimeMillis()), cdFmt, true);
            v.setChronometerCountDown(R.id.w_cd, true);
            v.setTextColor(R.id.w_cd, whenC);
        }
        return v;
    }

    static void schedule(Context c, long when) {
        try {
            AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
            Intent i = new Intent(c, NextWidget.class);
            i.setAction(TICK);
            PendingIntent pi = PendingIntent.getBroadcast(c, 7, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            try {
                if (Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, when, pi);
                else am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, when, pi);
            } catch (SecurityException e) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, when, pi);
            }
        } catch (Exception e) { }
    }

    static double photoLum(SharedPreferences sp, int dim) {
        try {
            String b64 = sp.getString("bgimg", "");
            if (b64.isEmpty()) return 0;
            byte[] by = Base64.decode(b64, Base64.DEFAULT);
            Bitmap src = BitmapFactory.decodeByteArray(by, 0, by.length);
            if (src == null) return 0;
            double sum = 0;
            int cnt = 0;
            for (int yy = 0; yy < 20; yy++) {
                for (int xx = 0; xx < 20; xx++) {
                    int px0 = src.getPixel(xx * (src.getWidth() - 1) / 19, yy * (src.getHeight() - 1) / 19) | 0xFF000000;
                    sum += ColorUtils.calculateLuminance(px0);
                    cnt++;
                }
            }
            return (sum / cnt) * (1.0 - Math.max(0, Math.min(100, dim)) / 100.0);
        } catch (Exception e) {
            return 0;
        }
    }

    static int[] colsFor(String ws, String ac, int[] gcs, boolean gr) {
        int c1, c2;
        if (ws.equals("graphite")) { c1 = 0xFF3B3B49; c2 = 0xFF16161D; }
        else if (ws.equals("light")) { c1 = 0xFFFFFFFF; c2 = 0xFFE8E4F6; }
        else if (ws.equals("gold")) { c1 = 0xFFB07C34; c2 = 0xFF6A4520; }
        else {
            float[] hv = new float[3];
            Color.colorToHSV(Color.parseColor(ac), hv);
            hv[2] = Math.min(1f, hv[2] * .95f);
            c1 = Color.HSVToColor(hv);
            hv[0] = (hv[0] + 30) % 360;
            hv[2] *= .5f;
            c2 = Color.HSVToColor(hv);
        }
        int[] cs = (gcs != null && ws.equals("accent")) ? gcs : new int[]{c1, c2};
        if (!gr) cs = new int[]{cs[0], cs[0]};
        return cs;
    }

    static Bitmap photoBg(SharedPreferences sp, int w, int h, float rad, int dim, int wo, int px, int py) {
        try {
            String b64 = sp.getString("bgimg", "");
            if (b64.isEmpty()) return null;
            byte[] by = Base64.decode(b64, Base64.DEFAULT);
            Bitmap src = BitmapFactory.decodeByteArray(by, 0, by.length);
            if (src == null) return null;
            float sc = Math.max((float) w / src.getWidth(), (float) h / src.getHeight());
            Matrix mx = new Matrix();
            mx.postScale(sc, sc);
            mx.postTranslate((w - src.getWidth() * sc) * Math.max(0, Math.min(100, px)) / 100f, (h - src.getHeight() * sc) * Math.max(0, Math.min(100, py)) / 100f);
            Bitmap out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
            Canvas cv = new Canvas(out);
            Paint p = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
            BitmapShader sh = new BitmapShader(src, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP);
            sh.setLocalMatrix(mx);
            p.setShader(sh);
            int op = Math.max(40, Math.min(100, wo));
            p.setAlpha(op * 255 / 100);
            RectF r = new RectF(0, 0, w, h);
            cv.drawRoundRect(r, rad, rad, p);
            Paint d = new Paint(Paint.ANTI_ALIAS_FLAG);
            d.setColor(Color.argb(Math.min(255, Math.max(0, dim) * 255 / 100 * op / 100), 0, 0, 0));
            cv.drawRoundRect(r, rad, rad, d);
            return out;
        } catch (Exception e) {
            return null;
        }
    }

    static void dnd(Context c, SharedPreferences sp, boolean enabled, boolean on) {
        try {
            NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm == null || !nm.isNotificationPolicyAccessGranted()) return;
            boolean set = sp.getBoolean("dnd_set", false);
            if (enabled && on && !set) {
                sp.edit().putInt("dnd_prev", nm.getCurrentInterruptionFilter()).putBoolean("dnd_set", true).apply();
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY);
            } else if ((!enabled || !on) && set) {
                nm.setInterruptionFilter(sp.getInt("dnd_prev", NotificationManager.INTERRUPTION_FILTER_ALL));
                sp.edit().putBoolean("dnd_set", false).apply();
            }
        } catch (Exception e) { }
    }

    static void ongoing(Context c, boolean enabled, int mode, String t, String x, long at) {
        try {
            NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm == null) return;
            if (!enabled || mode == 0) { nm.cancel(5); return; }
            if (Build.VERSION.SDK_INT >= 33 && c.checkSelfPermission("android.permission.POST_NOTIFICATIONS") != android.content.pm.PackageManager.PERMISSION_GRANTED) return;
            if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(new android.app.NotificationChannel("lesson", "Текущий урок", NotificationManager.IMPORTANCE_LOW));
            Intent li = new Intent(c, MainActivity.class);
            li.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            PendingIntent pi = PendingIntent.getActivity(c, 3, li, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            android.app.Notification.Builder b = Build.VERSION.SDK_INT >= 26 ? new android.app.Notification.Builder(c, "lesson") : new android.app.Notification.Builder(c);
            long left = at - System.currentTimeMillis();
            int mm = (int) Math.ceil(left / 60000.0);
            String pill = mm <= 0 ? "<1 мин" : mm + " мин";
            b.setSmallIcon(R.drawable.ic_notif).setContentTitle(pill).setContentText(t + "\n" + x).setContentIntent(pi).setOngoing(true).setOnlyAlertOnce(true).setShowWhen(true).setWhen(at).setUsesChronometer(true);
            b.setStyle(new android.app.Notification.BigTextStyle().bigText(t + "\n" + x));
            android.os.Bundle ex = new android.os.Bundle();
            ex.putBoolean("android.requestPromotedOngoing", true);
            try {
                JSONObject pic = new JSONObject().put("type", 1).put("pic", "miui.focus.pic_cal");
                JSONObject tm = new JSONObject().put("timerType", -1).put("timerWhen", at).put("timerSystemCurrent", System.currentTimeMillis());
                JSONObject big = new JSONObject().put("imageTextInfoLeft", new JSONObject().put("type", 1).put("picInfo", pic)).put("sameWidthDigitInfo", new JSONObject().put("timerInfo", tm));
                JSONObject isl = new JSONObject().put("islandProperty", 1).put("bigIslandArea", big).put("smallIslandArea", new JSONObject().put("picInfo", pic));
                JSONObject v2 = new JSONObject().put("protocol", 1).put("business", "lesson").put("enableFloat", false).put("islandFirstFloat", false).put("updatable", true).put("ticker", t).put("aodTitle", t)
                    .put("baseInfo", new JSONObject().put("type", 1).put("title", t).put("content", x)).put("param_island", isl);
                ex.putString("miui.focus.param", new JSONObject().put("param_v2", v2).toString());
                android.os.Bundle pics = new android.os.Bundle();
                pics.putParcelable("miui.focus.pic_cal", android.graphics.drawable.Icon.createWithResource(c, R.drawable.ic_notif));
                ex.putBundle("miui.focus.pics", pics);
            } catch (Exception e2) { }
            b.addExtras(ex);
            if (Build.VERSION.SDK_INT >= 24) b.setChronometerCountDown(true);
            nm.notify(5, b.build());
        } catch (Exception e) { }
    }

    static void render(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        int[] ids = m.getAppWidgetIds(new ComponentName(c, NextWidget.class));
        int[] mids = m.getAppWidgetIds(new ComponentName(c, MiniWidget.class));
        if (ids == null) ids = new int[0];
        SharedPreferences sp = c.getSharedPreferences("rasp", 0);
        String ac = "#7c5cff", ws = "gold";
        int wo = 100, wn = 4, dim = 35, px = 50, py = 50, mwo = 100;
        String wt = "", mws = "same", mwt = "", wcol = "", mcol = "";
        boolean gr = true;
        int[] gcs = null;
        String[] st = {"Следующий урок", "Пока пусто", "", "", "Откройте приложение"};
        JSONArray more = new JSONArray();
        long nextAt = 0;
        boolean onNow = false, dndOn = false;
        JSONObject ovr = null;
        long cdAt = 0;
        String cdFmt = "";
        JSONArray hol = null;
        boolean activeToday = false, prevToday = false, pnOn = true;
        int nMode = 0;
        String nT = "", nX = "";
        long nAt = 0;
        try {
            JSONObject o = new JSONObject(sp.getString("data", "{}"));
            pnOn = o.optBoolean("pn", true);
            JSONArray ev = o.optJSONArray("ev");
            ac = o.optString("ac", ac);
            ws = o.optString("ws", ws);
            wo = o.optInt("wo", 100);
            wn = Math.max(1, Math.min(4, o.optInt("wn", 4)));
            gr = o.optBoolean("gr", true);
            dndOn = o.optBoolean("dn", false);
            dim = o.optInt("wd", 35);
            px = o.optInt("wx", 50);
            py = o.optInt("wy", 50);
            wt = o.optString("wt", "");
            mws = o.optString("mws", "same");
            mwt = o.optString("mwt", "");
            wcol = o.optString("wc", "");
            mcol = o.optString("mc", "");
            mwo = o.optInt("mwo", 100);
            ovr = o.optJSONObject("ov");
            hol = o.optJSONArray("hol");
            JSONArray ga = o.optJSONArray("gc");
            if (ga != null && ga.length() >= 2) {
                gcs = new int[ga.length()];
                for (int k = 0; k < ga.length(); k++) gcs[k] = Color.parseColor(ga.getString(k));
            }
            if (ev != null && ev.length() > 0) {
                long am0 = o.optLong("am");
                int aw = o.optInt("aw", 1);
                Calendar now = Calendar.getInstance();
                long nowMs = now.getTimeInMillis();
                boolean holToday = inHol(hol, keyOf(now));
                List<String[]> found = new ArrayList<>();
                List<long[]> times = new ArrayList<>();
                for (int d = 0; d < 28 && found.size() < 9; d++) {
                    Calendar day = (Calendar) now.clone();
                    day.add(Calendar.DAY_OF_MONTH, d);
                    if (inHol(hol, keyOf(day))) continue;
                    int dow = day.get(Calendar.DAY_OF_WEEK) - 1;
                    long n = Math.round((monday(day) - am0) / 604800000.0);
                    int wk = (int) ((((aw - 1 + n) % wn) + wn) % wn) + 1;
                    List<JSONObject> list = new ArrayList<>();
                    for (int i = 0; i < ev.length(); i++) {
                        JSONObject e = ev.getJSONObject(i);
                        if (e.getInt("day") == dow && (e.getInt("week") == 0 || e.getInt("week") == wk)) list.add(e);
                    }
                    Collections.sort(list, (x, y) -> x.optString("start").compareTo(y.optString("start")));
                    for (JSONObject e : list) {
                        String ttl = e.getString("title"), rm = e.optString("room");
                        String dk = String.format(java.util.Locale.US, "%04d-%02d-%02d", day.get(Calendar.YEAR), day.get(Calendar.MONTH) + 1, day.get(Calendar.DAY_OF_MONTH));
                        JSONObject od = ovr == null ? null : ovr.optJSONObject(dk);
                        JSONObject ox = od == null ? null : od.optJSONObject(e.optString("id"));
                        if (ox != null) {
                            if ("c".equals(ox.optString("a"))) continue;
                            if (ox.optString("t").length() > 0) ttl = ox.optString("t");
                            rm = ox.optString("r", rm);
                        }
                        long s0 = at(day, e.getString("start"));
                        long e0 = at(day, e.getString("end"));
                        if (e0 <= nowMs) { if (d == 0) prevToday = true; continue; }
                        String w = d == 0 ? "Сегодня" : d == 1 ? "Завтра" : WHEN[dow];
                        found.add(new String[]{ttl, rm, fmt(e.getString("start")) + " – " + fmt(e.getString("end")), w, fmt(e.getString("start")), fmt(e.getString("end"))});
                        times.add(new long[]{s0, e0, d});
                    }
                }
                if (!found.isEmpty()) {
                    String[] f = found.get(0);
                    long[] t0 = times.get(0);
                    boolean today = t0[2] == 0;
                    boolean on = today && t0[0] <= nowMs;
                    onNow = on;
                    if (today) {
                        st = new String[]{on ? "Сейчас идёт" : "Следующий урок", f[0], f[1], f[2], on ? "До " + f[5] : f[3]};
                        cdAt = on ? t0[1] : t0[0];
                        cdFmt = on ? "До конца %s" : "До начала %s";
                        activeToday = true;
                        String nxt = "";
                        if (found.size() > 1 && times.get(1)[2] == 0) { String[] g1 = found.get(1); nxt = "След урок: " + g1[0] + ", " + g1[4]; }
                        if (on) {
                            nMode = 1;
                            nT = "Сейчас: " + f[0] + (f[1].isEmpty() ? "" : " · " + f[1]);
                            nX = nxt.isEmpty() ? "Это последний урок" : nxt;
                            nAt = t0[1];
                        } else if (prevToday) {
                            nMode = 2;
                            nT = "Перемена";
                            nX = "След урок: " + f[0] + ", " + f[4] + (f[1].isEmpty() ? "" : " · " + f[1]);
                            nAt = t0[0];
                        }
                    } else {
                        st = new String[]{"Сегодня", (holToday ? "Каникулы" : donePhrase(now, (int) t0[2])), "", f[2], f[3] + " · " + f[0]};
                    }
                    for (int i = 1; i < found.size(); i++) {
                        if (!today || times.get(i)[2] != 0) continue;
                        String[] g = found.get(i);
                        String sub = g[4] + (g[1].isEmpty() ? "" : " · " + g[1]) + (g[3].equals("Сегодня") ? "" : " · " + g[3]);
                        more.put(new JSONArray().put(g[0]).put(sub));
                    }
                    long boundary = today ? (on ? t0[1] : t0[0]) : 0;
                    Calendar mid = (Calendar) now.clone();
                    mid.set(Calendar.HOUR_OF_DAY, 0); mid.set(Calendar.MINUTE, 0); mid.set(Calendar.SECOND, 5); mid.set(Calendar.MILLISECOND, 0);
                    mid.add(Calendar.DAY_OF_MONTH, 1);
                    nextAt = boundary > 0 ? Math.min(boundary, mid.getTimeInMillis()) : mid.getTimeInMillis();
                }
            }
        } catch (Exception e) { }

        if (!wcol.isEmpty()) {
            ac = wcol;
            gcs = null;
        }
        int c1, c2;
        if (ws.equals("graphite")) { c1 = 0xFF3B3B49; c2 = 0xFF16161D; }
        else if (ws.equals("light")) { c1 = 0xFFFFFFFF; c2 = 0xFFE8E4F6; }
        else if (ws.equals("gold")) { c1 = 0xFFB07C34; c2 = 0xFF6A4520; }
        else {
            float[] hv = new float[3];
            Color.colorToHSV(Color.parseColor(ac), hv);
            hv[2] = Math.min(1f, hv[2] * .95f);
            c1 = Color.HSVToColor(hv);
            hv[0] = (hv[0] + 30) % 360;
            hv[2] *= .5f;
            c2 = Color.HSVToColor(hv);
        }
        int[] cols = (gcs != null && ws.equals("accent")) ? gcs : new int[]{c1, c2};
        if (!gr) cols = new int[]{cols[0], cols[0]};
        double lsum = 0;
        for (int cc : cols) lsum += ColorUtils.calculateLuminance(cc);
        boolean light = ws.equals("photo") ? photoLum(sp, dim) > 0.45 : lsum / cols.length > 0.45;
        int main = light ? 0xFF1B1830 : 0xFFFFFFFF;
        int sec = light ? 0xAA1B1830 : 0xBBFFFFFF;
        if (!wt.isEmpty()) {
            try { int tcv = Color.parseColor(wt); main = tcv | 0xFF000000; sec = (tcv & 0x00FFFFFF) | 0xBB000000; } catch (Exception e) { }
        }
        int ac0 = Color.parseColor(ac);
        int whenC = light ? (ColorUtils.calculateLuminance(ac0) > 0.55 ? ColorUtils.blendARGB(ac0, 0xFF000000, 0.68f) : ac0) : ColorUtils.blendARGB(ac0, 0xFFFFFFFF, 0.55f);
        boolean mown = mws.equals("accent") && !mcol.isEmpty();
        int[] mcols = mws.equals("same") ? cols : colsFor(mws, mown ? mcol : ac, mown ? null : gcs, gr);
        double ml = 0;
        for (int cc : mcols) ml += ColorUtils.calculateLuminance(cc);
        boolean mlight = mws.equals("same") ? light : (mws.equals("photo") ? photoLum(sp, dim) > 0.45 : ml / mcols.length > 0.45);
        int mmain = mlight ? 0xFF1B1830 : 0xFFFFFFFF;
        int msec = mlight ? 0xAA1B1830 : 0xBBFFFFFF;
        if (!mwt.isEmpty()) {
            try { int tc2 = Color.parseColor(mwt); mmain = tc2 | 0xFF000000; msec = (tc2 & 0x00FFFFFF) | 0xBB000000; } catch (Exception e) { }
        }
        int mwhen = mlight ? (ColorUtils.calculateLuminance(ac0) > 0.55 ? ColorUtils.blendARGB(ac0, 0xFF000000, 0.68f) : ac0) : ColorUtils.blendARGB(ac0, 0xFFFFFFFF, 0.55f);

        String sig = TextUtils.join(SEP, st);
        String prevSig = sp.getString("last", null);
        String[] prev = prevSig == null ? null : prevSig.split(SEP, -1);
        boolean flip = prev != null && prev.length == 5 && !prevSig.equals(sig);
        sp.edit().putString("last", sig).putString("more", more.toString()).putInt("cm", main).putInt("cs", sec).putInt("cw", whenC).putString("cols", mcols[0] + "," + mcols[mcols.length - 1]).putInt("wo", mwo).putInt("mcm", mmain).putInt("mcs", msec).putInt("mcw", mwhen).putBoolean("mph", mws.equals("photo")).putInt("wd", dim).putInt("wx", px).putInt("wy", py).putLong("cd_at", cdAt).putString("cd_fmt", cdFmt).apply();

        float dn = c.getResources().getDisplayMetrics().density;
        Intent li = new Intent(c, MainActivity.class);
        li.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pi = PendingIntent.getActivity(c, 0, li, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        for (int id : ids) {
            Bundle op = m.getAppWidgetOptions(id);
            int w = Math.max(200, (int) (op.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250) * dn));
            int h = Math.max(100, (int) (op.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110) * dn));
            Bitmap bm = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
            Paint pt = new Paint(Paint.ANTI_ALIAS_FLAG);
            pt.setShader(new LinearGradient(0, 0, w, h, cols, null, Shader.TileMode.CLAMP));
            pt.setAlpha(Math.max(40, Math.min(100, wo)) * 255 / 100);
            new Canvas(bm).drawRoundRect(new RectF(0, 0, w, h), 26 * dn, 26 * dn, pt);
            if (ws.equals("photo")) {
                Bitmap pb = photoBg(sp, w, h, 26 * dn, dim, wo, px, py);
                if (pb != null) bm = pb;
            }

            RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_next);
            v.setImageViewBitmap(R.id.w_bgimg, bm);
            v.setTextColor(R.id.w_l2, sec);
            v.setTextColor(R.id.w_empty, sec);
            v.removeAllViews(R.id.w_flip);
            if (flip) {
                v.addView(R.id.w_flip, page(c, prev, main, sec, whenC, 0, ""));
                v.addView(R.id.w_flip, page(c, st, main, sec, whenC, cdAt, cdFmt));
                v.setDisplayedChild(R.id.w_flip, 1);
            } else {
                v.addView(R.id.w_flip, page(c, st, main, sec, whenC, cdAt, cdFmt));
            }
            Intent si = new Intent(c, ListSvc.class);
            si.putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id);
            si.setData(Uri.parse(si.toUri(Intent.URI_INTENT_SCHEME)));
            v.setRemoteAdapter(R.id.w_list, si);
            v.setEmptyView(R.id.w_list, R.id.w_empty);
            v.setOnClickPendingIntent(R.id.widget_root, pi);
            m.updateAppWidget(id, v);
            m.notifyAppWidgetViewDataChanged(id, R.id.w_list);
        }
        ongoing(c, pnOn, nMode, nT, nX, nAt);
        dnd(c, sp, dndOn, onNow);
        MiniWidget.draw(c);
        if (nextAt > 0 && activeToday) nextAt = Math.min(nextAt, System.currentTimeMillis() + 5 * 60 * 1000);
        if (nextAt > 0 && pnOn && nMode != 0) nextAt = Math.min(nextAt, (System.currentTimeMillis() / 60000 + 1) * 60000 + 500);
        if (nextAt > 0) schedule(c, nextAt);
    }

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) { render(c); }

    @Override
    public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle o) { render(c); }

    @Override
    public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        String a = i.getAction();
        if (TICK.equals(a) || Intent.ACTION_BOOT_COMPLETED.equals(a) || Intent.ACTION_TIME_CHANGED.equals(a) || Intent.ACTION_TIMEZONE_CHANGED.equals(a)) render(c);
        if (Intent.ACTION_BOOT_COMPLETED.equals(a)) EveningReceiver.schedule(c);
    }
}
JAVA
cat > $D/ListSvc.java <<'JAVA'
package com.raspisanie.app;

import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.widget.RemoteViews;
import android.widget.RemoteViewsService;
import org.json.JSONArray;

public class ListSvc extends RemoteViewsService {
    @Override
    public RemoteViewsFactory onGetViewFactory(Intent intent) { return new Factory(getApplicationContext()); }

    static class Factory implements RemoteViewsFactory {
        final Context c;
        JSONArray a = new JSONArray();
        int cm = 0xFFFFFFFF, cs = 0xBBFFFFFF;
        Factory(Context c) { this.c = c; }
        void load() {
            SharedPreferences p = c.getSharedPreferences("rasp", 0);
            try { a = new JSONArray(p.getString("more", "[]")); } catch (Exception e) { a = new JSONArray(); }
            cm = p.getInt("cm", 0xFFFFFFFF);
            cs = p.getInt("cs", 0xBBFFFFFF);
        }
        @Override public void onCreate() { load(); }
        @Override public void onDataSetChanged() { load(); }
        @Override public void onDestroy() { }
        @Override public int getCount() { return a.length(); }
        @Override public RemoteViews getViewAt(int i) {
            RemoteViews r = new RemoteViews(c.getPackageName(), R.layout.widget_item);
            try {
                JSONArray x = a.getJSONArray(i);
                r.setTextViewText(R.id.it_t, x.getString(0));
                r.setTextViewText(R.id.it_s, x.getString(1));
            } catch (Exception e) { }
            r.setTextColor(R.id.it_t, cm);
            r.setTextColor(R.id.it_s, cs);
            return r;
        }
        @Override public RemoteViews getLoadingView() { return null; }
        @Override public int getViewTypeCount() { return 1; }
        @Override public long getItemId(int i) { return i; }
        @Override public boolean hasStableIds() { return false; }
    }
}
JAVA
cat > $D/WidgetPlugin.java <<'JAVA'
package com.raspisanie.app;

import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

@CapacitorPlugin(name = "AppWidget")
public class WidgetPlugin extends Plugin {
    @PluginMethod
    public void update(PluginCall call) {
        getContext().getSharedPreferences("rasp", 0).edit().putString("data", call.getString("data", "{}")).apply();
        NextWidget.render(getContext());
        EveningReceiver.schedule(getContext());
        call.resolve(new JSObject());
    }

    @PluginMethod
    public void dndStatus(PluginCall call) {
        NotificationManager nm = (NotificationManager) getContext().getSystemService(Context.NOTIFICATION_SERVICE);
        JSObject r = new JSObject();
        r.put("granted", nm != null && nm.isNotificationPolicyAccessGranted());
        call.resolve(r);
    }

    @PluginMethod
    public void dndSettings(PluginCall call) {
        Intent i = new Intent(android.provider.Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS);
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        getContext().startActivity(i);
        call.resolve(new JSObject());
    }

    @PluginMethod
    public void askNotif(PluginCall call) {
        boolean ok = true;
        if (android.os.Build.VERSION.SDK_INT >= 33) {
            ok = androidx.core.content.ContextCompat.checkSelfPermission(getContext(), "android.permission.POST_NOTIFICATIONS") == android.content.pm.PackageManager.PERMISSION_GRANTED;
            if (!ok) androidx.core.app.ActivityCompat.requestPermissions(getActivity(), new String[]{"android.permission.POST_NOTIFICATIONS"}, 77);
        }
        JSObject r = new JSObject();
        r.put("granted", ok);
        call.resolve(r);
    }

    @PluginMethod
    public void exitApp(PluginCall call) {
        call.resolve(new JSObject());
        getActivity().runOnUiThread(new Runnable() {
            @Override
            public void run() {
                getActivity().finish();
            }
        });
    }

    @PluginMethod
    public void batteryStatus(PluginCall call) {
        android.os.PowerManager pm = (android.os.PowerManager) getContext().getSystemService(Context.POWER_SERVICE);
        JSObject r = new JSObject();
        r.put("ignoring", pm != null && pm.isIgnoringBatteryOptimizations(getContext().getPackageName()));
        call.resolve(r);
    }

    @PluginMethod
    public void batterySettings(PluginCall call) {
        try {
            Intent i = new Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, android.net.Uri.parse("package:" + getContext().getPackageName()));
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            getContext().startActivity(i);
        } catch (Exception e) {
            Intent i = new Intent(android.provider.Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS);
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            getContext().startActivity(i);
        }
        call.resolve(new JSObject());
    }

    @PluginMethod
    public void bars(PluginCall call) {
        final String col = call.getString("color", "#0a0a14");
        final boolean light = Boolean.TRUE.equals(call.getBoolean("light", false));
        getActivity().runOnUiThread(new Runnable() {
            @Override
            public void run() {
                try {
                    android.view.Window w = getActivity().getWindow();
                    int c = android.graphics.Color.parseColor(col);
                    w.setStatusBarColor(c);
                    w.setNavigationBarColor(c);
                    android.view.View v = w.getDecorView();
                    int f = v.getSystemUiVisibility();
                    if (light) f |= android.view.View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR; else f &= ~android.view.View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
                    if (android.os.Build.VERSION.SDK_INT >= 26) {
                        if (light) f |= android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR; else f &= ~android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
                    }
                    v.setSystemUiVisibility(f);
                } catch (Exception e) { }
            }
        });
        call.resolve(new JSObject());
    }

    @PluginMethod
    public void setBg(PluginCall call) {
        getContext().getSharedPreferences("rasp", 0).edit().putString("bgimg", call.getString("data", "")).apply();
        NextWidget.render(getContext());
        call.resolve(new JSObject());
    }
}
JAVA
cat > $D/MainActivity.java <<'JAVA'
package com.raspisanie.app;

import android.os.Bundle;
import com.getcapacitor.BridgeActivity;
import androidx.activity.OnBackPressedCallback;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(WidgetPlugin.class);
        super.onCreate(savedInstanceState);
        getBridge().getWebView().setOverScrollMode(android.view.View.OVER_SCROLL_NEVER);
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                getBridge().getWebView().evaluateJavascript("window.nativeBack?window.nativeBack():0", new android.webkit.ValueCallback<String>() {
                    @Override
                    public void onReceiveValue(String v) {
                        if (!"1".equals(v)) finish();
                    }
                });
            }
        });
        getWindow().setNavigationBarColor(0xFF0A0A14);
        getWindow().setStatusBarColor(0xFF0A0A14);
    }
}
JAVA
cat > $R/layout/widget_mini.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/mw_root" android:layout_width="match_parent" android:layout_height="match_parent">
    <ImageView android:id="@+id/mw_bg" android:layout_width="match_parent" android:layout_height="match_parent" android:scaleType="fitXY" />
    <LinearLayout android:layout_width="match_parent" android:layout_height="match_parent"
        android:orientation="vertical" android:gravity="center_vertical" android:padding="12dp">
        <TextView android:id="@+id/mw_l" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:maxLines="1" android:textSize="11sp" android:textStyle="bold" />
        <TextView android:id="@+id/mw_t" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:maxLines="2" android:ellipsize="end" android:textSize="17sp" android:textStyle="bold" />
        <TextView android:id="@+id/mw_time" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:layout_marginTop="4dp" android:maxLines="1" android:textSize="20sp" android:textStyle="bold" />
        <TextView android:id="@+id/mw_when" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:maxLines="1" android:ellipsize="end" android:textSize="12sp" android:textStyle="bold" />
        <Chronometer android:id="@+id/mw_cd" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:visibility="gone" android:maxLines="1" android:textSize="12sp" android:textStyle="bold" />
    </LinearLayout>
</FrameLayout>
XML
cat > $R/xml/widget_mini_info.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="110dp" android:minHeight="110dp"
    android:minResizeWidth="110dp" android:minResizeHeight="70dp"
    android:targetCellWidth="2" android:targetCellHeight="2"
    android:updatePeriodMillis="1800000"
    android:initialLayout="@layout/widget_mini"
    android:previewImage="@drawable/w_prev_mini"
    android:resizeMode="horizontal|vertical"
    android:widgetCategory="home_screen" />
XML
cat > $D/MiniWidget.java <<'JAVA'
package com.raspisanie.app;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Shader;
import android.os.Bundle;
import android.widget.RemoteViews;

public class MiniWidget extends AppWidgetProvider {
    static void draw(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        int[] ids = m.getAppWidgetIds(new ComponentName(c, MiniWidget.class));
        if (ids == null || ids.length == 0) return;
        SharedPreferences sp = c.getSharedPreferences("rasp", 0);
        String sig = sp.getString("last", "");
        String[] s = sig.isEmpty() ? new String[]{"Урок", "Пока пусто", "", "", "Откройте приложение"} : sig.split("\u0001", -1);
        if (s.length < 5) return;
        int c1 = 0xFFB07C34, c2 = 0xFF6A4520;
        try {
            String[] cc = sp.getString("cols", "").split(",");
            if (cc.length == 2) { c1 = Integer.parseInt(cc[0]); c2 = Integer.parseInt(cc[1]); }
        } catch (Exception e) { }
        int main = sp.getInt("mcm", 0xFFFFFFFF), sec = sp.getInt("mcs", 0xBBFFFFFF), wc = sp.getInt("mcw", 0xFFFFF0B3), wo = sp.getInt("wo", 100);
        float dn = c.getResources().getDisplayMetrics().density;
        Intent li = new Intent(c, MainActivity.class);
        li.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pi = PendingIntent.getActivity(c, 1, li, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        for (int id : ids) {
            Bundle op = m.getAppWidgetOptions(id);
            int w = Math.max(200, (int) (op.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 110) * dn));
            int h = Math.max(150, (int) (op.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110) * dn));
            Bitmap bm = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
            Paint pt = new Paint(Paint.ANTI_ALIAS_FLAG);
            pt.setShader(new LinearGradient(0, 0, w, h, c1, c2, Shader.TileMode.CLAMP));
            pt.setAlpha(Math.max(40, Math.min(100, wo)) * 255 / 100);
            new Canvas(bm).drawRoundRect(new RectF(0, 0, w, h), 24 * dn, 24 * dn, pt);
            if (sp.getBoolean("mph", false)) {
                Bitmap pb = NextWidget.photoBg(sp, w, h, 24 * dn, sp.getInt("wd", 35), wo, sp.getInt("wx", 50), sp.getInt("wy", 50));
                if (pb != null) bm = pb;
            }
            RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_mini);
            v.setImageViewBitmap(R.id.mw_bg, bm);
            v.setTextViewText(R.id.mw_l, s[0]);
            v.setTextViewText(R.id.mw_t, s[1]);
            v.setTextViewText(R.id.mw_time, s[3]);
            v.setTextViewText(R.id.mw_when, s[4]);
            v.setTextColor(R.id.mw_l, sec);
            v.setTextColor(R.id.mw_t, main);
            v.setTextColor(R.id.mw_time, main);
            v.setTextColor(R.id.mw_when, wc);
            long cdAt = sp.getLong("cd_at", 0);
            if (cdAt > System.currentTimeMillis() && android.os.Build.VERSION.SDK_INT >= 24) {
                v.setViewVisibility(R.id.mw_when, android.view.View.GONE);
                v.setViewVisibility(R.id.mw_cd, android.view.View.VISIBLE);
                v.setChronometer(R.id.mw_cd, android.os.SystemClock.elapsedRealtime() + (cdAt - System.currentTimeMillis()), sp.getString("cd_fmt", "%s"), true);
                v.setChronometerCountDown(R.id.mw_cd, true);
                v.setTextColor(R.id.mw_cd, wc);
            }
            v.setOnClickPendingIntent(R.id.mw_root, pi);
            m.updateAppWidget(id, v);
        }
    }

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) { NextWidget.render(c); }

    @Override
    public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle o) { draw(c); }
}
JAVA
cat > $R/drawable/ic_notif.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF" android:pathData="M5,5h14a2,2 0 0 1 2,2v12a2,2 0 0 1 -2,2H5a2,2 0 0 1 -2,-2V7a2,2 0 0 1 2,-2zM5,10v9h14v-9zM8,3h2v4H8zM14,3h2v4h-2z" />
</vector>
XML
cat > $D/EveningReceiver.java <<'JAVA'
package com.raspisanie.app;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONObject;

public class EveningReceiver extends BroadcastReceiver {
    static final String ACT = "com.raspisanie.app.EVENING";

    static void schedule(Context c) {
        try {
            SharedPreferences sp = c.getSharedPreferences("rasp", 0);
            JSONObject o = new JSONObject(sp.getString("data", "{}"));
            AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
            Intent i = new Intent(c, EveningReceiver.class);
            i.setAction(ACT);
            PendingIntent pi = PendingIntent.getBroadcast(c, 9, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            if (!o.optBoolean("eve", false)) {
                am.cancel(pi);
                return;
            }
            String[] p = o.optString("evt", "20:00").split(":");
            Calendar t = Calendar.getInstance();
            t.set(Calendar.HOUR_OF_DAY, Integer.parseInt(p[0]));
            t.set(Calendar.MINUTE, Integer.parseInt(p[1]));
            t.set(Calendar.SECOND, 0);
            t.set(Calendar.MILLISECOND, 0);
            if (t.getTimeInMillis() <= System.currentTimeMillis() + 1000) t.add(Calendar.DAY_OF_MONTH, 1);
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t.getTimeInMillis(), pi);
        } catch (Exception e) { }
    }

    static String plural(int n) {
        int a = n % 10, b = n % 100;
        if (a == 1 && b != 11) return "урок";
        if (a >= 2 && a <= 4 && (b < 12 || b > 14)) return "урока";
        return "уроков";
    }

    static void post(Context c) throws Exception {
        SharedPreferences sp = c.getSharedPreferences("rasp", 0);
        JSONObject o = new JSONObject(sp.getString("data", "{}"));
        if (!o.optBoolean("eve", false)) return;
        Calendar t = Calendar.getInstance();
        t.add(Calendar.DAY_OF_MONTH, 1);
        String key = NextWidget.keyOf(t);
        String title;
        String text;
        if (NextWidget.inHol(o.optJSONArray("hol"), key)) {
            title = "Завтра каникулы";
            text = "Уроков нет, можно отдыхать.";
        } else {
            JSONArray ev = o.optJSONArray("ev");
            int wn = Math.max(1, Math.min(4, o.optInt("wn", 4)));
            int aw = o.optInt("aw", 1);
            long n = Math.round((NextWidget.monday(t) - o.optLong("am")) / 604800000.0);
            int wk = (int) ((((aw - 1 + n) % wn) + wn) % wn) + 1;
            int dow = t.get(Calendar.DAY_OF_WEEK) - 1;
            JSONObject ovr = o.optJSONObject("ov");
            JSONObject od = ovr == null ? null : ovr.optJSONObject(key);
            List<JSONObject> list = new ArrayList<>();
            if (ev != null) {
                for (int i = 0; i < ev.length(); i++) {
                    JSONObject e = ev.getJSONObject(i);
                    if (e.getInt("day") != dow || !(e.getInt("week") == 0 || e.getInt("week") == wk)) continue;
                    JSONObject ox = od == null ? null : od.optJSONObject(e.optString("id"));
                    if (ox != null && "c".equals(ox.optString("a"))) continue;
                    list.add(e);
                }
            }
            Collections.sort(list, (x, y) -> x.optString("start").compareTo(y.optString("start")));
            if (list.isEmpty()) {
                title = "Завтра уроков нет";
                text = "Можно отдохнуть.";
            } else {
                int hw = 0;
                for (JSONObject e : list) if (e.optString("hw").length() > 0) hw++;
                title = "Завтра " + list.size() + " " + plural(list.size()) + ", первый в " + NextWidget.fmt(list.get(0).getString("start"));
                text = hw > 0 ? "Домашнее задание: " + hw + ". Не забудьте сделать." : "Домашки нет.";
            }
        }
        NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(new NotificationChannel("evening", "Вечерняя сводка", NotificationManager.IMPORTANCE_DEFAULT));
        Intent li = new Intent(c, MainActivity.class);
        li.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pi = PendingIntent.getActivity(c, 2, li, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        Notification.Builder b = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(c, "evening") : new Notification.Builder(c);
        b.setSmallIcon(R.drawable.ic_notif).setContentTitle(title).setContentText(text).setContentIntent(pi).setAutoCancel(true);
        nm.notify(4, b.build());
    }

    @Override
    public void onReceive(Context c, Intent in) {
        try {
            if (ACT.equals(in.getAction())) post(c);
        } catch (Exception e) { }
        schedule(c);
    }
}
JAVA
python3 - <<'PY'
p = 'android/app/src/main/AndroidManifest.xml'
s = open(p, encoding='utf-8').read()
rec = ('\n        <receiver android:name=".NextWidget" android:exported="true" android:label="Следующий урок">\n'
       '            <intent-filter>\n'
       '                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />\n'
       '                <action android:name="com.raspisanie.app.TICK" />\n'
       '                <action android:name="android.intent.action.BOOT_COMPLETED" />\n'
       '                <action android:name="android.intent.action.TIME_SET" />\n'
       '                <action android:name="android.intent.action.TIMEZONE_CHANGED" />\n'
       '            </intent-filter>\n'
       '            <meta-data android:name="android.appwidget.provider" android:resource="@xml/widget_next_info" />\n'
       '        </receiver>\n'
       '        <receiver android:name=".MiniWidget" android:exported="true" android:label="Урок (маленький)">\n'
       '            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>\n'
       '            <meta-data android:name="android.appwidget.provider" android:resource="@xml/widget_mini_info" />\n'
       '        </receiver>\n'
       '        <receiver android:name=".EveningReceiver" android:exported="false" />\n'
       '        <service android:name=".ListSvc" android:permission="android.permission.BIND_REMOTEVIEWS" android:exported="false" />')
perms = ('    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />\n'
         '    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />\n'
         '    <uses-permission android:name="android.permission.ACCESS_NOTIFICATION_POLICY" />\n'
         '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />\n'
         '    <uses-permission android:name="android.permission.USE_EXACT_ALARM" />\n'
         '    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />\n'
         '    <uses-permission android:name="android.permission.CAMERA" />\n'
         '    <uses-permission android:name="android.permission.POST_PROMOTED_NOTIFICATIONS" />\n'
         '    <uses-feature android:name="android.hardware.camera" android:required="false" />\n    ')
assert s.count('</application>') == 1 and s.count('<application') == 1
s = s.replace('</application>', rec + '\n    </application>')
s = s.replace('<application', perms + '<application', 1)
open(p, 'w', encoding='utf-8').write(s)
PY
