"""Shapes from TripoSG + six painted views from MV-Adapter -> rancher, cow and horse on the game's skeletons.
python3 src/fit.py [hand cow horse]   reads src/tripo, writes src/npz/<name>.npz/.json and tex/<name><k>.jpg"""
import numpy as np, json, sys, os, cv2, xatlas, fast_simplification, trimesh, scipy.sparse as sp
from scipy.spatial.transform import Rotation as Q; from scipy.spatial import cKDTree; from trimesh.ray.ray_pyembree import RayMeshIntersector as Ray
from numba import njit
A=np.array; SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'tripo',''); I0=(np.eye(3),np.zeros(3))
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
unit=lambda v: v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def normals(p,f): n=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]]); N=np.zeros_like(p); [np.add.at(N,f[:,k],n) for k in range(3)]; return unit(N)
def load(n,height,turn,shift=(0,0)):
    if os.path.exists(f'{SRC}{n}.npz'): z=np.load(f'{SRC}{n}.npz'); v,f=z['p'].astype(float),z['f'].astype('i8'); nv=len(v); nf=len(f) # a model that came with its own skin
    else: b=open(f'{SRC}{n}.mesh','rb').read(); nv,nf=np.frombuffer(b,'<u4',2); lo,hi=np.frombuffer(b,'<f4',6,8).reshape(2,3).astype(float); v=lo+(hi-lo)*np.frombuffer(b,'<u2',nv*3,32).reshape(-1,3)/65535; f=np.frombuffer(b,'<u4',nf*3,32+nv*6).reshape(-1,3).astype('i8')
    lab=sp.csgraph.connected_components(sp.csr_matrix((np.ones(nf*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(nv,nv)),False)[1]; f=f[lab[f[:,0]]==np.bincount(lab).argmax()] # one body, no floating crumbs
    e=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); e=np.vstack([e,e[:,::-1]]); G=sp.csr_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(nv,nv)); G.data[:]=1; G=sp.diags(1/np.maximum(A(G.sum(1)).ravel(),1))@G
    M=A([[0,0,-1.],[0,1,0],[1,0,0]]) if turn else np.eye(3); p=v@M; u=np.unique(f); k=height/np.ptp(p[u,1]); p=p*k; off=A([shift[0],-p[u,1].min(),shift[1]]); return dict(n=n,v=v,f=f,G=G,p=p+off,k=k,M=M,off=off)
def relax(m,mask,k,s=.6):
    p=m['p']; w=(mask*s)[:,None]
    for _ in range(k): p=p*(1-w)+(m['G']@p)*w
    m['p']=p
def align(a,b): a,b=unit(A(a,float)),unit(A(b,float)); v=np.cross(a,b); K=A([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+a@b)
rot=lambda u,d: Q.from_rotvec(unit(A(u,float))*np.radians(d)).as_matrix()
def about(R,a,b=None): a=A(a,float); return R,(A(b,float) if b is not None else a)-R@a
def mul(a,b): w,x,y,z=np.moveaxis(a,-1,0); W,X,Y,Z=np.moveaxis(b,-1,0); return np.stack([w*W-x*X-y*Y-z*Z,w*X+x*W+y*Z-z*Y,w*Y-x*Z+y*W+z*X,w*Z+x*Y-y*X+z*W],-1)
def pose(p,w,T): # dual quaternions keep the volume where joints bend
    qs=A([np.roll(Q.from_matrix(R).as_quat(),1) for R,_ in T]); qs[(qs@qs[0])<0]*=-1; d=A([.5*mul(A([0,*t]),q) for (_,t),q in zip(T,qs)]); q=w@qs; e=w@d; n=np.linalg.norm(q,axis=1,keepdims=True); q/=n; e/=n; t=2*mul(e,q*A([1,-1,-1,-1]))[:,1:]; u=q[:,1:]; return p+2*np.cross(u,np.cross(u,p)+q[:,:1]*p)+t
def smooth(m,w,k):
    for _ in range(k): w=.5*w+.5*(m['G']@w)
    w[w<.02]=0; return w/np.maximum(w.sum(1,keepdims=True),1e-9)
# ---------- colour: every texel asks the views that can see it
VIEWS=[('y',0),('y',90),('y',180),('y',-90),('t',0),('b',0)] # the picture's side, then around, top, bottom
def cam(k,o): # right, up, towards the camera
    t,d=VIEWS[k]
    if t=='y': a=np.radians(d*o); return A([[np.cos(a),0,-np.sin(a)],[0,1,0],[np.sin(a),0,np.cos(a)]])
    return A([[-1,0,0],[0,0,1],[0,1,0]]) if t=='t' else A([[-1,0,0],[0,0,-1],[0,-1,0]])
def pictures(n):
    im=cv2.imread(f"{SRC}{n}_views.jpg"); S=im.shape[1]//3; return [im[S*(i//3):S*(i//3+1),S*(i%3):S*(i%3+1)].astype('f4') for i in range(6)]
def paint(m,P,N,sets,o): # P, N in the shape's own space; sets: [(pictures, centre, scale, weight(P), how much the first picture leads)]
    ray=Ray(trimesh.Trimesh(m['v'],m['f'],process=False)); C=np.zeros((len(P),3)); W=np.zeros(len(P))
    for ims,mid,s,far,lead in sets:
        for k,im in enumerate(ims):
            R=cam(k,o); S=len(im); q=(P-mid)*s@R.T; x=((q[:,0]/1.1+.5)*S-.5).astype('f4'); y=((.5-q[:,1]/1.1)*S-.5).astype('f4'); f=N@R[2]; fw=far(P); g=np.flatnonzero((f>.12)&(fw>0)&(x>1)&(y>1)&(x<S-2)&(y<S-2)); seen=~ray.intersects_any(P[g]+N[g]*.004+R[2]*.004,np.tile(R[2],(len(g),1))); g=g[seen]
            fg=cv2.erode((np.abs(im-im[2,2]).max(2)>14).astype('u1'),np.ones((5,5))).astype('f4') # stay off the outline, where the grey background leaks in
            for u in range(0,len(g),30000):
                h=g[u:u+30000]; xy=x[h].reshape(-1,1),y[h].reshape(-1,1); c=cv2.remap(im,*xy,cv2.INTER_CUBIC).reshape(-1,3); a=cv2.remap(fg,*xy,cv2.INTER_LINEAR).ravel(); w=f[h]**6*(a+.002)*(lead if k==0 else .8 if k>3 else 1)*fw[h]; C[h]+=c*w[:,None]; W[h]+=w
    ok=W>1e-5; C[ok]/=W[ok,None]; t=cKDTree(P[ok]); d,i=t.query(P[~ok],k=12,workers=-1); w=1/(d+1e-4)**2; C[~ok]=(C[ok][i]*w[...,None]).sum(1)/w.sum(1,keepdims=True); print(f"  {ok.mean():.0%} seen directly"); return C
def skin(n,P): # colour from the model's own picture, at the nearest point of its surface
    z=np.load(f'{SRC}{n}.npz'); T=cv2.imread(f'{SRC}{n}_skin.jpg').astype('f4'); v=z['p'].astype(float)[z['f']]; k=np.random.default_rng(1).dirichlet((1,1,1),(len(v),24)); q=(v[:,None]*k[...,None]).sum(2).reshape(-1,3); uv=(z['uv'].astype(float)[:,None]*k[...,None]).sum(2).reshape(-1,2); i=cKDTree(q).query(P,k=3,workers=-1)[1]; x,y=(uv[i]*[T.shape[1]-1,T.shape[0]-1]).round().astype(int).transpose(2,0,1); return T[y,x].mean(1)
def outlines(m,ims,mid=0.,s=None): # how well each picture's outline matches the shape from each side, to be sure of the directions
    s=s or .5/np.abs(m['v']).max(); v=(m['v'][m['f']].mean(1)-mid)*s; T=[]
    for t,d in [('y',0),('y',90),('y',180),('y',-90)]+[(t,d) for t in 'tb' for d in (0,90,180,270)]:
        if t=='y': VIEWS.append((t,d)); R=cam(len(VIEWS)-1,1); VIEWS.pop()
        else: r=np.radians(d); R=A([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]])@cam(4 if t=='t' else 5,1)
        q=v@R.T; M=np.zeros((96,96),'u1'); M[np.clip(((.5-q[:,1]/1.1)*96).astype(int),0,95),np.clip(((q[:,0]/1.1+.5)*96).astype(int),0,95)]=1; T.append(cv2.morphologyEx(M,cv2.MORPH_CLOSE,np.ones((5,5))))
    for k,im in enumerate(ims): g=cv2.resize((np.abs(im-im[2,2]).max(2)>14).astype('u1')*255,(96,96),interpolation=cv2.INTER_AREA)>127; print(k,' '.join(f'{(g&(t>0)).sum()/max(1,(g|(t>0)).sum()):.2f}' for t in T))
@njit(cache=True)
def bake(px,t,q,S,P,N,ln,mark):
    for k in range(len(t)):
        a,b,c=t[k]; A0,B0,C0=px[a],px[b],px[c]; d=(B0[1]-C0[1])*(A0[0]-C0[0])+(C0[0]-B0[0])*(A0[1]-C0[1])
        if abs(d)<1e-9: continue
        e=-1.2/max(1,abs(d)**.5)
        for y in range(max(0,int(min(A0[1],B0[1],C0[1])-1)),min(S,int(max(A0[1],B0[1],C0[1])+2))):
            for x in range(max(0,int(min(A0[0],B0[0],C0[0])-1)),min(S,int(max(A0[0],B0[0],C0[0])+2))):
                l0=((B0[1]-C0[1])*(x+.5-C0[0])+(C0[0]-B0[0])*(y+.5-C0[1]))/d; l1=((C0[1]-A0[1])*(x+.5-C0[0])+(A0[0]-C0[0])*(y+.5-C0[1]))/d; l2=1-l0-l1; m=min(l0,l1,l2)
                if m>=e and m>mark[y,x]:
                    mark[y,x]=min(m,0.); 
                    for j in range(3): P[y,x,j]=l0*q[a,j]+l1*q[b,j]+l2*q[c,j]; N[y,x,j]=l0*ln[a,j]+l1*ln[b,j]+l2*ln[c,j]
def save(name,m,bones,w,skins,faces,size,o=1):
    used=np.unique(m['f']); re=np.zeros(len(m['p']),int); re[used]=np.arange(len(used)); V=m['v'][used]; s,t=fast_simplification.simplify(V.astype('f4'),re[m['f']].astype('i4'),target_count=faces,agg=4); s=s.astype(float); t=np.asarray(t).astype('i8')
    near=cKDTree(V).query(s,k=4 if 'group' not in m else 24)[1]; Nh=normals(m['v'],m['f'])[used]; ln=normals(s,t); g=(Nh[near]*ln[:,None]).sum(2).clip(.02)**3 # nothing from a wall that faces the other way
    if 'group' in m: # bodies that lie close together, such as hand and thigh: each point follows its own
        gr=m['group'][used]; h=s@m['M']*m['k']+m['off']; low=t[(h[t][:,:,1]<1.37).all(1)]; lab=sp.csgraph.connected_components(sp.csr_matrix((np.ones(len(low)*2),(np.r_[low[:,0],low[:,1]],np.r_[low[:,1],low[:,2]])),(len(s),len(s))),False)[1]
        for c in np.unique(lab[low[:,0]]): i=np.flatnonzero(lab==c); own=gr[near[i]]==np.bincount(gr[near[i,0]]+1).argmax()-1; own[~own.any(1)]=True; g[i]*=own
        g[:,4:]*=(np.cumsum(g>0,1)[:,3:-1]<4)
    g/=g.sum(1,keepdims=True); blend=lambda a: (a[used][near]*g[...,None]).sum(1)
    rest=blend(m['p'])+(s-blend(m['v']))@m['M']*m['k']; ws=blend(w); ws/=ws.sum(1,keepdims=True); qp=m['pose'](rest,ws,blend(m['p0'])); nq=unit(blend(normals(m['pose'](m['p'],w,m['p0']),m['f'])))
    at=xatlas.Atlas(); at.add_mesh(s.astype('f4'),t.astype('u4')); po=xatlas.PackOptions(); po.resolution=size; po.padding=4; po.bilinear=True; co=xatlas.ChartOptions(); co.max_cost=6; at.generate(co,po); vm,tt,uv=at[0]; tt=tt.astype('i8')
    P=np.zeros((size,size,3)); N=np.zeros((size,size,3)); mark=np.full((size,size),-1e9); bake(uv.astype(float)*size,tt,s[vm],size,P,N,unit(blend(normals(m['v'],m['f'])))[vm],mark); ok=mark>-1e8
    C=skin(m['n'],P[ok]) if os.path.exists(SRC+m['n']+'_skin.jpg') else paint(m,P[ok],unit(N[ok]),[(pictures(m['n']),0.,.5/np.abs(m['v']).max(),lambda q: np.ones(len(q)),1.6)]+m.get('close',[]),o); X=np.zeros((size,size,3)); X[ok]=P[ok]@m['M']*m['k']+m['off']; m['facing']=unit(N[ok]@m['M']) # texel place in game metres, unposed
    T=np.zeros((size,size,3),'f4'); T[ok]=C; from scipy.ndimage import distance_transform_edt as edt; fill=edt(~ok,return_distances=False,return_indices=True)
    for k,fn in skins.items(): r=T.copy(); r[ok]=fn(T[ok][:,::-1].astype(float),X[ok])[:,::-1]; cv2.imwrite(f'tex/{name}{k}.jpg',np.clip(r[fill[0],fill[1]],0,255).astype('u1')[::-1],[1,90])
    z=m.get('shrink',1.); qp=qp/z; bones=[(n,p,A(j)/z) for n,p,j in bones]; ws=np.pad(ws,((0,0),(0,max(0,4-ws.shape[1])))); si=np.argsort(-ws,axis=1)[:,:4]; sw=np.take_along_axis(ws,si,1); sw/=sw.sum(1,keepdims=True); si=np.where(sw>0,si,0)
    np.savez(f'src/npz/{name}.npz',pos=qp[vm],nor=nq[vm],uv=uv,idx=tt.ravel(),si=si[vm],sw=sw[vm]); json.dump([[n,p,[round(float(x),4) for x in j]] for n,p,j in bones],open(f'src/npz/{name}.json','w')); print(name,len(vm),'vertices',len(tt),'faces',f'{ok.mean():.0%} of texture used',flush=True)
def unbend(m,curve,mask,lock=None): # lock: (which points, how far along) for horns and ears, which turn with the skull; straighten a turned neck: the centre line becomes a straight one, each slice turns with it
    c=A(curve,float); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]; n=400; l=np.linspace(0,L[-1],n); from scipy.interpolate import PchipInterpolator as I; c=I(L,c)(l); d=np.gradient(c,l,axis=0); th=np.arctan2(d[:,0],d[:,1]); th-=th[0]
    p=m['p']; q=p[:,[0,2]]; s=np.zeros(len(p)); i=cKDTree(c).query(q)[1]; s=l[i]; s=np.where(lock[0](*p.T),lock[1],s) if lock else s
    for _ in range(60): s=.4*s+.6*(m['G']@s)
    k=mask(*p.T); a=np.interp(s,l,th)*k; c0=np.c_[np.interp(s,l,c[:,0]),np.interp(s,l,c[:,1])]; c1=np.c_[np.full(len(s),c[0,0]),c[0,1]+s]; w=k[:,None]; o=q-c0; ca,sa=np.cos(-a),np.sin(-a); r=np.c_[ca*o[:,0]+sa*o[:,1],-sa*o[:,0]+ca*o[:,1]]
    new=(c0+(c1-c0)*w)+r; m['p']=np.c_[new[:,0],p[:,1],new[:,1]]
def graph(m): f=m['f']; n=len(m['p']); e=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); e=np.vstack([e,e[:,::-1]]); G=sp.csr_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)); G.data[:]=1; m['G']=sp.diags(1/np.maximum(A(G.sum(1)).ravel(),1))@G; return G
def part(m,src,snk,zone): # the narrowest cut between two bodies that were modelled touching
    G=graph(m).tocoo(); ok=zone[G.row]&zone[G.col]; n=len(m['p']); S,T=n,n+1; a,b=np.flatnonzero(src&zone),np.flatnonzero(snk&zone); C=sp.csr_matrix((np.r_[np.ones(ok.sum()),np.full(len(a)+len(b),99)].astype('i4'),(np.r_[G.row[ok],np.full(len(a),S),b],np.r_[G.col[ok],a,np.full(len(b),T)])),(n+2,n+2)); fl=sp.csgraph.maximum_flow(C,S,T); r=(C-fl.flow).tocsr(); r.data[r.data<0]=0; r.eliminate_zeros(); reach=sp.csgraph.breadth_first_order(r,S,return_predecessors=False); o=np.zeros(n+2,bool); o[reach]=True; print('  narrowest cut',fl.flow_value,'edges'); return o[:n]
@njit(cache=True)
def tight(P): # the smallest skin over a closed loop of points
    n=len(P); W=np.zeros((n,n)); K=np.zeros((n,n),np.int64)
    for g in range(2,n):
        for i in range(n-g):
            k=i+g; best=1e18; at=i+1
            for j in range(i+1,k):
                c=np.cross(P[j]-P[i],P[k]-P[i]); q=W[i,j]+W[j,k]+(c[0]**2+c[1]**2+c[2]**2)**.5
                if q<best: best=q; at=j
            W[i,k]=best; K[i,k]=at
    out=[(0,0,0)]; st=[(0,n-1)]
    while st:
        i,k=st.pop()
        if k-i<2: continue
        j=K[i,k]; out.append((i,j,k)); st.append((i,j)); st.append((j,k))
    return out[1:]
def cap(m): # close the slits a cut leaves
    f=m['f']; e=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); key=set(map(tuple,e.tolist())); nx={}; [nx.setdefault(b,[]).append(a) for a,b in key if (b,a) not in key]; new=[]; k=0
    while nx:
        a=next(iter(nx)); L=[a]; at={a:0}
        while True:
            c=nx.get(L[-1])
            if not c: L=L[:1]; nx.pop(a,None); break
            b=c.pop(); 
            if not c: nx.pop(L[-1])
            if b in at: L=L[at[b]:]; break
            at[b]=len(L); L.append(b)
        if len(L)>2: L=A(L); new.append(L[A(tight(m['p'][L]))]); k+=1
    m['f']=np.vstack([f,*new]); graph(m); print('  closed',k,'slits with',sum(map(len,new)),'faces')
def add(m,p,f): n=len(m['p']); m['p']=np.vstack([m['p'],p]); m['v']=np.vstack([m['v'],((p-m['off'])/m['k'])@m['M'].T]); m['f']=np.vstack([m['f'],f+n]); graph(m); e=np.zeros(len(m['p']),bool); e[n:]=True; return e
def beast(name,m,J,fy,fk,hy,L,neck,tail,rest,skins,faces,size):
    """L: measured legs {side:(fore x, fore z, hoof z, hind hip z, hock (x,y,z), hoof (x,z))}; rest: where hock and hoof should stand"""
    p=m['p']; x,y,z=p.T; B=['body','neck','head','tail','fuL','flL','buL','blL','fuR','flR','buR','blR']; w=np.zeros((len(p),12)); nk,hd=neck(x,y,z); tl=tail(x,y,z); w[:,1]=nk*(1-hd); w[:,2]=nk*hd; w[:,3]=tl; T={b:I0 for b in B}; P={}
    for s,n in ((1,'L'),(-1,'R')):
        fx,fz,fh,hz,hk,ho=L[n]; mid=(L['L'][0]+L['R'][0])/2; g=ss(-.05,.05,s*(x-mid)); g=np.where(y<fy-.14,(s*(x-mid)>0)*1.,g); f=g*ss(fy+.06,fy-.14,y)*ss(.27,.17,np.abs(z-fz-.03))*(1-nk)*(z>-.1); k=ss(fk+.07,fk-.07,y); i=B.index('fu'+n); w[:,i]=f*(1-k); w[:,i+1]=f*k
        tx=s*J['fx']; H=A((fx,fy,fz)); K=A((fx,fk,fz)); F=A((fx,.05,fh)); T['fu'+n]=about(np.eye(3),H,(tx,fy,J['fz'])); K2=K+T['fu'+n][1]; T['fl'+n]=about(align(F-K,(0,-1,J['fh']/(fk-.05))),K,K2); P['fu'+n]=A((tx,fy,J['fz'])); P['fl'+n]=K2
        mid=(L['L'][4][0]+L['R'][4][0])/2; g=ss(-.05,.05,s*(x-mid)); g=np.where(y<fy-.1,(s*(x-mid)>0)*1.,g); H=A((s*J['bx'],hy,hz)); K=A(hk); F=A((ho[0],.05,ho[1])); line=np.where(y>K[1],H[2]+(K[2]-H[2])*(H[1]-y)/(H[1]-K[1]),K[2]+(F[2]-K[2])*(K[1]-y)/(K[1]-F[1]))
        f=g*ss(hy+.04,hy-.30,y)*ss(.30,.18,z-line)*(1-tl)*(z<m.get('split',-.2))*(1-np.exp(-((z-J['ud'])/.13)**2-(x/.13)**2)*(y>.45)); k=ss(K[1]+.08,K[1]-.08,y); i=B.index('bu'+n); w[:,i]=f*(1-k); w[:,i+1]=f*k
        a,b=A((s*J['bx'],*rest[0])),A((s*J['bx'],*rest[1])); H2=A((s*J['bx'],hy,J['bz'])); T['bu'+n]=about(align(K-H,a-H2),H,H2); K2=T['bu'+n][0]@K+T['bu'+n][1]; T['bl'+n]=about(align(F-K,b-a),K,K2); P['bu'+n]=H2; P['bl'+n]=K2
    w[m.get('fixed',np.zeros(len(p),bool)),1:]=0; w[:,0]=np.clip(1-w[:,1:].sum(1),0,1); w=smooth(m,w,18); tr=[T[b] for b in B]; q=pose(p,w,tr); u=np.unique(m['f']); lo=np.sort(q[u,1])[8]; m['pose']=lambda q,w,p0: pose(q,w,tr)-A([0,lo,0]); m['p0']=np.zeros((len(p),1)); P.update(body=A((0,J['top']*.66,0)),neck=A(J['neck']),head=A(J['head']),tail=A(J['tail']))
    par=dict(zip(B,[None,'body','neck','body','body','fuL','body','buL','body','fuR','body','buR'])); m['w']=w; save(name,m,[(b,par[b],P[b]-(A([0,lo,0]) if b[0] in 'fb' and b!='body' else 0)) for b in B],w,skins,faces,size)
def feet(m,top): # follow each leg up from the ground: {L: [(y, x, z)], R: ...} for the fore and the hind pair
    t=trimesh.Trimesh(m['p'],m['f'],process=False); C=[]; h=m.get('foot',.05)
    def cut(y): s=t.section([0,1,0],[0,y,0]); return [c for c in (s.discrete if s is not None else []) if max(np.ptp(c[:,0]),np.ptp(c[:,2]))>.025]
    c=[]; mid=lambda c: c[:,[0,2]].mean(0)
    for q in sorted(cut(h),key=lambda c:-np.ptp(c[:,0])*np.ptp(c[:,2])): c+=[q]*all(np.hypot(*(mid(q)-mid(o)))>.1 for o in c) # an inner wall counts as the same leg
    c=c[:4]; C=[[(h,*c_[:,[0,2]].mean(0))] for c_ in c]; live=[True]*len(c)
    for y in np.arange(h+.03,top,.03):
        S=cut(y)
        for i,l in enumerate(C):
            if not live[i] or not S: continue
            q=min(S,key=lambda c:np.hypot(*(c[:,[0,2]].mean(0)-A(l[-1][1:])))); d=np.hypot(*(q[:,[0,2]].mean(0)-A(l[-1][1:]))); live[i]=d<.11 and np.ptp(q[:,0])<.36
            if live[i]: l.append((y,*q[:,[0,2]].mean(0)))
    C=[A(l) for l in C]; C.sort(key=lambda l:-l[0,2]); return [dict(zip('LR',sorted(p,key=lambda l:-l[0,1]))) for p in (C[:2],C[2:])]
def animal(name,src,S,skins,faces,size=1024,neck=None,head=None,tail=None,tl=None,old=None,height=None,nk=None,fix=None,turn=True,wide=1.): # any four-legged one: fitted enlarged S times, so the cow's distances suit it, onto the skeleton it had
    J={b:A(j)*S for b,_,j in json.load(open(f'src/npz/{old or name}.json'))}; H=(height or np.load(f'src/npz/{old or name}.npz')['pos'][:,1].max())*S; m=load(src,H,turn)
    if fix: fix(m)
    F,B=feet(m,J['buL'][1]*.8); at=lambda l,y,k: np.interp(y,l[:,0],l[:,k]); legs=[l for p in (F,B) for l in p.values()]
    sx=-np.mean([l[-1,1] for l in legs]); sz=(J['fuL'][2]+J['buL'][2])/2-np.mean([l[-1,2] for l in legs]); m['p']+=A([sx,0,sz]); m['off']=m['off']+A([sx,0,sz])
    for l in legs: l[:,1]+=sx; l[:,2]+=sz
    fy,fk,hy,hk=J['fuL'][1],J['flL'][1],J['buL'][1],J['blL'][1]; L={n:(at(F[n],fk,1),at(F[n],fk,2),at(F[n],.05,2),(J['buL'][2]+B[n][-1,2])/2,(at(B[n],hk,1),hk,at(B[n],hk,2)),(at(B[n],.05,1),at(B[n],.05,2))) for n in 'LR'}
    print(name,'legs',{n:[np.round(q,2).tolist() for q in v] for n,v in L.items()},'reach',[round(float(l[-1,0]),2) for l in legs]); m['shrink']=S; m['split']=(max(v[5][1] for v in L.values())+min(v[2] for v in L.values()))/2; spot=lambda a,b: A((0,a[0]*S,a[1]*S+sz)) if a else J[b]
    nj,hj,tj=spot(neck,'neck'),spot(head,'head'),spot(tail,'tail'); ax=hj-nj; n2=ax@ax; T_=(lambda x,y,z: tl(x/S,y/S,(z-sz)/S)) if tl else None; al=lambda y,z: ((y-nj[1])*ax[1]+(z-nj[2])*ax[2])/n2
    j=dict(fx=J['fuL'][0],fz=J['fuL'][2],fh=.03,bx=J['buL'][0],bz=J['buL'][2],ud=-9,top=J['body'][1]/.66,neck=nj,head=hj,tail=tj)
    beast(name,m,j,fy,fk,hy,L,nk or (lambda x,y,z: (ss(.15-.4*wide,.15+.4*wide,al(y,z))*(z>nj[2]-.12*wide**3),ss(.75,1.05,al(y,z)))),T_ or (lambda x,y,z: (np.abs(x)<.12)*(z<tj[2]-.02)*(y<tj[1]+.12)*1.),((hk,J['blL'][2]),(.05,J['blL'][2]+.05)),skins,faces,size); return m
lum=lambda a: a@A([.3,.55,.15]); sat=lambda a: a.max(1)-a.min(1)
def cow():
    m=load('cow1',1.6,True,(.32,0)); x,y,z=m['p'].T; relax(m,ss(.16,.10,np.abs(x))*ss(.82,.74,y)*ss(-.80,-.72,z)*ss(.12,.02,z),500) # a smooth belly, then a proper udder
    unbend(m,[(0,0),(0,.2),(.03,.384),(.16,.533),(.32,.608),(.533,.65),(.747,.672),(1.013,.693)],lambda x,y,z: np.maximum(ss(.52,.80,y)*ss(.15,.40,z),ss(.30,.42,x)*(z>.3)*(y>.75)))
    x,y,z=m['p'].T; relax(m,ss(.42,.52,z)*ss(.5,.6,y)*ss(1.08,.95,y)*ss(1.05,.9,z),60)
    b=trimesh.creation.icosphere(5); u=A(b.vertices); u=np.sign(u)*np.abs(u)**.86; g=1-.10*np.exp(-(u[:,0]/.16)**2)*(u[:,1]<.2)-.05*np.exp(-(u[:,2]/.14)**2)*(u[:,1]<.2); q=u*A([.150,.150,.205])*g[:,None]; q[:,2]-=.05*u[:,1].clip(-1,0)*0+.06*u[:,1]
    for i in (-1,1):
        for j in (-1,1): r=np.hypot(q[:,0]-i*.062,q[:,2]-j*.078-.05); q[:,1]-=(u[:,1]<0)*.062*np.exp(-(r/.0175)**4)
    m['fixed']=add(m,q+A([.0,.735,-.50]),A(b.faces)); bag=cKDTree(m['p'][m['fixed']])
    def coat(k):
        def fn(a,X):
            x,y,z=X.T; L=lum(a); l=L[:,None]; h=(a[:,0]-a[:,2])/(a[:,0]+8); red=np.maximum(ss(.34,.52,h)*ss(165,115,L),ss(72,48,L))[:,None]; pink=(ss(16,34,a[:,0]-a[:,1])*ss(110,150,L)*(x>.80)*(y<1.22))[:,None]; tag=(ss(.55,.75,h)*ss(95,125,L))[:,None]; ud=ss(.030,.006,bag.query(X)[0])[:,None]; a=a*(1-ud)+(a*.25+A([205,150,132])*.75)*ud; white=(1-red)*(1-pink)*(1-ud)
            if k==0: return a
            red=red*(1-tag)*(1-ud)
            if k==3: return a*(1-red)+(l*.60+9)*A([1,.98,1.0])*red
            if k==1: w=(1-red)*(1-pink)*(1-tag)*(1-ud); return a*(1-red-w)+(l*.85+26)*A([1.04,.98,.95])*red+(l*.20+30)*A([1.05,.99,.95])*w
            return a*(1-red-white*.38)+(l+26)*A([1.95,1.28,.80])*red+white*.38*l*A([1.0,.78,.55])
        return fn
    beast('cow',m,dict(fx=.17,fz=.31,fh=.03,bx=.15,bz=-.70,ud=-.45,top=1.5,neck=(0,1.15,.45),head=(0,1.33,.98),tail=(0,1.40,-.90)),.86,.44,1.05,dict(L=(.22,.28,.31,-.72,(.11,.50,-.83),(.13,-.77)),R=(-.15,.32,.34,-.66,(-.12,.50,-.65),(-.14,-.48))),
        lambda x,y,z: (ss(.42,.78,z+(y-1.1)*.3)*ss(.74,.98,y),ss(.88,1.04,z)),lambda x,y,z: (np.abs(x)<np.where(y>.9,.045,.07))*(z<np.where(y>.95,-.905,-.862))*(y<1.32)*1.*~((x>.05)&(z>-.9)&(y<.7)),((.50,-.80),(.05,-.75)),{k:coat(k) for k in range(4)},14000,2048)
def horse():
    m=load('horse1',2.05,True,(.05,0)); unbend(m,[(0,0),(0,.3),(.03,.55),(.09,.75),(.18,.9),(.29,1.05),(.38,1.15)],lambda x,y,z: ss(1.15,1.45,y)*ss(.2,.4,z))
    beast('horse',m,dict(fx=.11,fz=.41,fh=.03,bx=.13,bz=-.64,ud=-9,top=1.92,neck=(0,1.40,.42),head=(0,1.76,.88),tail=(0,1.40,-.92)),.92,.53,1.12,dict(L=(.11,.37,.35,-.68,(.13,.58,-.84),(.14,-.80)),R=(-.06,.40,.48,-.66,(-.11,.58,-.70),(-.12,-.54))),
        lambda x,y,z: (ss(0,.28,(y-1.32)*.6+(z-.42)*.8)*ss(1.1,1.28,y+.25*(z>.72)),ss(.80,.95,z-(y-1.6)*.1)),lambda x,y,z: (np.abs(x)<.13)*(z<-.85-.09*ss(1.0,1.3,y))*(y<1.45)*1.*~((x>.095)&(z>-.93)&(y<.7)),((.58,-.76),(.05,-.71)),{0:lambda a,X: a},16000,2048)
# where each sleeve and hand touches the jacket and the thigh: height, then the back end and the front end (x, z) of the line between them
SLOT={1:[(.795,.250,.052,.202,.117),(.828,.2165,.030,.168,.095),(.86,.2165,.030,.168,.095),(.90,.210,.036,.172,.084),(.94,.210,.000,.187,.066),(.96,.211,.020,.196,.080),(.98,.215,.003,.197,.077),(1.0,.219,-.009,.201,.077),(1.03,.221,-.028,.209,.064),(1.06,.221,-.045,.209,.050),(1.10,.219,-.064,.213,.043),(1.15,.212,-.080,.2145,.024),(1.20,.203,-.096,.209,-.016),(1.28,.212,-.141,.221,.0),(1.36,.217,-.163,.221,-.01),(1.385,.217,-.163,.221,-.01)],
    -1:[(.800,-.238,.045,-.203,.109),(.834,-.203,.026,-.168,.090),(.86,-.203,.026,-.168,.088),(.90,-.203,.026,-.169,.086),(.92,-.199,.008,-.172,.078),(.94,-.205,.0,-.185,.075),(.96,-.217,.02,-.198,.07),(.98,-.217,.0,-.203,.07),(1.0,-.216,-.01,-.207,.06),(1.03,-.2145,-.05,-.2145,.05),(1.06,-.214,-.05,-.214,.05),(1.10,-.213,-.08,-.213,.04),(1.20,-.205,-.1,-.205,.03),(1.28,-.195,-.14,-.195,.0),(1.36,-.21,-.163,-.2,-.045),(1.385,-.21,-.163,-.2,-.045)]}
def carve(m,gap=.005): # cut the arms free as solids, so sleeve and jacket each keep a closed wall; returns which arm each point belongs to
    import manifold3d as M3; make=lambda p,f: M3.Manifold(M3.Mesh(p.astype('f4'),A(f).astype('u4')))
    bow=lambda k,y: (.006 if k<0 else .003)*ss(.945,.925,y) # the right thigh is rounder where the hand lies on it
    def wall(k,V): # a thin curtain from below the hand up to the armpit
        ys=np.r_[np.arange(V[0,0],V[-1,0],.004),V[-1,0]]; R=[]; l=np.r_[-.4,np.linspace(0,1,9),1.4]
        for y in ys: a,b=[A([np.interp(y,V[:,0],V[:,j]) for j in q]) for q in ((1,2),(3,4))]; d=b-a; o=unit(A((d[1],-d[0])))*k; c=a+l[:,None]*d+(bow(k,y)*(1-(2*l-1)**2).clip(0))[:,None]*o; e=o*gap/2; R.append(np.vstack([np.insert(c-e,1,y,1),np.insert(c+e,1,y,1)[::-1]]))
        n=2*len(l); h=(len(R)-1)*n; f=[t for i in range(len(R)-1) for j in range(n) for a,b,c,d in [(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j)] for t in ((a,c,b),(a,d,c))]
        for j in range(len(l)-1): u,v,w,x=j,j+1,n-2-j,n-1-j; f+=[(u,v,w),(u,w,x),(h+u,h+w,h+v),(h+u,h+x,h+w)]
        q=make(np.vstack(R),f); return q if q.volume()>0 else make(np.vstack(R),A(f)[:,::-1])
    t=trimesh.Trimesh(m['p'],m['f'],process=True); s=make(t.vertices,t.faces); ball=lambda c,r: M3.Manifold.sphere(r,24).translate(c)
    def mend(s,lo,hi,r,h=.0015): # fill what a ball of this size cannot reach: the notch in the open front, the pit in the other corner
        lo,hi=A(lo),A(hi); d=3*h; q=s.to_mesh(); t=trimesh.Trimesh(A(q.vert_properties)[:,:3],A(q.tri_verts),process=False); n=np.ceil((hi-lo)/h).astype(int); g=np.stack(np.meshgrid(*[lo[i]+h*np.arange(n[i]) for i in range(3)],indexing='ij'),-1); on=np.zeros(n+2*(k:=int(r/h)+3),bool); on[k:-k,k:-k,k:-k]=Ray(t).contains_points(g.reshape(-1,3)).reshape(n)
        from scipy.ndimage import distance_transform_edt as edt,gaussian_filter as blur; from skimage.measure import marching_cubes as mc; big=edt(~on)<r/h; f=edt(big)-r/h; f=blur(f[k:-k,k:-k,k:-k],1.2); f=np.pad(f,1,constant_values=-1.); v,t,_,_=mc(f,.5); w=make(v*h+lo-h,t); w=w if w.volume()>0 else make(v*h+lo-h,t[:,::-1]); return s+w
    s=mend(s,(.095,.930,.125),(.200,1.075,.235),.08); s=mend(s,(-.135,.952,.095),(-.055,1.005,.165),.016); s=s-M3.Manifold.cube((.10,.04,.12)).translate((.08,.906,.125))
    for k,V in SLOT.items(): w=wall(k,A(V)); assert w.num_tri()>99,w.status(); s=s-w
    s=max(s.decompose(),key=lambda q:q.num_tri()).refine_to_length(.012); q=s.to_mesh(); m['p']=A(q.vert_properties,float)[:,:3]; m['f']=A(q.tri_verts,'i8'); m['v']=((m['p']-m['off'])/m['k'])@m['M'].T; graph(m); x,y,z=m['p'].T; side=np.zeros(len(x),int); near=np.zeros(len(x)); low=m['f'][(y[m['f']]<1.383).all(1)]; lab=sp.csgraph.connected_components(sp.csr_matrix((np.ones(len(low)*2),(np.r_[low[:,0],low[:,1]],np.r_[low[:,1],low[:,2]])),(len(x),len(x))),False)[1]
    for k,V in SLOT.items(): V=A(V); ax,az,bx,bz=(np.interp(y,V[:,0],V[:,j]) for j in range(1,5)); l=np.hypot(bx-ax,bz-az); o=k*((x-ax)*(bz-az)-(z-az)*(bx-ax))/l; u=((x-ax)*(bx-ax)+(z-az)*(bz-az))/l; o=o-bow(k,y)*(1-(2*u/l-1)**2).clip(0); in_=(y>V[0,0]-.012)&(y<1.385); c=lab==lab[np.argmin(np.abs(m['p']-A((k*.33,1.21,-.05))).sum(1))]; assert os.environ.get('LOOSE') or not c[np.argmin(np.abs(m['p']-A((k*.1,.6,.1))).sum(1))],'arm and body still touch'; side[c]=k; near=np.maximum(near,in_*ss(.0075,.0045,np.abs(o))*(u>-.03)*(u<l+.03)) # which side of the cut, and how close to it
    relax(m,near,12); x,y,z=m['p'].T; relax(m,ss(.085,.10,x)*ss(.205,.185,x)*ss(1.10,1.05,y)*ss(.12,.14,z),6); return side
def hand():
    m=load('rancher1',1.92,False,(.02,0))
    if os.path.exists(SRC+'head_views.jpg'): h=json.load(open(SRC+'head.json')); t=m['v'][:,1].max(); m['close']=[(pictures('head'),A(h['centre']),.5/h['half'],lambda q: 40*ss(t-.37,t-.31,q[:,1]),3.)]
    side=m['group']=carve(m); p=m['p']; x,y,z=p.T; n=len(p)
    B=['body','head','fuL','flL','buL','blL','fuR','flR','buR','blR']; w=np.zeros((n,10)); w[:,1]=np.maximum(ss(1.565,1.63,y)*ss(.15,.11,np.hypot(x,z+.02)),ss(1.67,1.70,y)); T=[I0]*10; J=dict(body=(0,1.0,0),head=(0,1.59,-.03))
    for s,sh,el,wr in ((1,(.212,1.505,-.085),(.262,1.21,-.055),(.245,.965,.055)),(-1,(-.215,1.505,-.085),(-.285,1.21,-.055),(-.268,.965,.055))):
        n='L' if s>0 else 'R'; sh,el,wr=A(sh),A(el),A(wr); arm=np.where(y<1.36,(side==s)*1.,ss(-.035,.035,s*x-np.interp(y,[1.36,1.45,1.52,1.58],[.214,.205,.180,.165]))*ss(1.60,1.54,y)); k=ss(.06,-.06,(p-el)@unit(sh-el)); i=B.index('fu'+n); w[:,i]=arm*(1-k); w[:,i+1]=arm*k
        T[i]=about(align(el-sh,(s*.10,-1,.03)),sh); e2=T[i][0]@el+T[i][1]; T[i+1]=about(align(wr-el,(s*.02,-1,.20)),el,e2); J['fu'+n]=sh; J['fl'+n]=e2
        leg=ss(.975,.82,y)*(side==0)*np.where(y<.82,(s*x>0)*1.,ss(-.03,.03,s*x)); k=ss(.60,.46,y); i=B.index('bu'+n); w[:,i]=leg*(1-k); w[:,i+1]=leg*k; H=A((s*.10,.95,-.01)); K=A((.20,.52,.02)) if s>0 else A((-.14,.52,.01)); F=A((.225,.12,-.05)) if s>0 else A((-.19,.12,-.075))
        T[i]=about(align(K-H,(s*.045,-1,.03)),H); K2=T[i][0]@K+T[i][1]; T[i+1]=about(rot((0,1,0),-20 if s>0 else 4)@align(F-K,(s*.03,-1,-.10)),K,K2); J['bu'+n]=H; J['bl'+n]=K2
    w[:,0]=np.clip(1-w[:,1:].sum(1),0,1); w=smooth(m,w,14); m['p0']=np.zeros((len(p),1)); q=pose(p,w,T); lo=np.sort(q[np.unique(m['f']),1])[8]; m['pose']=lambda q,w,p0: pose(q,w,T)-A([0,lo,0]); par=dict(body=None,head='body',fuL='body',flL='fuL',buL='body',blL='buL',fuR='body',flR='fuR',buR='body',blR='buR')
    at=cKDTree(np.c_[m['p'],.03*normals(m['p'],m['f'])]); S1,S2=(A(SLOT[k]) for k in (1,-1)); arc=lambda x,z: np.arctan2(z+.02,np.abs(x))
    def clean(a,X): # paint what no picture shows: the jacket under the arms, the filled corner, the lining, the denim beside the hands
        x,y,z=X.T; n=m['facing']; arm=side[at.query(np.c_[X,.03*n],workers=-1)[1]].copy(); a=a.copy()
        for k,V in ((1,S1),(-1,S2)): ax,az,bx,bz=(np.interp(y,V[:,0],V[:,j]) for j in range(1,5)); ox,oz=k*(bz-az),-k*(bx-ax); arm[(arm==k)&(y<.95)&(((x-ax)*ox+(z-az)*oz)<.012*np.hypot(ox,oz))&(n[:,0]*ox+n[:,2]*oz>0)]=0 # the leg's side of the cut
        l=lum(a); warm=a[:,0]>a[:,2]+4; hand=(arm!=0)&(y<np.where(x>0,.957-.19*x+.043*z,.988+.174*x-.024*z)-.003); jean=(arm==0)&(y<np.where(z<.02,.918,np.where(x>0,.950,.940)))&(y>.40)&~((x>.09)&(z>.118)); D=A([.62,.98,1.42])
        d=jean&(warm|(l<26)&(np.abs(x)>.14)&(y>.82))&(np.abs(x)>.09); a[d]=np.clip(l[d],42,110)[:,None]*D; k=hand&~warm; tone=np.median(a[hand&warm&(l>45)],0); a[k]=tone*(np.clip(l[k],45,80)/lum(tone[None]))[:,None]
        src=np.flatnonzero(jean&(y>.62)&(y<.795)&(np.abs(x)>.08)); bad=np.flatnonzero(jean&(y>=.795)&(np.abs(x)>.095)&(z>-.06)); f=(ss(.795,.83,y[bad])*ss(.095,.13,np.abs(x[bad]))*ss(-.06,-.01,z[bad]))[:,None]; j=cKDTree(X[src]).query(X[bad]*A([1,-1,1])+A([0,1.59,0]))[1]; a[bad]=a[bad]*(1-f)+a[src[j]]*f # denim, mirrored up from just below
        coat=(arm==0)&(y>.952)&(y<1.375)&(np.abs(x)>.10); t=arc(x,z); outer=n[:,0]*np.sign(x)*.8+n[:,2]*.5*np.sign(z+.02)>.0
        for k,V in ((1,S1),(-1,S2)): # the side of the jacket: the back carried forward, the front carried back, met in the middle
            b0=arc(np.interp(y,V[:,0],V[:,1]),np.interp(y,V[:,0],V[:,2])-.03); b1=arc(np.interp(y,V[:,0],V[:,3]),np.interp(y,V[:,0],V[:,4])+.045); q=coat&outer&(k*x>0); bad=np.flatnonzero(q&(t>b0)&(t<b1)); good=np.flatnonzero(q&((t<b0)|(t>b1))&(l>45)); g=good[t[good]<b0[good]]; h=good[t[good]>b1[good]]; T,Y=t[bad],y[bad]
            near4=lambda u,v,w: np.median(a[u[cKDTree(v).query(w,k=5)[1]]],1); c0=near4(g,np.c_[t[g]*.2,y[g]],np.c_[(2*b0[bad]-T)*.2,Y]); c1=near4(h,np.c_[t[h]*.2,y[h]],np.c_[(b1[bad]+(b1[bad]-T)*.45)*.2,Y]); u=ss(.25,.85,(T-b0[bad])/(b1[bad]-b0[bad]))[:,None]; e=(ss(0,.05,T-b0[bad])*ss(0,.05,b1[bad]-T))[:,None]; a[bad]=a[bad]*(1-e)+(c0*(1-u)+c1*u)*e
        for k in (1,-1): # the inside of each sleeve, from its outside
            q=(arm==k)&~hand&(y<1.375); u=ss(.30,-.10,k*n[:,0])*ss(1.375,1.34,y); bad=np.flatnonzero(q&(u>0)); g=np.flatnonzero(q&(k*n[:,0]>.30)&(l>50)); c=k*np.interp(y[bad],[.95,1.2],[.258,.272]); w=u[bad][:,None]; a[bad]=a[bad]*(1-w)+w*np.median(a[g[cKDTree(X[g]).query(np.c_[2*c-x[bad],y[bad],z[bad]],k=3)[1]]],1)
        l=lum(a); q=(arm==0)&(x>.095)&(z>.11)&(y>.93)&(y<1.09)&outer; bad=np.flatnonzero(q&(y<1.03)&((l<78)|~(a[:,0]>a[:,2]+22))); g=np.flatnonzero(q&(y>1.0)&(l>85)&(a[:,0]>a[:,2]+22)); r=np.flatnonzero(q&(y<1.03)); bad=r[cKDTree(X[bad]).query(X[r])[0]<.006]; a[bad]=a[g[cKDTree(X[g]).query(X[bad]+A([.004,.075,0]))[1]]] # the filled corner, from the cloth above it
        l=lum(a); q=np.flatnonzero(coat&outer&(np.abs(x)>.12)&(y<1.36)); j=cKDTree(X[q]).query(X[q],k=40)[1]; v=np.median(l[q][j],1); o=l[q]<v*.62; a[q[o]]=np.median(a[q][j[o]],1) # specks
        q=(arm==0)&(x>.095)&(y>.93)&(y<1.32)&(z>.03)&(n[:,0]*.85+n[:,2]*.5<-.25)&~(y<.952)|(arm==0)&(x>.095)&(z>.118)&(y<.952)&(n[:,0]*.85+n[:,2]*.5<-.25); a[q]=(np.clip(lum(a[q]),24,34))[:,None]*A([1.18,.97,.78]); return a
    def wade(a,X): # an older neighbour: oxblood jacket, dark felt hat, grey whiskers
        a=clean(a,X); x,y,z=X.T; l=lum(a)[:,None]; r=np.hypot(x,z); face=(z>.02)&(np.abs(x)<.075)&(y<1.765); hat=((y>1.785)|((y>1.70)&(r>.125)&~face)|((y>1.66)&(sat(a)<62)&(lum(a)>135)&~face))[:,None]*1.; warm=ss(8,22,a[:,0]-a[:,2]); cuff=np.where(x>0,.957-.19*x+.043*z,.988+.174*x-.024*z); buckle=(np.abs(x-.03)<.062)&(np.abs(y-1.07)<.045)&(z>.08); coat=((y>np.where(np.abs(x)>.19,cuff,.905))&(y<1.63)&~((np.abs(x)<.060)&(y>1.55)&(z>-.02))&~buckle)*warm; coat=coat[:,None]; a=a*(1-coat)+l/118*A([122,38,30])*coat; return a*(1-hat)+l/190*A([84,62,46])*hat
    save('hand',m,[(b,par[b],A(J[b])-(A([0,lo,0]) if b!='body' else 0)) for b in B],w,{0:wade,1:clean},18000,2048)
def turned(S,c,z0,z1,y0,lock,arc,side=9): # the head looks to one side in the picture; bring it round to the front
    return lambda m: unbend(m,A(c)*S,lambda x,y,z: np.maximum(ss(z0*S,z1*S,z)*ss(y0*S,(y0+.08)*S,y),((y>lock*S)|((x>side*S)&(z>z0*S)))*1.),(lambda x,y,z: y>lock*S,arc*S))
def dull(m,box,k): x,y,z=m['p'].T; a,b,c,d,e,f=box; relax(m,ss(a-.03,a+.03,x)*ss(b+.03,b-.03,x)*(y>c)*ss(d+.03,d-.03,y)*ss(e-.03,e+.03,z)*ss(f+.03,f-.03,z),k)
def pig():
    S=2.2; t=turned(S,[(-.10,-.1),(-.10,.08),(-.06,.22),(.03,.36),(.15,.48),(.28,.60)],.06,.26,.36,.78,.42,.16)
    def fix(m): x,y,z=(m['p']/S).T; b=(np.abs(x+.10)<.09)&(y<.32)&(y>.15)&(z>-.40)&(z<-.18); m['p'][b,1]=.315*S; dull(m,A([-.19,-.01,.1,.36,-.40,-.16])*S,60); t(m)
    def black(a,X): # a saddleback: dark, with a pale band over the shoulder
        x,y,z=X.T/S; l=lum(a)[:,None]; w=z+.03*np.sin(9*y+4*x); b=(ss(.02,.05,w)*ss(.24,.21,w))[:,None]; return a*b+(l*.22+14)*A([1.04,1.,.98])*(1-b)
    animal('pig','pig14',S,{0:lambda a,X: a*.86+lum(a)[:,None]*.14,1:black},9000,height=.95,fix=fix,tail=(.70,-.55),neck=(.60,.22),head=(.66,.42))
def fleece(X,r=.026,seed=3): # small woolly clumps: light in the middle of each, dark where they meet
    lo,hi=X.min(0),X.max(0); n=int(np.prod(hi-lo)/r**3*1.6); q=np.random.default_rng(seed).random((n,3))*(hi-lo)+lo; q=q[cKDTree(X[::7]).query(q)[0]<r]; d=cKDTree(q).query(X,k=2,workers=-1)[0]; e=ss(0,.55,(d[:,1]-d[:,0])/r); return .62*e+.38*ss(1.0,.15,d[:,0]/r)
def sheep():
    S=1.7; t=turned(S,[(-.12,-.1),(-.12,.18),(-.07,.35),(.03,.47),(.15,.555),(.30,.63)],.18,.36,.40,1.09,.42,.24); was={}
    def fix(m): # the picture has a turned head and a hood of wool behind it: turn the head, sink the hood, slim the neck, smooth what hung down
        was.update(at=cKDTree(m['p']-m['off']),m=m); dull(m,A([-.2,-.02,.2,.41,-.40,-.12])*S,120); t(m); q=m['p']/S; x,y,z=q.T
        top=np.interp(z,[.15,.20,.25,.30,.35,.55],[.98,1.09,1.13,1.16,1.18,1.20]); want=np.interp(z,[.0,.15,.25,.35,.45,.53,.60],[.98,.98,.985,1.01,1.05,1.11,1.20]); k=(y>.70)*(z>.0)*(z<.60); y=np.where(k,.70+(y-.70)*(want-.70)/(np.where(z<.15,.98,top)-.70),y)
        g=1-(.34*ss(.20,.44,z)*ss(.62,.80,y)+.14*ss(.24,.44,z)*ss(.80,.62,y))*ss(.66,.56,z); x=-.10+(x+.10)*g; z=z-.10*ss(.36,.52,z)*ss(.80,.58,y)
        m['p']=np.c_[x,y,z]*S; relax(m,ss(.06,.18,z)*ss(.60,.50,z)*ss(.44,.54,y),160); relax(m,ss(.46,.52,z)*ss(.70,.64,z)*ss(1.07,1.12,y)*(np.abs(x+.10)<.10),40); was['now']=m['p']/S
    def wool(a,X):
        x,y,z=X.T/S; l=lum(a)[:,None]; n=was['now'][was['at'].query(X-was['m']['off'],workers=-1)[1]]; face=ss(.545,.60,n[:,2]+.15*(n[:,1]-.95))*ss(.66,.72,n[:,1]); k=(ss(.40,.47,y)*(1-face))[:,None]; X=X+.012*np.sin(X[:,[1,2,0]]*70)+.006*np.sin(X[:,[2,0,1]]*190); f=(.5*fleece(X,.045)+.3*fleece(X,.022,5)+.2*fleece(X,.011,7))[:,None]; return a*(1-k)+k*((.84*A([226,216,194])*(.70+.40*f)*(.80+.22*ss(.42,.75,y)[:,None])+.16*l*A([1.0,.955,.86])))
    animal('sheep','sheep11',S,{0:wool},9000,height=1.2,fix=fix,neck=(.68,.26),head=(1.0,.50),tail=(.80,-.58),wide=1.6,tl=lambda x,y,z: (np.abs(x)<.09)*(z<-.60)*(y<.8)*(y>.46)*1.)
def goat():
    S=1.75; t=turned(S,[(-.02,-.1),(-.02,.24),(0.,.36),(.06,.46),(.14,.55),(.20,.61)],.22,.38,.62,1.02,.44,.18)
    def brown(a,X): # a tan coat, darker along the back and down the legs
        x,y,z=X.T/S; l=lum(a)[:,None]; horn=(ss(1.03,1.06,y)*ss(150,110,lum(a)))[:,None]; k=(1-.45*ss(.80,.98,y)*ss(.35,.25,z)-.4*ss(.36,.24,y))[:,None]; return a*horn+(l*.80+8)*A([.98,.77,.58])*k*(1-horn)
    animal('goat','goat13',S,{0:lambda a,X: a,1:brown},9000,height=1.2,fix=lambda m: (relax(m,(m['p'][:,1]<.62*S)&(m['p'][:,1]>.12*S),12),t(m)),neck=(.86,.28),head=(1.02,.44),tail=(.88,-.50))
def deer(name,src,skin,h): # the doe is the buck without his antlers
    S=1.1; t=turned(S,[(-.13,-.1),(-.13,.28),(-.10,.50),(-.02,.65),(.10,.77),(.28,.92)],.30,.50,.95,1.40,.72,.30)
    def fix(m):
        if h<1.7:
            q=m['p']/S; f=m['f']; cut=q[:,1]>1.495
            for a,b in ((A([.025,1.42,.745]),A([-.06,1.50,.785])),(A([.118,1.42,.625]),A([.165,1.50,.585]))): k=((q-a)@(b-a)/((b-a)@(b-a))).clip(0,1)[:,None]; cut|=(np.linalg.norm(q-a-k*(b-a),axis=1)<.043)&(q[:,1]>1.40)
            f=f[~cut[f].any(1)]; m['f']=f; lab=sp.csgraph.connected_components(graph(m),False)[1]; m['f']=f[lab[f[:,0]]==np.bincount(lab[f[:,0]]).argmax()]; cap(m); y=m['p'][:,1]/S; relax(m,(y>1.385)*(np.hypot(q[:,0]-.07,q[:,2]-.69)<.115)*1.,25)
        t(m)
    m=animal(name,src,S,{0:skin},9000,old='buck',height=1.9,fix=fix,neck=(1.06,.40),head=(1.32,.66),tail=(1.08,-.56),tl=lambda x,y,z: (np.abs(x-.05)<.07)*(z<-.78)*(y>.64)*1.)
def buck(): deer('buck','buck11',lambda a,X: a,1.9)
def doe(): deer('doe','buck11',lambda a,X: a*A([1.06,.97,.88]),1.5)
def coyote():
    S=2.0; t=turned(S,[(-.05,-.1),(-.05,.14),(-.01,.28),(.05,.40),(.11,.49),(.165,.56)],.14,.30,.45,.86,.42,.15)
    animal('coyote','coyote13',S,{0:lambda a,X: a},9000,height=1.0,fix=t,neck=(.66,.24),head=(.80,.40),tail=(.66,-.44),tl=lambda x,y,z: (np.hypot(x-.02,(z+np.interp(y,[.12,.25,.35,.5,.68],[.50,.48,.48,.47,.45]))*.9)<np.interp(y,[.12,.25,.35,.5,.6,.7],[.045,.085,.095,.09,.07,.05]))*(y>.11)*(y<.72)*(z<-.36)*~((x<-.02)&(z>-.495)&(y<.38))*1.)
def bird(name,src,S,skins,faces,size=1024,neck=None,head=None,tail=None,belly=None,height=None,foot=.14,back=-9.): # back: anything behind this is tail, down to the ground; two legs, fitted enlarged S times
    J={b:A(j)*S for b,_,j in json.load(open(f'src/npz/{name}.json'))}; o=np.load(f'src/npz/{name}.npz')['pos']; m=load(src,(height or o[:,1].max())*S,True); t=trimesh.Trimesh(m['p'],m['f'],process=False); knee=J['blL'][1]; hip=J['buL'][1]
    def legs(y): c=sorted([c for c in t.section([0,1,0],[0,y,0]).discrete if c[:,2].mean()>back],key=lambda c:-np.ptp(c[:,0])*np.ptp(c[:,2]))[:2]; return sorted([c_[:,[0,2]].mean(0) for c_ in c],key=lambda q:-q[0])
    lo,hi=legs(foot),legs(knee); sh=A([-(hi[0][0]+hi[1][0])/2,0,-(hi[0][1]+hi[1][1])/2+J['buL'][2]]); m['p']+=sh; m['off']=m['off']+sh; lo=[q+sh[[0,2]] for q in lo]; hi=[q+sh[[0,2]] for q in hi]; print(name,'legs low',np.round(lo,2).tolist(),'knee',np.round(hi,2).tolist()); m['shrink']=S
    p=m['p']; x,y,z=p.T; B=['body','neck','head','tail','buL','blL','buR','blR']; w=np.zeros((len(p),8)); nj,hj,tj=(A((0,*neck)) if neck else J['neck']),(A((0,*head)) if head else J['head']),(A((0,*tail)) if tail else J['tail']); ax=hj-nj; al=((y-nj[1])*ax[1]+(z-nj[2])*ax[2])/(ax@ax); nk=ss(-.25,.6,al)*(z>nj[2]-.15)*(y>hip); hd=ss(.75,1.05,al); w[:,1]=nk*(1-hd); w[:,2]=nk*hd; w[:,3]=ss(tj[2]+.10,tj[2]-.10,z)*((y>hip*.9)|(back>-9)); T=[I0]*8; P=dict(body=J['body'],neck=nj,head=hj,tail=tj); by=belly or hip*.92
    for i,(n,s_) in enumerate((('L',1),('R',-1))):
        q,k=lo[i],hi[i]; H=A((k[0],hip,k[1])); K=A((k[0],knee,k[1])); F=A((q[0],.14,q[1])); line=np.c_[np.interp(y,[.14,knee],[q[0],k[0]]),np.interp(y,[.14,knee],[q[1],k[1]])]; near=ss(.34,.20,np.hypot(x-line[:,0],z-line[:,1])); f=(z>back+sh[2])*np.where(y<by-.12,(s_*(x-(lo[0][0]+lo[1][0])/2)>0)*1.,near*ss(by+.10,by-.10,y)*ss(-.03,.03,s_*x)); kk=ss(.06,-.06,y-knee); j=B.index('bu'+n); w[:,j]=f*(1-kk); w[:,j+1]=f*kk; w[:,3]*=1-f
        H2=A((s_*J['buL'][0],hip,J['buL'][2])); T[j]=about(np.eye(3),H,H2); K2=K+T[j][1]; T[j+1]=about(align(F-K,(0,-1,.02)),K,K2); P['bu'+n]=H2; P['bl'+n]=K2
    w[:,0]=np.clip(1-w[:,1:].sum(1),0,1); w=smooth(m,w,10); q=pose(p,w,T); lo_=np.sort(q[np.unique(m['f']),1])[8]; m['pose']=lambda q,w,p0: pose(q,w,T)-A([0,lo_,0]); m['p0']=np.zeros((len(p),1)); par=dict(zip(B,[None,'body','neck','body','body','buL','body','buR'])); m['w']=w; save(name,m,[(b,par[b],P[b]-(A([0,lo_,0]) if b[0]=='b' and b!='body' else 0)) for b in B],w,skins,faces,size); return m
def yaw(m,d): # the whole body stands at an angle in the picture: turn it square
    R=rot((0,1,0),d); m['p']=m['p']@R; m['M']=m['M']@R; m['off']=m['off']@R
def bones(name,body,neck,head,tail,fu,fl,bu,bl): json.dump([['body',None,[0,*body]],['neck','body',[0,*neck]],['head','neck',[0,*head]],['tail','body',[0,*tail]]]+[r for s,n in ((1,'L'),(-1,'R')) for r in (['fu'+n,'body',[s*fu[0],*fu[1:]]],['fl'+n,'fu'+n,[s*fl[0],*fl[1:]]],['bu'+n,'body',[s*bu[0],*bu[1:]]],['bl'+n,'bu'+n,[s*bl[0],*bl[1:]]])],open(f'src/npz/{name}.json','w'))
def bear():
    bones('bear',(.62,0),(.80,.36),(.94,.58),(.86,-.66),(.17,.60,.34),(.17,.32,.35),(.16,.62,-.42),(.16,.32,-.50))
    animal('bear','bear21',1.7,{0:lambda a,X: a*A([.80,.76,.74])},10000,height=1.12,neck=(.80,.26),head=(.92,.50),tl=lambda x,y,z: (z<-9)*1.)
def wolf(): animal('wolf','wolf21',2.0,{0:lambda a,X: a*A([.94,.93,.92])},10000,old='coyote',height=1.0,neck=(.76,.22),head=(.86,.40),tail=(.68,-.50),tl=lambda x,y,z: (np.abs(x)<.055)*(z<np.interp(y,[.1,.3,.5,.7],[-.53,-.53,-.52,-.55]))*(y>.09)*(y<.70)*1.)
def moose():
    bones('moose',(1.12,0),(1.36,.42),(1.70,.84),(1.36,-.92),(.16,1.04,.30),(.16,.56,.30),(.16,1.12,-.58),(.16,.64,-.72))
    def nk(x,y,z): u=ss(1.70,1.80,y); a=((y-1.36)*.34+(z-.50)*.42)/.292; n=ss(-.25,.55,a)*(z>.2); return np.maximum(n,u),np.maximum(ss(.72,1.02,a),u)
    animal('moose','moose23',1.0,{0:lambda a,X: a},14000,size=2048,old='moose',height=2.4,fix=lambda m: yaw(m,MOOSE),neck=(1.36,.34),head=(1.70,.76),nk=nk,tail=(1.36,-1.02),tl=lambda x,y,z: (z<-9)*1.)
MOOSE=-11.
def smoothneck(m): x,y,z=m['p'].T; relax(m,ss(.10,.22,z)*ss(.66,.54,z)*ss(.60,.72,y)*ss(1.47,1.40,y)*(z>.10),160)
def calf():
    t=turned(1.,[(-.21,-.1),(-.21,.14),(-.16,.31),(-.07,.46),(.05,.60),(.16,.74),(.24,.90)],.12,.34,.80,1.40,.80)
    def coat(k):
        def fn(a,X):
            L=lum(a); l=L[:,None]; h=(a[:,0]-a[:,2])/(a[:,0]+8); red=(ss(.30,.46,h)*ss(185,130,L))[:,None]; w=1-red
            if k==0: return a
            if k==3: return a*w+(l*.45+6)*A([1,.98,1.0])*red
            if k==1: return (l*.24+16)*A([1.04,.99,.96])
            return a*w*.62+w*.38*l*A([1.0,.80,.58])+(l+26)*A([1.80,1.25,.82])*red
        return fn
    animal('calf','calf24',1.0,{k:coat(k) for k in range(4)},10000,old='cow',height=1.58,fix=lambda m: (t(m),smoothneck(m)),neck=(1.06,.24),head=(1.30,.54),tail=(1.22,-.78),tl=lambda x,y,z: (np.abs(x)<.075)*(z<-.80)*(y<1.26)*1.)
def piglet():
    S=2.2; t=turned(S,[(-.14,-.1),(-.14,.05),(-.10,.18),(-.01,.30),(.10,.40),(.22,.50)],.04,.22,.36,.78,.42,.16)
    def black(a,X): # a saddleback: dark, with a pale band over the shoulder
        x,y,z=X.T/S; l=lum(a)[:,None]; w=z+.03*np.sin(9*y+4*x); b=(ss(-.02,.01,w)*ss(.20,.17,w))[:,None]; return a*b+(l*.20+12)*A([1.04,1.,.98])*(1-b)
    animal('piglet','piglet23',S,{0:lambda a,X: a*.9+lum(a)[:,None]*.1,1:black},8000,old='pig',height=.95,fix=lambda m: (m.update(foot=.11),t(m)),neck=(.55,.16),head=(.62,.34),tail=(.66,-.50))
def hen():
    S=5.
    def white(a,X): # white, with a dark neck and tail; red comb and yellow legs kept
        x,y,z=X.T/S; l=lum(a)[:,None]; red=((ss(40,75,a[:,0]-a[:,1])*ss(35,5,a[:,1]-a[:,2])*(y>.37)*(z>.08))+ss(.095,.085,y)).clip(0,1)[:,None]; d=(.85*ss(.24,.31,y)*ss(.03,.08,z)*ss(.40,.37,y)+.9*ss(-.10,-.14,z)*ss(.24,.30,y)).clip(0,1)[:,None]; return a*red+((l*.55+112)*A([1.,.98,.93])*(1-d)+(l*.30+14)*d)*(1-red)
    bird('hen','hen12',S,{0:lambda a,X: a,1:white},8000,height=.46)
def chick():
    import shutil; shutil.copy('src/npz/hen.npz','src/npz/chick.npz'); J=json.load(open('src/npz/hen.json')); json.dump([[b,p,[j[0]*1.25,{'bu':.155,'bl':.075}.get(b[:2],j[1]),j[2]]] if b!='body' else [b,p,[0,.21,0]] for b,p,j in J],open('src/npz/chick.json','w'))
    bird('chick','chick22',5.,{0:lambda a,X: a},6000,height=.46,belly=.60,neck=(1.45,.35),head=(1.80,.62),tail=(1.60,-.85))
def rooster(): bird('rooster','rooster11',5.,{0:lambda a,X: a},8000,height=.58)
def like(name,other,k,**at): # a skeleton borrowed from a relative, scaled, with some joints moved
    J=json.load(open(f'src/npz/{other}.json')); json.dump([[b,p,at.get(b,[q*k for q in j])] for b,p,j in J],open(f'src/npz/{name}.json','w'))
def person(name,src,height,skin=lambda a,X:a,faces=14000): # townsfolk with hands on hips: they breathe, sway and look round, arms and legs stay as modelled
    m=load(src,height,False); x,y,z=m['p'].T; mid=m['p'][(y<.12*height)].mean(0); m['p']-=A([mid[0],0,mid[2]]); m['off']=m['off']-A([mid[0],0,mid[2]]); x,y,z=m['p'].T; B=['body','head']; w=np.zeros((len(x),2)); w[:,1]=ss(.835*height,.875*height,y); w[:,0]=1-w[:,1]; w=smooth(m,w,14); m['p0']=np.zeros((len(x),1)); m['pose']=lambda q,w,p0: q
    save(name,m,[('body',None,A([0,.55*height,0])),('head','body',A([0,.845*height,-.01]))],w,{0:skin},faces,2048)
def grid(name,src,h,skins,at,flip=0.,curve=None,z=(.3,.5),low=.8,lock=None,arc=0.,pre=None,tl=None,faces=9000,foot=.05,wide=1.,size=1024): # the second batch, measured on a grid where every animal stands 1.8 high and in the middle; h: how tall it really is
    S=1.8/h; u=lambda t: tuple(v/S for v in t); bones(name,(at['fu'][1]/S*1.1,0),*(u(at[k]) for k in ('neck','head','tail','fu','fl','bu','bl')))
    def fix(m):
        yaw(m,flip); p=m['p'][np.unique(m['f'])]; c=(p.max(0)+p.min(0))/2*A([1,0,1]); m['p']=m['p']-c; m['off']=m['off']-c; m['foot']=foot
        if pre: pre(m)
        if curve: unbend(m,curve,lambda x,y,z_: np.maximum(ss(*z,z_)*ss(low,low+.08,y),lock(x,y,z_)*1. if lock else 0.),(lock,arc) if lock else None)
    return animal(name,src,S,skins,faces,size,old=name,height=h,fix=fix,neck=u(at['neck']),head=u(at['head']),tail=u(at['tail']),tl=(lambda x,y,z: tl(x*S,y*S,z*S)*1.) if tl else (lambda x,y,z: (z<-9)*1.),wide=wide)
same=lambda a,X: a
def bull():
    def coat(k):
        def fn(a,X): L=lum(a); l=L[:,None]; h=(a[:,0]-a[:,2])/(a[:,0]+8); red=(ss(.34,.50,h)*ss(170,120,L))[:,None]; return a if k==0 else (a*(1-red)+(l*.55+8)*A([1,.98,1.0])*red if k==3 else (l*.26+14)*A([1.05,.99,.95]))
        return fn
    grid('bull','bull33',1.78,{0:coat(0),1:coat(1)},dict(neck=(1.12,.42),head=(1.28,.86),tail=(1.3,-1.10),fu=(.20,.82,.30),fl=(.20,.45,.30),bu=(.20,1.0,-.92),bl=(.20,.52,-1.04)),curve=[(-.07,-.1),(-.07,.40),(-.03,.62),(.05,.85),(.17,1.12)],z=(.35,.6),lock=lambda x,y,z: (y>1.42)&(z>.6),arc=.98,pre=lambda m: dull(m,(-.26,.14,.42,.74,-.88,-.28),260),tl=lambda x,y,z: (np.abs(x+.05)<.06)*(z<-1.10),faces=14000,size=2048,wide=1.4)
def lamb(): grid('lamb','lamb31',.60,{0:lambda a,X: a*A([1.,.985,.95])},dict(neck=(1.18,.40),head=(1.45,.62),tail=(1.25,-.85),fu=(.13,.82,.20),fl=(.13,.46,.20),bu=(.13,.92,-.60),bl=(.13,.50,-.72)),curve=[(-.03,-.1),(-.03,.35),(.02,.50),(.10,.66),(.20,.80),(.29,.93)],z=(.35,.6),low=.95,lock=lambda x,y,z: (y>1.5)&(z>.2),arc=.80,tl=lambda x,y,z: (np.abs(x+.05)<.1)*(z<-.84)*(y>.9))
def kid():
    def brown(a,X): l=lum(a)[:,None]; w=ss(110,170,lum(a))[:,None]; return a*(1-w)+w*(l*.62+8)*A([1.02,.82,.62])
    grid('kid','kid31',.58,{0:same,1:brown},dict(neck=(1.18,.40),head=(1.42,.62),tail=(1.2,-.78),fu=(.12,.78,.26),fl=(.12,.43,.26),bu=(.12,.87,-.56),bl=(.12,.48,-.68)),curve=[(-.06,-.1),(-.06,.35),(-.02,.50),(.08,.65),(.20,.80),(.31,.95)],z=(.35,.6),low=.9,lock=lambda x,y,z: (y>1.5)&(z>.35),arc=.80,tl=lambda x,y,z: (z<-.78)*(y>1.05))
def foal(): grid('foal','foal33',1.40,{0:same},dict(neck=(1.18,.20),head=(1.50,.50),tail=(1.2,-.62),fu=(.10,.86,.20),fl=(.10,.50,.20),bu=(.11,.96,-.42),bl=(.11,.55,-.58)),curve=[(-.10,-.1),(-.10,.28),(-.05,.40),(.04,.53),(.15,.64),(.27,.75)],z=(.15,.4),low=1.05,lock=lambda x,y,z: (y>1.62)&(z>.4),arc=.80,tl=lambda x,y,z: (np.abs(x+.12)<.05)*(z<-.62)*(y>.4)*(y<1.2),faces=12000,size=2048)
def boar():
    def black(a,X): z=X[:,2]*1.8+.03*np.sin(9*X[:,1]); l=lum(a)[:,None]; b=(ss(.05,.10,z)*ss(.45,.40,z))[:,None]; return a*.9*b+(l*.20+12)*A([1.04,1.,.98])*(1-b)
    grid('boar','boar32',1.02,{0:lambda a,X: a*.86+lum(a)[:,None]*.12,1:black},dict(neck=(1.12,.55),head=(1.08,.98),tail=(1.45,-1.36),fu=(.20,.86,.34),fl=(.20,.46,.34),bu=(.20,.98,-1.02),bl=(.20,.50,-1.16)),tl=lambda x,y,z: (np.abs(x)<.07)*(z<-1.38)*(y>1.),wide=1.3)
def ram(): grid('ram','ram33',1.22,{0:lambda a,X: a*A([1.,.97,.90])},dict(neck=(1.10,.46),head=(1.35,.70),tail=(1.1,-.94),fu=(.16,.72,.34),fl=(.16,.40,.34),bu=(.16,.84,-.72),bl=(.16,.46,-.86)),flip=180.,curve=[(.02,-.1),(.02,.35),(0,.55),(-.06,.70),(-.16,.84),(-.32,1.02)],z=(.35,.6),low=.85,lock=lambda x,y,z: ((y>1.36)&(z>.05))|((np.abs(x)>.33)&(z>.05)&(y>.98)),arc=.86,tl=lambda x,y,z: (np.abs(x-.13)<.1)*(z<-.95)*(y>.65),wide=1.6)
def billy():
    def down(m): x,y,z=m['p'].T; m['p'][:,1]-=.075*ss(-.25,.1,z)*ss(.95,.6,y); dull(m,(-.2,.2,.38,.66,-.50,-.20),160)
    grid('billy','billy34',1.32,{0:lambda a,X: a*A([.97,.93,.88])},dict(neck=(1.12,.36),head=(1.36,.68),tail=(1.2,-.80),fu=(.13,.80,.20),fl=(.13,.42,.20),bu=(.13,.86,-.62),bl=(.13,.48,-.74)),flip=180.,pre=down,tl=lambda x,y,z: (np.abs(x)<.08)*(z<-.84)*(y>1.05))
def cat(): grid('cat','cat34',.36,{0:same},dict(neck=(1.18,.32),head=(1.40,.56),tail=(1.15,-.78),fu=(.18,.76,.24),fl=(.18,.40,.24),bu=(.18,.78,-.52),bl=(.18,.36,-.66)),flip=180.,curve=[(.05,-.1),(.05,.28),(.03,.42),(-.05,.55),(-.16,.65),(-.30,.74)],z=(.25,.5),low=.95,lock=lambda x,y,z: (y>1.5)&(z>.25),arc=.72,tl=lambda x,y,z: z<np.interp(y,[0,.3,.6,1.,1.2],[-.76,-.77,-.77,-.80,-.84]),faces=8000)
def fox(): grid('fox','fox34',.62,{0:same},dict(neck=(1.12,.72),head=(1.32,1.02),tail=(1.15,-.74),fu=(.14,.86,.60),fl=(.14,.46,.64),bu=(.14,.90,-.46),bl=(.14,.48,-.62)),flip=137.4,tl=lambda x,y,z: z<-.74,faces=8000)
def turkey():
    import shutil; shutil.copy('src/npz/rooster.npz','src/npz/turkey.npz'); like('turkey','rooster',.95/.64); load_=load
    def back(n,h,t,shift=(0,0)): m=load_(n,h,t,shift); yaw(m,180.); return m
    globals()['load']=back
    try: bird('turkey','turkey34',5.,{0:same},9000,height=.95,neck=(3.1,1.6),head=(3.9,1.9),tail=(2.3,-1.0),belly=1.5,foot=.3,back=-.95)
    finally: globals()['load']=load_
def june(): person('june','june34',1.70)
def ruth(): person('ruth','ruth32',1.68)
def cook(): person('cook','cook32',1.80)
def auctioneer(): person('auctioneer','auctioneer33',1.86)
def hired(): person('hired','hand232',1.80)
def keeper(): person('keeper','keeper21',1.70)
def neighbour(): person('neighbour','neighbour21',1.80)
if __name__=='__main__':
    for n in sys.argv[1:] or ['hand','cow','horse']: globals()[n]()
