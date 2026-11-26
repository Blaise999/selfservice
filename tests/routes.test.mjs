import test from 'node:test';import assert from 'node:assert/strict';import {launchTarget,origin} from '../shell/routes.mjs';
test('startup goes directly to authenticated dashboard, not marketing',()=>{const u=new URL(launchTarget());assert.equal(u.origin,origin);assert.equal(u.pathname,'/dashboard');assert.equal(u.protocol,'https:');assert.equal(u.search,'');assert.equal(u.hash,'')});
