import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { chromium, firefox, webkit, devices } from 'playwright';

const root = process.cwd();
const browserName = process.env.ACADEX_BROWSER || 'chromium';
const deviceName = process.env.ACADEX_DEVICE || 'desktop';
const engines = { chromium, firefox, webkit };
if (!engines[browserName]) throw new Error('Unsupported browser: ' + browserName);

const types = { '.html':'text/html; charset=utf-8', '.js':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8', '.json':'application/json; charset=utf-8', '.webmanifest':'application/manifest+json; charset=utf-8', '.svg':'image/svg+xml' };
const server = http.createServer((req, res) => {
  let pathname;
  try { pathname = decodeURIComponent(new URL(req.url, 'http://127.0.0.1').pathname); }
  catch { res.writeHead(400).end('Bad request'); return; }
  const relative = pathname === '/' ? 'index.html' : pathname.replace(/^\/+/, '');
  const target = path.resolve(root, relative);
  if (!target.startsWith(root + path.sep) && target !== path.join(root, 'index.html')) { res.writeHead(403).end('Forbidden'); return; }
  let file = target;
  try { if (fs.statSync(file).isDirectory()) file = path.join(file, 'index.html'); }
  catch { res.writeHead(404).end('Not found'); return; }
  fs.readFile(file, (error, data) => {
    if (error) { res.writeHead(404).end('Not found'); return; }
    res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(data);
  });
});

const browser = await engines[browserName].launch({ headless: true });
let context;
try {
  const options = deviceName === 'iphone' ? { ...devices['iPhone 13'] } : deviceName === 'android' ? { ...devices['Pixel 7'] } : { viewport: { width: 1440, height: 900 } };
  delete options.defaultBrowserType;
  context = await browser.newContext({ ...options, serviceWorkers: 'block' });
  const page = await context.newPage();
  const pageErrors = [];
  const protectedApiRequests = [];
  page.on('pageerror', error => pageErrors.push(JSON.stringify({name:error.name,message:error.message,stack:error.stack,ownProperties:Object.getOwnPropertyNames(error),details:error.details,hint:error.hint,code:error.code})));
  page.on('request', request => { const url = request.url(); if (url.includes('/rest/v1/') && !url.includes('/rpc/get_acadex_user_count')) protectedApiRequests.push(url); });

  await new Promise(resolve => server.listen(4173, '127.0.0.1', resolve));
  const response = await page.goto('http://127.0.0.1:4173/', { waitUntil: 'domcontentloaded', timeout: 45000 });
  if (!response?.ok()) throw new Error('Landing page did not return HTTP 200.');
  await page.locator('#moduleGrid .module-card').first().waitFor({ state: 'visible', timeout: 45000 });
  await page.waitForFunction(() => document.querySelector('#userLabel')?.textContent === 'Guest' && /^\d/.test(document.querySelector('#liveUserCount')?.textContent || ''), { timeout: 45000 });
  const cards = page.locator('#moduleGrid .module-card');
  if (await cards.count() !== 10) throw new Error('Expected ten module cards; found ' + await cards.count());

  const moduleKeys = ['opportunities','library','marketplace','events','talent','promotions','profiles','elections','connect','rewards'];
  for (const key of moduleKeys) {
    await page.locator('#moduleGrid [data-module="' + key + '"]').click();
    await page.locator('#workspace').waitFor({ state: 'visible', timeout: 10000 });
    const heading = await page.locator('#moduleTitle').textContent();
    if (!heading?.trim()) throw new Error('Module title did not render for ' + key);
    await page.locator('#backHome').click();
    await page.locator('#ecosystem').waitFor({ state: 'visible', timeout: 10000 });
    if (new URL(page.url()).searchParams.has('module')) throw new Error('Back navigation left a module route in the URL: ' + page.url());
  }

  await page.locator('[data-auth="login"]').first().click();
  await page.locator('#authModal').waitFor({ state: 'visible', timeout: 10000 });
  const email = page.locator('#email');
  await email.focus();
  if (!(await email.evaluate(el => document.activeElement === el))) throw new Error('Login email field cannot receive focus.');
  if (await page.locator('#adminNavLink').isVisible()) throw new Error('Guest account can see the Admin navigation link.');
  const adminResponse = await page.goto('http://127.0.0.1:4173/admin.html', { waitUntil: 'domcontentloaded', timeout: 45000 });
  if (!adminResponse?.ok()) throw new Error('Admin route did not return HTTP 200.');
  await page.locator('#adminAccessGate').waitFor({ state: 'visible', timeout: 15000 });
  if (!(await page.locator('#adminAccessMessage').textContent()).includes('Sign in with an administrator account')) throw new Error('Admin route did not deny guest access clearly.');

  if (protectedApiRequests.length) throw new Error('Guest session attempted protected database access: ' + protectedApiRequests.join(' | '));
  if (pageErrors.length) throw new Error('Browser runtime errors:\\n' + pageErrors.join('\\n---\\n'));
  console.log('PASS ' + browserName + ' / ' + deviceName + ': landing page, ten module workspaces, back navigation and login form.');
} finally {
  if (context) await context.close();
  await browser.close();
  if (server.listening) await new Promise(resolve => server.close(resolve));
}
