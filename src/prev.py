"""Quick look at a sculpted animal without starting the game: python3 src/prev.py out.jpg name [name...]"""
import numpy as np, cv2, sys
from numba import njit
@njit(cache=True)
def ras(P,C,F,W,H,img,zb):
    for f in F:
        a,b,c=P[f[0]],P[f[1]],P[f[2]]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if d>=0: continue
        for y in range(max(0,int(min(a[1],b[1],c[1]))),min(H,int(max(a[1],b[1],c[1]))+2)):
            for x in range(max(0,int(min(a[0],b[0],c[0]))),min(W,int(max(a[0],b[0],c[0]))+2)):
                u=((x-a[0])*(c[1]-a[1])-(y-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0]))/d
                if u<0 or v<0 or u+v>1: continue
                z=a[2]+u*(b[2]-a[2])+v*(c[2]-a[2])
                if z>zb[y,x]: zb[y,x]=z; img[y,x]=C[f[0]]+u*(C[f[1]]-C[f[0]])+v*(C[f[2]]-C[f[0]])
def view(n,yaw,k=0,W=620,H=520,full=False,zoom=1,at=None,D='src/npz/'):
    d=np.load(D+n+'.npz'); F=d['idx'] if full else np.fromfile(D+n+'.idx','<u4').reshape(-1,3); p=d['pos']; N=d['nor']; c,s=np.cos(yaw),np.sin(yaw); R=np.array([[c,0,-s],[0,1,0],[s,0,c]]); T=.18; R=np.array([[1,0,0],[0,np.cos(T),-np.sin(T)],[0,np.sin(T),np.cos(T)]])@R
    lo,hi=p.min(0),p.max(0); m=(lo+hi)/2 if at is None else np.array(at); q=(p-m)@R.T; S=.86*min(W,H)/np.linalg.norm(hi-lo)*1.15*zoom; P=np.c_[W/2+q[:,0]*S,H/2-q[:,1]*S,q[:,2]].astype('f8'); n_=N@R.T; L=np.array([.45,.7,.55]); L/=np.linalg.norm(L)
    sh=np.clip(n_@L*.75+.25,0,1)[:,None]*np.array([1.5,1.42,1.28])+(.5+.5*n_[:,1:2])*np.array([.34,.40,.50]); C=d['cols'][k]*sh; img=np.full((H,W,3),.16); ras(P,C,F.astype('i8'),W,H,img,np.full((H,W),-1e9)); return (np.clip(img,0,1)**(1/2.2)*255)[...,::-1].astype('u1')
if __name__=='__main__':
    rows=[]
    for a in sys.argv[2:]:
        n,k,*z=a.split(':'); k=int(k or 0); at=[float(v) for v in z[1].split(',')] if z else None; zm=float(z[0]) if z else 1; rows.append(cv2.hconcat([view(n,y,k,zoom=zm,at=at) for y in (-.9,-.25,-1.57)] if z else [view(n,y,k) for y in (-.9,-.25,-1.57)]))
    cv2.imwrite(sys.argv[1],cv2.vconcat(rows))
