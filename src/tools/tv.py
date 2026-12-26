import numpy as np,sys,cv2; sys.path.insert(0,'/home/claude/ranch/src'); from prev import ras
def mesh(n):
    b=open(f'/home/claude/models/tripo/{n}.mesh','rb').read(); nv,nf=np.frombuffer(b,'<u4',2); lo=np.frombuffer(b,'<f4',3,8); hi=np.frombuffer(b,'<f4',3,20); q=np.frombuffer(b,'<u2',nv*3,32).reshape(-1,3); f=np.frombuffer(b,'<u4',nf*3,32+nv*6).reshape(-1,3); return lo+(hi-lo)*q/65535.,f.astype('i8')
def nor(v,f): fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); M=np.zeros_like(v); [np.add.at(M,f[:,j],fn) for j in range(3)]; return M/(np.linalg.norm(M,axis=1)[:,None]+1e-12)
def pic(v,f,yaw,W=620,H=700,zoom=1,at=None,C=None):
    N=nor(v,f); c,s=np.cos(yaw),np.sin(yaw); R=np.array([[c,0,-s],[0,1,0],[s,0,c]]); lo,hi=v.min(0),v.max(0); m=(lo+hi)/2 if at is None else np.array(at); q=(v-m)@R.T; S=.92*min(W,H)/max(hi-lo)*zoom; P=np.c_[W/2+q[:,0]*S,H/2-q[:,1]*S,q[:,2]]; n=N@R.T; L=np.array([.4,.6,.7]); L/=np.linalg.norm(L); sh=np.clip(n@L*.8+.2,.03,1)[:,None]*np.ones(3)*(np.array([.8,.8,.8]) if C is None else C*1.15); img=np.full((H,W,3),.16); ras(P,sh,f,W,H,img,np.full((H,W),-1e9)); return (np.clip(img,0,1)**(1/2.2)*255)[...,::-1].astype('u1').copy()
def grid(im,v,at=None):
    return im
if __name__=='__main__':
    rows=[]
    for n in ('rancher1','cow1','horse1'):
        v,f=mesh(n); print(n,len(v),len(f),v.min(0).round(2),v.max(0).round(2)); rows.append(cv2.hconcat([pic(v,f,y,H=520) for y in (0,-np.pi/2,np.pi)]))
    cv2.imwrite('/tmp/s/tv.jpg',cv2.vconcat(rows))
