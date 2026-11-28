import test from 'node:test';import assert from 'node:assert/strict';import {readFileSync} from 'node:fs';
const read=p=>readFileSync(new URL('../'+p,import.meta.url),'utf8');
const manifest=JSON.parse(read('shell/modules.json'));
const rust=read('src-tauri/src/main.rs'),swift=read('ipad/Shared/SelfServiceApp.swift'),java=read('android/app/src/main/java/com/selfservice/nativeapp/MainActivity.java');
const sp=read('ipad/Shared/RoutePolicy.swift'),jp=read('android/app/src/main/java/com/selfservice/nativeapp/RoutePolicy.java');
test('all module shortcuts are present on Windows/macOS, iOS/iPadOS and Android',()=>{
 assert.equal(manifest.modules.length,14);
 assert.equal(new Set(manifest.modules.map(m=>m.path)).size,14);
 for(const m of manifest.modules){const path=JSON.stringify(m.path),base=JSON.stringify(new URL(m.path,manifest.origin).pathname);assert.ok(rust.includes(JSON.stringify(m.id)+' => navigate(app,'+path+')'),m.id+' desktop');assert.ok(swift.includes('pendingPath = '+path),m.id+' Apple mobile');assert.ok(java.includes(path),m.id+' Android');for(const policy of [rust,sp,jp])assert.ok(policy.includes(base),m.id+' policy');}
});
test('release versions aligned',()=>{assert.equal(JSON.parse(read('package.json')).version,manifest.version);assert.equal(JSON.parse(read('src-tauri/tauri.conf.json')).version,manifest.version);assert.ok(read('ipad/project.yml').includes('MARKETING_VERSION: "'+manifest.version+'"'));assert.ok(read('android/app/build.gradle').includes("versionName '"+manifest.version+"'"));});
test('desk navigation remains separately restricted',()=>{assert.ok(rust.includes('remote(url) && url.path() == "/desk"'));assert.ok(sp.includes('mode == .desk ? c.path == "/desk"'));assert.ok(jp.includes('desk ? "/desk".equals(path)'));});
