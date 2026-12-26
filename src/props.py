"""Hand props for eggs, milking and cheese: basket, egg, nest drawer, pail, paddle, curd, mould and press."""
import numpy as np, math, glb
class P:
    def __init__(s): s.m={}
    def add(s,mat,pos,nor,uv,col,idx):
        a=s.m.setdefault(mat,[[],[],[],[],[],0]); a[0].append(pos); a[1].append(nor); a[2].append(uv); a[3].append(np.broadcast_to(np.array(col,float),(len(pos),3))); a[4].append(np.array(idx)+a[5]); a[5]+=len(pos)
    def tube(s,mat,pts,r,col,k=6,closed=False,flat=1.0):
        pts=np.array(pts,float); n=len(pts); T=(np.roll(pts,-1,0)-np.roll(pts,1,0)) if closed else np.gradient(pts,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9; ref=np.array([0,1.,0]) if abs(T[:,1]).mean()<.8 else np.array([1.,0,0]); r=np.broadcast_to(r,(n,)); p=[];q=[];u=[];ix=[]; L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
        for i in range(n):
            x=np.cross(T[i],ref); x/=np.linalg.norm(x)+1e-9; y=np.cross(x,T[i])
            for j in range(k+1): a=j/k*6.2832; o=x*math.cos(a)*flat+y*math.sin(a); p.append(pts[i]+o*r[i]); q.append(o/np.linalg.norm(o)); u.append([j/k*.2,L[i]*2])
        for i in range(n if closed else n-1):
            for j in range(k): a=i*(k+1)+j; b=((i+1)%n)*(k+1)+j; ix+=[a,b,a+1,a+1,b,b+1]
        s.add(mat,np.array(p),np.array(q),np.array(u),col,ix)
    def lathe(s,mat,prof,col,k=24,c=(0,0,0)): # profile of (radius, height), outside going up
        prof=np.array(prof,float); d=np.gradient(prof,axis=0); p=[];q=[];u=[];ix=[]
        for i,(r,y) in enumerate(prof):
            nr,ny=d[i][1],-d[i][0]; l=math.hypot(nr,ny)+1e-9
            for j in range(k+1): a=j/k*6.2832; p.append([c[0]+r*math.cos(a),c[1]+y,c[2]+r*math.sin(a)]); q.append([nr/l*math.cos(a),ny/l,nr/l*math.sin(a)]); u.append([j/k,y*2])
        for i in range(len(prof)-1):
            for j in range(k): a=i*(k+1)+j; b=a+k+1; ix+=[a,b,a+1,a+1,b,b+1]
        s.add(mat,np.array(p),np.array(q),np.array(u),col,ix)
    def box(s,mat,c,h,col):
        c,h=np.array(c,float),np.array(h,float)
        for ax in range(3):
            for sg in (-1,1):
                n=np.zeros(3); n[ax]=sg; a,b=(ax+1)%3,(ax+2)%3; p=[]
                for q in ((-1,-1),(1,-1),(1,1),(-1,1)): v=c+n*h[ax]; v=v.copy(); v[a]+=q[0]*h[a]; v[b]+=q[1]*h[b]; p.append(v)
                s.add(mat,np.array(p),np.tile(n,(4,1)),np.array([[q[0]*h[a]+c[a],q[1]*h[b]+c[b]] for q in ((-1,-1),(1,-1),(1,1),(-1,1))]),col,[0,2,1,0,3,2] if sg>0 else [0,1,2,0,2,3])
    def save(s,n):
        ps=[dict(mat=m,pos=np.vstack(a[0]),nor=np.vstack(a[1]),uv=np.vstack(a[2]),col=np.vstack(a[3]).copy(),idx=np.concatenate(a[4])) for m,a in s.m.items()]; glb.shade(ps,reach=.35,floor=False); glb.write(n,ps)
def ring(w,d,y,k=40,wob=0,ph=0): # rounded rectangle, woven in and out
    o=[]
    for i in range(k): a=i/k*6.2832; c,s=math.cos(a),math.sin(a); e=.38; x=math.copysign(abs(c)**e,c)*w; z=math.copysign(abs(s)**e,s)*d; f=1+wob*math.cos(i*math.pi+ph); o.append([x*f,y,z*f])
    return o
STRAW,DARK,WOOD,STEEL=(.62,.44,.22),(.40,.27,.13),(.42,.29,.17),(.70,.72,.74)
b=P(); H=.19
for i in range(12): y=.012+i*H/12; t=i/12; b.tube('wood',ring(.15+.045*t,.105+.035*t,y,30,.022,i*math.pi),.0085,STRAW if i%4 else DARK,4,True)
for i in range(20): p0=ring(.15,.105,0,20)[i]; p1=ring(.195,.14,H,20)[i]; b.tube('wood',[p0,np.add(p0,p1)/2,p1],.006,DARK,5)
b.tube('wood',ring(.198,.143,H+.006,40),.013,STRAW,7,True); b.box('wood',(0,.006,0),(.145,.006,.10),DARK)
for o in(-.012,.012): b.tube('wood',[[.198*math.cos(a),H-.02+.20*math.sin(a),o] for a in np.linspace(0,math.pi,18)],.010,STRAW,6)
b.save('basket')
b=P(); b.lathe('paint',[(max(1e-4,.0225*math.sin(a)*(1+.13*math.cos(a))),.030-.031*math.cos(a)) for a in np.linspace(0,math.pi,12)],(.90,.84,.74),14); b.save('egg')
b=P(); b.box('wood',(.0,.006,0),(.30,.006,.62),WOOD); b.box('wood',(.30,.075,0),(.012,.085,.66),(.70,.66,.58)); b.box('wood',(-.30,.055,0),(.01,.055,.62),WOOD)
for z in(-.62,.62): b.box('wood',(0,.055,z),(.30,.055,.01),WOOD)
b.tube('metal',[[.312,.08,-.09],[.345,.08,-.07],[.345,.08,.07],[.312,.08,.09]],.007,(.12,.12,.12))
g=np.random.default_rng(2); n=15; X,Z=np.meshgrid(np.linspace(-.28,.28,n),np.linspace(-.60,.60,26)); Y=.035+.028*g.random(X.shape); Y[[0,-1]]+=.03; pos=np.c_[X.ravel(),Y.ravel(),Z.ravel()]; ix=[]
for i in range(25):
    for j in range(n-1): a=i*n+j; ix+=[a,a+n,a+1,a+1,a+n,a+n+1]
nor=np.zeros_like(pos); T=np.array(ix).reshape(-1,3); fn=np.cross(pos[T[:,1]]-pos[T[:,0]],pos[T[:,2]]-pos[T[:,0]]); [np.add.at(nor,T[:,k],fn) for k in range(3)]; nor/=np.linalg.norm(nor,axis=1,keepdims=True); nor*=np.sign(nor[:,1:2]); b.add('hay',pos,nor,pos[:,[0,2]]*2.4,(.80,.58,.27),ix); b.save('nest')
b=P(); b.lathe('metal',[(.105,0),(.112,.004),(.135,.12),(.150,.235),(.158,.24),(.158,.248),(.148,.248),(.132,.12),(.106,.012),(.001,.010)],STEEL,26); b.tube('metal',[[.152*math.cos(a),.235+.15*math.sin(a),0] for a in np.linspace(.15,math.pi-.15,14)],.004,(.5,.5,.52)); b.save('pail')
b=P(); b.tube('wood',[[0,.0,0],[0,.85,0]],.013,WOOD,8); b.box('wood',(0,.03,0),(.075,.075,.008),WOOD); b.save('paddle')
b=P(); g=np.random.default_rng(5) # curd: soft lumps in a disc
for i in range(85): a=g.uniform(0,6.28); r=.36*math.sqrt(g.random()); q=g.uniform(.016,.034); b.lathe('paint',[(max(1e-4,q*math.sin(t)),q*.55*(1-math.cos(t))) for t in np.linspace(0,math.pi,5)],(.95,.92,.80),5,(r*math.cos(a),-q*.4,r*math.sin(a)))
b.save('curd')
b=P(); b.lathe('metal',[(.150,0),(.165,.002),(.165,.17),(.158,.17),(.156,.008),(.001,.006)],STEEL,26)
for i in range(16):
    for j in range(3): a=(i+j%2*.5)/16*6.2832; b.lathe('paint',[(.0001,.0),(.007,.0005),(.007,-.0005)],(.05,.05,.05),6,(.1655*math.cos(a),.04+j*.045,.1655*math.sin(a)))
for x in(-.2,.2): b.tube('metal',[[x,0,0],[x,.44,0]],.011,STEEL,8)
b.box('wood',(0,.45,0),(.24,.022,.035),WOOD); b.save('mould')
b=P(); b.lathe('wood',[(.001,0),(.148,0),(.150,.002),(.150,.03),(.148,.032),(.001,.032)],WOOD,24); b.tube('metal',[[0,.03,0],[0,.34,0]],.013,STEEL,8); b.tube('metal',[[-.13,.34,0],[.13,.34,0]],.010,(.15,.15,.15),7); b.save('press')
b=P(); b.lathe('paint',[(.001,0),(.140,0),(.150,.008),(.152,.06),(.150,.112),(.140,.12),(.001,.12)],(.86,.66,.26),28); b.save('wheelc')
