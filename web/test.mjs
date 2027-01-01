// Plays the browser version in real Chrome and photographs it. node web/test.mjs <folder with the test build> <folder for pictures>
import { chromium } from 'playwright-core'; import http from 'http'; import fs from 'fs'; import path from 'path';
const [dir, out] = process.argv.slice(2), E = process.env, slow = !!E.SLOW, t0 = Date.now(); let bad = 0; fs.mkdirSync(out, { recursive: true });
const T = () => ((Date.now() - t0) / 1000).toFixed(0) + 's', W = (ms) => new Promise((r) => setTimeout(r, ms));
const say = (kind, t) => { console.log(T(), t); if (E.GITHUB_ACTIONS) console.log(`::${kind} title=Chrome on ${process.arch}::${t.replace(/\n/g, '%0A')}`); fs.appendFileSync(path.join(out, 'report.txt'), t + '\n'); if (kind === 'error') bad = 1; };
const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png' };
const srv = http.createServer((q, r) => { const f = path.join(dir, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html')); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream', 'Content-Length': fs.statSync(f).size }); fs.createReadStream(f).pipe(r); });
await new Promise((r) => srv.listen(8123, '127.0.0.1', r));
const flags = (E.CHROME_FLAGS || '--use-angle=metal --ignore-gpu-blocklist --enable-gpu').split(' ');
const b = await chromium.launch({ executablePath: E.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', args: ['--no-sandbox', '--autoplay-policy=no-user-gesture-required', ...flags] });
const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } }), log = [];
const open = async (args) => { const p = await ctx.newPage(); await p.addInitScript(() => { const raf = window.requestAnimationFrame.bind(window); window.cost = []; window.requestAnimationFrame = (f) => raf((t) => { const s = performance.now(); f(t); window.cost.push(performance.now() - s); }); }); p.setDefaultTimeout(slow ? 300000 : 120000); p.lines = []; p.on('console', (m) => { const s = m.text(); p.lines.push(s); if (!/GPU stall/.test(s)) log.push(s); if (/CONTEXT_LOST/.test(s)) p.torn = Date.now(); if (/SCRIPT ERROR|SHADER ERROR|^ERROR/.test(s) && !/at exit/.test(s) && !(Date.now() - p.torn < 30000)) say('error', s.slice(0, 300)); }); p.on('pageerror', (e) => say('error', 'Page error: ' + e.message.slice(0, 300))); p.on('crash', () => say('error', 'The tab crashed')); await p.goto('http://127.0.0.1:8123/' + (args ? '?args=' + encodeURIComponent(args) : '')); return p; };
const until = async (p, re, sec) => { for (let i = 0; i < sec * 4; i++) { const l = p.lines.find((s) => re.test(s)); if (l) return l; await W(250); } return ''; };
const pic = (p, n) => p.screenshot({ path: path.join(out, n + '.jpg'), type: 'jpeg', quality: 88 }).catch((e) => { if (!slow) throw e; say('warning', 'Too slow for a picture: ' + n); });
const fps = (p, sec) => p.evaluate((sec) => new Promise((r) => { const d = []; let last = performance.now(); const s = last, f = () => { const t = performance.now(); d.push(t - last); last = t; if (t - s < sec * 1000) requestAnimationFrame(f); else { d.sort((a, b) => a - b); const c = window.cost.slice(-d.length).sort((a, b) => a - b); r(`${(d.length / sec).toFixed(1)} frames a second, game code ${c[c.length >> 1].toFixed(0)} ms a frame, slowest 2% at ${(1000 / d[Math.floor(d.length * .98)]).toFixed(1)}`); } }; requestAnimationFrame(f); }), sec);
// 1. a plain visit
let p = await open(); say('notice', 'Draws with ' + await p.evaluate(() => { const g = document.createElement('canvas').getContext('webgl2'); if (!g) return 'no WebGL 2'; const e = g.getExtension('WEBGL_debug_renderer_info'); return g.getParameter(e ? e.UNMASKED_RENDERER_WEBGL : g.RENDERER) + ', S3TC ' + !!g.getExtension('WEBGL_compressed_texture_s3tc') + ', BPTC ' + !!g.getExtension('EXT_texture_compression_bptc'); }));
const first = await until(p, /^first picture/, slow ? 400 : 180); first ? say('notice', first) : say('error', 'No first picture');
if (first) {
	const tap = async (k, ms) => { await p.keyboard.down(k); await W(ms); await p.keyboard.up(k); }, click = async (x, y) => { await p.mouse.move(x, y); await W(400); await p.mouse.down(); await W(slow ? 1500 : 250); await p.mouse.up(); await W(slow ? 5000 : 1500); };
	await W(4000); await pic(p, '1-title'); await click(214, 466); await W(3000); await pic(p, '2-ranch'); say('notice', 'Standing in the yard: ' + await fps(p, 10));
	await tap('w', 6000); say('notice', 'Graphics calls: ' + await p.evaluate(() => new Promise((r) => { // which calls the page waits on
		const P = WebGL2RenderingContext.prototype, g = document.getElementById('canvas').getContext('webgl2'), T = {}, back = []; for (const k of Object.getOwnPropertyNames(P)) { const d = Object.getOwnPropertyDescriptor(P, k); if (typeof d.value !== 'function') continue; const own = Object.hasOwn(g, k), o = g[k]; back.push(() => { if (own) g[k] = o; else delete g[k]; }); g[k] = (...a) => { const s = performance.now(), v = o.apply(g, a), e = T[k] ??= [0, 0]; e[0]++; e[1] += performance.now() - s; return v; }; }
		window.cost.length = 0; setTimeout(() => { back.forEach((f) => f()); const n = window.cost.length || 1, L = Object.entries(T).sort((a, b) => b[1][1] - a[1][1]); r(`${(L.reduce((a, e) => a + e[1][0], 0) / n) | 0} a frame, ${(L.reduce((a, e) => a + e[1][1], 0) / n).toFixed(1)} of ${(window.cost.reduce((a, b) => a + b, 0) / n).toFixed(1)} ms. ` + L.slice(0, 6).map(([k, v]) => `${k} ${(v[0] / n) | 0}x ${(v[1] / n).toFixed(1)} ms`).join(', ')); }, 6000); })));
	say('notice', 'After a walk: ' + await fps(p, 6)); if (!slow) { await W(15000); say('notice', 'After 20 more seconds: ' + await fps(p, 8)); } await pic(p, '3-walk'); await p.keyboard.press('b', { delay: 300 }); await W(1500); await pic(p, '4-market'); await p.keyboard.press('b', { delay: 300 }); await W(1500);
	if (!await p.evaluate(() => !!document.pointerLockElement)) say('warning', 'The mouse was not held after closing the market'); await p.evaluate(() => document.exitPointerLock()); await W(slow ? 6000 : 2000); await pic(p, '5-settings'); await click(486, 533); await W(slow ? 15000 : 4000);
	p.lines.length = 0; await p.reload(); await until(p, /^first picture/, slow ? 400 : 180) || say('error', 'No picture after a reload'); await W(3000); await click(214, 466); await W(3000); await pic(p, '6-continued');
	const torn = log.filter((s) => /CONTEXT_LOST/.test(s)).length; if (torn) say('warning', 'The browser lost the graphics card by itself, ' + torn + ' times');
	if (!slow) { // the same on purpose: once the page reloads by itself, the second time it shows a button
		const lose = () => p.evaluate(() => { document.getElementById('canvas').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext(); });
		if (!torn) { p.lines.length = 0; await lose(); await until(p, /^first picture/, 180) ? say('notice', 'Opened again by itself after losing the graphics card') : say('error', 'Stayed black after losing the graphics card'); await W(3000); await pic(p, '7-recovered'); }
		await lose(); await W(1500); await pic(p, '8-lost'); await p.locator('button').isVisible() || say('error', 'No button after losing the graphics card again');
	}
}
await p.close();
// 2. set viewpoints, drawn by the same browser
for (const [name, args] of [['V', `shot=V tier=${E.TIER || 1}` + (E.VIEWS ? ' only=' + E.VIEWS : '')], ...(slow ? [] : [['Start', 'shot=0 tier=1 film=0'], ['ZJ', 'shot=ZJ tier=1'], ['C', 'shot=C tier=1'], ['Low', 'shot=V tier=0 only=yard,barn,herd,house,woods,meadow']])]) {
	p = await open('--fixed-fps 60 -- ' + args); let still = 0, n = 0, seen = 0;
	while (still < (slow ? 300 : 90)) { await W(1000); const c = p.lines.filter((s) => /^shot /.test(s)).length; if (c === seen) still++; else { seen = c; still = 0; } if (await Promise.race([p.evaluate(() => window.done_).catch(() => false), W(500)])) break; }
	const pics = await p.evaluate(() => window.pics || {}); fs.mkdirSync(path.join(out, name), { recursive: true }); for (const k in pics) { fs.writeFileSync(path.join(out, name, k + '.jpg'), Buffer.from(pics[k], 'base64')); n++; }
	say(n ? 'notice' : 'error', `${name}: ${n} pictures. ` + p.lines.filter((s) => /^shot /.test(s)).map((s) => s.split(' ').slice(1, 3).join(' ') + 'ms').join(', ')); await p.close();
}
fs.writeFileSync(path.join(out, 'console.txt'), log.join('\n')); await b.close(); srv.close(); process.exit(bad);
