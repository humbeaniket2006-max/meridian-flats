"""Photographs scanned plants (Poly Haven, CC0) into colour, cut-out and bump pictures for game trees and grass."""
import numpy as np, cv2, json, ctypes as ct, subprocess, os
D='/opt/ph/m/'; subprocess.run('gcc -O3 -march=native -ffast-math -shared -fPIC src/snap.c -o /tmp/libsnapc.so -lm',shell=True,check=True); L=ct.CDLL('/tmp/libsnapc.so'); F=lambda a:a.ctypes.data_as(ct.c_void_p)
_t={}
def tex(p): 
    if p not in _t: _t[p]=np.ascontiguousarray(cv2.imread(p)); 
    return _t[p]
def parts(a,node=lambda n:True): # [material, positions, normals, uvs, triangles]
    j=json.load(open(f'{D}{a}/{a}.gltf')); B=[np.memmap(f'{D}{a}/'+b['uri'],'u1','r') for b in j['buffers']]; out=[]
    def acc(i):
        q=j['accessors'][i]; v=j['bufferViews'][q['bufferView']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[q['type']]; ty={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[q['componentType']]; o=v.get('byteOffset',0)+q.get('byteOffset',0); s=v.get('byteStride',0); z=np.dtype(ty).itemsize*n
        if s and s!=z: return np.lib.stride_tricks.as_strided(B[v['buffer']][o:],(q['count'],z),(s,1)).copy().view(ty).reshape(-1,n)
        return np.frombuffer(B[v['buffer']][o:o+z*q['count']].tobytes(),ty).reshape(-1,n)
    for n in j['nodes']:
        if 'mesh' not in n or not node(n['name']): continue
        R=np.eye(3)
        if 'rotation' in n: x,y,z,w=n['rotation']; R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
        for p in j['meshes'][n['mesh']]['primitives']:
            m=j['materials'][p['material']]; t=j['images'][j['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]['uri']; at=p['attributes']; out.append([m['name'],acc(at['POSITION'])@R.T,acc(at['NORMAL'])@R.T,acc(at['TEXCOORD_0']).astype('f4') if 'TEXCOORD_0' in at else acc(at['POSITION'])[:,:2].astype('f4')*.5,acc(p['indices']).reshape(-1,3).astype('i4'),D+a+'/'+t])
    return out
def alpha(t): # cut-out maps are kept beside the colour picture
    p=t.replace('_diff_','_alpha_').replace('.jpg','.png'); return cv2.imread(p,0) if os.path.exists(p) else None
def shoot(P,M,box,size,keep=None,dark=.6): # M turns the model so +z faces the camera; box = x0,y0,x1,y1 in metres
    W,H=size; k=2; W*=k; H*=k; Z=np.full(W*H,-1e9,'f4'); C=np.zeros((H,W,4),'u1'); N=np.zeros((H,W,3),'f4'); x0,y0,x1,y1=box
    for m,p,n,u,i,t in P:
        if keep is not None: ok=keep(p); i=i[ok[i].all(1)]
        if not len(i): continue
        q=(p@M.T).astype('f4'); r=(n@M.T).astype('f4'); v=np.ascontiguousarray(np.c_[(q[:,0]-x0)/(x1-x0)*W,(y1-q[:,1])/(y1-y0)*H,q[:,2],u,r].astype('f4')); i=np.ascontiguousarray(i); T=tex(t); al=alpha(t)
        if al is not None and al.shape!=T.shape[:2]: al=cv2.resize(al,T.shape[1::-1])
        L.draw(F(v),F(i),len(i),F(T),F(np.ascontiguousarray(al)) if al is not None else None,T.shape[1],T.shape[0],W,H,F(Z),F(C),F(N),ct.c_float(0))
    a=C[...,3].astype('f4')/255; z=Z.reshape(H,W); z=np.where(a>0,z,0); s=max(2,H*.02); w=soft(a,s)+1e-3; ao=np.clip(1-dark*np.clip((soft(z,s)/w-z)/((x1-x0)*.10),0,1),0,1) # deep parts of the crown are darker
    rgb=C[...,:3].astype('f4')*ao[...,None]; ds=lambda q:cv2.resize(q,(W//k,H//k),interpolation=cv2.INTER_AREA); A=ds(a); f=lambda q:ds(q*a[...,None])/np.maximum(A,1e-3)[...,None]
    return bleed(f(rgb),A),A,bleed(f(N),A)
def soft(q,s): # wide blur, done small
    k=int(max(1,s//4)); 
    if k<2: return cv2.GaussianBlur(q,(0,0),s)
    h,w=q.shape[:2]; return cv2.resize(cv2.GaussianBlur(cv2.resize(q,(max(1,w//k),max(1,h//k)),interpolation=cv2.INTER_AREA),(0,0),s/k),(w,h),interpolation=cv2.INTER_LINEAR)
def bleed(c,a): # carry colour outwards so mipmaps show no dark fringe
    o=c.copy(); m=(a>.35).astype('f4'); done=m>0
    for s in (1.5,4,12,40,130): b=soft(c*m[...,None],s); w=soft(m,s); k=~done&(w>.01); o[k]=(b/np.maximum(w,1e-4)[...,None])[k]; done|=k
    return o
def ry(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
UP=np.array([[1,0,0],[0,0,-1],[0,1,0.]]) # look down from above; -z of the model is up in the picture
def save(name,c,a,n,q=None): cv2.imwrite(name+'.png',np.dstack([np.clip(c,0,255),np.clip(a*255,0,255)]).astype('u1')); m=n/np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-3); cv2.imwrite(name+'_n.png',np.clip((m*.5+.5)*255,0,255)[...,::-1].astype('u1'))
