"""Surfaces, skies, grass and wild plants from Poly Haven photographs and scans (CC0). Fetch them first with src/tools/ph.py."""
import numpy as np, cv2, sys; sys.path.insert(0,'src'); from snap import *
S='/opt/ph/t/'; T='tex/'; rd=lambda n,s=2048:cv2.resize(cv2.imread(S+n+'.jpg'),(s,s),interpolation=cv2.INTER_AREA)
def out(n,a,q=91): cv2.imwrite(T+n+'.jpg',np.clip(a,0,255).astype('u1'),[1,q])
def turn(nrm): r=np.rot90(nrm).astype('f4')-127.5; return np.dstack([r[...,0],-r[...,2]*-1,-r[...,1]])[...,:]+127.5 # picture and its bumps turned a quarter
def stain(a,s): h=a.shape[0]; b=cv2.resize(a,(128,128),interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(np.tile(b,(3,3,1)),(0,0),s*128/h)[128:256,128:256],(h,h),interpolation=cv2.INTER_LINEAR)
def surface(n,src,mean,std,s=1024,hue=.35,bump=None,rot=False,rmean=127,rk=1.0): # greys that the models' own colours tint, with the contrast of the photograph
    a=rd(src+'_d',s).astype('f4'); b=rd((bump or src)+'_n',s); r=rd(src+'_r',s).astype('f4')[...,0]
    if rot: a=np.rot90(a); b=turn(b); r=np.rot90(r)
    a-=(stain(a,s/5)-a.mean((0,1)))*.7 # even out large stains so the repeat does not show
    g=a.mean(2,keepdims=True); c=g+(a-g)*hue; c=(c-c.mean())/c.std()*std+mean; c+=mean-c.mean((0,1))*1.0; out(n,c); out(n+'_n',b,93); out(n+'_r',(r-r.mean())*rk+rmean)
def surfaces():
    surface('wood','brown_planks_03',178,36,2048,.5); surface('siding','weathered_plank_siding',226,17,2048,.2); surface('roof','grey_roof_01',196,40,2048,.4); surface('corr','corrugated_iron_02',208,20,1024,.3,'worn_corrugated_iron')
    surface('hay','thatch_roof_angled',190,44,1024,.5)
    b=rd('bark_brown_02_d',1024).astype('f4'); g=b.mean(2,keepdims=True); b=g+(b-g)*.45; out('bark',b*np.array([.80,.90,1.0])); out('bark_n',rd('bark_brown_02_n',1024),93); r=rd('bark_brown_02_r',1024)[...,0].astype('f4'); out('bark_r',r-r.mean()+127)
    for n,s,k in (('dirt','brown_mud_dry',(1.12,1.10,1.08)),('mud','brown_mud_03',(.80,.90,1.0))): a=rd(s+'_d').astype('f4'); f=stain(a,260); out(n,(a-(f-a.mean((0,1)))*.8)*np.array(k)); out(n+'_n',rd(s+'_n'),93)
    R=cv2.imread(T+'relief.png'); n=len(R); nz=lambda h:np.clip((h.astype('f4')-np.percentile(h,.5))/(np.percentile(h,99.5)-np.percentile(h,.5)),0,1)*255; R[...,2]=nz(rd('brown_mud_dry_h',n)[...,0]); R[...,0]=nz(rd('brown_mud_03_h',n)[...,0]); cv2.imwrite(T+'relief.png',R) # red dry dirt, green turf, blue mud
def sky(n,src,gain,top): # upper half only; the sun itself is drawn by the game, so its disc is capped here
    a=cv2.imread(f'/opt/ph/h/{src}.hdr',-1); H,W=a.shape[:2]; y,x=np.unravel_index(soft(a.sum(2),9).argmax(),(H,W)); a=np.roll(a,int(.624*W)-x,1)*gain; l=a.max(2,keepdims=True); a=a*np.where(l>top*.6,(top*.6+top*.4*(1-np.exp(-(l-top*.6)/(top*.4))))/np.maximum(l,1e-6),1); a=cv2.resize(a[:int(H*.55)],(3072,845),interpolation=cv2.INTER_AREA); cv2.imwrite(T+n+'.hdr',a.astype('f4')); print(n,a.mean((0,1)),a.max(),'sun row',y/H)
def clump(P,yaw,h,w,tilt=.12): c,s=np.cos(tilt),np.sin(tilt); return shoot(P,np.array([[1,0,0],[0,c,-s],[0,s,c]])@ry(yaw),(-w,0,w,h),(int(2*w*1500),int(h*1500)),None,.35)
def over(D,A,N,c,a,n,x,y0,flip,k=1.): # paste one plant into a strip that wraps round
    if flip: c,a=c[:,::-1],a[:,::-1]; n=n[:,::-1]*np.array([-1,1,1])
    h,w=a.shape; H,W=A.shape; y=H-h-y0; q=max(0,-y); a=a[q:,:,None]; ix=(np.arange(w)+x)%W; s=np.ix_(range(y+q,H-y0),ix); D[s]=D[s]*(1-a)+c[q:]*k*a; N[s]=N[s]*(1-a)+n[q:]*a; A[s]=np.maximum(A[s],a[...,0])
def meadow():
    r=np.random.default_rng(5); W,H=4096,512; D=np.zeros((H,W,3),'f4'); N=D.copy(); A=np.zeros((H,W),'f4'); L=[]
    for a,ns in (('grass_medium_01',('tall_a','tall_b','tall_c','mid_a','mid_b')),('grass_medium_02',('_c','_d','_e','_b')),('grass_bermuda_01',('',))):
        for nn in ns:
            P=parts(a,lambda n:nn in n); h=max(p[1][:,1].max() for p in P)
            for t in range(3):
                L.append((clump(P,t*2.1,h*1.02,h*1.1),h)) if a!='grass_bermuda_01' or t==0 else 0
    for i in range(210): # tall ones behind, short ones in front
        t=i/210; (c,a,n),h=L[r.integers(len(L))]; z=H*(1.02-.62*t)*r.uniform(.72,1)/a.shape[0]; z=min(z,2.2); s=(max(8,int(a.shape[1]*z)),max(8,int(a.shape[0]*z))); f=lambda q:cv2.resize(q,s,interpolation=cv2.INTER_AREA if z<1 else cv2.INTER_LINEAR); over(D,A,N,f(c),np.clip(f(a)*1.2,0,1),f(n),int(r.integers(W)),0,r.random()<.5,.72+.36*t)
    save(T+'turf',bleed(D,A),A,bleed(N,A)); print('turf',(D*A[...,None]).sum((0,1))/A.sum(),A.mean())
def wild(): # 4 x 2 cards: tall dry grass, green tuft, yellow daisies, blue flowers, buttercups, broad leaves, reeds (drawn), dry weed
    old=cv2.imread(T+'plants.png',-1); old=cv2.resize(old,(2048,1024)); r=np.random.default_rng(2); Q=[]
    def card(items,dry=False,n=14,hi=(.62,1.),k=1.):
        D=np.zeros((512,512,3),'f4'); N=D.copy(); A=np.zeros((512,512),'f4'); L=[]
        for a,nn in items:
            P=parts(a,lambda q:nn in q)
            if dry and 'grass' in a: P=[p[:5]+[p[5].replace('_diff_1k','_dry_1k')] for p in P]; 
            h=max(p[1][:,1].max() for p in P); w=max(np.abs(p[1][:,[0,2]]).max() for p in P); L+=[clump(P,t*2,h*1.02,w*1.15) for t in range(2)]
        for i in range(n):
            t=i/n; c,a,nr=L[r.integers(len(L))]; z=min(500/a.shape[0]*r.uniform(*hi)*(1-.35*t),440/a.shape[1]); s=(int(a.shape[1]*z),int(a.shape[0]*z)); f=lambda q:cv2.resize(q,s,interpolation=cv2.INTER_AREA if z<1 else cv2.INTER_LINEAR); x=int(np.clip(256+r.normal(0,85)-s[0]/2,4,508-s[0])); over(D,A,N,f(c),np.clip(f(a)*1.15,0,1),f(nr),x,2,r.random()<.5,k*(.8+.25*t))
        return bleed(D,A),A
    alph=__import__('snap').alpha
    def al(t): return alph(t.replace('_dry_1k','_diff_1k'))
    __import__('snap').alpha=al
    G='grass_medium_01'; Q=[card([(G,'tall_a'),(G,'tall_b'),(G,'tall_c')],True,16),card([('grass_medium_02','_e'),('grass_medium_02','_d'),(G,'tall_a')],n=9),card([('flower_ursinia',''),(G,'tall_b')],n=10),card([('flower_heliophila',''),(G,'tall_c')],n=9),card([('celandine_01','_a'),('celandine_01','_c'),('celandine_01','_d')],n=6),card([('nettle_plant','tall_a'),('nettle_plant','tall_b'),('weed_plant_02','_a')],n=8),None,card([('shrub_03','_a'),('shrub_03','_b'),(G,'tall_c')],True,9)]
    for i,q in enumerate(Q):
        y,x=(i//4)*512,(i%4)*512
        if q: old[y:y+512,x:x+512]=np.dstack([np.clip(q[0],0,255),q[1]*255]).astype('u1')
    cv2.imwrite(T+'plants.png',old)
def blades(): # a patch of real grass geometry for close up: five tall plants and a tuft, scans as they are
    from glb import write; g=np.random.default_rng(6); B=[[],[],[],[]]; k=0; pic=[]
    for i,a in enumerate(('grass_medium_01','grass_medium_02')): t=cv2.imread(f'/opt/ph/m/{a}/textures/{a}_diff_1k.jpg').astype('f4'); al=cv2.resize(cv2.imread(f'/opt/ph/m/{a}/textures/{a}_alpha_1k.png',0),(1024,1024)); pic.append(np.dstack([np.clip(bleed(t,al/255.),0,255),al]))
    cv2.imwrite(T+'blades.png',np.hstack(pic).astype('u1'))
    for a,nn,i,n in (('grass_medium_01','tall_a',0,2),('grass_medium_01','tall_b',0,2),('grass_medium_01','tall_c',0,2),('grass_medium_02','_a',1,1)):
        for m,p,q,u,x,t in parts(a,lambda z:nn in z):
            for _ in range(n): R=ry(g.random()*6.3)*g.uniform(1.15,1.6)*(1.25 if i else 1); o=np.r_[g.uniform(-.24,.24),0,g.uniform(-.24,.24)]; o[1]=0; B[0].append(p@R.T+o); B[1].append(q@R.T); B[2].append(np.c_[(u[:,0]%1)*.5+i*.5,u[:,1]]); B[3].append(x+k); k+=len(p)
    p,q,u,x=[np.concatenate(z) for z in B]; q=q/np.linalg.norm(q,axis=1,keepdims=True); write('blades',[dict(mat='blade',pos=p,nor=q,uv=u,idx=x)]); print('blades',len(x),'tris',p.min(0),p.max(0))
if __name__=='__main__':
    for k in (sys.argv[1:] or ['surfaces','skies','meadow','wild','blades']):
        if k=='skies': sky('sky','kloofendal_48d_partly_cloudy_puresky',1.0,6.); sky('dusk','belfast_sunset_puresky',.30,5.)
        else: globals()[k]()
