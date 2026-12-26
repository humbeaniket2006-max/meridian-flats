import sys; sys.path.insert(0,'/tmp/s'); from tv import *
import cv2
D='/home/claude/ranch/'
from numba import njit
@njit(cache=True)
def tras(P,U,Sh,F,T,W,H,img,zb):
    TH,TW=T.shape[:2]
    for f in F:
        a,b,c=P[f[0]],P[f[1]],P[f[2]]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if d>=0: continue
        for y in range(max(0,int(min(a[1],b[1],c[1]))),min(H,int(max(a[1],b[1],c[1]))+2)):
            for x in range(max(0,int(min(a[0],b[0],c[0]))),min(W,int(max(a[0],b[0],c[0]))+2)):
                u=((x-a[0])*(c[1]-a[1])-(y-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0]))/d
                if u<0 or v<0 or u+v>1: continue
                z=a[2]+u*(b[2]-a[2])+v*(c[2]-a[2])
                if z>zb[y,x]:
                    zb[y,x]=z; q=U[f[0]]*(1-u-v)+U[f[1]]*u+U[f[2]]*v; s=Sh[f[0]]*(1-u-v)+Sh[f[1]]*u+Sh[f[2]]*v; t=T[min(TH-1,int((1-q[1])*TH)),min(TW-1,int(q[0]*TW))]
                    for k in range(3): img[y,x,k]=min(255,t[k]*s)
def tp(n,k,yaw,zoom=1,at=None,W=620,H=620):
    d=np.load(D+f'src/npz/{n}.npz'); p=d['pos'].astype(float); N=d['nor'].astype(float); f=d['idx'].reshape(-1,3).astype('i8'); T=cv2.imread(D+f'tex/{n}{k}.jpg'); c,s=np.cos(yaw),np.sin(yaw); R=np.array([[c,0,-s],[0,1,0],[s,0,c]]); lo,hi=p.min(0),p.max(0); m=(lo+hi)/2 if at is None else np.array(at); q=(p-m)@R.T; S=.92*min(W,H)/max(hi-lo)*zoom; P=np.c_[W/2+q[:,0]*S,H/2-q[:,1]*S,q[:,2]]; L=np.array([.3,.55,.75]); L/=np.linalg.norm(L); sh=.72+.42*np.clip(N@R.T@L,-.3,1); img=np.full((H,W,3),120,'u1'); tras(P,d['uv'].astype(float),sh,f,T,W,H,img,np.full((H,W),-1e9)); return img
