import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { chromium, firefox, webkit, devices } from 'playwright';

const root = process.cwd();
const browserName = process.env.ACADEX_BROWSER || 'chromium';
const deviceName = process.env.ACADEX_DEVICE || 'desktop';
const browserType = ({ chromium, firefox, webkit })[browserName];
if (!browserType) throw new Error('Unknown browser engine: ' + browserName);

const mime = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.webmanifest': 'application/manifest+json; charset=utf-8',
  '.svg': 'image/svg+xml'
};

const server = http.createServer((req, res) => {
  const url = new URL(req.url || '/', 'http://127.0.0.1');
  let pathname = decodeURIComponent(url.pathname);
  if (pathname === '/') pathname = '/index.html';
  const file = path.resolve(root, '.' + pathname);
  if (!file.startsWith(root + path.sep) && file !== path.join(root, 'index.html')) {
    res.writeHead(403); res.end('Forbidden'); return;
  }
  if (!fs.existsSync(file) || !fs.statSync(file).isFile()) {
    res.writeHead(404); res.end('Not found: ' + pathname); return;
  }
  res.writeHead(200, { 'content-type': mime[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);
});

await new Promise(resolve => server.listen(4173, '127.0.0.1', resolve));
let browser;
const failures = [];
try {
  browser = await browserType.launch({ headless: true });
  const contextOptions = deviceName === 'iphone'
    ? devices['iPhone 13']
    : deviceName === 'android'
      ? devices['Pixel 7']
      : { viewport: { width: 1365, height: 900 } };
  const context = await browser.newContext({ ...contextOptions, serviceWorkers: 'block' });
  const page = await context.newPage();
  page.on('pageerror', error => failures.push('Page error: ' + error.message));
  page.on('console', message => {
    if (message.type() === 'error' && !/Failed to load resource|net::ERR_|supabase.*network/i.test(message.text())) {
      failures.push('Console error: ' + message.text());
    }
  });

  const home = await page.goto('http://127.0.0.1:4173/', { waitUntil: 'domcontentloaded', timeout: 60000 });
  if (!home || home.status() !== 200) failures.push('Home route did not return HTTP 200.');
  if (!(await page.title()).includes('ACADEX')) failures.push('Home page title is missing ACADEX.');
  if (!(await page.locator('#adminNavLink').count())) failures.push('Admin navigation link is missing.');
  if (!(await page.locator('#adminAccountLink').count())) failures.push('Admin account shortcut is missing.');
  if (!(await page.locator('footer a[href="./privacy.html"]').count())) failures.push('Privacy route link is missing.');
  if (!(await page.locator('footer a[href="./terms.html"]').count())) failures.push('Terms route link is missing.');

  for (const route of ['/admin.html', '/privacy.html', '/terms.html']) {
    const response = await page.request.get('http://127.0.0.1:4173' + route);
    if (response.status() !== 200) failures.push(route + ' returned HTTP ' + response.status());
  }

  await page.goto('http://127.0.0.1:4173/admin.html', { waitUntil: 'domcontentloaded', timeout: 60000 });
  if (!(await page.title()).includes('Administration')) failures.push('Admin page title is incorrect.');
  if (!(await page.locator('#adminAccessGate').count())) failures.push('Admin access gate is missing.');
  if (!(await page.locator('body.admin-locked').count())) failures.push('Admin page did not remain locked for an unauthenticated visitor.');

  const viewport = await page.evaluate(() => ({
    width: document.documentElement.clientWidth,
    scrollWidth: document.documentElement.scrollWidth
  }));
  if (viewport.scrollWidth > viewport.width + 2) failures.push('Horizontal overflow detected: ' + JSON.stringify(viewport));

  await context.close();
} finally {
  if (browser) await browser.close();
  await new Promise(resolve => server.close(resolve));
}
if (failures.length) {
  console.error(failures.join('\n'));
  process.exit(1);
}
console.log('ACADEX smoke tests passed:', { browser: browserName, device: deviceName });
