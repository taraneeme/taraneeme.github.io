#!/bin/bash
# Writes the Android project to /tmp/app (needs VERSION, SRC, APP_KEYSTORE, GITHUB_RUN_NUMBER)
set -e
P=/tmp/app; A=$P/app/src/main; J=$A/java/io/github/taraneem
mkdir -p $J $A/assets/site $A/res/values
cp -r "$SRC/." $A/assets/site/
# app-only extras (floating full-screen button, font options, pinch zoom) – not on the website
cp android/apk.js android/apk.css $A/assets/site/
sed -i 's#</head>#<link rel="stylesheet" href="apk.css">\n</head>#; s#</body>#<script src="apk.js"></script>\n</body>#' $A/assets/site/index.html
grep -q 'apk.js' $A/assets/site/index.html
V=${GITHUB_RUN_NUMBER}

cat > $P/settings.gradle <<'EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { google(); mavenCentral() } }
rootProject.name = 'Taraneem'
include ':app'
EOF

cat > $P/build.gradle <<'EOF'
plugins { id 'com.android.application' version '8.5.2' apply false }
EOF

printf 'android.useAndroidX=true\norg.gradle.jvmargs=-Xmx2g\n' > $P/gradle.properties

# the signing key is kept as the repository secret APP_KEYSTORE (base64), not in the code
if [ -z "$APP_KEYSTORE" ]; then echo "::error::Add the secret APP_KEYSTORE (Settings > Secrets and variables > Actions)"; exit 1; fi
KS_PASS="${APP_KEYSTORE%%:*}"; echo "::add-mask::$KS_PASS"
echo "${APP_KEYSTORE#*:}" | base64 -d > $P/app/app.keystore
echo "KS_PASS=$KS_PASS" >> "$GITHUB_ENV"

cat > $P/app/build.gradle <<EOF
plugins { id 'com.android.application' }
android {
    namespace 'io.github.taraneem'
    compileSdk 34
    defaultConfig {
        applicationId 'io.github.taraneem'
        minSdk 21
        targetSdk 34
        versionCode $V
        versionName '$VERSION'
    }
    signingConfigs {
        release {
            storeFile file('app.keystore')
            storePassword System.getenv('KS_PASS')
            keyAlias 'taraneem'
            keyPassword System.getenv('KS_PASS')
        }
    }
    buildTypes { release { minifyEnabled false; signingConfig signingConfigs.release } }
    lint { checkReleaseBuilds false; abortOnError false }
}
EOF

cat > $A/AndroidManifest.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="@string/app_name" android:icon="@mipmap/ic_launcher"
        android:roundIcon="@mipmap/ic_launcher" android:theme="@style/AppTheme"
        android:supportsRtl="true" android:allowBackup="true">
        <activity android:name=".MainActivity" android:exported="true"
            android:configChanges="orientation|screenSize|screenLayout|keyboardHidden|smallestScreenSize|uiMode">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

cat > $A/res/values/strings.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources><string name="app_name">ترانيم ومدائح</string></resources>
EOF

cat > $A/res/values/styles.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="AppTheme" parent="android:Theme.Material.Light.NoActionBar">
        <item name="android:statusBarColor">#2e4826</item>
        <item name="android:windowBackground">@android:color/white</item>
    </style>
</resources>
EOF

pip install --quiet pillow
python3 - "$SRC/icon-512.png" "$A/res" <<'PY'
import sys, os
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGBA')
for d, s in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)):
    os.makedirs(f'{sys.argv[2]}/mipmap-{d}', exist_ok=True)
    im.resize((s, s), Image.LANCZOS).save(f'{sys.argv[2]}/mipmap-{d}/ic_launcher.png')
PY

cat > $J/MainActivity.java <<'EOF'
package io.github.taraneem;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Map;

/** Shows the hymns site from the app's own files, as if it were https://taraneeme.github.io/ */
public class MainActivity extends Activity {
    static final String HOST = "taraneeme.github.io";
    WebView web; WebChromeClient chrome;
    View fullView; WebChromeClient.CustomViewCallback fullCb;
    boolean appFull = false;   // the floating full-screen button
    static final int IMMERSIVE = View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN;

    void setAppFull(boolean on) {
        appFull = on;
        getWindow().getDecorView().setSystemUiVisibility(on ? IMMERSIVE : 0);
        if (on) getWindow().addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN);
        else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN);
    }
    void keepAwake(boolean on) {
        if (on) getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }
    @Override public void onWindowFocusChanged(boolean f) {
        super.onWindowFocusChanged(f);
        if (f && (appFull || fullView != null)) getWindow().getDecorView().setSystemUiVisibility(IMMERSIVE);
    }

    static String mime(String p) {
        String e = p.substring(p.lastIndexOf('.') + 1).toLowerCase();
        switch (e) {
            case "html": return "text/html";
            case "js": return "application/javascript";
            case "css": return "text/css";
            case "png": return "image/png";
            case "jpg": case "jpeg": return "image/jpeg";
            case "woff2": return "font/woff2";
            case "json": return "application/json";
            case "txt": return "text/plain";
            default: return "application/octet-stream";
        }
    }

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        web = new WebView(this);
        web.setBackgroundColor(Color.WHITE);
        setContentView(web);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setTextZoom(100);
        web.addJavascriptInterface(new Bridge(this, web), "AndroidPrint");
        chrome = new WebChromeClient() {
            @Override public void onShowCustomView(View v, CustomViewCallback cb) {
                fullView = v; fullCb = cb;
                ((FrameLayout) getWindow().getDecorView()).addView(v, new FrameLayout.LayoutParams(-1, -1));
                getWindow().getDecorView().setSystemUiVisibility(IMMERSIVE);
                keepAwake(true);
            }
            @Override public void onHideCustomView() {
                if (fullView != null) ((FrameLayout) getWindow().getDecorView()).removeView(fullView);
                fullView = null; if (fullCb != null) fullCb.onCustomViewHidden();
                getWindow().getDecorView().setSystemUiVisibility(appFull ? IMMERSIVE : 0);
            }
        };
        web.setWebChromeClient(chrome);
        web.setWebViewClient(new WebViewClient() {
            @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) {
                Uri u = r.getUrl();
                if (!HOST.equals(u.getHost())) return null;
                String path = u.getPath();
                if (path == null || path.equals("/") || path.isEmpty()) path = "/index.html";
                try {
                    InputStream in = getAssets().open("site" + Uri.decode(path));
                    Map<String, String> h = new HashMap<>();
                    h.put("Access-Control-Allow-Origin", "*");
                    String m = mime(path);
                    return new WebResourceResponse(m, m.startsWith("text") || m.contains("javascript") ? "utf-8" : null, 200, "OK", h, in);
                } catch (Exception e) {
                    if (path.lastIndexOf('.') < path.lastIndexOf('/')) { try { return new WebResourceResponse("text/html", "utf-8", 200, "OK", new HashMap<String, String>(), getAssets().open("site/index.html")); } catch (Exception e2) { } }
                    return new WebResourceResponse("text/plain", "utf-8", 404, "Not Found", new HashMap<String, String>(), null);
                }
            }
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                Uri u = r.getUrl();
                if (HOST.equals(u.getHost())) return false;
                try { startActivity(new Intent(Intent.ACTION_VIEW, u)); } catch (ActivityNotFoundException e) { }
                return true;
            }
        });
        if (b != null) web.restoreState(b); else web.loadUrl("https://" + HOST + "/index.html");
    }

    @Override protected void onSaveInstanceState(Bundle o) { super.onSaveInstanceState(o); web.saveState(o); }

    @Override public void onBackPressed() {
        if (fullView != null) { chrome.onHideCustomView(); return; }
        if (appFull) { web.evaluateJavascript("window.apkExitFs&&apkExitFs()", null); return; }
        if (web.canGoBack()) web.goBack(); else super.onBackPressed();
    }
}
EOF

cat > $J/Bridge.java <<'EOF'
package io.github.taraneem;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.print.PrintAttributes;
import android.print.PrintManager;
import android.provider.MediaStore;
import android.util.Base64;
import android.webkit.JavascriptInterface;
import android.webkit.WebView;
import android.widget.Toast;
import java.io.File;
import java.io.FileOutputStream;
import java.io.OutputStream;

/** Lets the page copy, share, print, save files, go full screen and keep the screen on through Android. */
public class Bridge {
    private final Activity a; private final WebView web;
    public Bridge(Activity a, WebView web) { this.a = a; this.web = web; }

    @JavascriptInterface public void copy(final String text) {
        a.runOnUiThread(new Runnable() { public void run() {
            ClipboardManager cm = (ClipboardManager) a.getSystemService(Context.CLIPBOARD_SERVICE);
            cm.setPrimaryClip(ClipData.newPlainText("hymn", text));
        }});
    }

    @JavascriptInterface public void setFullscreen(final boolean on) {
        a.runOnUiThread(new Runnable() { public void run() { ((MainActivity) a).setAppFull(on); }});
    }

    @JavascriptInterface public void setOrientation(final String m) {
        a.runOnUiThread(new Runnable() { public void run() {
            a.setRequestedOrientation("land".equals(m) ? ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                : "port".equals(m) ? ActivityInfo.SCREEN_ORIENTATION_SENSOR_PORTRAIT : ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED);
        }});
    }

    @JavascriptInterface public void keepAwake(final boolean on) {
        a.runOnUiThread(new Runnable() { public void run() { ((MainActivity) a).keepAwake(on); }});
    }

    @JavascriptInterface public void share(final String text) {
        a.runOnUiThread(new Runnable() { public void run() {
            Intent i = new Intent(Intent.ACTION_SEND); i.setType("text/plain"); i.putExtra(Intent.EXTRA_TEXT, text);
            a.startActivity(Intent.createChooser(i, "مشاركة"));
        }});
    }

    @JavascriptInterface public void print(final String name) {
        a.runOnUiThread(new Runnable() { public void run() {
            PrintManager pm = (PrintManager) a.getSystemService(Context.PRINT_SERVICE);
            String job = (name == null || name.isEmpty()) ? "Hymn" : name;
            pm.print(job, web.createPrintDocumentAdapter(job), new PrintAttributes.Builder().build());
        }});
    }

    @JavascriptInterface public void saveFile(final String name, final String b64, final String mime) {
        a.runOnUiThread(new Runnable() { public void run() {
            try {
                byte[] data = Base64.decode(b64, Base64.DEFAULT);
                if (Build.VERSION.SDK_INT >= 29) {
                    ContentValues v = new ContentValues();
                    v.put(MediaStore.MediaColumns.DISPLAY_NAME, name);
                    v.put(MediaStore.MediaColumns.MIME_TYPE, mime);
                    v.put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS);
                    Uri uri = a.getContentResolver().insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v);
                    OutputStream os = a.getContentResolver().openOutputStream(uri);
                    os.write(data); os.close();
                    Toast.makeText(a, "تم الحفظ في التنزيلات: " + name, Toast.LENGTH_LONG).show();
                    Intent i = new Intent(Intent.ACTION_VIEW);
                    i.setDataAndType(uri, mime);
                    i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                    try { a.startActivity(Intent.createChooser(i, name)); } catch (Exception e) { }
                } else {
                    File f = new File(a.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), name);
                    FileOutputStream os = new FileOutputStream(f);
                    os.write(data); os.close();
                    Toast.makeText(a, "تم الحفظ: " + f.getAbsolutePath(), Toast.LENGTH_LONG).show();
                }
            } catch (Exception e) {
                Toast.makeText(a, "تعذّر حفظ الملف", Toast.LENGTH_LONG).show();
            }
        }});
    }
}
EOF
find $P -maxdepth 3 -not -path '*/assets/*' | sort
