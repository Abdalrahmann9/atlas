#!/usr/bin/env bash
# Builds the ATLAS Android app (a small chat bridge to the ATLAS program on your PC)
# using only the Android SDK command-line tools: aapt2, javac, d8, zipalign, apksigner.
# No Gradle, no Maven, no accounts, no paid services.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="$HERE/android"
rm -rf "$WORK"
mkdir -p "$WORK/res" "$WORK/src/com/atlas/phone" "$WORK/build/gen" "$WORK/build/classes" "$WORK/build/dex"
cd "$WORK"

# ---- version: single source is version.js ----
VER="$(sed -n 's/.*ATLAS_VERSION *= *"\([^"]*\)".*/\1/p' "$HERE/version.js" 2>/dev/null | head -1)"
[ -n "$VER" ] || VER="1.0.129"
CODE="$(printf '%s' "$VER" | tr -d '.')"
echo "version=$VER code=$CODE"

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}"
if [ ! -d "$SDK" ]; then echo "No Android SDK found at $SDK"; exit 1; fi
PLATFORM="$(ls -d "$SDK"/platforms/android-* 2>/dev/null | sort -V | tail -1 || true)"
BT="$(ls -d "$SDK"/build-tools/* 2>/dev/null | sort -V | tail -1 || true)"
if [ -z "$PLATFORM" ] || [ -z "$BT" ]; then echo "SDK is missing a platform or build-tools"; ls "$SDK"; exit 1; fi
echo "platform=$PLATFORM"
echo "build-tools=$BT"

# ---- launcher icons ----
mkdir -p res/mipmap-mdpi && echo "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" | base64 -d > res/mipmap-mdpi/ic_launcher.png
mkdir -p res/mipmap-hdpi && echo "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" | base64 -d > res/mipmap-hdpi/ic_launcher.png
mkdir -p res/mipmap-xhdpi && echo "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" | base64 -d > res/mipmap-xhdpi/ic_launcher.png
mkdir -p res/mipmap-xxhdpi && echo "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" | base64 -d > res/mipmap-xxhdpi/ic_launcher.png
mkdir -p res/mipmap-xxxhdpi && echo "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" | base64 -d > res/mipmap-xxxhdpi/ic_launcher.png

# ---- manifest ----
cat > AndroidManifest.xml <<'MANIFEST_EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.atlas.phone"
    >

    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:label="ATLAS"
        android:icon="@mipmap/ic_launcher"
        android:allowBackup="true"
        android:supportsRtl="true"
        android:usesCleartextTraffic="true"
        android:theme="@android:style/Theme.Material.NoActionBar">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:label="ATLAS"
            android:windowSoftInputMode="adjustResize"
            android:configChanges="keyboardHidden|orientation|screenSize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
MANIFEST_EOF

# ---- sources ----
cat > src/com/atlas/phone/MainActivity.java <<'JAVA_EOF'
package com.atlas.phone;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.inputmethod.EditorInfo;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class MainActivity extends Activity {

    private static final String PREFS = "atlas";
    private static final int BG = 0xFF0D0B0A;
    private static final int PANEL = 0xFF171310;
    private static final int PANEL2 = 0xFF221C17;
    private static final int GOLD = 0xFFD9A441;
    private static final int TEXT = 0xFFECE7DF;
    private static final int MUTED = 0xFFA29A8F;

    private SharedPreferences prefs;
    private final Handler ui = new Handler(Looper.getMainLooper());
    private final ExecutorService pool = Executors.newSingleThreadExecutor();

    private FrameLayout root;
    private LinearLayout chatList;
    private ScrollView chatScroll;
    private EditText input;
    private TextView statusView;

    private String baseUrl = "";
    private String token = "";
    private String endpoint = "/in";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
        baseUrl = prefs.getString("base", "");
        token = prefs.getString("token", "");
        endpoint = prefs.getString("endpoint", "/in");
        root = new FrameLayout(this);
        root.setBackgroundColor(BG);
        root.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        setContentView(root);
        if (baseUrl.trim().isEmpty()) {
            showConnect("حط رابط النفق اللي طلع من البرنامج على الكمبيوتر.");
        } else {
            showChat();
        }
    }

    // ---------- helpers ----------

    private int dp(int v) {
        return Math.round(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, getResources().getDisplayMetrics()));
    }

    private GradientDrawable round(int color, int radiusDp) {
        GradientDrawable d = new GradientDrawable();
        d.setColor(color);
        d.setCornerRadius(dp(radiusDp));
        return d;
    }

    private GradientDrawable outline(int fill, int stroke, int radiusDp) {
        GradientDrawable d = round(fill, radiusDp);
        d.setStroke(dp(1), stroke);
        return d;
    }

    private TextView label(String text) {
        TextView t = new TextView(this);
        t.setText(text);
        t.setTextColor(MUTED);
        t.setTextSize(13);
        t.setGravity(Gravity.RIGHT);
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        p.topMargin = dp(14);
        p.bottomMargin = dp(6);
        t.setLayoutParams(p);
        return t;
    }

    private EditText field(String hint, String value, int inputType) {
        EditText e = new EditText(this);
        e.setHint(hint);
        e.setText(value);
        e.setTextColor(TEXT);
        e.setHintTextColor(MUTED);
        e.setTextSize(15);
        e.setInputType(inputType);
        e.setGravity(Gravity.RIGHT | Gravity.CENTER_VERTICAL);
        e.setBackground(outline(PANEL, 0xFF2A231D, 12));
        e.setPadding(dp(14), dp(12), dp(14), dp(12));
        e.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return e;
    }

    private Button button(String text, boolean gold, final Runnable action) {
        Button b = new Button(this);
        b.setText(text);
        b.setAllCaps(false);
        b.setTextSize(15);
        b.setTypeface(Typeface.DEFAULT_BOLD);
        if (gold) {
            b.setTextColor(0xFF1A1206);
            b.setBackground(round(GOLD, 12));
        } else {
            b.setTextColor(TEXT);
            b.setBackground(outline(0x00000000, 0xFF2A231D, 12));
        }
        b.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                action.run();
            }
        });
        return b;
    }

    // ---------- connect screen ----------

    private void showConnect(String message) {
        root.removeAllViews();

        ScrollView scroll = new ScrollView(this);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(22), dp(48), dp(22), dp(32));
        scroll.addView(col);

        TextView title = new TextView(this);
        title.setText("ATLAS");
        title.setTextColor(GOLD);
        title.setTextSize(34);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setGravity(Gravity.CENTER);
        col.addView(title);

        TextView sub = new TextView(this);
        sub.setText("باب برنامجك اللي على الكمبيوتر");
        sub.setTextColor(TEXT);
        sub.setTextSize(16);
        sub.setGravity(Gravity.CENTER);
        sub.setPadding(0, dp(6), 0, dp(4));
        col.addView(sub);

        TextView hint = new TextView(this);
        hint.setText(message == null ? "" : message);
        hint.setTextColor(MUTED);
        hint.setTextSize(13);
        hint.setGravity(Gravity.CENTER);
        hint.setPadding(0, 0, 0, dp(8));
        col.addView(hint);

        final EditText urlField = field("https://xxxx.trycloudflare.com", baseUrl, InputType.TYPE_TEXT_VARIATION_URI | InputType.TYPE_CLASS_TEXT);
        final EditText tokenField = field("التوكن", token, InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        final EditText pathField = field("/in", endpoint, InputType.TYPE_CLASS_TEXT);

        col.addView(label("رابط البرنامج (النفق أو عنوان الجهاز)"));
        col.addView(urlField);
        col.addView(label("التوكن (لو البرنامج بيطلبه)"));
        col.addView(tokenField);
        col.addView(label("مسار الأوامر"));
        col.addView(pathField);

        final TextView st = new TextView(this);
        st.setTextColor(MUTED);
        st.setTextSize(13);
        st.setGravity(Gravity.CENTER);
        st.setPadding(0, dp(18), 0, 0);

        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        lp.topMargin = dp(22);

        Button test = button("اختبار الاتصال", false, new Runnable() {
            public void run() {
                String base = cleanBase(urlField.getText().toString());
                if (base.isEmpty()) {
                    st.setTextColor(0xFFD65C5C);
                    st.setText("اكتب الرابط الأول.");
                    return;
                }
                st.setTextColor(MUTED);
                st.setText("بختبر الاتصال...");
                ping(base, tokenField.getText().toString(), st);
            }
        });
        test.setLayoutParams(lp);

        LinearLayout.LayoutParams lp2 = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        lp2.topMargin = dp(22);
        lp2.rightMargin = dp(10);
        lp2.setMarginStart(dp(10));
        Button connect = button("اتصال", true, new Runnable() {
            public void run() {
                String base = cleanBase(urlField.getText().toString());
                if (base.isEmpty()) {
                    st.setTextColor(0xFFD65C5C);
                    st.setText("اكتب الرابط الأول.");
                    return;
                }
                baseUrl = base;
                token = tokenField.getText().toString().trim();
                String path = pathField.getText().toString().trim();
                if (path.isEmpty()) path = "/in";
                if (!path.startsWith("/")) path = "/" + path;
                endpoint = path;
                prefs.edit().putString("base", baseUrl).putString("token", token).putString("endpoint", endpoint).apply();
                showChat();
            }
        });
        connect.setLayoutParams(lp2);

        row.addView(connect);
        row.addView(test);
        col.addView(row);
        col.addView(st);

        TextView note = new TextView(this);
        note.setText("الرابط بيتغير كل مرة تشغّل النفق. لو البرنامج على نفس شبكة الواي فاي، ممكن تستخدم عنوان الجهاز زي http://192.168.1.5:8000");
        note.setTextColor(MUTED);
        note.setTextSize(12);
        note.setGravity(Gravity.CENTER);
        note.setPadding(0, dp(26), 0, 0);
        col.addView(note);

        root.addView(scroll);
    }

    private String cleanBase(String raw) {
        String s = raw == null ? "" : raw.trim();
        while (s.endsWith("/")) s = s.substring(0, s.length() - 1);
        if (!s.isEmpty() && !s.startsWith("http://") && !s.startsWith("https://")) s = "https://" + s;
        return s;
    }

    // ---------- chat screen ----------

    private void showChat() {
        root.removeAllViews();

        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setBackgroundColor(BG);

        LinearLayout header = new LinearLayout(this);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setBackgroundColor(PANEL);
        header.setGravity(Gravity.CENTER_VERTICAL);
        header.setPadding(dp(16), dp(14), dp(16), dp(14));

        TextView title = new TextView(this);
        title.setText("ATLAS");
        title.setTextColor(GOLD);
        title.setTextSize(18);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        header.addView(title);

        TextView change = new TextView(this);
        change.setText("تغيير الاتصال");
        change.setTextColor(MUTED);
        change.setTextSize(13);
        change.setPadding(dp(10), dp(6), dp(10), dp(6));
        change.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                showConnect("تقدر تغيّر الرابط في أي وقت.");
            }
        });
        header.addView(change);

        TextView open = new TextView(this);
        open.setText("المتصفح");
        open.setTextColor(MUTED);
        open.setTextSize(13);
        open.setPadding(dp(10), dp(6), 0, dp(6));
        open.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                try {
                    startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(baseUrl)));
                } catch (Exception ignored) {
                }
            }
        });
        header.addView(open);
        col.addView(header);

        chatScroll = new ScrollView(this);
        chatScroll.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        chatList = new LinearLayout(this);
        chatList.setOrientation(LinearLayout.VERTICAL);
        chatList.setPadding(dp(12), dp(12), dp(12), dp(12));
        chatScroll.addView(chatList);
        col.addView(chatScroll);

        LinearLayout bar = new LinearLayout(this);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        bar.setBackgroundColor(PANEL);
        bar.setGravity(Gravity.CENTER_VERTICAL);
        bar.setPadding(dp(10), dp(8), dp(10), dp(8));

        input = new EditText(this);
        input.setHint("اكتب أمرك لأطلس...");
        input.setTextColor(TEXT);
        input.setHintTextColor(MUTED);
        input.setTextSize(15);
        input.setGravity(Gravity.RIGHT | Gravity.CENTER_VERTICAL);
        input.setBackground(outline(PANEL2, 0xFF2A231D, 22));
        input.setPadding(dp(16), dp(10), dp(16), dp(10));
        input.setMaxLines(4);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        input.setImeOptions(EditorInfo.IME_ACTION_SEND);
        LinearLayout.LayoutParams ilp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        input.setLayoutParams(ilp);
        bar.addView(input);

        Button send = button("إرسال", true, new Runnable() {
            public void run() {
                sendMessage();
            }
        });
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        slp.setMarginStart(dp(8));
        send.setLayoutParams(slp);
        bar.addView(send);
        col.addView(bar);

        root.addView(col);

        String host = baseUrl.replace("https://", "").replace("http://", "");
        bubble("متصل بـ " + host + "\nابعت أمرك وأنا أوصّله للبرنامج على جهازك.", false, true);
    }

    private void bubble(String text, boolean mine, boolean system) {
        TextView t = new TextView(this);
        t.setText(text);
        t.setTextSize(15);
        t.setTextColor(system ? MUTED : TEXT);
        t.setGravity(Gravity.RIGHT);
        t.setPadding(dp(14), dp(10), dp(14), dp(10));
        if (system) {
            t.setBackground(round(PANEL, 12));
        } else if (mine) {
            t.setBackground(round(0xFF3A2E1B, 14));
        } else {
            t.setBackground(outline(PANEL2, 0xFF2A231D, 14));
        }
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(8);
        lp.bottomMargin = dp(2);
        if (mine) {
            lp.gravity = Gravity.LEFT;
        } else {
            lp.gravity = Gravity.RIGHT;
        }
        lp.leftMargin = dp(36);
        lp.rightMargin = dp(4);
        t.setLayoutParams(lp);
        t.setTextIsSelectable(true);
        chatList.addView(t);
        chatScroll.post(new Runnable() {
            public void run() {
                chatScroll.fullScroll(View.FOCUS_DOWN);
            }
        });
    }

    private void sendMessage() {
        if (input == null) return;
        final String msg = input.getText().toString().trim();
        if (msg.isEmpty()) return;
        input.setText("");
        bubble(msg, true, false);
        final TextView thinking = new TextView(this);
        thinking.setText("أطلس بيفكر...");
        thinking.setTextColor(MUTED);
        thinking.setTextSize(13);
        thinking.setPadding(dp(6), dp(10), dp(6), 0);
        chatList.addView(thinking);
        chatScroll.post(new Runnable() {
            public void run() {
                chatScroll.fullScroll(View.FOCUS_DOWN);
            }
        });

        pool.execute(new Runnable() {
            public void run() {
                String url = baseUrl + endpoint;
                String body = "{\"text\":" + JSONObject.quote(msg) + "}";
                String result;
                try {
                    result = extract(request("POST", url, body, token, 90000));
                } catch (Exception e) {
                    result = humanError(e);
                }
                final String out = result;
                ui.post(new Runnable() {
                    public void run() {
                        chatList.removeView(thinking);
                        bubble(out, false, false);
                    }
                });
            }
        });
    }

    private void ping(final String base, final String tok, final TextView st) {
        pool.execute(new Runnable() {
            public void run() {
                String msg;
                try {
                    msg = request("GET", base + "/health", null, tok, 20000);
                    if (msg.length() > 220) msg = msg.substring(0, 220) + "...";
                    msg = "البرنامج رد: " + msg;
                } catch (Exception e) {
                    msg = "مفيش رد: " + e.getMessage();
                }
                final String out = msg;
                ui.post(new Runnable() {
                    public void run() {
                        st.setTextColor(TEXT);
                        st.setText(out);
                    }
                });
            }
        });
    }

    private String humanError(Exception e) {
        String m = e.getMessage() == null ? "" : e.getMessage();
        if (m.startsWith("HTTP 401")) {
            return "التوكن غلط. افتح «تغيير الاتصال» وراجع التوكن.";
        }
        if (m.startsWith("HTTP 429")) {
            String secs = "";
            int i = m.indexOf("\"seconds\":");
            if (i >= 0) {
                secs = m.substring(i + 10).replaceAll("[^0-9].*$", "");
            }
            return "محاولات كتير على التوكن. استنى " + (secs.isEmpty() ? "شوية" : secs + " ثانية") + " وجرب تاني.";
        }
        if (m.startsWith("HTTP 400")) {
            return "الطلب مش مفهوم للبرنامج. راجع الرسالة أو جرّب أقصر.";
        }
        if (m.startsWith("HTTP 404")) {
            return "المسار مش موجود. جرب /in في خانة المسار.";
        }
        if (m.startsWith("HTTP 500")) {
            return "ATLAS وقع وهو بيرد. شوف نافذة البرنامج على الكمبيوتر.";
        }
        String low = m.toLowerCase();
        if (low.contains("unable to resolve host") || low.contains("failed to connect")
                || low.contains("timed out") || low.contains("timeout")
                || low.contains("connection refused") || low.contains("econnrefused")
                || low.contains("network is unreachable")) {
            return "مش قادر يوصل للكمبيوتر — اتأكد إن النفق شغال والرابط صح.";
        }
        return "مش عارف أوصل: " + m;
    }

    private String request(String method, String urlStr, String body, String tok, int readTimeout) throws Exception {
        HttpURLConnection c = (HttpURLConnection) new URL(urlStr).openConnection();
        c.setRequestMethod(method);
        c.setConnectTimeout(15000);
        c.setReadTimeout(readTimeout);
        c.setRequestProperty("Accept", "application/json");
        if (tok != null && !tok.trim().isEmpty()) {
            c.setRequestProperty("X-ATLAS-Token", tok.trim());
        }
        if (body != null) {
            c.setDoOutput(true);
            c.setRequestProperty("Content-Type", "application/json; charset=utf-8");
            byte[] bytes = body.getBytes(StandardCharsets.UTF_8);
            c.setFixedLengthStreamingMode(bytes.length);
            OutputStream os = c.getOutputStream();
            os.write(bytes);
            os.flush();
            os.close();
        }
        int code = c.getResponseCode();
        InputStream is = code >= 400 ? c.getErrorStream() : c.getInputStream();
        StringBuilder sb = new StringBuilder();
        if (is != null) {
            BufferedReader r = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8));
            String line;
            while ((line = r.readLine()) != null) sb.append(line).append('\n');
            r.close();
        }
        c.disconnect();
        String text = sb.toString().trim();
        if (code >= 400) {
            throw new Exception("HTTP " + code + (text.isEmpty() ? "" : " · " + (text.length() > 160 ? text.substring(0, 160) : text)));
        }
        return text;
    }

    private String extract(String raw) {
        if (raw == null) return "";
        String s = raw.trim();
        if (s.isEmpty()) return "(رد فاضي)";
        try {
            JSONObject o = new JSONObject(s);
            String[] keys = {"reply", "text", "message", "answer", "output", "content", "result"};
            for (String k : keys) {
                if (o.has(k) && !o.isNull(k)) {
                    Object v = o.get(k);
                    if (v instanceof String) return (String) v;
                    if (v instanceof JSONObject) {
                        JSONObject inner = (JSONObject) v;
                        for (String kk : keys) {
                            if (inner.has(kk) && !inner.isNull(kk) && inner.get(kk) instanceof String) {
                                return inner.getString(kk);
                            }
                        }
                    }
                    return String.valueOf(v);
                }
            }
        } catch (Exception ignored) {
        }
        return s;
    }
}

JAVA_EOF

# ---- compile resources ----
"$BT/aapt2" compile --dir res -o build/res.zip
"$BT/aapt2" link -o build/app-unsigned.apk \
  -I "$PLATFORM/android.jar" \
  --manifest AndroidManifest.xml \
  -R build/res.zip \
  --java build/gen \
  --min-sdk-version 23 --target-sdk-version 34 \
  --version-code "$CODE" --version-name "$VER"

# ---- compile java ----
javac --release 8 -nowarn -encoding UTF-8 -cp "$PLATFORM/android.jar" -d build/classes \
  $(find build/gen src -name '*.java')

# ---- dex ----
"$BT/d8" --lib "$PLATFORM/android.jar" --min-api 23 --output build/dex \
  $(find build/classes -name '*.class')

# ---- package ----
cp build/app-unsigned.apk build/ATLAS-unsigned.apk
( cd build/dex && zip -q ../ATLAS-unsigned.apk classes.dex )
"$BT/zipalign" -f -p 4 build/ATLAS-unsigned.apk build/ATLAS-aligned.apk

# ---- sign with a fixed debug key so new builds install over old ones ----
echo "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" | base64 -d > build/atlas-debug.keystore
"$BT/apksigner" sign --ks build/atlas-debug.keystore --ks-pass pass:atlasdebug \
  --key-pass pass:atlasdebug --out "$HERE/ATLAS.apk" build/ATLAS-aligned.apk
"$BT/apksigner" verify "$HERE/ATLAS.apk"
"$BT/aapt2" dump badging "$HERE/ATLAS.apk" | head -3
ls -l "$HERE/ATLAS.apk"

# ---- publish to a fixed release so the download link never changes ----
if [ -n "${GH_TOKEN:-}" ]; then
  gh release view atlas-apk >/dev/null 2>&1 || gh release create atlas-apk \
    --title "ATLAS for Android $VER" \
    --notes "ATLAS.apk - the Android bridge to the ATLAS program on your PC. Download the file below, allow install from this source, then paste your tunnel URL and token." \
    --latest
  gh release upload atlas-apk "$HERE/ATLAS.apk" --clobber
  gh release edit atlas-apk --title "ATLAS for Android $VER" --latest
  echo "release updated"
fi
