// Makes a signed game update in ../updates (or the given folder). Commit and push that folder to send it to the phone.
import {readFileSync, writeFileSync, mkdirSync, existsSync} from 'node:fs';
import {createHash, createPrivateKey, sign} from 'node:crypto';
import {homedir} from 'node:os';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
const out = process.argv[2] || fileURLToPath(new URL('../updates', import.meta.url)), SHELL = 1; // SHELL: lowest app version (Game.SHELL) this page works with
const src = process.argv[3] || new URL('../concept/drill.html', import.meta.url);
const html = readFileSync(src), v = html.toString().match(/const VER='([\d.]+)'/)[1];
const sha256 = createHash('sha256').update(html).digest('hex');
const key = createPrivateKey(readFileSync(join(homedir(), '.underfall-keys', 'update-private.pem')));
const sig = sign('sha256', Buffer.from(`underfall\n${v}\n${sha256}\n${SHELL}`), key).toString('base64');
mkdirSync(out, {recursive: true});
writeFileSync(join(out, `game-${v}.html`), html);
// Fourth argument: a new app file. Without one, the app named in the last release stays.
const old = join(out, 'latest.json'), apk = process.argv[4];
let app = existsSync(old) ? JSON.parse(readFileSync(old)).app : undefined;
if (apk) {
  const g = readFileSync(new URL('app/build.gradle.kts', import.meta.url), 'utf8'), file = readFileSync(apk);
  const code = +(process.env.APP_CODE || g.match(/APP_CODE"\) \?: "(\d+)"/)[1]), name = process.env.APP_NAME || g.match(/APP_NAME"\) \?: "([\d.]+)"/)[1];
  const sha = createHash('sha256').update(file).digest('hex');
  app = {code, name, sha256: sha, sig: sign('sha256', Buffer.from(`underfall-app\n${code}\n${name}\n${sha}`), key).toString('base64')};
  writeFileSync(join(out, `underfall-${name}.apk`), file);
}
writeFileSync(old, JSON.stringify({v, sha256, shell: SHELL, sig, app}));
console.log(`update ${v} written to ${out}`);
