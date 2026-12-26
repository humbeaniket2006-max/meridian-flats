"""Heights at 2 m, tree lists and the mountain ring, packed for Godot."""
import numpy as np, json, sys; from scipy.ndimage import map_coordinates; sys.path.insert(0,'src'); from glb import write
D='src/data/'; H=np.fromfile(D+'heights.f32','<f4').reshape(257,257).T  # [z,x]
g=np.linspace(0,256,513); zz,xx=np.meshgrid(g,g,indexing='ij'); h=map_coordinates(H,[zz,xx],order=3,mode='nearest').astype('<f4'); h.tofile('data/heights.bin'); print(h.min(),h.max())
L=json.load(open(D+'layout.json')); out={'put':L['put'],'inst':{}}; M={'tree1':'oak','tree2':'cotton','pine1':'fir','pine2':'fir2'}
for n,ms in L['inst']:
    if n in('tree1f','tree2f','muck','pivot'): continue
    for m in ms:
        s=(m[0]**2+m[1]**2+m[2]**2)**.5; out['inst'].setdefault(M.get(n,n),[]).append([round(v,3) for v in (m if n=='fence' else [m[12],m[13],m[14],np.arctan2(m[8],m[0]),s])])
c=out['inst']['cotton']; out['inst']['cotton']=c[::2]; out['inst']['elm']=c[1::2]
json.dump(out,open('data/layout.json','w')); print({k:(len(v),v[0][:5]) for k,v in out['inst'].items()})
r=json.load(open(D+'range.json'))[0]; p=np.array(r['p']).reshape(-1,3); i=np.array(r['i']).reshape(-1,3); u=np.array(r['u']).reshape(-1,2); u[:,1]=1-u[:,1]
write('range',[dict(mat='range',pos=p,nor=np.tile([0,1.,0],(len(p),1)),uv=u,idx=i)])
