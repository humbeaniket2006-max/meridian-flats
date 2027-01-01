"""Takes the painted light out of a skin: python3 src/soften.py cow bull hand ...   Run once after fit.py has made the skin anew, because it changes tex/<name><n>.jpg in place.
The generated pictures carry their own shadows and gloss, and the game lights them again. Here each spot is compared with spots of the same colour further along the body; what is broader than a hair and narrower than the body is taken for light and mostly removed. Markings differ in colour, so they stay, and the head keeps more, for its eyes and mouth."""
import numpy as np, cv2, sys, json, glob; from numba import njit, prange; from scipy.spatial import cKDTree
A=np.array
@njit(cache=True)
def spread(U,V,F,S,out,hit): # the value at each corner, laid out over the picture
    for f in F:
        a,b,c=U[f[0]],U[f[1]],U[f[2]]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-9: continue
        for y in range(max(0,int(min(a[1],b[1],c[1]))-1),min(S,int(max(a[1],b[1],c[1]))+2)):
            for x in range(max(0,int(min(a[0],b[0],c[0]))-1),min(S,int(max(a[0],b[0],c[0]))+2)):
                u=((x+.5-a[0])*(c[1]-a[1])-(y+.5-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(y+.5-a[1])-(b[1]-a[1])*(x+.5-a[0]))/d
                if u>-.02 and v>-.02 and u+v<1.02: out[y,x]=V[f[0]]*(1-u-v)+V[f[1]]*u+V[f[2]]*v; hit[y,x]=1
@njit(parallel=True,cache=True,fastmath=True)
def mean(P,C,L,Q,D,M,r,sc,sl,V): # of V at Q, whose light is M, near each P in place, colour and brightness
    o=np.zeros(len(P))
    for i in prange(len(P)):
        w=1e-9; s=0.
        for j in range(len(Q)):
            d=((P[i]-Q[j])**2).sum()/(r*r)
            if d<9: k=np.exp(-.5*(d+((C[i]-D[j])**2).sum()/(sc*sc)+(L[i]-M[j])**2/(sl*sl))); w+=k; s+=k*V[j]
        o[i]=s/w
    return o
MEN='hand keeper neighbour june ruth cook auctioneer hired'.split()
def soften(n):
    man=n in MEN; much,face,wide,apart=(.88,.35,.30,1.5) if man else (.86,.35,.22,1.05) # clothes are one cloth from top to bottom; a hide may turn dark towards the feet
    d=np.load(f'src/npz/{n}.npz'); J=[j[0] for j in json.load(open(f'src/npz/{n}.json'))]; h=np.ptp(d['pos'][:,1]); hd=((d['si']==J.index('head'))*d['sw']).sum(1) if 'head' in J else np.zeros(len(d['pos'])); g=np.random.default_rng(1)
    for f in sorted(glob.glob(f'tex/{n}[0-9].jpg')):
        a=cv2.imread(f); S=len(a); s=S//2; V=np.c_[d['pos']/h,hd].astype('f8'); uv=np.c_[d['uv'][:,0],1-d['uv'][:,1]].astype('f8')*s; out=np.zeros((s,s,4)); hit=np.zeros((s,s),'u1'); spread(uv,V,d['idx'].reshape(-1,3).astype('i8'),s,out,hit)
        b=(cv2.resize(a,(s,s),interpolation=cv2.INTER_AREA)/255.)**2.2+.004; y,x=np.nonzero(hit); P=out[y,x,:3]; c=b[y,x]; L=np.log(c@[.1,.6,.3]); C=c/c.sum(1,keepdims=True); C=C*np.clip((L[:,None]+5.0)/1.5,.25,1) # colour means little in the dark
        jean=(np.clip((b[y,x,0]-1.25*b[y,x,2])/(b[y,x,0]+.004)*4,0,1) if man else np.zeros(len(P)))[:,None]; C=C*(1-jean)+jean*A([.55,.27,.18]); E=np.log(c) # denim: one cloth, however dark the picture made it
        q=g.choice(len(P),min(len(P),60000),False); t=cKDTree(P[q]); D,I=t.query(P[q],k=48,workers=-1); w=np.exp(-.5*((D/.012)**2+((C[q][:,None]-C[q][I])**2).sum(2)/.05**2+(L[q][:,None]-L[q][I])**2/.7**2)); w/=w.sum(1,keepdims=True); near=(w*L[q][I]).sum(1); hue=(w[...,None]*(E[q]-L[q][:,None])[I]).sum(1)
        k=q[:5000]; far=mean(P[q],C[q],near,P[k],C[k],near[:5000],wide,.05,apart,near[:5000]); part=much+(face-much)*out[y,x,3][q]; e=np.clip(far-near,-1.0,1.6)*part; e=e[:,None]+np.zeros((1,3))
        if man: e+=np.stack([mean(P[q],C[q],near,P[k],C[k],near[:5000],wide,.05,apart,hue[:5000,i].copy()) for i in range(3)],1)*(j:=jean[q]*part[:,None])-hue*j
        D,I=t.query(P,k=12,workers=-1); w=np.exp(-.5*((D/.010)**2+((C[:,None]-C[q][I])**2).sum(2)/.05**2+(L[:,None]-near[I])**2/.6**2))+1e-9; G=np.zeros((s,s,3),'f4'); G[y,x]=(w[...,None]*e[I]).sum(1)/w.sum(1)[:,None]
        m=hit.astype('f4'); B=lambda z: cv2.GaussianBlur(z,(0,0),6); G=np.where(hit[...,None]>0,G,B(G*m[...,None])/(B(m)[...,None]+1e-6)); G=cv2.resize(cv2.GaussianBlur(G.astype('f4'),(0,0),.8),(S,S),interpolation=cv2.INTER_LINEAR)
        r=(a/255.)**2.2*np.exp(G); r=np.where(r>.75,.75+.25*np.tanh((r-.75)/.25),r); cv2.imwrite(f,(np.clip(r,0,1)**(1/2.2)*255+.5).astype('u1'),[cv2.IMWRITE_JPEG_QUALITY,93]); print(f,'painted light %.2f, now %.2f'%((near-far).std(),(near-far+e.mean(1)).std()))
if __name__=='__main__': [soften(n) for n in sys.argv[1:]]
