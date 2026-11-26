#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
use tauri::{WebviewUrl, WebviewWindowBuilder, Url};
use tauri::webview::NewWindowResponse;

fn allowed(url: &Url) -> bool {
    let local = (url.scheme() == "tauri" && url.host_str() == Some("localhost"))
        || (matches!(url.scheme(), "http" | "https") && url.host_str() == Some("tauri.localhost") && url.port().is_none());
    if local { return matches!(url.path(), "/" | "/index.html"); }
    url.scheme() == "https"
        && url.host_str() == Some("selfservice-nine.vercel.app")
        && url.port_or_known_default() == Some(443)
        && url.username().is_empty() && url.password().is_none()
        && matches!(url.path(), "/dashboard" | "/login" | "/onboarding" | "/auth/confirm" | "/admin" | "/ai" | "/voice" | "/desk" | "/desk/demo" | "/desk/manage" | "/operations")
}
fn main() {
    tauri::Builder::default()
        .setup(|app| {
            WebviewWindowBuilder::new(app, "main", WebviewUrl::App("index.html".into()))
                .title("Self Service")
                .inner_size(1280.0, 820.0)
                .min_inner_size(780.0, 550.0)
                .center()
                .on_navigation(allowed)
                .on_new_window(|_, _| NewWindowResponse::Deny)
                .build()?;
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("Self Service failed to start");
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn restrict_navigation() {
        for s in ["https://selfservice-nine.vercel.app/dashboard","https://selfservice-nine.vercel.app/login","tauri://localhost/index.html","http://tauri.localhost/index.html"] {
            assert!(allowed(&Url::parse(s).unwrap()), "{s}");
        }
        for s in ["https://selfservice-nine.vercel.app/","https://selfservice-nine.vercel.app.evil.test/dashboard","http://selfservice-nine.vercel.app/dashboard","https://selfservice-nine.vercel.app:444/dashboard","https://example.com/login","file:///etc/passwd"] {
            assert!(!allowed(&Url::parse(s).unwrap()), "{s}");
        }
    }
}
