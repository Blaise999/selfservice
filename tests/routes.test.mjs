import test from 'node:test';import assert from 'node:assert/strict';import {launchTarget,origin,SPLASH_HOLD_MS,SPLASH_FADE_MS} from '../shell/routes.mjs';
test('startup goes directly to authenticated dashboard, not marketing',()=>{const u=new URL(launchTarget());assert.equal(u.origin,origin);assert.equal(u.pathname,'/dashboard');assert.equal(u.protocol,'https:');assert.equal(u.search,'');assert.equal(u.hash,'')});
test('splash remains for five seconds before a short fade',()=>{assert.equal(SPLASH_HOLD_MS,5000);assert.equal(SPLASH_FADE_MS,350)});
test('reception startup goes only to the paired terminal',()=>{const u=new URL(launchTarget('/reception.html'));assert.equal(u.origin,origin);assert.equal(u.pathname,'/desk');assert.equal(u.protocol,'https:')});
