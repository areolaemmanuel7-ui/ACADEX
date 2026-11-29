const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');

const root = process.cwd();
const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');
const exists = (p) => fs.existsSync(path.join(root, p));
const failures = [];
const check = (name, fn) => {
  try { fn(); console.log('PASS', name); }
  catch (error) { failures.push({ name, message: error.message }); console.error('FAIL', name, error.message); }
};

const html = read('index.html');
const sw = read('sw.js');
const registry = read('modules/registry.js');
const expected = ['opportunities','library','marketplace','events','talent','promotions','profiles','elections','connect','rewards'];

check('JavaScript syntax across application files', () => {
  const files = [];
  const walk = (dir) => {
    for (const item of fs.readdirSync(path.join(root, dir), { withFileTypes: true })) {
      const rel = path.posix.join(dir, item.name);
      if (item.isDirectory()) walk(rel);
      else if (item.isFile() && rel.endsWith('.js')) files.push(rel);
    }
  };
  for (const file of fs.readdirSync(root)) {
    if (file.endsWith('.js')) files.push(file);
    else if (fs.statSync(path.join(root, file)).isDirectory() && ['modules','core','styles'].includes(file)) walk(file);
  }
  for (const file of files) new vm.Script(read(file), { filename: file });
});

check('HTML local script and stylesheet references exist', () => {
  const refs = [...html.matchAll(/(?:src|href)=["']([^"']+)["']/g)].map(m => m[1]);
  for (const ref of refs) {
    if (/^(https?:|mailto:|#|data:|javascript:)/i.test(ref)) continue;
    const clean = decodeURIComponent(ref.split(/[?#]/)[0]);
    if (!clean || clean.endsWith('/')) continue;
    assert.ok(exists(clean), 'Missing local asset: ' + ref);
  }
});

check('All ten modules register exactly once and have a user-facing experience', () => {
  assert.match(registry, /ACADEX_MODULES/);
  for (const key of expected) {
    const source = read('modules/' + key + '/index.js');
    assert.equal((source.match(/ACADEX_MODULES\.register\(/g) || []).length, 1, key + ' must register once');
    assert.ok(source.includes("key:'" + key + "'"), key + ' registration key missing');
    assert.match(source, /experience:/, key + ' experience metadata missing');
  }
});

check('Shared core and profile services load before the app and expose stable contracts', () => {
  const ordered = ['modules/admin/access.js','modules/core.js','modules/registry.js','modules/profiles/profile-service.js','modules/profiles/view.js','modules/profiles/index.js','modules/connect/private-chat.js','app.js'];
  let last = -1;
  for (const item of ordered) {
    const next = html.indexOf(item);
    assert.ok(next > last, 'Shared service load order incorrect at ' + item);
    last = next;
  }
  const sandbox = { window: {}, console, CustomEvent: class CustomEvent { constructor(type, options) { this.type = type; this.detail = options?.detail; } } };
  vm.runInNewContext(read('modules/core.js'), sandbox);
  vm.runInNewContext(read('modules/profiles/profile-service.js'), sandbox);
  const core = sandbox.window.ACADEX_CORE;
  const profile = sandbox.window.ACADEX_PROFILE_SERVICE;
  assert.equal(core.ready(), false);
  assert.equal(profile.complete({full_name:'A Student',username:'student_1',university:'U',faculty:'F',department:'D',course_of_study:'C',academic_level:'300 Level'}), true);
  assert.ok(profile.missing({}).length >= 7);
  assert.equal(profile.normalizeUsername('@Student_1'), 'student_1');
  core.bind({getDb:()=>({}),getUser:()=>({id:'test'})});
  assert.equal(core.ready(), true);
  assert.equal(core.user.id, 'test');
});

check('HTML loads registry, modules, chat helper, then application core', () => {
  const order = ['modules/registry.js', ...expected.map(k => 'modules/' + k + '/index.js'), 'modules/connect/private-chat.js', 'app.js'];
  let last = -1;
  for (const item of order) {
    const next = html.indexOf(item);
    assert.ok(next > last, 'Script load order incorrect at ' + item);
    last = next;
  }
});

check('Service-worker precache contains every local script and stylesheet with matching URL version', () => {
  const refs = [...html.matchAll(/(?:src|href)=["']([^"']+\.(?:js|css)(?:\?[^"']*)?)["']/g)].map(m => m[1]).filter(x => !/^https?:/i.test(x));
  for (const ref of refs) assert.ok(sw.includes("'" + './' + ref.replace(/^\.\//, '') + "'") || sw.includes("'" + ref + "'"), 'Not precached with matching URL: ' + ref);
});

check('No accidental literal newline escape remains in module grid', () => {
  assert.ok(!html.includes(String.fromCharCode(92) + 'n<button class="module-card"'), 'Literal escaped newline leaked into rendered HTML');
});

check('Manifest and service-worker cache definition are valid', () => {
  JSON.parse(read('manifest.webmanifest'));
  assert.match(sw, /const CACHE=['"][^'"]+['"]/);
  assert.match(sw, /self\.addEventListener\(['"]install['"]/);
});

if (failures.length) {
  console.error('\n' + failures.length + ' validation check(s) failed.');
  process.exitCode = 1;
} else {
  console.log('\nAll ACADEX repository checks passed.');
}
