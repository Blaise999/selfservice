package com.selfservice.nativeapp;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.pm.PackageManager;
import android.content.Intent;
import android.net.Uri;
import android.webkit.ValueCallback;
import android.provider.OpenableColumns;
import android.database.Cursor;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.view.Gravity;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import android.webkit.CookieManager;
import android.webkit.PermissionRequest;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.SslErrorHandler;
import android.net.http.SslError;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.PopupMenu;
import android.widget.ProgressBar;
import android.widget.TextView;
import java.util.Arrays;

public final class MainActivity extends Activity {
    private static final int PURPLE = Color.rgb(98,0,238), INK = Color.rgb(23,19,29);
    private final boolean desk = BuildConfig.DESK;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private FrameLayout root, content;
    private LinearLayout workspace, splash, failure, privacy;
    private WebView web;
    private ProgressBar progress;
    private TextView errorText;
    private String lastSafe;
    private boolean started, foreground, backgrounded, failed;
    private PermissionRequest pendingMic;
    private AlertDialog micDialog;
    private long loadGeneration;
    private static final int PICK_DOCUMENT = 42;
    private ValueCallback<Uri[]> pendingDocument;
    private String documentPage;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        if (!BuildConfig.DEBUG) getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        root = new FrameLayout(this); root.setBackgroundColor(Color.WHITE);
        setContentView(root);
        root.setOnApplyWindowInsetsListener((v, insets) -> {
            if (Build.VERSION.SDK_INT >= 30) {
                android.graphics.Insets safe = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                v.setPadding(safe.left,safe.top,safe.right,safe.bottom);
            } else {
                v.setPadding(insets.getSystemWindowInsetLeft(),insets.getSystemWindowInsetTop(),insets.getSystemWindowInsetRight(),insets.getSystemWindowInsetBottom());
            }
            return insets;
        });
        root.requestApplyInsets();
        startSplash();
    }
    private int dp(float n) { return Math.round(n * getResources().getDisplayMetrics().density); }
    private TextView text(String value, int size, int color, boolean bold) {
        TextView t = new TextView(this); t.setText(value); t.setTextSize(size); t.setTextColor(color);
        t.setGravity(Gravity.CENTER); if (bold) t.setTypeface(android.graphics.Typeface.DEFAULT, android.graphics.Typeface.BOLD);
        return t;
    }
    private LinearLayout vertical() {
        LinearLayout l = new LinearLayout(this); l.setOrientation(LinearLayout.VERTICAL); l.setGravity(Gravity.CENTER); l.setPadding(dp(22),dp(22),dp(22),dp(22)); l.setBackgroundColor(Color.WHITE); return l;
    }
    private ImageView mark(int size) {
        ImageView icon = new ImageView(this); icon.setImageResource(R.drawable.brand_mark); icon.setContentDescription("Self Service");
        icon.setLayoutParams(new LinearLayout.LayoutParams(dp(size),dp(size))); return icon;
    }
    private void startSplash() {
        splash = vertical();
        LinearLayout brand = new LinearLayout(this); brand.setGravity(Gravity.CENTER); brand.addView(mark(74));
        TextView word = text("selfservice.",36,INK,true); word.setLetterSpacing(-0.045f); brand.addView(word);
        splash.addView(brand);
        TextView tagline = text("The autonomous front office.",17,Color.rgb(83,75,96),false); splash.addView(tagline);
        LinearLayout loader = vertical(); loader.setPadding(0,dp(28),0,0);
        ProgressBar p = new ProgressBar(this); loader.addView(p,new LinearLayout.LayoutParams(dp(30),dp(30)));
        TextView msg = text(desk ? "Connecting reception terminal…" : "Opening your workspace…",13,INK,false); loader.addView(msg); splash.addView(loader);
        TextView version = text((desk ? "SELF SERVICE DESK" : "SELF SERVICE OS")+"   ·   "+BuildConfig.VERSION_NAME,10,Color.GRAY,false); version.setLetterSpacing(0.12f);
        FrameLayout.LayoutParams footer = new FrameLayout.LayoutParams(-1,dp(42),Gravity.BOTTOM);
        root.addView(splash,new FrameLayout.LayoutParams(-1,-1)); root.addView(version,footer);
        boolean animate = android.animation.ValueAnimator.areAnimatorsEnabled();
        brand.setAlpha(animate?0:1); tagline.setAlpha(0); loader.setAlpha(0);
        if (animate) brand.animate().alpha(1).setDuration(650).start();
        handler.postDelayed(() -> tagline.animate().alpha(1).setDuration(animate?650:0).start(),80);
        handler.postDelayed(() -> loader.animate().alpha(1).setDuration(animate?400:0).start(),150);
        handler.postDelayed(() -> {
            if (isFinishing() || isDestroyed()) return;
            splash.animate().alpha(0).setDuration(animate?150:0).withEndAction(() -> {
                if (isFinishing() || isDestroyed()) return;
                root.removeAllViews(); started = true; createWorkspace(); load(RoutePolicy.home(desk));
                if (!foreground) cover();
            }).start();
        },450);
    }
    private void createWorkspace() {
        workspace = new LinearLayout(this); workspace.setOrientation(LinearLayout.VERTICAL); workspace.setBackgroundColor(Color.WHITE);
        root.addView(workspace,new FrameLayout.LayoutParams(-1,-1));
        if (!desk) {
            LinearLayout bar = new LinearLayout(this); bar.setGravity(Gravity.CENTER_VERTICAL); bar.setPadding(dp(8),0,dp(8),0);
            bar.addView(mark(42));
            TextView name=text("selfservice.",20,INK,true); name.setGravity(Gravity.CENTER_VERTICAL); bar.addView(name,new LinearLayout.LayoutParams(0,dp(56),1));
            Button menu=new Button(this); menu.setText("Workspace"); menu.setAllCaps(false); menu.setContentDescription("Workspace navigation"); bar.addView(menu);
            menu.setOnClickListener(v -> showMenu(menu)); workspace.addView(bar,new LinearLayout.LayoutParams(-1,dp(56)));
        }
        progress = new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);
        progress.setIndeterminate(true); workspace.addView(progress,new LinearLayout.LayoutParams(-1,dp(3)));
        content = new FrameLayout(this); workspace.addView(content,new LinearLayout.LayoutParams(-1,0,1));
        web = new WebView(this); web.setBackgroundColor(Color.WHITE);
        WebView.setWebContentsDebuggingEnabled(false);
        WebSettings s = web.getSettings(); s.setJavaScriptEnabled(true); s.setDomStorageEnabled(true);
        s.setAllowFileAccess(false); s.setAllowContentAccess(false); s.setAllowFileAccessFromFileURLs(false); s.setAllowUniversalAccessFromFileURLs(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW); s.setSupportMultipleWindows(false); s.setJavaScriptCanOpenWindowsAutomatically(false);
        s.setMediaPlaybackRequiresUserGesture(true); s.setGeolocationEnabled(false); s.setSafeBrowsingEnabled(true);
        s.setCacheMode(WebSettings.LOAD_DEFAULT);
        CookieManager.getInstance().setAcceptCookie(true); CookieManager.getInstance().setAcceptThirdPartyCookies(web,false);
        web.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                return !r.isForMainFrame() || !RoutePolicy.allows(r.getUrl().toString(),desk);
            }
            @Override public void onPageStarted(WebView v,String u,android.graphics.Bitmap b) {
                if (!RoutePolicy.allows(u,desk)) { v.stopLoading(); fail("This page is not available in Self Service."); return; }
                cancelDocument();
                if (!failed) loading();
            }
            @Override public void doUpdateVisitedHistory(WebView v,String u,boolean reload) {
                if (!RoutePolicy.allows(u,desk)) { v.stopLoading(); fail("This page is not available in Self Service."); }
            }
            @Override public void onPageFinished(WebView v,String u) {
                if (!RoutePolicy.allows(u,desk)) { fail("This page is not available in Self Service."); return; }
                if (!failed) { lastSafe=u; loadGeneration++; progress.setVisibility(View.GONE); CookieManager.getInstance().flush(); }
            }
            @Override public void onReceivedError(WebView v,WebResourceRequest r,WebResourceError e) { if (r.isForMainFrame()) fail("Unable to connect. Check your internet connection and reconnect."); }
            @Override public void onReceivedHttpError(WebView v,WebResourceRequest r,WebResourceResponse e) { if (r.isForMainFrame() && e.getStatusCode()>=400) fail("The workspace is temporarily unavailable."); }
            @Override public void onReceivedSslError(WebView v,SslErrorHandler h,SslError e) { h.cancel(); fail("A secure connection could not be established."); }
            @Override public boolean onRenderProcessGone(WebView v,android.webkit.RenderProcessGoneDetail d) {
                content.removeView(v); v.destroy(); web=null; fail("The workspace was interrupted. Reopen Self Service."); return true;
            }
        });
        web.setWebChromeClient(new WebChromeClient() {
            @Override public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> callback, FileChooserParams params) {
                if (!foreground || !RoutePolicy.permitsDocumentImport(v.getUrl(),desk)
                        || pendingDocument != null || params.isCaptureEnabled()
                        || params.getMode() != FileChooserParams.MODE_OPEN) {
                    callback.onReceiveValue(null);
                    return true;
                }
                pendingDocument=callback; documentPage=v.getUrl();
                Intent picker=new Intent(Intent.ACTION_OPEN_DOCUMENT);
                picker.addCategory(Intent.CATEGORY_OPENABLE);
                picker.setType("*/*");
                picker.putExtra(Intent.EXTRA_MIME_TYPES,new String[]{"application/pdf","application/vnd.openxmlformats-officedocument.wordprocessingml.document","application/vnd.openxmlformats-officedocument.spreadsheetml.sheet","text/plain","text/csv","text/tab-separated-values","text/markdown","text/html"});
                picker.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                try { startActivityForResult(picker,PICK_DOCUMENT); }
                catch (RuntimeException ex) { cancelDocument(); }
                return true;
            }
            @Override public void onPermissionRequest(PermissionRequest r) { runOnUiThread(() -> askMic(r)); }
            @Override public void onPermissionRequestCanceled(PermissionRequest r) { runOnUiThread(() -> { if (pendingMic == r) { pendingMic=null; if(micDialog!=null)micDialog.dismiss(); micDialog=null; } }); }
            @Override public boolean onCreateWindow(WebView v,boolean dialog,boolean gesture,android.os.Message result) { return false; }
            @Override public boolean onJsPrompt(WebView v,String u,String m,String d,android.webkit.JsPromptResult r) { r.cancel(); return true; }
            @Override public boolean onJsAlert(WebView v,String u,String m,android.webkit.JsResult r) {
                if (!foreground || !RoutePolicy.allows(u,desk)) { r.cancel(); return true; }
                new AlertDialog.Builder(MainActivity.this).setTitle(getString(R.string.app_name)).setMessage(limit(m)).setPositiveButton("OK",(a,b)->r.confirm()).setOnCancelListener(a->r.cancel()).show(); return true;
            }
            @Override public boolean onJsConfirm(WebView v,String u,String m,android.webkit.JsResult r) {
                if (!foreground || !RoutePolicy.allows(u,desk)) { r.cancel(); return true; }
                new AlertDialog.Builder(MainActivity.this).setTitle(getString(R.string.app_name)).setMessage(limit(m)).setPositiveButton("Continue",(a,b)->r.confirm()).setNegativeButton("Cancel",(a,b)->r.cancel()).setOnCancelListener(a->r.cancel()).show(); return true;
            }
        });
        web.setDownloadListener((u,a,b,c,d)->{});
        content.addView(web,new FrameLayout.LayoutParams(-1,-1));
        failure=vertical(); failure.addView(mark(70)); failure.addView(text("Connection interrupted",24,INK,true));
        errorText=text("",15,Color.GRAY,false); failure.addView(errorText);
        Button retry=new Button(this); retry.setText("Reconnect"); retry.setAllCaps(false); retry.setOnClickListener(v->{if(web==null){recreate();return;}load(lastSafe==null?RoutePolicy.home(desk):lastSafe);}); failure.addView(retry);
        failure.setVisibility(View.GONE); content.addView(failure,new FrameLayout.LayoutParams(-1,-1));
        applyDeskMode();
    }
    private void cancelDocument() {
        ValueCallback<Uri[]> cb=pendingDocument; pendingDocument=null; documentPage=null;
        if(cb!=null)cb.onReceiveValue(null);
    }
    @Override protected void onActivityResult(int requestCode,int resultCode,Intent result) {
        super.onActivityResult(requestCode,resultCode,result);
        if(requestCode!=PICK_DOCUMENT)return;
        ValueCallback<Uri[]> cb=pendingDocument; String page=documentPage;
        pendingDocument=null; documentPage=null;
        if(cb==null)return;
        Uri uri=result==null?null:result.getData();
        boolean allowed=resultCode==RESULT_OK&&uri!=null&&"content".equals(uri.getScheme())
            && result.getClipData()==null&&web!=null&&page!=null&&page.equals(web.getUrl())
            && RoutePolicy.permitsDocumentImport(page,desk)&&!isFinishing();
        if(allowed) {
            try(Cursor cursor=getContentResolver().query(uri,new String[]{OpenableColumns.SIZE,OpenableColumns.DISPLAY_NAME},null,null,null)) {
                allowed=false;
                if(cursor!=null&&cursor.moveToFirst()) {
                    int s=cursor.getColumnIndex(OpenableColumns.SIZE),n=cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                    String name=n<0?"":cursor.getString(n);
                    allowed=s>=0&&!cursor.isNull(s)&&cursor.getLong(s)>0&&cursor.getLong(s)<=2_097_152
                        &&name!=null&&name.toLowerCase(java.util.Locale.ROOT).matches(".*\\.(pdf|docx|xlsx|txt|csv|tsv|md|html|htm)$");
                }
            } catch (RuntimeException ex) { allowed=false; }
        }
        cb.onReceiveValue(allowed?new Uri[]{uri}:null);
        if(resultCode==RESULT_OK&&!allowed)new AlertDialog.Builder(this).setTitle("Document not selected")
            .setMessage("Choose a supported document with a known size of 2 MB or less.").setPositiveButton("OK",null).show();
    }
    private String limit(String m) { return m==null?"":m.substring(0,Math.min(500,m.length())); }
    private void load(String url) {
        if (web==null || !RoutePolicy.allows(url,desk)) return;
        cancelMic(); cancelDocument(); failed=false; failure.setVisibility(View.GONE); lastSafe=url;
        loading(); web.stopLoading(); web.loadUrl(url);
    }
    private void loading() {
        long generation=++loadGeneration; progress.setVisibility(View.VISIBLE);
        handler.postDelayed(()->{ if(generation==loadGeneration && !failed && web!=null){web.stopLoading();fail("The workspace did not respond. Reconnect to continue.");}},30000);
    }
    private void fail(String message) { failed=true; loadGeneration++; cancelMic(); if(progress!=null)progress.setVisibility(View.GONE); if(errorText!=null)errorText.setText(message); if(failure!=null)failure.setVisibility(View.VISIBLE); }
    private void showMenu(View anchor) {
        String[] names={"Home","Talk to Ada","Activity","Discover","Settings","AI Employee Studio","Company Knowledge","Employee Actions","Voice Practice","Voice & Personality","Telephone Centre","Operations","Unified Communications","Business Integrations","Customer Memory","Performance & Analytics","Reception Management","Device Centre","Badges & Scan Codes","Sign in","Reconnect"};
        String[] paths={"/dashboard","/dashboard?view=ada","/dashboard?view=activity","/dashboard?view=discover","/dashboard?view=settings","/ai","/ai?learning=1","/ai?actions=1","/voice","/voice?regional=1","/voice?phone=1","/operations","/operations?communications=1","/connect","/memory","/performance","/desk/manage","/desk/manage?devices=1","/desk/manage?hardware=1","/login",null};
        PopupMenu menu=new PopupMenu(this,anchor);
        for(int i=0;i<names.length;i++)menu.getMenu().add(0,i,i,names[i]);
        menu.setOnMenuItemClickListener(item->{String p=paths[item.getItemId()]; String url=p==null?(lastSafe==null?RoutePolicy.home(false):lastSafe):RoutePolicy.ORIGIN+p;
            new AlertDialog.Builder(this).setTitle("Open workspace page?").setMessage("Unsaved changes on this page may be lost.").setPositiveButton("Open",(a,b)->load(url)).setNegativeButton("Cancel",null).show(); return true;});
        menu.show();
    }
    private boolean validMic(PermissionRequest r) {
        return r!=null && foreground && web!=null && RoutePolicy.micOrigin(r.getOrigin().toString(),web.getUrl(),desk) &&
            Arrays.equals(r.getResources(),new String[]{PermissionRequest.RESOURCE_AUDIO_CAPTURE});
    }
    private void askMic(PermissionRequest r) {
        if(!validMic(r)||pendingMic!=null){r.deny();return;} pendingMic=r;
        micDialog=new AlertDialog.Builder(this).setTitle("Allow microphone?").setMessage("Allow Self Service to use the microphone for this AI voice session?")
          .setPositiveButton("Allow",(a,b)->{
              micDialog=null;
              if(!validMic(pendingMic)){cancelMic();return;}
              if(checkSelfPermission(Manifest.permission.RECORD_AUDIO)==PackageManager.PERMISSION_GRANTED)grantMic();
              else requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},41);
          }).setNegativeButton("Deny",(a,b)->cancelMic()).setOnCancelListener(a->cancelMic()).create(); micDialog.show();
    }
    private void grantMic(){ PermissionRequest r=pendingMic; pendingMic=null; if(r!=null){if(validMic(r))r.grant(new String[]{PermissionRequest.RESOURCE_AUDIO_CAPTURE});else r.deny();} }
    private void cancelMic(){ PermissionRequest r=pendingMic; pendingMic=null; if(micDialog!=null){micDialog.dismiss();micDialog=null;} if(r!=null)r.deny(); }
    @Override public void onRequestPermissionsResult(int r,String[] p,int[] g){super.onRequestPermissionsResult(r,p,g);if(r==41){if(g.length>0&&g[0]==PackageManager.PERMISSION_GRANTED)grantMic();else cancelMic();}}
    private void applyDeskMode(){
        if(!desk)return;
        if(foreground)getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if(Build.VERSION.SDK_INT>=30){WindowInsetsController c=getWindow().getInsetsController();if(c!=null){c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);c.hide(WindowInsets.Type.systemBars());}}
        else getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY|View.SYSTEM_UI_FLAG_FULLSCREEN|View.SYSTEM_UI_FLAG_HIDE_NAVIGATION);
    }
    private void cover(){if(privacy!=null)return; privacy=vertical();privacy.addView(mark(82));privacy.addView(text("selfservice.",30,INK,true));root.addView(privacy,new FrameLayout.LayoutParams(-1,-1));}
    @Override protected void onResume(){super.onResume();foreground=true;if(privacy!=null){root.removeView(privacy);privacy=null;}if(web!=null)web.onResume();if(desk&&backgrounded&&started){backgrounded=false;load(RoutePolicy.home(true));}applyDeskMode();}
    @Override protected void onPause(){foreground=false;cancelMic();if(web!=null){web.onPause();CookieManager.getInstance().flush();}if(started)cover();getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);super.onPause();}
    @Override protected void onStop(){backgrounded=true;super.onStop();}
    @Override public void onWindowFocusChanged(boolean f){super.onWindowFocusChanged(f);if(f)applyDeskMode();}
    @Override public void onBackPressed(){if(!desk&&web!=null&&web.canGoBack()&&!failed){web.goBack();return;}super.onBackPressed();}
    @Override protected void onDestroy(){handler.removeCallbacksAndMessages(null);cancelMic();cancelDocument();if(web!=null){if(content!=null)content.removeView(web);web.destroy();web=null;}super.onDestroy();}
}
