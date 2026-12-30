"""Where the wild conifers stand: round the edge of the map and up the foothills. x, y, z, size, kind (0 fir, 1 young fir, 2 pine), turn."""
import numpy as np, json, cv2
def plant(at):
    g=np.random.default_rng(12); h=np.fromfile('data/heights.bin','<f4').reshape(513,513); L=json.load(open('data/layout.json')); m=cv2.imread('tex/dirtmask.png',0); m=cv2.dilate(cv2.resize(m,(1024,1024)),np.ones((15,15),'u1'))
    from scipy.ndimage import map_coordinates as mc; ht=lambda x,z:mc(h,[np.clip(z/2+256,0,512),np.clip(x/2+256,0,512)],order=1)
    nz=lambda s,k: cv2.resize(np.random.default_rng(k).random((s,s)).astype('f4'),(2800,2800),interpolation=cv2.INTER_CUBIC); N=nz(18,1)*.6+nz(60,2)*.4; V=[]
    for st,lo,hi in ((8.2,0,560),(12.5,560,1400)): # jittered grid; clumps and clearings from the noise
        n=int(hi*2/st); a=(np.stack(np.meshgrid(np.arange(n),np.arange(n)),-1).reshape(-1,2)+g.random((n*n,2))*.9)*st-hi; r=np.abs(a).max(1); a=a[(r>=lo)&(r<hi)]; V.append(a)
    p=np.concatenate(V); x,z=p.T; r=np.abs(p).max(1); r4=(x**4+z**4)**.25; ins=r<511; n=N[np.clip(z+1400,0,2799).astype(int),np.clip(x+1400,0,2799).astype(int)]
    edge=np.maximum.reduce([-z-205,x-318,-x-428,np.where((x<-85)|(x>300),z-312,-99.)]); keep=np.where(ins,(n>np.interp(edge,[0,70,200],[.62,.46,.36]))&(edge>0),n>.40-.10*(r4>760))
    q=np.clip(p+512,0,1023).astype(int); keep&=~(ins&(m[q[:,1],q[:,0]]>8)); keep&=~((np.abs(x+242)<158)&(np.abs(z-160)<150)); cx=338+np.sin(z*.0062)*70+np.sin(z*.017+2)*22; keep&=np.abs(x-cx)>21
    for b in L['put']: keep&=np.hypot(x-b[1],z-b[3])>34
    for k in ('fir','fir2','oak','cotton','elm'): t=np.array(L['inst'][k])[:,[0,2]]; keep&=np.array([np.min(np.hypot(*(t-c).T)) if i else 99 for c,i in zip(p,keep&ins)])>4
    y=np.where(ins,ht(x,z),0); o=~ins; c=np.clip(p/r[:,None]*511.5,-511.5,511.5); ed=ht(c[:,0],c[:,1]); lip=ed+(-8-ed)*np.clip((r/512-1)/.25,0,1); hh=at(x,z); y=np.where(o,np.maximum(hh,np.where(r<640,lip,-99)),y); d=np.maximum(np.abs(at(x+6,z)-hh),np.abs(at(x,z+6)-hh))/6; keep&=~(o&((y>250)|(d>.95)))
    k=g.random(len(p)); kind=np.where(k<.50,0,np.where(k<.68,1,2)); s=g.uniform(.72,1.22,len(p))*np.where(o,1.0,1); f=np.c_[x,y-.15,z,s,kind,g.random(len(p))*6.283][keep].astype('<f4'); f.tofile('data/forest.bin'); print('forest',len(f),'inside',int((ins&keep).sum()))
def belt(): # a dense hem of younger trees where the woods meet the ranch, added to what plant() left: python3 src/forest.py
    from scipy.spatial import cKDTree; from scipy.ndimage import map_coordinates as mc
    f=np.fromfile('data/forest.bin','<f4').reshape(-1,6); g=np.random.default_rng(31); h=np.fromfile('data/heights.bin','<f4').reshape(513,513); L=json.load(open('data/layout.json')); m=cv2.imread('tex/dirtmask.png',0); m=cv2.dilate(cv2.resize(m,(1024,1024)),np.ones((13,13),'u1'))
    n=int(1010/5.4); p=(np.stack(np.meshgrid(np.arange(n),np.arange(n)),-1).reshape(-1,2)+g.random((n*n,2))*.9)*5.4-505; x,z=p.T; edge=np.maximum.reduce([-z-205,x-318,-x-428,np.where((x<-85)|(x>300),z-312,-99.)]); wob=9*np.sin(x*.045)*np.cos(z*.05)+5*np.sin(x*.13+z*.11)
    k=(edge>2+wob)&(edge<44+wob)&(g.random(len(p))<.86); q=np.clip(p+512,0,1023).astype(int); k&=m[q[:,1],q[:,0]]<=8; k&=~((np.abs(x+242)<158)&(np.abs(z-160)<150)); k&=np.abs(x-(338+np.sin(z*.0062)*70+np.sin(z*.017+2)*22))>21
    for b in L['put']: k&=np.hypot(x-b[1],z-b[3])>34
    for t in ('fir','fir2','oak','cotton','elm'): k&=cKDTree(np.array(L['inst'][t])[:,[0,2]]).query(p)[0]>4
    k&=cKDTree(f[:,[0,2]]).query(p)[0]>3.0; p=p[k]; e=edge[k]; y=mc(h,[p[:,1]/2+256,p[:,0]/2+256],order=1); r=g.random(len(p)); kind=np.where(r<.42,1,np.where(r<.80,0,2)); s=np.where(kind==1,g.uniform(.62,1.15,len(p)),g.uniform(.50,.86,len(p))+.0035*np.clip(e,0,44)); a=np.c_[p[:,0],y-.15,p[:,1],s,kind,g.random(len(p))*6.283].astype('<f4'); np.vstack([f,a]).tofile('data/forest.bin'); print('hem',len(a),'of',len(f)+len(a))
if __name__=='__main__': belt()
