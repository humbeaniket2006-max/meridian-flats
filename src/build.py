"""Shared shapes for buildings: boxes, bars, walls with openings, window frames, reading a model back in."""
import numpy as np, math, json, struct, glb
G=np.random.default_rng(5); M={}; A=np.array; TRIM=(.028,.085,.066); PINE=(.42,.27,.14)
def quad(mat,p,n,uv,col): a=M.setdefault(mat,[[],[],[],[],[]]); k=sum(len(q) for q in a[0]); p=A(p,float); n=A(n,float); a[4].append(A([0,1,2,0,2,3] if np.dot(np.cross(p[2]-p[0],p[3]-p[1]),n.reshape(-1,3).mean(0))>0 else [0,2,1,0,3,2])+k); a[0].append(p); a[1].append(np.array(np.broadcast_to(n,(4,3)))); a[2].append(A(uv,float)); a[3].append(np.tile(A(col,float),(4,1)))
def box(c,h,col,mat='wood',grain=1,ry=0.,rx=0.,tone=.06,skip=()): # centre, half sizes; grain runs along the given axis
    c,h=A(c,float),A(h,float); t=1+tone*(G.random()-.5)*2; ou,ov=G.random(2)*3; s,k=math.sin(ry),math.cos(ry); s2,k2=math.sin(rx),math.cos(rx); R=A([[k,0,s],[0,1,0],[-s,0,k]])@A([[1,0,0],[0,k2,-s2],[0,s2,k2]])
    for ax in range(3):
        for sg in (-1,1):
            if (ax,sg) in skip: continue
            n=np.zeros(3); n[ax]=sg; a,b=(ax+1)%3,(ax+2)%3; p=[]; uv=[]
            for q in ((-1,-1),(1,-1),(1,1),(-1,1)): v=n*h[ax]; v[a]+=q[0]*h[a]; v[b]+=q[1]*h[b]; g=v[grain]; w=v[b] if a==grain else v[a]; p.append(R@v+c); uv.append([w+ou,g+ov])
            quad(mat,p,R@n,uv,A(col)*t)
def cyl(a,b,r,col,mat='paint',r2=None,k=16,caps=True): # a round bar, disc or cone between two points
    a,b=A(a,float),A(b,float); d=b-a; L=np.linalg.norm(d); d/=L; x=np.cross(d,[0,0,1.] if abs(d[2])<.9 else [1.,0,0]); x/=np.linalg.norm(x); y=np.cross(d,x); r2=r if r2 is None else r2; O=[x*math.cos(j/k*6.28318)+y*math.sin(j/k*6.28318) for j in range(k+1)]
    for j in range(k):
        n=[(lambda q: q/np.linalg.norm(q))(O[i]+d*(r-r2)/L) for i in (j,j+1,j+1,j)]; quad(mat,[a+O[j]*r,a+O[j+1]*r,b+O[j+1]*r2,b+O[j]*r2],n,[[j/k,0],[(j+1)/k,0],[(j+1)/k,L],[j/k,L]],col)
        if caps: [quad(mat,[c,c+O[j]*q,c+O[j+1]*q,c+O[j+1]*q],m,[[0,0]]*4,col) for c,q,m in ((a,r,-d),(b,r2,d)) if q>1e-4]
def wall(axis,at,out,lo,hi,y0,top,holes,mat,col,step=.5): # a flat wall with openings, cut into pieces small enough for baked shade; top may be a function
    T=top if callable(top) else (lambda q: top); peak=max(T(lo),T(hi),T((lo+hi)/2)); X=sorted({lo,hi,(lo+hi)/2,*np.arange(lo,hi,step),*[v for h in holes for v in h[:2]]}); Y=sorted({y0,*np.arange(y0,peak,step),*[v for h in holes for v in h[2:]],T(lo),peak})
    for a,b in zip(X,X[1:]):
        for c,d in zip(Y,Y[1:]):
            m=((a+b)/2,(c+d)/2)
            if b-a<1e-3 or any(h[0]<m[0]<h[1] and h[2]<m[1]<h[3] for h in holes): continue
            q=[(a,min(c,T(a))),(b,min(c,T(b))),(b,min(d,T(b))),(a,min(d,T(a)))]
            if q[3][1]-q[0][1]<1e-4 and q[2][1]-q[1][1]<1e-4: continue
            quad(mat,[(u,v,at) if axis=='z' else (at,v,u) for u,v in q],(0,0,out) if axis=='z' else (out,0,0),q,A(col)*(1+.03*(G.random()-.5)))
def window(axis,at,out,H,bars=(2,2),sill=True,TRIM=TRIM): # frame, sash bars, glass and a sill; H is along the wall, then heights
    a,b,c,d=H; P=lambda u,y,o: (u,y,at+o) if axis=='z' else (at+o,y,u); S=lambda u,y,o: (u,y,o) if axis=='z' else (o,y,u); g0=0 if axis=='z' else 2; m=-out*.06
    for u in (a,b): box(P(u,(c+d)/2,m),S(.045,(d-c)/2+.06,.10),TRIM,'paint')
    for y in (c,d): box(P((a+b)/2,y,m),S((b-a)/2+.045,.05,.10),TRIM,'paint',g0)
    for i in range(1,bars[0]): box(P(a+(b-a)*i/bars[0],(c+d)/2,m),S(.02,(d-c)/2,.025),TRIM,'paint')
    for i in range(1,bars[1]): box(P((a+b)/2,c+(d-c)*i/bars[1],m),S((b-a)/2,.016,.022),TRIM,'paint',g0)
    quad('glass',[P(a,c,m),P(b,c,m),P(b,d,m),P(a,d,m)],S(0,0,out),[[0,0],[1,0],[1,1],[0,1]],(.75,.80,.80))
    if sill: box(P((a+b)/2,c-.06,out*.09),S((b-a)/2+.12,.025,.11),TRIM,'paint',g0); box(P((a+b)/2,c-.05,-out*.20),S((b-a)/2+.08,.02,.10),PINE,'wood',g0)
def parts(): return [dict(mat=m,pos=np.concatenate(a[0]),nor=np.concatenate(a[1]),uv=np.concatenate(a[2]),col=np.concatenate(a[3]),idx=np.concatenate(a[4])) for m,a in M.items()]
def read(name): # a model's parts, as write() takes them
    b=open('models/'+name+'.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=b[28+n:]
    def acc(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; r=np.frombuffer(d,t,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c); return r/{'u1':255.,'<u2':65535.}[t] if a.get('normalized') else r
    return [dict(mat=j['materials'][p['material']]['name'],pos=acc(p['attributes']['POSITION']),nor=acc(p['attributes']['NORMAL']),uv=acc(p['attributes']['TEXCOORD_0']),col=acc(p['attributes']['COLOR_0']),idx=acc(p['indices']).ravel().astype(int),**({'uv2':acc(p['attributes']['TEXCOORD_1'])} if 'TEXCOORD_1' in p['attributes'] else {})) for p in j['meshes'][0]['primitives']]
