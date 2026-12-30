import { chromium, firefox } from 'playwright'; import fs from 'fs';
const E = process.env, slow = !!E.SLOW, url = 'https://meridian-flats.orgroot.workers.dev/', W = (ms) => new Promise((r) => setTimeout(r, ms)); fs.mkdirSync('out', { recursive: true }); let bad = 0; const log = [];
const say = (k, t) => { console.log(t); console.log(`::${k} title=${E.NAME}::${t.replace(/\n/g, '%0A')}`); log.push(t); if (k === 'error') bad = 1; };
const mac = process.platform === 'darwin';
const b = E.KIND === 'firefox' ? await firefox.launch({ firefoxUserPrefs: { 'webgl.force-enabled': true } }) : await chromium.launch({ channel: 'chrome', args: ['--ignore-gpu-blocklist', '--enable-gpu', '--autoplay-policy=no-user-gesture-required', ...(mac ? ['--use-angle=metal'] : ['--use-angle=d3d11'])] });
const p = await (await b.newContext({ viewport: { width: 1280, height: 720 } })).newPage(); p.setDefaultTimeout(120000); let lines = [], got = 0; const fails = [];
p.on('console', (m) => lines.push(m.type() + ' ' + m.text())); p.on('pageerror', (e) => lines.push('pageerror ' + e.message)); p.on('response', (r) => { if (r.status() >= 400) fails.push(r.status() + ' ' + r.url()); got++; });
const pic = (n) => p.screenshot({ path: `out/${n}.jpg`, type: 'jpeg', quality: 85, timeout: 90000 }).catch((e) => say('warning', 'No screenshot ' + n));
const first = async (sec) => { const t = Date.now(); while (Date.now() - t < sec * 1000) { const l = lines.find((s) => /first picture/.test(s)); if (l) return ((Date.now() - t) / 1000).toFixed(0) + ' s'; await W(500); } return ''; };
const fps = (sec) => p.evaluate((sec) => new Promise((r) => { let n = 0; const s = performance.now(), f = () => { n++; performance.now() - s < sec * 1000 ? requestAnimationFrame(f) : r((n / (performance.now() - s) * 1000).toFixed(1)); }; requestAnimationFrame(f); }), sec);
try {
	const r = await p.goto(url, { waitUntil: 'domcontentloaded' }); const gl = await p.evaluate(() => { const g = document.createElement('canvas').getContext('webgl2'); if (!g) return 'no WebGL 2'; const e = g.getExtension('WEBGL_debug_renderer_info'); return g.getParameter(e ? e.UNMASKED_RENDERER_WEBGL : g.RENDERER); }); say('notice', `Page answered ${r.status()}. Graphics: ${gl}`);
	const t = await first(slow ? 700 : 300); t ? say('notice', `First visit: playable after ${t}`) : say('error', 'No first picture. Page says: ' + await p.evaluate(() => document.getElementById('say')?.textContent)); await W(4000); await pic('1-title');
	if (t) {
		await p.mouse.move(214, 466); await W(500); await p.mouse.down(); await W(slow ? 2500 : 300); await p.mouse.up(); await W(slow ? 15000 : 4000); await pic('2-ranch'); say('notice', `In the yard: ${await fps(slow ? 25 : 10)} frames a second`);
		await p.keyboard.down('w'); await W(slow ? 15000 : 5000); await p.keyboard.up('w'); await pic('3-walk'); await p.keyboard.press('b', { delay: slow ? 2500 : 300 }); await W(slow ? 8000 : 2000); await pic('4-market');
		lines.length = 0; await p.reload({ waitUntil: 'domcontentloaded' }); say('notice', `Second visit: playable after ${await first(slow ? 500 : 200) || 'no picture'}`);
	}
} catch (e) { say('error', String(e.message).slice(0, 600)); await pic('error'); }
if (fails.length) say('warning', 'Failed downloads: ' + fails.slice(0, 6).join(', ')); const er = [...new Set(lines.filter((s) => /^(error|pageerror)/.test(s)))]; if (er.length) say('warning', er.length + ' kinds of error lines: ' + er.slice(0, 5).join(' | ').slice(0, 900));
fs.writeFileSync('out/log.txt', log.join('\n') + '\n\n' + lines.join('\n')); await b.close(); process.exit(bad);
