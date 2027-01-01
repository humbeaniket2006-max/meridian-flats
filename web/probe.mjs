import { chromium } from 'playwright-core'; import http from 'http'; import fs from 'fs'; import path from 'path';
const dir = process.argv[2], N = +process.env.N, W = (ms) => new Promise((r) => setTimeout(r, ms)); fs.mkdirSync('out', { recursive: true });
const types = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png' };
const srv = http.createServer((q, r) => { const f = path.join(dir, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html')); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream', 'Content-Length': fs.statSync(f).size }); fs.createReadStream(f).pipe(r); });
await new Promise((r) => srv.listen(8123, '127.0.0.1', r)); const out = [];
for (let i = 0; i < N; i++) { // a visitor who starts at once and walks off; if the page opens itself again, he starts again
	const b = await chromium.launch({ executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', args: ['--no-sandbox', '--use-angle=metal', '--ignore-gpu-blocklist', '--enable-gpu'] }); const p = await b.newPage({ viewport: { width: 1280, height: 720 } }); let firsts = 0, lost = 0, errs = []; const story = [];
	p.on('console', (m) => { const s = m.text(); if (/^first picture/.test(s)) firsts++; if (/CONTEXT_LOST/.test(s)) lost++; if (/SCRIPT ERROR/.test(s)) errs.push(s.slice(0, 120)); });
	const pic = (n) => i < 2 ? p.screenshot({ path: `out/${i}-${n}.jpg`, type: 'jpeg', quality: 85, timeout: 20000 }).catch(() => 0) : 0;
	await p.goto(process.env.LIVE || 'http://127.0.0.1:8123/'); const g0 = p.locator('#go'); await g0.waitFor({ timeout: 30000 }).catch(() => story.push('no start page, ')); story.push('[' + (await p.locator('#mine').textContent().catch(() => '')) + '] '); await pic('0-needs'); const t0 = Date.now(); await g0.click().catch(() => 0);
	for (let go = 1; go <= 3; go++) {
		for (let k = 0; k < 600 && firsts < go; k++) await W(200); if (firsts < go) { story.push('no picture'); await pic('nothing'); break; }
		if (go === 1) story.push('menu after ' + Math.round((Date.now() - t0) / 1000) + ' s, '); await W(4000); await pic(go + '-menu'); await p.mouse.move(150, 546); await W(300); await p.mouse.down(); await W(250); await p.mouse.up(); await W(4000); await pic(go + '-ranch'); const had = lost; await p.keyboard.down('w');
		for (let k = 0; k < 275 && lost === had && firsts === go; k++) await W(200); await p.keyboard.up('w').catch(() => 0);
		if (lost === had && firsts === go) { story.push('played 55 s fine'); await pic(go + '-end'); break; }
		story.push('lost, '); await W(2500); await pic(go + '-lost'); if (await p.locator('button').isVisible().catch(() => false)) { story.push('button shown, '); await p.locator('button').click(); }
	}
	out.push((i + 1) + ': ' + story.join('') + (errs.length ? ' ERRORS ' + errs[0] : '')); console.log(out.at(-1)); await b.close();
}
console.log(`::notice title=Visitors::${out.join('; ')}`); process.exit(0);
