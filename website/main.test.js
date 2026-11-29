// node --test website/main.test.js
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const site = require('./main.js');

test('picks the platform from the user agent', () => {
  const cases = [
    ['Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 Chrome/131.0 Mobile Safari/537.36', 'android'],
    ['Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0 Safari/537.36', 'windows'],
    ['Mozilla/5.0 (X11; Linux x86_64; rv:133.0) Gecko/20100101 Firefox/133.0', 'linux'],
    ['Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148', 'apple'],
    ['Mozilla/5.0 (Macintosh; Intel Mac OS X 14_7) AppleWebKit/605.1.15 Version/18.1 Safari/605.1.15', 'apple'],
    ['Mozilla/5.0 (X11; CrOS x86_64 14541.0.0) AppleWebKit/537.36 Chrome/131.0 Safari/537.36', 'unknown'],
    ['', 'unknown'],
  ];
  for (const [ua, expected] of cases) {
    assert.strictEqual(site.detectPlatform('', ua), expected, ua);
  }
});

test('client hints win over the user agent', () => {
  assert.strictEqual(site.detectPlatform('Android', 'Mozilla/5.0 (X11; Linux x86_64)'), 'android');
  assert.strictEqual(site.detectPlatform('Linux', 'Mozilla/5.0 (X11; Linux x86_64)'), 'linux');
  assert.strictEqual(site.detectPlatform('macOS', ''), 'apple');
  assert.strictEqual(site.detectPlatform('Chrome OS', 'Mozilla/5.0 (X11; CrOS x86_64)'), 'unknown');
});

test('offers stable once there is one', () => {
  const beta = { version: '2.0.0-beta.22' };
  const stable = { version: '2.0.0' };
  assert.strictEqual(site.pickRelease({ beta }), beta);
  assert.strictEqual(site.pickRelease({ beta, stable }), stable);
  assert.strictEqual(site.pickRelease({}), null);
  assert.strictEqual(site.pickRelease(null), null);
  assert.strictEqual(site.pickRelease({ beta: { build: 3 } }), null);
});

test('formats sizes and dates', () => {
  assert.strictEqual(site.formatSize(28897151), '28.9\u00a0MB');
  assert.strictEqual(site.formatSize(undefined), '');
  assert.strictEqual(site.formatDate('2026-11-18'), 'Nov 18, 2026');
  assert.strictEqual(site.formatDate('soon'), '');
  assert.ok(site.isBeta('2.0.0-beta.22'));
  assert.ok(!site.isBeta('2.0.0'));
});
