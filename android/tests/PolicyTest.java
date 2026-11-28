package com.selfservice.nativeapp;
public class PolicyTest {
    static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
    public static void main(String[] args){
        String o=RoutePolicy.ORIGIN;
        for(String p:new String[]{"/dashboard","/login","/onboarding","/auth/confirm","/ai","/ai?learning=1","/ai?actions=1","/voice","/voice?regional=1","/voice?phone=1","/operations","/operations?communications=1","/connect","/memory","/performance","/desk/manage","/desk/manage?devices=1","/desk/manage?hardware=1"}){
            check(RoutePolicy.allows(o+p,false),"Staff denied: "+p);check(!RoutePolicy.allows(o+p,true),"Desk allowed staff: "+p);
        }
        check(RoutePolicy.allows(o+"/desk",true),"Desk denied");check(!RoutePolicy.allows(o+"/desk",false),"Staff allowed Desk");
        for(String u:new String[]{o,o+"/",o+"/%64esk",o+"/api/v4/workspace","http://"+RoutePolicy.HOST+"/desk","https://"+RoutePolicy.HOST+".evil.test/desk","https://"+RoutePolicy.HOST+":444/desk","https://user@"+RoutePolicy.HOST+"/desk","file:///desk","javascript:alert(1)",null}){
            check(!RoutePolicy.allows(u,true),"Unsafe desk route "+u);check(!RoutePolicy.allows(u,false),"Unsafe staff route "+u);
        }
        check(RoutePolicy.permitsDocumentImport(o+"/ai?learning=1",false),"Import denied");
        check(!RoutePolicy.permitsDocumentImport(o+"/ai?learning=1",true),"Desk import allowed");
        check(!RoutePolicy.permitsDocumentImport(o+"/ai?actions=1",false),"Wrong module import allowed");
        check(!RoutePolicy.permitsDocumentImport("https://example.com/ai?learning=1",false),"External import allowed");
        check(RoutePolicy.micOrigin(o+"/",o+"/voice",false),"Staff mic denied");
        check(!RoutePolicy.micOrigin(o+"/",o+"/voice",true),"Desk mic allowed");
        check(!RoutePolicy.micOrigin(o+"/",o+"/dashboard",false),"Wrong page mic allowed");
        check(!RoutePolicy.micOrigin("https://example.org/",o+"/voice",false),"Wrong origin mic allowed");
        System.out.println("Android route and microphone policy tests passed.");
    }
}
