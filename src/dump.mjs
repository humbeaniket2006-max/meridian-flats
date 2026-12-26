// Exports the layout of the web game (heights, dirt paths, trees, fences, buildings, colliders) for the Godot build. Run from the web game folder.
import { launch } from '/home/claude/game/build/run.mjs'; import fs from 'fs';
const O = '/home/claude/ranch/src/data/'; fs.mkdirSync(O, { recursive: true });
const pw = (await import('playwright-core')).chromium, L = pw.launch.bind(pw);
pw.launch = async o => { const b = await L(o), nc = b.newContext.bind(b); b.newContext = async x => { const c = await nc(x); await c.addInitScript(() => { window.REC = { inst: [], put: [] }; });
  await c.route(/world\.js/, r => r.fulfill({ contentType: 'text/javascript', body: fs.readFileSync('site/world.js', 'utf8').replace('export function instanced(name, matrices, cap = matrices.length) {', '$& if (window.REC) REC.inst.push([name, matrices.map(m => m.elements.map(v => +v.toFixed(4)))]);').replace('const detailTex =', 'window.DET = detail; window.DIRT = dirtCanvas; $&') }));
  await c.route(/game\.js/, r => r.fulfill({ contentType: 'text/javascript', body: fs.readFileSync('site/game.js', 'utf8').replace('function put(name, x, z, ry = 0, dy = 0, boxes = []) {', '$& REC.put.push([name, x, +(heightAt(x, z) + dy).toFixed(3), z, ry, boxes]);') })); return c; }; return b; };
const { b, p, log } = await launch({});
const d = await p.evaluate(async () => { const w = await import('./world.js'), f = [...new Uint8Array(w.H.buffer)], rng = []; dbg.scene.traverse(o => { if (o.isMesh && o.geometry.index?.count > 20000 && /range/.test(o.material.map?.image?.src || '')) rng.push({ p: [...o.geometry.attributes.position.array], i: [...o.geometry.index.array], u: o.geometry.attributes.uv ? [...o.geometry.attributes.uv.array] : 0, m: o.matrixWorld.elements }); });
  return { REC, f, dirt: DIRT.toDataURL(), det: DET.toDataURL(), trunks: dbg.trunks, home: w.HOME, rng }; });
fs.writeFileSync(O + 'heights.f32', Buffer.from(d.f)); fs.writeFileSync(O + 'dirt.png', Buffer.from(d.dirt.split(',')[1], 'base64')); fs.writeFileSync(O + 'detail.png', Buffer.from(d.det.split(',')[1], 'base64'));
fs.writeFileSync(O + 'layout.json', JSON.stringify({ inst: d.REC.inst, put: d.REC.put, trunks: d.trunks, home: d.home })); fs.writeFileSync(O + 'range.json', JSON.stringify(d.rng));
console.log(d.REC.inst.map(([n, m]) => n + ':' + m.length).join(' '), '\n', d.REC.put.map(q => q.slice(0, 5).join(',')).join(' | '), '\nrange', d.rng.map(r => [r.p.length / 3, r.i.length / 3, r.u.length]), log.slice(0, 3)); await b.close();
