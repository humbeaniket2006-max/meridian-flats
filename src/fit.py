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
    b=open(f'{SRC}{n}.mesh','rb').read(); nv,nf=np.frombuffer(b,'<u4',2); lo,hi=np.frombuffer(b,'<f4',6,8).reshape(2,3).astype(float); v=lo+(hi-lo)*np.frombuffer(b,'<u2',nv*3,32).reshape(-1,3)/65535; f=np.frombuffer(b,'<u4',nf*3,32+nv*6).reshape(-1,3).astype('i8')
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
    near=cKDTree(V).query(s,k=4)[1]; Nh=normals(m['v'],m['f'])[used]; ln=normals(s,t); g=(Nh[near]*ln[:,None]).sum(2).clip(.02); g/=g.sum(1,keepdims=True); blend=lambda a: (a[used][near]*g[...,None]).sum(1)
    rest=blend(m['p'])+(s-blend(m['v']))@m['M']*m['k']; ws=blend(w); ws/=ws.sum(1,keepdims=True); qp=m['pose'](rest,ws,blend(m['p0'])); nq=unit(blend(normals(m['pose'](m['p'],w,m['p0']),m['f'])))
    at=xatlas.Atlas(); at.add_mesh(s.astype('f4'),t.astype('u4')); po=xatlas.PackOptions(); po.resolution=size; po.padding=4; po.bilinear=True; co=xatlas.ChartOptions(); co.max_cost=6; at.generate(co,po); vm,tt,uv=at[0]; tt=tt.astype('i8')
    P=np.zeros((size,size,3)); N=np.zeros((size,size,3)); mark=np.full((size,size),-1e9); bake(uv.astype(float)*size,tt,s[vm],size,P,N,unit(blend(normals(m['v'],m['f'])))[vm],mark); ok=mark>-1e8
    C=paint(m,P[ok],unit(N[ok]),[(pictures(m['n']),0.,.5/np.abs(m['v']).max(),lambda q: np.ones(len(q)),1.6)]+m.get('close',[]),o); X=np.zeros((size,size,3)); X[ok]=P[ok]@m['M']*m['k']+m['off'] # texel place in game metres, unposed
    T=np.zeros((size,size,3),'f4'); T[ok]=C; from scipy.ndimage import distance_transform_edt as edt; fill=edt(~ok,return_distances=False,return_indices=True)
    for k,fn in skins.items(): r=T.copy(); r[ok]=fn(T[ok][:,::-1].astype(float),X[ok])[:,::-1]; cv2.imwrite(f'tex/{name}{k}.jpg',np.clip(r[fill[0],fill[1]],0,255).astype('u1')[::-1],[1,90])
    z=m.get('shrink',1.); qp=qp/z; bones=[(n,p,A(j)/z) for n,p,j in bones]; si=np.argsort(-ws,axis=1)[:,:4]; sw=np.take_along_axis(ws,si,1); sw/=sw.sum(1,keepdims=True)
    np.savez(f'src/npz/{name}.npz',pos=qp[vm],nor=nq[vm],uv=uv,idx=tt.ravel(),si=si[vm],sw=sw[vm]); json.dump([[n,p,[round(float(x),4) for x in j]] for n,p,j in bones],open(f'src/npz/{name}.json','w')); print(name,len(vm),'vertices',len(tt),'faces',f'{ok.mean():.0%} of texture used',flush=True)
def unbend(m,curve,mask): # straighten a turned neck: the centre line becomes a straight one, each slice turns with it
    c=A(curve,float); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]; n=400; l=np.linspace(0,L[-1],n); from scipy.interpolate import PchipInterpolator as I; c=I(L,c)(l); d=np.gradient(c,l,axis=0); th=np.arctan2(d[:,0],d[:,1]); th-=th[0]
    p=m['p']; q=p[:,[0,2]]; s=np.zeros(len(p)); i=cKDTree(c).query(q)[1]; s=l[i]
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
        f=g*ss(hy+.04,hy-.30,y)*ss(.30,.18,z-line)*(1-tl)*(z<-.2)*(1-np.exp(-((z-J['ud'])/.13)**2-(x/.13)**2)*(y>.45)); k=ss(K[1]+.08,K[1]-.08,y); i=B.index('bu'+n); w[:,i]=f*(1-k); w[:,i+1]=f*k
        a,b=A((s*J['bx'],*rest[0])),A((s*J['bx'],*rest[1])); H2=A((s*J['bx'],hy,J['bz'])); T['bu'+n]=about(align(K-H,a-H2),H,H2); K2=T['bu'+n][0]@K+T['bu'+n][1]; T['bl'+n]=about(align(F-K,b-a),K,K2); P['bu'+n]=H2; P['bl'+n]=K2
    w[m.get('fixed',np.zeros(len(p),bool)),1:]=0; w[:,0]=np.clip(1-w[:,1:].sum(1),0,1); w=smooth(m,w,18); tr=[T[b] for b in B]; q=pose(p,w,tr); u=np.unique(m['f']); lo=np.sort(q[u,1])[8]; m['pose']=lambda q,w,p0: pose(q,w,tr)-A([0,lo,0]); m['p0']=np.zeros((len(p),1)); P.update(body=A((0,J['top']*.66,0)),neck=A(J['neck']),head=A(J['head']),tail=A(J['tail']))
    par=dict(zip(B,[None,'body','neck','body','body','fuL','body','buL','body','fuR','body','buR'])); m['w']=w; save(name,m,[(b,par[b],P[b]-(A([0,lo,0]) if b[0] in 'fb' and b!='body' else 0)) for b in B],w,skins,faces,size)
def feet(m,top): # follow each leg up from the ground: {L: [(y, x, z)], R: ...} for the fore and the hind pair
    t=trimesh.Trimesh(m['p'],m['f'],process=False); C=[]; h=.05
    def cut(y): s=t.section([0,1,0],[0,y,0]); return [c for c in (s.discrete if s is not None else []) if max(np.ptp(c[:,0]),np.ptp(c[:,2]))>.025]
    c=sorted(cut(h),key=lambda c:-np.ptp(c[:,0])*np.ptp(c[:,2]))[:4]; C=[[(h,*c_[:,[0,2]].mean(0))] for c_ in c]; live=[True]*len(c)
    for y in np.arange(h+.03,top,.03):
        S=cut(y)
        for i,l in enumerate(C):
            if not live[i] or not S: continue
            q=min(S,key=lambda c:np.hypot(*(c[:,[0,2]].mean(0)-A(l[-1][1:])))); d=np.hypot(*(q[:,[0,2]].mean(0)-A(l[-1][1:]))); live[i]=d<.07 and np.ptp(q[:,0])<.36
            if live[i]: l.append((y,*q[:,[0,2]].mean(0)))
    C=[A(l) for l in C]; C.sort(key=lambda l:-l[0,2]); return [dict(zip('LR',sorted(p,key=lambda l:-l[0,1]))) for p in (C[:2],C[2:])]
def animal(name,src,S,skins,faces,size=1024,neck=None,head=None,tail=None,tl=None,old=None,height=None,nk=None): # any four-legged one: fitted enlarged S times, so the cow's distances suit it, onto the skeleton it had
    J={b:A(j)*S for b,_,j in json.load(open(f'src/npz/{old or name}.json'))}; o=np.load(f'src/npz/{old or name}.npz')['pos']; H=(height or o[:,1].max())*S; m=load(src,H,True); F,B=feet(m,J['buL'][1]*.8); at=lambda l,y,k: np.interp(y,l[:,0],l[:,k]); legs=[l for p in (F,B) for l in p.values()]
    sx=-np.mean([l[-1,1] for l in legs]); sz=(J['fuL'][2]+J['buL'][2])/2-np.mean([l[-1,2] for l in legs]); m['p']+=A([sx,0,sz]); m['off']=m['off']+A([sx,0,sz])
    for l in legs: l[:,1]+=sx; l[:,2]+=sz
    fy,fk,hy,hk=J['fuL'][1],J['flL'][1],J['buL'][1],J['blL'][1]; L={n:(at(F[n],fk,1),at(F[n],fk,2),at(F[n],.05,2),(J['buL'][2]+B[n][-1,2])/2,(at(B[n],hk,1),hk,at(B[n],hk,2)),(at(B[n],.05,1),at(B[n],.05,2))) for n in 'LR'}
    print(name,'legs',{n:[np.round(q,2).tolist() for q in v] for n,v in L.items()},'reach',[round(float(l[-1,0]),2) for l in legs]); m['shrink']=S
    nj,hj,tj=(A((0,*neck)) if neck else J['neck']),(A((0,*head)) if head else J['head']),(A((0,*tail)) if tail else J['tail']); ax=hj-nj; n2=ax@ax; al=lambda y,z: ((y-nj[1])*ax[1]+(z-nj[2])*ax[2])/n2
    j=dict(fx=J['fuL'][0],fz=J['fuL'][2],fh=.03,bx=J['buL'][0],bz=J['buL'][2],ud=-9,top=J['body'][1]/.66,neck=nj,head=hj,tail=tj)
    beast(name,m,j,fy,fk,hy,L,nk or (lambda x,y,z: (ss(-.25,.55,al(y,z))*(z>nj[2]-.12),ss(.75,1.05,al(y,z)))),tl or (lambda x,y,z: (np.abs(x)<.12)*(z<tj[2]-.02)*(y<tj[1]+.12)*1.),((hk,J['blL'][2]),(.05,J['blL'][2]+.05)),skins,faces,size); return m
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
def hand():
    m=load('rancher1',1.92,False,(.02,0))
    if os.path.exists(SRC+'head_views.jpg'): h=json.load(open(SRC+'head.json')); t=m['v'][:,1].max(); m['close']=[(pictures('head'),A(h['centre']),.5/h['half'],lambda q: 40*ss(t-.37,t-.31,q[:,1]),3.)]
    p=m['p']; x,y,z=p.T
    lim=np.interp(y,[.80,.90,.97,1.0,1.1,1.3,1.45,1.52],[.19,.19,.205,.212,.213,.207,.212,.235]) # where sleeve meets jacket, or hand meets thigh
    armR=(-x>lim)&((y>.99)|(z>.018)); armL=(x>np.where(y>1.02,np.interp(y,[1.02,1.1,1.3,1.45,1.52],[.205,.215,.218,.222,.245]),.210-.27*z))&((y>1.02)|(z>.012)); armR&=(y>.80)&(y<1.6); armL&=(y>.80)&(y<1.6); side=armL*1-armR*1
    zone=(y<1.40)&(y>.78); L2=np.interp(y,[.80,.97,1.02,1.1,1.3,1.45],[.20,.205,.205,.215,.218,.222]); hr,hl=y<.965,y<.985
    aR=part(m,np.where(hr,(-x>.225)&(z>.03)&(y>.85),-x>lim+.025),np.where(hr,(-x<.165)|(z<0)|(y<.832),-x<lim-.04),zone); aL=part(m,np.where(hl,((x>.235)&(z>.02))|((x>.170)&(z>.112)&(y<.93)),x>L2+.025),np.where(hl,(x<.140)|(z<-.0),x<L2-.04),zone); low=np.where(y<1.36)[0]; side=np.where(zone,aL*1-aR*1,side)
    f=m['f']; gone=(y>.765)&(y<.985)&(((x>.125)&(z>.022)&(y<.932))|(x>.208)|((x>.185)&(z>.04))) # the left hand is sunk in the thigh, so it goes, and the right one is mirrored in
    cut=((side[f].min(1)!=side[f].max(1))&(y[f].max(1)<1.40))|gone[f].any(1); r=f[(side[f]==-1).all(1)&(y[f].max(1)<1.065)]; f=f[~cut]; m['f']=f; lab=sp.csgraph.connected_components(graph(m),False)[1]; f=f[np.bincount(lab[f[:,0]],minlength=lab.max()+1)[lab[f[:,0]]]>400]; m['f']=f; cap(m); relax(m,(side==0)*(np.abs(x)>.09)*ss(.70,.76,y)*ss(.945,.925,y),25); relax(m,(side==0)*ss(.06,.11,x)*ss(.40,.70,y)*ss(.945,.92,y),70); relax(m,(side==0)*ss(.10,.15,x)*ss(.915,.935,y)*ss(1.24,1.10,y)*(z>-.06),45); p=m['p']
    u,i=np.unique(r,return_inverse=True); q=p[u]*A([-1,1,1]); g=np.interp(q[:,1],[.985,1.035],[1.03,.86]); top=q[q[:,1]>1.03].mean(0); have=p[(side==1)&(y>1.03)&(y<1.065)].mean(0); print('  hand moved',(have-top).round(3)); q=(q-top)*np.c_[g,np.ones(len(q)),g]+top+(have-top)*A([1,0,1]); e=add(m,q,i.reshape(-1,3)[:,::-1]); side=np.r_[side,np.ones(len(u),int)]; p=m['p']; x,y,z=p.T; n=len(p)
    B=['body','head','fuL','flL','buL','blL','fuR','flR','buR','blR']; w=np.zeros((n,10)); w[:,1]=np.maximum(ss(1.565,1.63,y)*ss(.15,.11,np.hypot(x,z+.02)),ss(1.67,1.70,y)); T=[I0]*10; J=dict(body=(0,1.0,0),head=(0,1.59,-.03))
    for s,sh,el,wr in ((1,(.212,1.505,-.085),(.262,1.21,-.055),(.245,.965,.055)),(-1,(-.215,1.505,-.085),(-.285,1.21,-.055),(-.268,.965,.055))):
        n='L' if s>0 else 'R'; sh,el,wr=A(sh),A(el),A(wr); arm=np.where(y<1.36,(side==s)*1.,ss(-.035,.035,s*x-np.interp(y,[1.36,1.45,1.52,1.58],[.214,.205,.180,.165]))*ss(1.60,1.54,y)); k=ss(.06,-.06,(p-el)@unit(sh-el)); i=B.index('fu'+n); w[:,i]=arm*(1-k); w[:,i+1]=arm*k
        T[i]=about(align(el-sh,(s*.10,-1,.03)),sh); e2=T[i][0]@el+T[i][1]; T[i+1]=about(align(wr-el,(s*.02,-1,.20)),el,e2); J['fu'+n]=sh; J['fl'+n]=e2
        leg=ss(.975,.82,y)*(side==0)*np.where(y<.82,(s*x>0)*1.,ss(-.03,.03,s*x)); k=ss(.60,.46,y); i=B.index('bu'+n); w[:,i]=leg*(1-k); w[:,i+1]=leg*k; H=A((s*.10,.95,-.01)); K=A((.20,.52,.02)) if s>0 else A((-.14,.52,.01)); F=A((.225,.12,-.05)) if s>0 else A((-.19,.12,-.075))
        T[i]=about(align(K-H,(s*.045,-1,.03)),H); K2=T[i][0]@K+T[i][1]; T[i+1]=about(rot((0,1,0),-20 if s>0 else 4)@align(F-K,(s*.03,-1,-.10)),K,K2); J['bu'+n]=H; J['bl'+n]=K2
    w[:,0]=np.clip(1-w[:,1:].sum(1),0,1); w=smooth(m,w,14); m['p0']=np.zeros((len(p),1)); q=pose(p,w,T); lo=np.sort(q[np.unique(m['f']),1])[8]; m['pose']=lambda q,w,p0: pose(q,w,T)-A([0,lo,0]); par=dict(body=None,head='body',fuL='body',flL='fuL',buL='body',blL='buL',fuR='body',flR='fuR',buR='body',blR='buR')
    arms=cKDTree(m['p'][side!=0]); legs=cKDTree(m['p'][side==0]) # which texels are hand, and which are denim the hand's colour spilled on
    def clean(a,X):
        x,y,z=X.T; l=lum(a)[:,None]; low=(y<.945)&(y>.40); on=np.zeros(len(X),bool); da=arms.query(X[low])[0]; on[low]=(da<legs.query(X[low])[0])&(da<.011); on&=(x>0)|(x<-.180); warm=a[:,0]>a[:,2]+4; d=(low&~on&(y<.918)&((warm)|(lum(a)<26)&(np.abs(x)>.14)&(y>.82)))[:,None]; a=np.where(d,np.clip(l,42,110)*A([.62,.98,1.42]),a); k=(on&(y<.925)&~warm)[:,None]; a=np.where(k,np.clip(l,60,150)*A([1.42,.96,.78]),a)
        src=np.flatnonzero((y>.62)&(y<.795)&~on&(np.abs(x)>.08)); bad=np.flatnonzero((y>=.795)&(y<.925)&~on&(np.abs(x)>.115)&(z>-.03)); f=ss(.795,.83,y[bad])[:,None]; i=cKDTree(X[src]).query(X[bad]*A([1,-1,1])+A([0,1.59,0]))[1]; a[bad]=a[bad]*(1-f)+a[src[i]]*f; return a # clean denim, mirrored up from just below
    def wade(a,X): # an older neighbour: oxblood jacket, dark felt hat, grey whiskers
        a=clean(a,X); x,y,z=X.T; l=lum(a)[:,None]; r=np.hypot(x,z); face=(z>.02)&(np.abs(x)<.075)&(y<1.765); hat=((y>1.785)|((y>1.70)&(r>.125)&~face)|((y>1.66)&(sat(a)<62)&(lum(a)>135)&~face))[:,None]*1.; warm=ss(8,22,a[:,0]-a[:,2]); coat=((y>.905)&(y<1.63)&~((np.abs(x)<.060)&(y>1.55)))*warm; coat=np.where((y<1.02)&(np.abs(x)>.2)&(z>.0)&(y<.940),0,coat)[:,None]; a=a*(1-coat)+l/118*A([122,38,30])*coat; return a*(1-hat)+l/190*A([84,62,46])*hat
    save('hand',m,[(b,par[b],A(J[b])-(A([0,lo,0]) if b!='body' else 0)) for b in B],w,{0:wade,1:clean},18000,2048)
if __name__=='__main__':
    for n in sys.argv[1:] or ['hand','cow','horse']: globals()[n]()
