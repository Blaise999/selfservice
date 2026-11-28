import {readFileSync} from 'node:fs';import assert from 'node:assert/strict';
const m=JSON.parse(readFileSync(new URL('../shell/modules.json',import.meta.url),'utf8'));
for(const path of ['/dashboard','/login',...m.modules.map(x=>x.path)]){const url=new URL(path,m.origin);const r=await fetch(url,{redirect:'manual',signal:AbortSignal.timeout(15000)});const loc=r.headers.get('location');assert.ok(r.status===200||([301,302,303,307,308].includes(r.status)&&loc&&new URL(loc,url).origin===m.origin&&['/login','/onboarding','/dashboard'].includes(new URL(loc,url).pathname)),path+' returned '+r.status);await r.body?.cancel();console.log(path,r.status)}
console.log('Public route reachability only; does not establish authenticated feature correctness.');
