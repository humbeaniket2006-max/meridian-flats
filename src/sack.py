"""Feed sack lying on its side: a full belly, pinched and stitched ends, a red print band. Run from the repo root: PYTHONPATH=src python3 src/sack.py"""
import numpy as np, glb
glb.OUT='models/'; n,k=34,28; W,H,L=.215,.125,.34; rng=np.random.default_rng(4); P=[];C=[];U=[]
lump=[(rng.uniform(-1,1),rng.uniform(0,6.28),rng.uniform(.10,.22),rng.uniform(-.012,.012)) for _ in range(26)]
for i in range(n+1):
    t=i/n*2-1; full=(1-abs(t)**5.5)**.5; h=H*(.10+.90*full) if abs(t)<.93 else H*.10; w=W*(.86+.14*full)+(.012 if abs(t)>.93 else 0)
    for j in range(k+1):
        a=j/k*6.2832; c,s=np.cos(a),np.sin(a); e=.62; x=np.sign(c)*abs(c)**e*w; y=np.sign(s)*abs(s)**e*h; r=1+sum(d*np.exp(-((t-lt)**2+(np.sin((a-la)/2)*1.3)**2)/q**2) for lt,la,q,d in lump)*full*4
        y=max(y*r,-H*.96) # the underside is flat where it lies
        P.append([x*(1+(r-1)*.4),y,t*L]); band=abs(t)<.42 and abs(t)>.30; col=(.24,.045,.03) if band else (.36,.25,.135); C.append(np.array(col)*(1-.10*rng.random())); U.append([j/k*1.2,t*1.0])
P,C,U=map(np.array,(P,C,U)); I=[]
for i in range(n):
    for j in range(k): a=i*(k+1)+j; b=a+k+1; I+=[a,a+1,b,b,a+1,b+1]
for i,s in ((0,1),(n,-1)): # close both ends
    o=len(P); ring=np.arange(k)+i*(k+1); P=np.vstack([P,P[ring],P[ring].mean(0)]); C=np.vstack([C,C[ring]*.8,C[ring[:1]]*.8]); U=np.vstack([U,U[ring],U[ring[:1]]])
    for j in range(k): I+=[o+k,o+(j+1)%k,o+j] if s>0 else [o+k,o+j,o+(j+1)%k]
I=np.array(I); T=I.reshape(-1,3); f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); vol=(P[T[:,0]]*f).sum()
if vol<0: T=T[:,::-1]; f=-f
N=np.zeros_like(P); [np.add.at(N,T[:,q],f) for q in range(3)]
for i in range(n+1): s=N[i*(k+1)]+N[i*(k+1)+k]; N[i*(k+1)]=N[i*(k+1)+k]=s
N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
ps=[dict(mat='cloth',pos=P,nor=N,uv=U,col=C,idx=T.ravel().copy())]; glb.shade(ps,reach=.3,floor=False); glb.write('sack',ps); print(P.min(0).round(3),P.max(0).round(3))
