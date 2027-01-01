import { chromium } from 'playwright-core'; import http from 'http'; import fs from 'fs'; import path from 'path';
const dir = process.argv[2], P = process.env.PROBE, N = +process.env.N, W = (ms) => new Promise((r) => setTimeout(r, ms));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png' };
const srv = http.createServer((q, r) => { const f = path.join(dir, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html')); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream', 'Content-Length': fs.statSync(f).size }); fs.createReadStream(f).pipe(r); });
await new Promise((r) => srv.listen(8123, '127.0.0.1', r)); const out = []; let lost = 0;
for (let i = 0; i < N; i++) {
	const b = await chromium.launch({ executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', args: ['--no-sandbox', '--use-angle=metal', '--ignore-gpu-blocklist', '--enable-gpu'] }); const p = await b.newPage({ viewport: { width: 1280, height: 720 } }); let first = 0, gone = 0, gaps = ''; let t = Date.now();
	await p.addInitScript(() => { { let l = performance.now(); window.gaps = []; const f = () => { const n = performance.now(); if (n - l > 400) window.gaps.push(Math.round(n - l)); l = n; requestAnimationFrame(f); }; requestAnimationFrame(f); } window.addEventListener('webglcontextlost', (e) => { console.log('TORN ' + window.gaps.slice(-4).join(',')); e.stopImmediatePropagation(); }, true); });
	p.on('console', (m) => { const s = m.text(); if (/^first picture/.test(s)) first = Date.now(); if (/TORN/.test(s) && !gone) { gone = Date.now(); gaps = s.slice(5); } });
	const hold = P === 'film' && i % 2 ? 90000 : 8000; let when = 'menu';
	await p.goto('http://127.0.0.1:8123/?args=' + encodeURIComponent('-- probe=' + P)); while (Date.now() - t < 120000 && !gone && !(first && Date.now() - first > hold)) await W(200);
	if (first && !gone) { when = 'ranch'; await p.mouse.move(150, 494); await W(400); await p.mouse.down(); await W(250); await p.mouse.up(); const u = Date.now(); await W(3000); if (P !== 'nowalk') await p.keyboard.down('w').catch(() => 0); while (Date.now() - u < 40000 && !gone) await W(200); if (i < 2) await p.screenshot({ path: `out/${P}-${i}.jpg`, type: 'jpeg', timeout: 20000 }).catch(() => 0); }
	if (gone) lost++; out.push(gone ? 'LOST in the ' + when + ' ' + (first ? ((gone - first) / 1000).toFixed(1) + ' s after, long frames ' + gaps : 'before the first picture, at ' + ((gone - t) / 1000).toFixed(0) + ' s') : (!first ? 'NEVER STARTED ' : 'fine (menu ' + hold / 1000 + ' s, ') + ((first - t) / 1000).toFixed(0) + ' s to start)'); console.log(out.at(-1)); await b.close();
}
console.log(`::notice title=Probe [${P}]::${lost} of ${N} lost. ${out.join('; ')}`); process.exit(0);
