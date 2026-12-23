// Hardened static server for GreyOut Website + Auth Portal + Flutter Web App
// Run: node server.js

const http = require('http');
const os = require('os');
const fs = require('fs');
const path = require('path');

const PORT = process.env.PORT || 8080;
const ROOT = path.resolve(__dirname);
const MAX_URL_LENGTH = 2048;

// Strict Content-Security-Policy allowing GreyOut site, Auth Portal, and Flutter WebApp (CanvasKit/WASM + Firebase)
const CSP_POLICY = [
  "default-src 'self'",
  "script-src 'self' 'unsafe-inline' 'unsafe-eval' 'wasm-unsafe-eval' https://www.gstatic.com https://apis.google.com https://accounts.google.com",
  "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com",
  "font-src 'self' data: https://fonts.gstatic.com",
  "img-src 'self' data: blob: https://res.cloudinary.com https://lh3.googleusercontent.com https://*.giphy.com https://www.gstatic.com https://firebasestorage.googleapis.com",
  "media-src 'self' data: blob: https://res.cloudinary.com https://firebasestorage.googleapis.com",
  "connect-src 'self' https://*.firebaseio.com wss://*.firebaseio.com https://*.firebasedatabase.app wss://*.firebasedatabase.app https://identitytoolkit.googleapis.com https://securetoken.googleapis.com https://www.googleapis.com https://firebase.googleapis.com https://firebaseremoteconfig.googleapis.com https://firebasestorage.googleapis.com https://api.cloudinary.com https://greyout-notifications.onrender.com https://www.gstatic.com https://fonts.gstatic.com",
  "frame-src 'self' https://*.firebaseapp.com https://accounts.google.com",
  "object-src 'none'",
  "base-uri 'self'",
  "form-action 'self'",
  "frame-ancestors 'self'",
].join('; ');

const BASE_SECURITY_HEADERS = {
  'Content-Security-Policy': CSP_POLICY,
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'SAMEORIGIN',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=(), payment=(), usb=()',
  'Cross-Origin-Opener-Policy': 'same-origin-allow-popups',
  'Cross-Origin-Resource-Policy': 'same-origin',
  'X-Permitted-Cross-Domain-Policies': 'none',
  'X-DNS-Prefetch-Control': 'off',
};

function buildHeaders(req, extra = {}) {
  const headers = { ...BASE_SECURITY_HEADERS, ...extra };
  if (req.headers['x-forwarded-proto'] === 'https') {
    headers['Strict-Transport-Security'] = 'max-age=31536000; includeSubDomains';
  }
  return headers;
}

// Sliding-window rate limiter with bounded map & periodic expired-entry pruning
const WINDOW_MS = 60 * 1000;
const GENERAL_LIMIT = Number(process.env.RATE_LIMIT_PER_MIN || 180);
const HEAVY_LIMIT = Number(process.env.HEAVY_RATE_LIMIT_PER_MIN || 20);
const MAX_TRACKED_IPS = 10000;

const ipHits = new Map();
const heavyHits = new Map();

function pruneExpired(map, now) {
  for (const [k, v] of map.entries()) {
    if (now - v.ts > WINDOW_MS) {
      map.delete(k);
    }
  }
  // If still oversized (e.g. distributed flood), evict oldest entry instead of wiping all active bans
  while (map.size >= MAX_TRACKED_IPS) {
    const oldestKey = map.keys().next().value;
    if (oldestKey === undefined) break;
    map.delete(oldestKey);
  }
}

function checkRateLimit(map, key, limit) {
  const now = Date.now();
  const entry = map.get(key);
  if (!entry || now - entry.ts > WINDOW_MS) {
    if (map.size >= MAX_TRACKED_IPS) {
      pruneExpired(map, now);
    }
    map.set(key, { count: 1, ts: now });
    return { limited: false, retryAfterSec: 0 };
  }
  entry.count += 1;
  if (entry.count > limit) {
    const retryAfterSec = Math.max(1, Math.ceil((WINDOW_MS - (now - entry.ts)) / 1000));
    return { limited: true, retryAfterSec };
  }
  return { limited: false, retryAfterSec: 0 };
}

setInterval(() => {
  const now = Date.now();
  pruneExpired(ipHits, now);
  pruneExpired(heavyHits, now);
}, WINDOW_MS).unref();

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.mp3': 'audio/mpeg',
  '.mpeg': 'audio/mpeg',
  '.wav': 'audio/wav',
  '.xml': 'application/xml; charset=utf-8',
  '.txt': 'text/plain; charset=utf-8',
  '.apk': 'application/vnd.android.package-archive',
};

const BLOCKED_EXTENSIONS = new Set([
  '.bat', '.command', '.sh', '.md', '.env', '.map', '.bak', '.old', '.log', '.yaml', '.yml',
]);
const BLOCKED_BASENAMES = new Set([
  'server.js', 'package.json', 'package-lock.json', 'shorebird.yaml',
]);
const HEAVY_EXTENSIONS = new Set(['.apk', '.wasm']);

const server = http.createServer((req, res) => {
  // 1. Restrict HTTP methods to GET / HEAD
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405, buildHeaders(req, {
      'Content-Type': 'text/plain; charset=utf-8',
      'Allow': 'GET, HEAD',
    }));
    res.end('Method Not Allowed');
    return;
  }

  // 2. Enforce max URL length
  const rawUrl = req.url || '/';
  if (rawUrl.length > MAX_URL_LENGTH) {
    res.writeHead(414, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    res.end('URI Too Long');
    return;
  }

  // 3. Rate limiting (per socket IP)
  const clientIp = req.socket?.remoteAddress || 'unknown';
  const genLimit = checkRateLimit(ipHits, clientIp, GENERAL_LIMIT);
  if (genLimit.limited) {
    res.writeHead(429, buildHeaders(req, {
      'Content-Type': 'text/plain; charset=utf-8',
      'Retry-After': String(genLimit.retryAfterSec),
    }));
    res.end('Too Many Requests');
    return;
  }

  // 4. Decode & normalize path safely
  let urlPath = '/';
  try {
    urlPath = decodeURIComponent(rawUrl.split('?')[0]);
  } catch (_) {
    res.writeHead(400, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    res.end('Bad Request');
    return;
  }

  if (urlPath.includes('\0') || urlPath.includes('\\')) {
    res.writeHead(403, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    res.end('Forbidden');
    return;
  }

  const segments = urlPath.split('/').filter(Boolean);
  if (segments.some((s) => s === '..' || s === '.' || s.startsWith('.'))) {
    res.writeHead(403, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    res.end('Forbidden');
    return;
  }

  const relPath = urlPath === '/' ? 'index.html' : urlPath.replace(/^\/+/, '');
  const baseName = path.basename(relPath).toLowerCase();
  const extCheck = path.extname(baseName);

  // 5. Block dotfiles, server source, scripts, docs, configs, and source maps
  if (
    baseName.startsWith('.') ||
    BLOCKED_BASENAMES.has(baseName) ||
    BLOCKED_EXTENSIONS.has(extCheck)
  ) {
    res.writeHead(403, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    res.end('Forbidden');
    return;
  }

  // 6. Strict path containment check
  let filePath = path.resolve(ROOT, relPath);
  if (filePath !== ROOT && !filePath.startsWith(ROOT + path.sep)) {
    res.writeHead(403, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    res.end('Forbidden');
    return;
  }

  if (fs.existsSync(filePath) && fs.statSync(filePath).isDirectory()) {
    if (!urlPath.endsWith('/')) {
      res.writeHead(301, buildHeaders(req, { Location: `${urlPath}/` }));
      res.end();
      return;
    }
    filePath = path.join(filePath, 'index.html');
  } else if (!fs.existsSync(filePath) && relPath.startsWith('webapp') && !extCheck) {
    // Only fall back to SPA index.html for extensionless client routes
    filePath = path.join(ROOT, 'webapp', 'index.html');
  }

  if (!fs.existsSync(filePath) || !fs.statSync(filePath).isFile()) {
    res.writeHead(404, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    res.end('404 Not Found');
    return;
  }

  const ext = path.extname(filePath).toLowerCase();
  const finalBase = path.basename(filePath).toLowerCase();

  // 7. Apply stricter rate limit on heavy downloads (.apk, .wasm, offline bundle)
  if (HEAVY_EXTENSIONS.has(ext) || finalBase === 'greyout_website_offline.html') {
    const heavyRes = checkRateLimit(heavyHits, clientIp, HEAVY_LIMIT);
    if (heavyRes.limited) {
      res.writeHead(429, buildHeaders(req, {
        'Content-Type': 'text/plain; charset=utf-8',
        'Retry-After': String(heavyRes.retryAfterSec),
      }));
      res.end('Too Many Requests');
      return;
    }
  }

  const contentType = MIME_TYPES[ext] || 'application/octet-stream';
  const cacheControl =
    ext === '.html' ? 'no-store, max-age=0' : 'public, max-age=3600';

  res.writeHead(200, buildHeaders(req, {
    'Content-Type': contentType,
    'Cache-Control': cacheControl,
  }));

  if (req.method === 'HEAD') {
    res.end();
    return;
  }

  const stream = fs.createReadStream(filePath);
  stream.on('error', () => {
    if (!res.headersSent) {
      res.writeHead(500, buildHeaders(req, { 'Content-Type': 'text/plain; charset=utf-8' }));
    }
    res.end();
  });
  stream.pipe(res);
});

// Slowloris / connection exhaustion protections
server.requestTimeout = 15000;
server.headersTimeout = 10000;
server.keepAliveTimeout = 5000;

if (require.main === module) {
  server.listen(PORT, '0.0.0.0', () => {
    console.log(`⚡ GreyOut Website + WebApp running at:`);
    console.log(`   Localhost : http://localhost:${PORT}/`);
    const nets = os.networkInterfaces();
    for (const list of Object.values(nets)) {
      for (const net of list || []) {
        if (net.family === 'IPv4' && !net.internal) {
          console.log(`   Phone/LAN : http://${net.address}:${PORT}/`);
        }
      }
    }
    console.log(`🔐 Auth Portal: http://localhost:${PORT}/auth.html`);
    console.log(`📱 Live WebApp: http://localhost:${PORT}/webapp/`);
  });
}

module.exports = { server };
