import { chromium } from 'playwright-core'; import http from 'http'; import fs from 'fs'; import path from 'path';
const dir = process.argv[2], P = process.env.PROBE, N = +process.env.N, W = (ms) => new Promise((r) => setTimeout(r, ms));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png' };
const srv = http.createServer((q, r) => { const f = path.join(dir, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html')); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream', 'Content-Length': fs.statSync(f).size }); fs.createReadStream(f).pipe(r); });
await new Promise((r) => srv.listen(8123, '127.0.0.1', r)); const out = []; let lost = 0;
for (let i = 0; i < N; i++) {
	const b = await chromium.launch({ executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', args: ['--no-sandbox', '--use-angle=metal', '--ignore-gpu-blocklist', '--enable-gpu'] }); const p = await b.newPage({ viewport: { width: 1280, height: 720 } }); let first = 0, gone = 0; const t = Date.now();
	await p.addInitScript(() => window.addEventListener('webglcontextlost', (e) => { console.log('TORN'); e.stopImmediatePropagation(); }, true));
	p.on('console', (m) => { const s = m.text(); if (/^first picture/.test(s)) first = Date.now(); if (/TORN/.test(s) && !gone) gone = Date.now(); });
	await p.goto('http://127.0.0.1:8123/?args=' + encodeURIComponent('-- probe=' + P)); while (Date.now() - t < 150000 && !gone && !(first && Date.now() - first > 30000)) await W(200);
	if (gone) lost++; out.push(gone ? 'LOST ' + (first ? ((gone - first) / 1000).toFixed(1) + ' s after the first picture' : 'before the first picture, at ' + ((gone - t) / 1000).toFixed(0) + ' s') : 'fine (' + ((first - t) / 1000).toFixed(0) + ' s to start)'); console.log(out.at(-1)); await b.close();
}
console.log(`::notice title=Probe [${P}]::${lost} of ${N} lost. ${out.join('; ')}`); process.exit(0);
