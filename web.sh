#!/bin/bash
# Builds the browser version into build/web: smaller pictures, then the two big files zipped and cut into parts under 24 MB. Works in a copy, so the PC version keeps its full-size pictures.
set -e; cd "$(dirname "$0")"; W=build/web-src; O=build/web; mkdir -p $W $O; touch build/.gdignore; rm -f $O/*
rsync -a --delete --exclude /.git --exclude /build --exclude /src --exclude /docs --exclude '*.import' --exclude /.godot ./ $W/; [ -d $W/.godot ] || cp -r .godot $W/.godot
python3 - $W <<'P'
import sys, os, re, glob
W = sys.argv[1]
KEEP = {'menu0.jpg', 'menu1.jpg', 'menu2.jpg', 'menu3.jpg', 'badge.png', 'sky.hdr', 'dusk.hdr', 'dirtmask.png', 'ruts.png', 'noise.png', 'splash.png', 'pines.png', 'turf.png', 'leaf.png', 'needle.png', 'twig.png', 'plants.png', 'veg.png', 'blades.png', 'crops.png', 'map.jpg', 'dirt.jpg', 'mud.jpg'}
BIG = {'range.jpg': 4096, 'range_n.jpg': 4096, 'pines_n.png': 2048, 'crops.png': 2048}
for f in glob.glob('**/*.import', recursive=True):
    if f.startswith(('build/', 'src/', 'docs/')): continue
    s = open(f).read(); n = os.path.basename(f)[:-7]
    if 'process/size_limit=' in s and (n not in KEEP or n in BIG): s = re.sub(r'process/size_limit=\d+', 'process/size_limit=%d' % BIG.get(n, 512 if n.startswith('o-') else 1024), s)
    if n in ('range_n.jpg',): s = s.replace('compress/high_quality=true', 'compress/high_quality=false')
    o = os.path.join(W, f); os.makedirs(os.path.dirname(o) or '.', exist_ok=True)
    if not os.path.exists(o) or open(o).read() != s: open(o, 'w').write(s)
P
[ -z "$TEST" ] || { sed -i.bak "s/test.gd,//" $W/export_presets.cfg; rm $W/export_presets.cfg.bak; }
godot --headless --path $W --import > build/web-import.txt 2>&1 || (tail -20 build/web-import.txt; exit 1)
godot --headless --path $W --export-release Web "$PWD/$O/index.html" > build/web-export.txt 2>&1; grep -i -A2 "^ERROR\|SCRIPT ERROR" build/web-export.txt | head -20 || true
python3 - $O <<'P'
import sys, os, gzip, json
O = sys.argv[1]; J = {}; total = 0
for n, t in (('index.pck', 'application/octet-stream'), ('index.wasm', 'application/wasm')):
    p = os.path.join(O, n); raw = open(p, 'rb').read(); z = gzip.compress(raw, 9, mtime=0); k = 23 * 1024 * 1024; parts = [z[i:i + k] for i in range(0, len(z), k)]
    for i, q in enumerate(parts): open(os.path.join(O, n[6:] + '-' + str(i) + '.bin'), 'wb').write(q)
    J[n] = {'name': n[6:], 'n': len(parts), 'type': t}; total += len(z); os.remove(p); print(n, '%.1f MB, %.1f MB to download in %d parts' % (len(raw) / 1e6, len(z) / 1e6, len(parts)))
h = os.path.join(O, 'index.html'); s = open(h).read(); assert '{/*PARTS*/}' in s; s = s.replace('{/*PARTS*/}', json.dumps(J)).replace('Needs a computer with a keyboard and mouse.', 'Needs a computer with a keyboard and mouse. The first visit downloads about %d MB.' % round(total / 1e6)); open(h, 'w').write(s)
P
[ -n "$TEST" ] && python3 -c "p='$O/index.html';s=open(p).read();open(p,'w').write(s.replace('/*TEST*/','{ const a = new URLSearchParams(location.search).get(\"args\"); if (a) setup.args = a.split(\" \"); setup.onExit = () => window.done_ = true; }'))" # the test build can visit set viewpoints: index.html?args=...
cp pack/web[0-9]*.png $O/; cp pack/web-loading.png $O/index.png; touch $O/.nojekyll; du -sh $O
