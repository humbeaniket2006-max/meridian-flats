"""Inside of the barn: board lining, rafters, stalls with troughs and straw, hay loft, ladder, lamps and tools. Same axes as the barn model."""
import numpy as np, math, glb
G=np.random.default_rng(7); M={}
def quad(mat,p,n,uv,col): a=M.setdefault(mat,[[],[],[],[],[]]); k=sum(len(q) for q in a[0]); a[0].append(np.array(p,float)); a[1].append(np.tile(np.array(n,float),(4,1))); a[2].append(np.array(uv,float)); a[3].append(np.tile(np.array(col,float),(4,1))); a[4].append(np.array([0,1,2,0,2,3])+k)
def box(c,h,grain=1,col=(.42,.33,.24),mat='wood',rz=0.,tone=.16,skip=()): # wood grain runs along the given axis
    c=np.array(c,float); h=np.array(h,float); t=1+tone*(G.random()-.5)*2; ou,ov=G.random(2)*3; s,k=math.sin(rz),math.cos(rz); R=np.array([[k,-s,0],[s,k,0],[0,0,1]])
    for ax in range(3):
        for sg in (-1,1):
            if (ax,sg) in skip: continue
            n=np.zeros(3); n[ax]=sg; a,b=(ax+1)%3,(ax+2)%3; p=[]; uv=[]
            for q in ((-1,-1),(1,-1),(1,1),(-1,1)) if sg<0 else ((-1,-1),(-1,1),(1,1),(1,-1)): v=n*h[ax]; v[a]+=q[0]*h[a]; v[b]+=q[1]*h[b]; g=v[grain]; w=v[b] if a==grain else (v[a] if b==grain else v[a]); p.append(R@v+c); uv.append([w+ou,g+ov])
            quad(mat,p,R@n,uv,np.array(col)*t)
def tube(mat,pts,r,col,k=7):
    pts=np.array(pts,float); T=np.gradient(pts,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9; ref=np.array([0,1.,0]) if abs(T[:,1]).mean()<.8 else np.array([1.,0,0]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; O=[]
    for t in T: x=np.cross(t,ref); x/=np.linalg.norm(x)+1e-9; y=np.cross(x,t); O.append([x*math.cos(j/k*6.2832)+y*math.sin(j/k*6.2832) for j in range(k+1)])
    for i in range(len(pts)-1):
        for j in range(k): p=[pts[i]+O[i][j]*r,pts[i+1]+O[i+1][j]*r,pts[i+1]+O[i+1][j+1]*r,pts[i]+O[i][j+1]*r]; n=np.cross(p[1]-p[0],p[3]-p[0]); f=np.dot(n,O[i][j])<0; quad(mat,p[::-1] if f else p,(O[i][j]+O[i][j+1])/2,[[j/k*.2,L[i]],[j/k*.2,L[i+1]],[(j+1)/k*.2,L[i+1]],[(j+1)/k*.2,L[i]]],col)
BD,OLD,PALE=(.44,.35,.26),(.34,.27,.20),(.55,.45,.33); roof=lambda x: 7.3-(abs(x)-4.1)*(2.9/1.9) if abs(x)>4.1 else 9.2-abs(x)*(1.9/4.1)
# lining of the long walls, with the windows left open
for sx in (-1,1):
    z=-8.86
    while z<8.86:
        w=.10+.035*G.random(); zc=z+w; win=any(abs(zc-q)<.60 for q in (-6,-2,2,6)); X=sx*(5.895-.012*G.random())
        for y0,y1 in (((.02,1.94),(2.86,4.36)) if win else ((.02,4.36),)): box((X,(y0+y1)/2,zc),(.016,(y1-y0)/2,w-.004),1,BD,skip=((0,sx),))
        z+=2*w
    for q in (-6,-2,2,6): P_=[[sx*5.915,1.94,q-.6],[sx*5.915,2.86,q-.6],[sx*5.915,2.86,q+.6],[sx*5.915,1.94,q+.6]]; quad('pane',P_ if sx<0 else P_[::-1],(-sx,0,0),[[0,0]]*4,(.80,.88,.95)) # dusty glass, lit by the day outside
    for q in (-6,-2,2,6): box((sx*5.87,1.92,q),(.05,.03,.68),2,PALE); box((sx*5.87,2.88,q),(.05,.03,.68),2,PALE); [box((sx*5.87,2.4,q+s*.63),(.05,.50,.03),1,PALE) for s in (-1,1)]; box((sx*5.93,2.4,q),(.02,.45,.018),1,PALE); box((sx*5.93,2.4,q),(.02,.018,.60),2,PALE)
# lining of the two ends, up to the roof
for sz in (-1,1):
    x=-5.86
    while x<5.86:
        w=.10+.035*G.random(); xc=x+w; y0=.02 if abs(xc)>2.16 else 4.50; y1=roof(xc)-.16
        if y1>y0: box((xc,(y0+y1)/2,sz*(8.885-.012*G.random())),(w-.004,(y1-y0)/2,.016),1,BD,skip=((2,sz),))
        x+=2*w
# ceiling boards and rafters under each roof slope
g=[(-6,4.4),(-4.1,7.3),(0,9.2),(4.1,7.3),(6,4.4)]
for (x0,y0),(x1,y1) in zip(g,g[1:]):
    L=math.dist((x0,y0),(x1,y1)); a=math.atan2(y1-y0,x1-x0); n=(math.sin(a),-math.cos(a)); k=int(L/.24)
    for i in range(k): t=(i+.5)/k; box((x0+(x1-x0)*t+n[0]*.02,y0+(y1-y0)*t+n[1]*.02,0),(L/k/2-.004,.014,8.9),2,OLD,rz=a)
    for q in np.arange(-8.4,8.5,1.4): box(((x0+x1)/2+n[0]*.11,(y0+y1)/2+n[1]*.11,q),(L/2,.07,.035),0,PALE,rz=a)
# stalls: dividers, troughs, straw, a rail in front
for sx in (-1,1):
    for q in (-6,-2,2,6):
        for i,y in enumerate((.18,.46,.74,1.02,1.30)): box((sx*4.44,y,q),(1.40,.115,.022),0,BD)
        box((sx*4.44,1.45,q),(1.42,.03,.05),0,PALE); box((sx*5.80,.75,q),(.05,.75,.05),1,PALE)
    for a,b in ((-5.9,-2.1),(-1.9,1.9),(2.1,5.9)):
        c=(a+b)/2; X=sx*3.36; w=.80; box((X,.42,c),(.20,.02,w),2,OLD); [box((X+s*.21,.55,c),(.018,.15,w),2,BD) for s in (-1,1)]; [box((X,.52,c+s*w),(.22,.18,.02),0,BD) for s in (-1,1)]; [box((X+u*.17,.20,c+s*(w-.12)),(.035,.20,.035),1,OLD) for s in (-1,1) for u in (-1,1)]
        n=13; xs=np.linspace(sx*3.62,sx*5.84,n); zs=np.linspace(a+.05,b-.05,21); H=.035+.075*G.random((21,n)); H[:,-1]+=.05; H[[0,-1]]+=.03
        for i in range(20):
            for j in range(n-1): p=[[xs[j],H[i,j],zs[i]],[xs[j],H[i+1,j],zs[i+1]],[xs[j+1],H[i+1,j+1],zs[i+1]],[xs[j+1],H[i,j+1],zs[i]]]; p=p if sx>0 else p[::-1]; N=np.cross(np.subtract(p[1],p[0]),np.subtract(p[3],p[0])); N/=np.linalg.norm(N); quad('hay',p,N*np.sign(N[1]),[[v[0]*1.3,v[2]*1.3] for v in p],np.array([.78,.60,.32])*(.86+.28*G.random()))
        p=[[X-.19,.60,c-w+.03],[X-.19,.60,c+w-.03],[X+.19,.60,c+w-.03],[X+.19,.60,c-w+.03]]; quad('hay',p,(0,1,0),[[v[0]*2,v[2]*2] for v in p],(.70,.55,.30))
    # loft: front rail, stacked bales, loose hay at the edge
    box((sx*3.12,5.32,0),(.03,.05,8.6),2,PALE); box((sx*3.12,5.02,0),(.02,.05,8.6),2,BD); [box((sx*3.12,5.02,q),(.045,.42,.045),1,PALE) for q in np.arange(-8.4,8.5,2.8)]
    for q in np.arange(-7.6,7.7,1.06):
        for lv in range(int(G.integers(1,3))): box((sx*(4.55+.05*G.random()),4.92+lv*.44,q+.05*G.random()),(.27,.215,.505),2,np.array([.80,.63,.34]),'hay')
# ladder to the loft
for s in (-1,1): box((-3.18+s*.0,2.6,-7.55+s*.24),(.03,2.75,.035),1,PALE)
for y in np.arange(.35,5.2,.34): box((-3.18,y,-7.55),(.02,.022,.22),2,PALE)
# hanging lamps: chain, tin shade; the bulb and light are added by the game
for q in (-5.0,0.0,5.0):
    tube('metal',[[0,8.9-.02*abs(q),q],[0,3.86,q]],.008,(.10,.10,.10),5); pr=[(.03,3.86),(.05,3.80),(.21,3.66),(.225,3.62)]
    for (r0,h0),(r1,h1) in zip(pr,pr[1:]):
        for j in range(18):
            A,B=j/18*6.2832,(j+1)/18*6.2832; p=[[r0*math.cos(A),h0,q+r0*math.sin(A)],[r1*math.cos(A),h1,q+r1*math.sin(A)],[r1*math.cos(B),h1,q+r1*math.sin(B)],[r0*math.cos(B),h0,q+r0*math.sin(B)]]; m=(A+B)/2; quad('metal',p[::-1],(math.cos(m)*.6,.8,math.sin(m)*.6),[[0,0]]*4,(.13,.20,.16)); quad('paint',p,(-math.cos(m)*.6,-.8,-math.sin(m)*.6),[[0,0]]*4,(.85,.83,.76))
# tools on the right-hand posts and wall
def fork(x,z): tube('wood',[[x,.35,z],[x,1.75,z]],.016,PALE); tube('metal',[[x,.35,z-.11],[x,.38,z],[x,.35,z+.11]],.010,(.12,.12,.13),5); [tube('metal',[[x,.36,z+d],[x-.03,.18,z+d],[x-.01,.03,z+d]],.006,(.20,.20,.21),5) for d in (-.11,-.037,.037,.11)]
fork(2.78,6.35); tube('wood',[[2.79,.42,5.62],[2.79,1.65,5.62]],.017,PALE); box((2.79,.24,5.62),(.012,.19,.12),1,(.22,.22,.23),'metal'); box((2.80,1.55,6.0),(.02,.05,.55),2,OLD)
for i in range(5): tube('wood',[[2.80-.012*i,1.62+.19*math.cos(a),-2.0+.17*math.sin(a)] for a in np.linspace(0,6.2832,22)],.011,(.62,.50,.32),5)
box((5.62,1.55,4.0),(.20,.02,.85),2,PALE); [box((5.72,1.42,q),(.10,.10,.02),1,BD) for q in (3.35,4.65)]
for i,q in enumerate((3.4,3.62,3.9,4.2,4.45)): r=.07+.02*(i%2); [quad('metal',[[5.62+r*math.cos(A),1.57,q+r*math.sin(A)],[5.62+r*math.cos(A),1.57+.17+.03*(i%3),q+r*math.sin(A)],[5.62+r*math.cos(B),1.57+.17+.03*(i%3),q+r*math.sin(B)],[5.62+r*math.cos(B),1.57,q+r*math.sin(B)]],(math.cos((A+B)/2),0,math.sin((A+B)/2)),[[0,0]]*4,[(.42,.12,.09),(.16,.24,.32),(.55,.54,.50)][i%3]) for A,B in ((j/14*6.2832,(j+1)/14*6.2832) for j in range(14))]
ps=[dict(mat=m,pos=np.vstack(a[0]),nor=np.vstack(a[1]),uv=np.vstack(a[2]),col=np.vstack(a[3]).copy(),idx=np.concatenate(a[4])) for m,a in M.items()]
for p in ps: # face the way the normal points
    t=p['idx'].reshape(-1,3); f=(np.cross(p['pos'][t[:,1]]-p['pos'][t[:,0]],p['pos'][t[:,2]]-p['pos'][t[:,0]])*p['nor'][t[:,0]]).sum(1)<0; t[f]=t[f][:,::-1]; p['idx']=t.ravel()
glb.shade(ps,rays=64,reach=1.6,floor=True); glb.write('barnin',ps)
