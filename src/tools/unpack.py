import json,sys,base64,zlib,io,numpy as np
from PIL import Image
O='src/tripo/'; d=json.load(open(sys.argv[1]))
for c in d['cells']:
    if not ''.join(c['source']).startswith(('# 4.','# 5.','# 6.','# 7.','# 9.')): continue
    for o in c.get('outputs',[]):
        p=o.get('data',{}).get('image/png')
        if not p: 
            if o.get('traceback') or o['output_type']=='error': print('ERROR',o.get('evalue','')[:600])
            continue
        a=np.array(Image.open(io.BytesIO(base64.b64decode(''.join(p) if isinstance(p,list) else p))).convert('RGB'))
        if a.shape[1]!=1024: continue
        b=a.tobytes(); n=int.from_bytes(b[:4],'little'); b=b[4:4+n]; i=0
        while i<len(b):
            h=int.from_bytes(b[i:i+4],'little'); k,l=json.loads(b[i+4:i+4+h]); i+=4+h; q=b[i:i+l]; i+=l; q=zlib.decompress(q) if k.endswith('.mesh') else q; assert '/' not in k; open(O+k,'wb').write(q); print(k,len(q))
