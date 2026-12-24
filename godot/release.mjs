// Makes a signed Godot update. Commit and push the output folder to send it to the phone.
//   node godot/release.mjs <folder>          a game update (small pack)
//   node godot/release.mjs <folder> --app    a new APK as well (needed for engine, permission, project setting or new class changes)
// Raise VER and NEWS in scripts/data.gd first. For --app also raise APP_CODE in scripts/boot.gd and version/code in export_presets.cfg.
import {readFileSync, writeFileSync, mkdirSync, existsSync, readdirSync} from 'node:fs';
import {createHash, createPrivateKey, sign} from 'node:crypto';
import {execFileSync} from 'node:child_process';
import {homedir} from 'node:os';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const here = fileURLToPath(new URL('.', import.meta.url)), read = f => readFileSync(join(here, f), 'utf8');
const out = resolve(process.argv[2] || ''), withApp = process.argv.includes('--app');
if (!process.argv[2]) throw new Error('Say which folder to write to');
const godot = process.env.GODOT || `${homedir()}/godot-4.8/Godot_v4.8-stable_win64_console.exe`;
const debugKey = `${homedir()}/godot-4.8/editor_data/keystores/debug.keystore`; // the test package's Android signing key
const env = {...process.env, GODOT_ANDROID_KEYSTORE_RELEASE_PATH: debugKey, GODOT_ANDROID_KEYSTORE_RELEASE_USER: 'androiddebugkey', GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD: 'android'};

const data = read('scripts/data.gd'), v = data.match(/const VER := "([\d.]+)"/)[1];
const news = JSON.parse(data.match(/const NEWS := (\[.*\])/)[1]);
const shell = +read('scripts/boot.gd').match(/const SHELL := (\d+)/)[1], code = +read('scripts/boot.gd').match(/const APP_CODE := (\d+)/)[1];
// a pack cannot add or rename a class: the installed app only reads that list when it was built
const classes = readdirSync(join(here, 'scripts')).filter(f => f.endsWith('.gd')).map(f => read('scripts/' + f).match(/^class_name (\w+)/m)?.[1]).filter(Boolean).sort().join(' ');

mkdirSync(out, {recursive: true});
const old = join(out, 'godot.json');
let app = existsSync(old) ? JSON.parse(readFileSync(old)).app : undefined;
if (!withApp && !app) throw new Error('The first release needs --app');
if (!withApp && app.classes !== classes) throw new Error(`Classes changed (${app.classes} -> ${classes}): release with --app`);

const run = (...a) => {
  const log = execFileSync(godot, ['--headless', '--path', here, ...a], {env, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe']});
  if (/SCRIPT ERROR/.test(log)) throw new Error(log);
};
const sha = f => createHash('sha256').update(readFileSync(f)).digest('hex');
const key = createPrivateKey(readFileSync(join(homedir(), '.underfall-keys', 'update-private.pem')));
const signed = text => sign('sha256', Buffer.from(text), key).toString('base64');

const pck = join(out, `godot-${v}.pck`);
run('--import');
run('--export-pack', 'Android test', pck);
if (withApp) {
  if (code !== +read('export_presets.cfg').match(/version\/code=(\d+)/)[1]) throw new Error('APP_CODE and version/code differ');
  if (v !== read('project.godot').match(/config\/version="([\d.]+)"/)[1]) throw new Error('project.godot config/version must be ' + v);
  const apk = join(out, `underfall-godot-${v}.apk`);
  run('--export-release', 'Android test', apk);
  const h = sha(apk);
  app = {code, name: v, sha256: h, sig: signed(`underfall-godot-app\n${code}\n${v}\n${h}`), classes};
}
const h = sha(pck);
writeFileSync(old, JSON.stringify({v, sha256: h, shell, news, sig: signed(`underfall-godot\n${v}\n${h}\n${shell}\n${news.join('\n')}`), app}));
console.log(`godot ${v}${withApp ? ' with app ' + code : ''} written to ${out}`);
