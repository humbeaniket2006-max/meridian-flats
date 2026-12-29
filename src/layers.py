"""Stacks the ground pictures into two layered ones for the browser version. Apple's browser graphics allow 16 pictures per surface, and the ground alone used 16. python3 src/layers.py"""
from PIL import Image
for out, names in (('ground', ['grass.jpg', 'moss.png', 'dirt.jpg', 'mud.jpg', 'straw.jpg']), ('ground_n', ['grass_n.jpg', 'moss_n.png', 'dirt_n.jpg', 'mud_n.jpg', 'straw_n.jpg'])):
    a = Image.new('RGBA' if out == 'ground' else 'RGB', (1024, 1024 * len(names)))
    for i, n in enumerate(names): a.paste(Image.open('tex/' + n).convert(a.mode).resize((1024, 1024), Image.LANCZOS), (0, 1024 * i))
    a.save('tex/web/%s.webp' % out, quality=92, method=6, exact=True)
