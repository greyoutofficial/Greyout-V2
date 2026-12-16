import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { server } = require('../../greyout_website/server.js');

let baseUrl = '';
let port = 0;

function rawGet(rawPath) {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, path: rawPath, method: 'GET' }, (res) => {
      res.resume();
      res.on('end', () => resolve(res.statusCode));
    });
    req.on('error', reject);
    req.end();
  });
}

test.before(async () => {
  await new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      port = addr.port;
      baseUrl = `http://127.0.0.1:${port}`;
      resolve();
    });
  });
});

test.after(async () => {
  await new Promise((resolve) => server.close(resolve));
});

test('1. Rejects non-GET/HEAD methods with 405', async () => {
  for (const method of ['POST', 'PUT', 'DELETE']) {
    const res = await fetch(`${baseUrl}/`, { method });
    assert.equal(res.status, 405);
    assert.equal(res.headers.get('allow'), 'GET, HEAD');
  }
});

test('2. Blocks path traversal, dotfiles, configs, scripts, and source maps', async () => {
  const blocked = [
    '/%2e%2e/database.rules.json',
    '/../package.json',
    '/.env',
    '/server.js',
    '/START_GREYOUT_WEBSITE.bat',
    '/README.md',
    '/webapp/assets/shorebird.yaml',
    '/webapp/main.dart.js.map',
  ];
  for (const p of blocked) {
    const status = await rawGet(p);
    assert.equal(status, 403, `Expected 403 for ${p}, got ${status}`);
  }
});

test('3. Rejects oversized URLs with 414', async () => {
  const longPath = '/' + 'a'.repeat(2100);
  const res = await fetch(`${baseUrl}${longPath}`);
  assert.equal(res.status, 414);
});

test('4. Missing file extensions under /webapp/ return 404 instead of SPA fallback', async () => {
  const res = await fetch(`${baseUrl}/webapp/wp-login.php`);
  assert.equal(res.status, 404);
});

test('5. Security headers & Cache-Control are present on responses', async () => {
  const res = await fetch(`${baseUrl}/auth.html`);
  assert.equal(res.status, 200);
  assert.ok(res.headers.get('content-security-policy')?.includes("object-src 'none'"));
  assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
  assert.equal(res.headers.get('x-frame-options'), 'SAMEORIGIN');
  assert.equal(res.headers.get('cross-origin-resource-policy'), 'same-origin');
  assert.equal(res.headers.get('referrer-policy'), 'strict-origin-when-cross-origin');
  assert.equal(res.headers.get('cache-control'), 'no-store, max-age=0');
});

test('6. Enforces rate limiting with 429 and Retry-After', async () => {
  let saw429 = false;
  let retryAfter = null;
  for (let i = 0; i < 200; i++) {
    const res = await fetch(`${baseUrl}/robots.txt`);
    if (res.status === 429) {
      saw429 = true;
      retryAfter = res.headers.get('retry-after');
      break;
    }
  }
  assert.equal(saw429, true, 'Expected rate limiter to return 429');
  assert.ok(Number(retryAfter) >= 1, 'Expected valid Retry-After header');
});
