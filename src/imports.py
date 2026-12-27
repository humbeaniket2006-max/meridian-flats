"""Import rules: compressed textures with mipmaps for the phone, true normal maps, lossless masks."""
import glob,re
for f in glob.glob('tex/*.import'):
    n=f.split('/')[-1][:-7]; s=open(f).read(); raw=n.startswith(('dirtmask','ruts','noise')); hdr=n.endswith('.hdr'); nm='_n.' in n and not n.startswith('range')
    for k,v in {'compress/mode':0 if raw else 3 if hdr else 2,'mipmaps/generate':'false' if raw or hdr else 'true','compress/normal_map':1 if nm else 2,'detect_3d/compress_to':0,'compress/high_quality':'true' if n in('leaf.png','needle.png','plants.png','turf.png','range_n.jpg','pines.png') else 'false'}.items(): s=re.sub('^'+k+'=.*$',f'{k}={v}',s,flags=re.M)
    open(f,'w').write(s)
