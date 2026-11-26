#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
use tauri::{AppHandle, Manager, Url, WebviewUrl, WebviewWindowBuilder};
use tauri::menu::{CheckMenuItem, Menu, MenuItem, Submenu, PredefinedMenuItem};
use tauri::tray::TrayIconBuilder;
use tauri::webview::NewWindowResponse;
use tauri_plugin_autostart::{ManagerExt, MacosLauncher};

const ORIGIN: &str = "https://selfservice-nine.vercel.app";
fn local(url: &Url) -> bool {
    (url.scheme() == "tauri" && url.host_str() == Some("localhost"))
        || (matches!(url.scheme(), "http" | "https") && url.host_str() == Some("tauri.localhost") && url.port().is_none())
}
fn remote(url: &Url) -> bool {
    url.scheme() == "https" && url.host_str() == Some("selfservice-nine.vercel.app")
        && url.port_or_known_default() == Some(443)
        && url.username().is_empty() && url.password().is_none()
}
fn allowed_staff(url: &Url) -> bool {
    if local(url) { return matches!(url.path(), "/" | "/index.html"); }
    remote(url) && matches!(url.path(), "/dashboard" | "/login" | "/onboarding" | "/auth/confirm" | "/admin" | "/ai" | "/voice" | "/desk/manage" | "/operations")
}
fn allowed_reception(url: &Url) -> bool {
    if local(url) { return url.path() == "/reception.html"; }
    remote(url) && url.path() == "/desk"
}
fn reveal(app: &AppHandle) {
    if let Some(w) = app.get_webview_window("main") {
        let _ = w.show(); let _ = w.unminimize(); let _ = w.set_focus();
    }
}
fn navigate(app: &AppHandle, path: &str) {
    reveal(app);
    if let Some(w) = app.get_webview_window("main") {
        if let Ok(url) = Url::parse(&format!("{ORIGIN}{path}")) {
            if allowed_staff(&url) {
                if let Err(e) = w.navigate(url) { let _ = w.set_title(&format!("Self Service — connection error: {e}")); }
            }
        }
    }
}
fn main() {
    let reception = cfg!(target_os = "windows") && std::env::args_os().any(|a| a == "--reception");
    tauri::Builder::default()
        .setup(move |app| {
            if reception {
                // A separate Windows process and browser data directory keep staff cookies
                // out of the public reception terminal. No native commands exposed to pages.
                let profile = app.path().app_local_data_dir()?.join("reception-profile-v1");
                std::fs::create_dir_all(&profile)?;
                WebviewWindowBuilder::new(app, "reception", WebviewUrl::App("reception.html".into()))
                    .title("Self Service Desk")
                    .inner_size(1280.0, 820.0)
                    .fullscreen(true)
                    .data_directory(profile)
                    .devtools(false)
                    .on_navigation(allowed_reception)
                    .on_new_window(|_, _| NewWindowResponse::Deny)
                    .build()?;
                return Ok(());
            }

            app.handle().plugin(tauri_plugin_autostart::init(MacosLauncher::LaunchAgent, None))?;
            let enabled = app.autolaunch().is_enabled().unwrap_or(false);
            let startup = CheckMenuItem::with_id(app, "startup", "Launch at sign-in", true, enabled, None::<&str>)?;
            let home = MenuItem::with_id(app, "home", "Workspace", true, None::<&str>)?;
            let employees = MenuItem::with_id(app, "employees", "AI Employee Studio", true, None::<&str>)?;
            let operations = MenuItem::with_id(app, "operations", "Inbox, Office & Sales", true, None::<&str>)?;
            let voice = MenuItem::with_id(app, "voice", "Voice", true, None::<&str>)?;
            let desk = MenuItem::with_id(app, "desk", "Reception management", true, None::<&str>)?;
            let kiosk = MenuItem::with_id(app, "kiosk", "Open separate reception terminal", cfg!(target_os = "windows"), None::<&str>)?;
            let show = MenuItem::with_id(app, "show", "Show Self Service", true, None::<&str>)?;
            let reload = MenuItem::with_id(app, "reload", "Reconnect workspace", true, Some("Ctrl+Shift+R"))?;
            let hide = MenuItem::with_id(app, "hide", "Hide to system tray", true, None::<&str>)?;
            let quit = MenuItem::with_id(app, "quit", "Exit Self Service", true, None::<&str>)?;
            let sep = PredefinedMenuItem::separator(app)?;
            let workspace = Submenu::with_items(app, "Workspace", true, &[&home,&employees,&operations,&voice,&desk,&sep,&kiosk])?;
            let settings = Submenu::with_items(app, "Application", true, &[&startup,&reload,&hide,&quit])?;
            let menu = Menu::with_items(app, &[&workspace,&settings])?;
            let tray_menu = Menu::with_items(app, &[&show,&home,&employees,&desk,&kiosk,&sep,&startup,&reload,&quit])?;
            app.set_menu(menu)?;
            WebviewWindowBuilder::new(app, "main", WebviewUrl::App("index.html".into()))
                .title("Self Service")
                .inner_size(1280.0, 820.0)
                .min_inner_size(780.0, 550.0)
                .center()
                .devtools(false)
                .on_navigation(allowed_staff)
                .on_new_window(|_, _| NewWindowResponse::Deny)
                .build()?;

            let mut tray = TrayIconBuilder::new().tooltip("Self Service OS").menu(&tray_menu).show_menu_on_left_click(true);
            if let Some(icon) = app.default_window_icon() { tray = tray.icon(icon.clone()); }
            tray.build(app)?;
            let startup_item = startup.clone();
            app.on_menu_event(move |app,event| {
                match event.id.as_ref() {
                    "home" | "reload" => navigate(app,"/dashboard"),
                    "employees" => navigate(app,"/ai?studio=1"),
                    "operations" => navigate(app,"/operations"),
                    "voice" => navigate(app,"/voice"),
                    "desk" => navigate(app,"/desk/manage"),
                    "show" => reveal(app),
                    "hide" => { if let Some(w)=app.get_webview_window("main") { let _=w.hide(); } },
                    "quit" => app.exit(0),
                    "startup" => {
                        let mgr=app.autolaunch();
                        let requested=startup_item.is_checked().unwrap_or(false);
                        let result=if requested { mgr.enable() } else { mgr.disable() };
                        let _=startup_item.set_checked(mgr.is_enabled().unwrap_or(false));
                        if let Err(e)=result { if let Some(w)=app.get_webview_window("main") { let _=w.set_title(&format!("Self Service — startup setting failed: {e}")); } }
                    },
                    "kiosk" => {
                        #[cfg(target_os = "windows")]
                        {
                            let result=std::env::current_exe().and_then(|exe| std::process::Command::new(exe).arg("--reception").spawn());
                            if let Err(e)=result { if let Some(w)=app.get_webview_window("main") { let _=w.set_title(&format!("Self Service — reception could not start: {e}")); } }
                        }
                    },
                    _ => {}
                }
            });
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("Self Service failed to start");
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn staff_routes_are_restricted() {
        for s in ["https://selfservice-nine.vercel.app/dashboard","https://selfservice-nine.vercel.app/login","https://selfservice-nine.vercel.app/ai?studio=1","tauri://localhost/index.html","http://tauri.localhost/index.html"] {assert!(allowed_staff(&Url::parse(s).unwrap()),"{s}");}
        for s in ["https://selfservice-nine.vercel.app/","https://selfservice-nine.vercel.app.evil.test/dashboard","http://selfservice-nine.vercel.app/dashboard","https://selfservice-nine.vercel.app:444/dashboard","https://example.com/login","file:///etc/passwd","https://selfservice-nine.vercel.app/desk","tauri://localhost/reception.html"] {assert!(!allowed_staff(&Url::parse(s).unwrap()),"{s}");}
    }
    #[test]
    fn reception_cannot_open_staff_routes() {
        for s in ["https://selfservice-nine.vercel.app/desk","http://tauri.localhost/reception.html"] {assert!(allowed_reception(&Url::parse(s).unwrap()),"{s}");}
        for s in ["https://selfservice-nine.vercel.app/dashboard","https://selfservice-nine.vercel.app/login","https://selfservice-nine.vercel.app/desk/manage","https://selfservice-nine.vercel.app/ai?studio=1","http://tauri.localhost/index.html","https://example.com/desk"] {assert!(!allowed_reception(&Url::parse(s).unwrap()),"{s}");}
    }
}
