import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { chromium, firefox, webkit } from 'playwright';

const root = process.cwd();
const mime = { '.html':'text/html; charset=utf-8', '.js':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8', '.json':'application/json; charset=utf-8', '.webmanifest':'application/manifest+json; charset=utf-8', '.svg':'image/svg+xml' };
const server = http.createServer((req, res) => {
  const pathname = decodeURIComponent(new URL(req.url, 'http://127.0.0.1').pathname);
  const relative = pathname.replace(/^\\/ACADEX\\/?/, '').replace(/^\\/+/, '') || 'index.html';
  const file = path.resolve(root, relative);
  if (!file.startsWith(root + path.sep) && file !== path.join(root, 'index.html')) {
    res.writeHead(403); return res.end('Forbidden');
  }
  let target = file;
  if (fs.existsSync(target) && fs.statSync(target).isDirectory()) target = path.join(target, 'index.html');
  if (!fs.existsSync(target) || !fs.statSync(target).isFile()) {
    res.writeHead(404); return res.end('Not found');
  }
  res.writeHead(200, { 'Content-Type': mime[path.extname(target)] || 'application/octet-stream', 'Cache-Control':'no-store' });
  fs.createReadStream(target).pipe(res);
});

const browserName = process.env.ACADEX_BROWSER || 'chromium';
const browserType = ({ chromium, firefox, webkit })[browserName];
assert.ok(browserType, 'Unsupported browser: ' + browserName);
const device = process.env.ACADEX_DEVICE || 'desktop';
const viewport = device === 'android' ? { width: 393, height: 873 } : device === 'iphone' ? { width: 390, height: 844 } : { width: 1365, height: 900 };
let browser;
try {
  await new Promise(resolve => server.listen(4173, '127.0.0.1', resolve));
  browser = await browserType.launch({ headless: true });
  const context = await browser.newContext({
    viewport,
    isMobile: device !== 'desktop',
    hasTouch: device !== 'desktop',
    deviceScaleFactor: device === 'desktop' ? 1 : 2
  });
  const page = await context.newPage();
  const pageErrors = [];
  page.on('pageerror', error => pageErrors.push(error.message));

  const base = 'http://127.0.0.1:4173/ACADEX';
  const response = await page.goto(base + '/', { waitUntil: 'domcontentloaded' });
  assert.equal(response.status(), 200, 'ACADEX homepage must return HTTP 200');
  await page.waitForSelector('#moduleGrid .module-card', { timeout: 15000 });
  assert.equal(await page.title(), 'ACADEX', 'Project root must display the ACADEX homepage, not Terms');
  assert.equal(await page.locator('#moduleGrid .module-card').count(), 10, 'All ten module cards must be present');
  assert.ok(await page.getByRole('heading', { name: /Your campus life/i }).count(), 'Homepage hero heading must be visible');

  await page.locator('[data-auth="login"]').first().click();
  assert.equal(await page.locator('#authModal').isVisible(), true, 'Login button must open the authentication modal');
  assert.equal(await page.locator('#signupFields').isVisible(), false, 'Login mode must hide signup-only fields');
  assert.equal(await page.locator('#email').isVisible(), true, 'Login email field must be visible');
  await page.locator('#authModal [data-close]').click();

  await page.locator('[data-auth="signup"]').first().click();
  assert.equal(await page.locator('#authModal').isVisible(), true, 'Join button must open the authentication modal');
  assert.equal(await page.locator('#signupFields').isVisible(), true, 'Signup mode must show profile fields');
  await page.locator('#authModal [data-close]').click();

  const css = await page.request.get(base + '/styles.css');
  const app = await page.request.get(base + '/app.js');
  const config = await page.request.get(base + '/config.js');
  assert.equal(css.status(), 200, 'Main stylesheet must load');
  assert.equal(app.status(), 200, 'Application script must load');
  assert.equal(config.status(), 200, 'Runtime config script must load');

  const terms = await page.request.get(base + '/terms.html');
  assert.equal(terms.status(), 200, 'Terms page must remain directly accessible');
  assert.match(await terms.text(), /Terms of/);

  const termsHtml = await terms.text();
  await page.route('**/ACADEX/', route => route.fulfill({ status: 200, contentType: 'text/html', body: termsHtml }));
  await page.goto(base + '/', { waitUntil: 'domcontentloaded' });
  await page.waitForURL(/index\\.html\\?home=1/, { timeout: 5000 });
  assert.equal(await page.title(), 'ACADEX', 'Terms fallback guard must redirect to the real homepage');
  await page.unroute('**/ACADEX/');

  const privacy = await page.request.get(base + '/privacy.html');
  assert.equal(privacy.status(), 200, 'Privacy page must be reachable');

  const adminPage = await context.newPage();
  const adminPageErrors = [];
  adminPage.on('pageerror', error => adminPageErrors.push(error.message));
  const adminResponse = await adminPage.goto(base + '/admin.html', { waitUntil: 'domcontentloaded' });
  assert.equal(adminResponse.status(), 200, 'Admin page must be reachable');
  assert.equal(await adminPage.title(), 'ACADEX | Administration', 'Admin route must render the standalone administration page');
  assert.equal(new URL(adminPage.url()).pathname.endsWith('/admin.html'), true, 'Admin route must not redirect to the homepage');
  assert.equal(await adminPage.locator('.admin-main').count(), 1, 'Admin control centre markup must be present');
  assert.equal(await adminPage.locator('#adminAccessGate').count(), 1, 'Admin access gate must be present');
  assert.deepEqual(adminPageErrors, [], 'Admin browser runtime errors: ' + adminPageErrors.join('; '));
  await adminPage.close();

  await page.goto(base + '/index.html?home=1', { waitUntil: 'domcontentloaded' });
  const adminLink = device === 'desktop' ? '#adminNavLink' : '#adminMobileLink';
  await page.locator(adminLink).evaluate(element => {
    element.hidden = false;
    element.classList.remove('hidden');
  });
  assert.equal(await page.locator(adminLink).isVisible(), true, 'Admin navigation test fixture must be explicitly revealed');
  await page.locator(adminLink).click();
  await page.waitForURL(url => url.pathname.endsWith('/admin.html'), { timeout: 5000 });
  assert.equal(await page.title(), 'ACADEX | Administration', 'Homepage Admin link must navigate to the Admin Control Centre');

  assert.deepEqual(pageErrors, [], 'Homepage browser runtime errors: ' + pageErrors.join('; '));

  console.log('ACADEX smoke tests passed: ' + browserName + '/' + device + '; homepage, ten modules, assets, legal routes, and Terms fallback guard verified.');
  await context.close();
} finally {
  if (browser) await browser.close();
  await new Promise(resolve => server.close(resolve));
}
