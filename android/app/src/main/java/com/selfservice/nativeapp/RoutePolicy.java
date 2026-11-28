package com.selfservice.nativeapp;
import java.net.URI;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
final class RoutePolicy {
    static final String HOST = "selfservice-nine.vercel.app";
    static final String ORIGIN = "https://" + HOST;
    static final Set<String> STAFF = new HashSet<>(Arrays.asList("/dashboard","/login","/onboarding","/auth/confirm","/admin","/ai","/voice","/desk/manage","/operations","/connect","/memory","/performance"));
    static String home(boolean desk) { return ORIGIN + (desk ? "/desk" : "/dashboard"); }
    static boolean trusted(URI u) {
        return "https".equals(u.getScheme()) && HOST.equals(u.getHost()) &&
            u.getRawUserInfo() == null && (u.getPort() == -1 || u.getPort() == 443);
    }
    static boolean allows(String raw, boolean desk) {
        try {
            URI u = new URI(raw);
            String path = u.getRawPath();
            return trusted(u) && path != null && path.equals(u.getPath()) &&
                (desk ? "/desk".equals(path) : STAFF.contains(path));
        } catch (Exception ignored) { return false; }
    }
    static boolean permitsDocumentImport(String page, boolean desk) {
        if (desk || !allows(page, false)) return false;
        try {
            URI u = new URI(page);
            return "/ai".equals(u.getRawPath()) && "learning=1".equals(u.getRawQuery()) && u.getRawFragment() == null;
        } catch (Exception ignored) { return false; }
    }
    static boolean micOrigin(String raw, String page, boolean desk) {
        if (desk || !allows(page, false)) return false;
        try {
            URI u = new URI(raw), p = new URI(page);
            String path = u.getRawPath();
            return trusted(u) && (path == null || path.isEmpty() || "/".equals(path)) &&
                u.getRawQuery() == null && u.getRawFragment() == null &&
                ("/voice".equals(p.getPath()) || "/ai".equals(p.getPath()));
        } catch (Exception ignored) { return false; }
    }
}
