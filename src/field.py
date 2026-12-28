"""Tools and crops for the field: cultivator, seed drill (middle and two folding wings each) and the picture sheet for wheat, corn and sunflower.
python3 src/field.py [sheet tools]"""
import numpy as np, cv2, sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from glb import write
A=np.array; RED=A([.30,.020,.010]); GREEN=A([.018,.085,.026]); YEL=A([.50,.25,.012]); STEEL=A([.30,.31,.32]); DARK=A([.02,.02,.022])
class Parts:
    def __init__(s): s.p={}
    def add(s,m,pos,nor,col): q=s.p.setdefault(m,[[],[],[]]); [a.append(b) for a,b in zip(q,(pos,nor,np.broadcast_to(col,pos.shape)))]
    def box(s,c,h,col,m='paint',R=np.eye(3)): # centre, half sizes, turned
        P=[]; N=[]
        for ax in range(3):
            for g in (1,-1):
                n=np.zeros(3); n[ax]=g; u=np.roll(n,1); v=np.cross(n,u); q=[n+a*u+b*v for a,b in ((-1,-1),(1,-1),(1,1),(-1,-1),(1,1),(-1,1))]; P+=q[::-1]; N+=[n]*6
        s.add(m,(A(P)*h)@R.T+A(c),A(N)@R.T,col)
    def tube(s,a,b,r,col,m='metal',n=12,r2=None):
        a,b=A(a,float),A(b,float); d=b-a; L=np.linalg.norm(d); d/=L; u=np.cross(d,[0,1,0] if abs(d[1])<.9 else [1,0,0]); u/=np.linalg.norm(u); v=np.cross(d,u); t=np.linspace(0,2*np.pi,n+1); c=np.cos(t)[:,None]*u+np.sin(t)[:,None]*v; r2=r if r2 is None else r2; P=[]; N=[]
        for i in range(n): q=[a+c[i]*r,b+c[i]*r2,b+c[i+1]*r2,a+c[i]*r,b+c[i+1]*r2,a+c[i+1]*r]; P+=q; N+=[c[i],c[i],c[i+1],c[i],c[i+1],c[i+1]]; P+=[a,a+c[i]*r,a+c[i+1]*r,b,b+c[i+1]*r2,b+c[i]*r2]; N+=[-d]*3+[d]*3
        P=A(P); N=A(N); f=P.reshape(-1,3,3); g=np.cross(f[:,1]-f[:,0],f[:,2]-f[:,0]); bad=(g*N.reshape(-1,3,3).mean(1)).sum(1)<0; f[bad]=f[bad][:,::-1]; k=N.reshape(-1,3,3); k[bad]=k[bad][:,::-1]; s.add(m,f.reshape(-1,3),k.reshape(-1,3),col)
    def wheel(s,c,r,w,col): c=A(c,float); x=A([w/2,0,0]); s.tube(c-x,c+x,r,A([.016,.016,.017]),'tyre',28); s.tube(c-x*1.04,c+x*1.04,r*.58,col,'paint',20); s.tube(c-x*1.4,c+x*1.4,r*.18,STEEL,'metal',10)
    def save(s,name): write(name,[dict(mat=m,pos=(P:=np.concatenate(q[0])),nor=np.concatenate(q[1]),uv=P[:,:2],col=np.c_[np.concatenate(q[2]),np.ones(len(P))],idx=np.arange(len(P))) for m,q in s.p.items()])
W=2.75 # a wing; the middle is 2.9 wide, so 8.4 in work
def cultivator():
    def rows(P,x0,x1,o):
        for i,z in enumerate((-.75,-1.35,-1.95)): P.box(((x0+x1)/2,.62,z),((x1-x0)/2,.055,.055),RED)
        for x in np.linspace(x0+.12,x1-.12,max(2,int((x1-x0)/1.2)+1)): P.box((x,.62,-1.35),(.04,.045,.66),RED)
        n=int(round((x1-x0)/.30)); 
        for i in range(n): # sprung C shanks with a sweep on the point
            x=x0+(i+.5)*(x1-x0)/n; z=(-.75,-1.35,-1.95)[(i*2)%3]; c=[(x,.60+.17*np.sin(t),z+.10-.17*np.cos(t)) for t in np.linspace(.3,2.6,6)]+[(x,.40,z+.26),(x,.18,z+.16),(x,.02,z+.02)]; [P.tube(a,b,.017,STEEL*.6,n=6) for a,b in zip(c,c[1:])]; P.box((x,.03,z+.04),(.075,.010,.055),STEEL,'metal')
        P.box(((x0+x1)/2,.52,-2.30),((x1-x0)/2,.03,.03),RED); [P.tube((x0+.05,.20+.17*np.cos(t),-2.55+.17*np.sin(t)),(x1-.05,.20+.17*np.cos(t+.5),-2.55+.17*np.sin(t+.5)),.011,STEEL*.8,n=5) for t in np.linspace(0,2*np.pi,9)[:-1]]
        for x in (x0+.06,x1-.06): P.tube((x-.015,.20,-2.55),(x+.015,.20,-2.55),.19,STEEL*.5,n=18); P.box((x,.36,-2.44),(.02,.18,.025),RED)
    P=Parts(); rows(P,-1.45,1.45,0); P.box((0,.98,-.70),(.05,.40,.05),RED); [P.tube((s*.42,.62,-.70),(0,1.36,-.66),.035,RED,'paint') for s in (1,-1)]; [P.tube((s*.42,.52,-.70),(s*.38,.55,-.05),.032,DARK*2) for s in (1,-1)]; P.tube((0,1.30,-.66),(0,1.05,-.05),.03,STEEL); [(P.wheel((s*1.0,.30,-.40),.30,.17,YEL),P.box((s*.86,.45,-.58),(.03,.05,.22),RED)) for s in (1,-1)]; [P.tube((s*.55,.85,-1.0),(s*1.5,.72,-1.35),.035,STEEL) for s in (1,-1)]; P.save('cultm')
    for s,n in ((1,'cultl'),(-1,'cultr')): P=Parts(); rows(P,*sorted((s*.02,s*W)),0); P.wheel((s*2.1,.30,-.40),.30,.17,YEL); P.box((s*1.98,.45,-.58),(.03,.05,.22),RED); P.tube((s*1.95,.30,-.40),(s*2.1,.30,-.40),.03,STEEL); P.save(n)
def spreader(): # a short box on two wheels, beaters across the back
    P=Parts(); G2=A([.022,.070,.030]); dk=A([.075,.052,.034])
    P.box((0,.72,-1.65),(.98,.035,1.20),STEEL*.5,'metal'); [P.box((s*1.0,1.02,-1.65),(.03,.32,1.22),G2) for s in (1,-1)]; P.box((0,1.06,-.45),(1.0,.36,.03),G2)
    [P.box((s*1.045,1.02,z),(.02,.33,.035),G2*.7) for s in (1,-1) for z in (-.6,-1.3,-2.0,-2.75)]; [P.box((s*1.0,1.35,-1.65),(.045,.025,1.24),G2*.7) for s in (1,-1)]
    rng=np.random.default_rng(3); [P.box((rng.uniform(-.8,.8),1.08+rng.uniform(-.06,.10),rng.uniform(-2.6,-.65)),(rng.uniform(.12,.26),rng.uniform(.05,.11),rng.uniform(.12,.26)),dk*rng.uniform(.6,1.3),'cloth',cv2.Rodrigues(rng.uniform(-.7,.7,3))[0]) for _ in range(90)]; P.box((0,.98,-1.62),(.93,.12,1.12),dk,'cloth')
    for y,z in ((.86,-2.92),(1.20,-2.92)):
        P.tube((-.96,y,z),(.96,y,z),.045,STEEL)
        for i in range(15): t=i*1.15; x=-.88+i*.126; d=A([0,np.cos(t),np.sin(t)]); [P.tube((x,y,z),A([x,y,z])+g*d*.16,.013,STEEL*.8,n=5) for g in (1,-1)]
    [P.box((s*.99,1.03,-2.92),(.025,.36,.13),G2) for s in (1,-1)]
    [(P.wheel((s*1.22,.42,-1.75),.42,.26,YEL),P.tube((s*.6,.42,-1.75),(s*1.2,.42,-1.75),.04,STEEL)) for s in (1,-1)]; P.box((0,.55,-1.75),(.62,.12,.06),STEEL*.5)
    [P.tube((s*.55,.66,-.50),(0,.52,.0),.045,G2,'paint') for s in (1,-1)]; P.tube((0,.60,-.45),(0,.56,.05),.03,YEL,'paint'); P.box((0,.62,-1.6),(.05,.05,1.15),STEEL*.5); P.save('spreadm')
def drill():
    def rows(P,x0,x1):
        c=(x0+x1)/2; h=(x1-x0)/2; P.box((c,.60,-.75),(h,.06,.06),GREEN); P.box((c,.56,-1.55),(h,.05,.05),GREEN); R=lambda a: A([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
        for z,a in ((-.92,-.36),(-1.52,.36)): P.box((c,1.10,z),(h-.02,.36,.015),GREEN,R=R(a))
        P.box((c,1.455,-1.22),(h,.018,.46),GREEN*.8); P.box((c,1.48,-1.22),(h-.05,.012,.40),YEL); [P.box((x,1.10,-1.22),(.015,.35,.30),GREEN*.9) for x in (x0+.015,x1-.015)]; P.box((c,.76,-1.22),(h-.02,.06,.09),STEEL,'metal'); n=int(round((x1-x0)/.36))
        for i in range(n):
            x=x0+(i+.5)*(x1-x0)/n; P.tube((x,.74,-1.22),(x,.24,-1.62),.022,DARK*2,'tyre',8); P.tube((x-.012,.17,-1.62),(x+.012,.17,-1.62),.19,STEEL,n=22); P.box((x,.40,-1.40),(.016,.03,.26),GREEN,R=R(-.55)); P.tube((x-.035,.14,-2.02),(x+.035,.14,-2.02),.15,A([.018,.018,.02]),'tyre',18); P.box((x,.27,-1.85),(.014,.022,.24),GREEN,R=R(-.45))
    P=Parts(); rows(P,-1.45,1.45); P.box((0,1.0,-.70),(.05,.38,.05),GREEN); [P.tube((s*.42,.60,-.70),(0,1.36,-.66),.035,GREEN,'paint') for s in (1,-1)]; [P.tube((s*.42,.50,-.70),(s*.38,.55,-.05),.032,DARK*2) for s in (1,-1)]; P.tube((0,1.30,-.66),(0,1.05,-.05),.03,STEEL); [(P.wheel((s*1.25,.32,-.36),.32,.20,YEL),P.box((s*1.10,.46,-.56),(.03,.05,.24),GREEN)) for s in (1,-1)]; P.box((0,.86,-2.05),(1.1,.018,.13),STEEL*.7,'metal'); [P.box((s*1.0,.96,-1.85),(.018,.018,.20),STEEL,'metal') for s in (1,-1)]; P.save('drillm')
    for s,n in ((1,'drilll'),(-1,'drillr')): P=Parts(); rows(P,*sorted((s*.02,s*W))); P.wheel((s*2.2,.32,-.36),.32,.20,YEL); P.box((s*2.06,.46,-.56),(.03,.05,.24),GREEN); P.tube((s*2.03,.32,-.36),(s*2.2,.32,-.36),.03,STEEL); P.save(n)
def sheet(): # wheat as before, then painted corn and sunflower plants, two or three to a card
    r=np.random.default_rng(8); w=cv2.imread('tex/wheat.png',-1); S=2; H,Wd=1024*S//2*2,1024*S; out=[w]
    def leaf(im,p0,ang,L,wd,col,droop,sh=1.):
        t=np.linspace(0,1,26); a=ang; x,y=p0; C=[]; 
        for k in t: C.append((x,y)); x+=L/26*np.cos(a); y-=L/26*np.sin(a); a-=droop/26*(1 if np.cos(ang)>0 else -1)
        C=A(C); d=np.gradient(C,axis=0); n=np.c_[-d[:,1],d[:,0]]; n/=np.linalg.norm(n,axis=1,keepdims=True); b=wd*np.sin(np.pi*np.clip(t*.93+.07,0,1))**.75*(1-.35*t); 
        for k in range(25):
            for g,m in ((1,1.08),(-1,.84)): q=A([C[k],C[k+1],C[k+1]+g*n[k+1]*b[k+1],C[k]+g*n[k]*b[k]]); cv2.fillConvexPoly(im,np.int32(q*16),tuple(float(v) for v in (*(col*sh*m*(.86+.28*t[k])),255)),cv2.LINE_8,4)
        cv2.polylines(im,[np.int32(C*16)],False,tuple(float(v) for v in (*(np.minimum(col*sh*1.45,250)),255)),max(1,int(wd*.12)),cv2.LINE_8,4)
    def corn():
        im=np.zeros((1024,2048,4),'f4')
        for cx in (430,1080,1640):
            top=60+r.integers(0,70); lean=r.uniform(-30,30); st=A([52,118,84.])*r.uniform(.9,1.1); q=A([[cx-13,1024],[cx+13,1024],[cx+lean+5,top+90],[cx+lean-5,top+90]]); G=A([44,112,66.])
            for i in range(11): y=930-i*76; f=(930-y)/930; x=cx+lean*f; s=1 if i%2 else -1; leaf(im,(x,y),np.pi/2-s*r.uniform(.5,.8),r.uniform(290,410)*(1-.35*f),r.uniform(21,29),G*r.uniform(.8,1.2),r.uniform(1.4,2.3)) if i%3!=1 else None
            cv2.fillConvexPoly(im,np.int32(q),(*st,255.),cv2.LINE_8)
            for i in range(11): y=930-i*76; f=(930-y)/930; x=cx+lean*f; s=1 if i%2 else -1; leaf(im,(x,y),np.pi/2-s*r.uniform(.45,.75),r.uniform(300,420)*(1-.35*f),r.uniform(20,28),G*r.uniform(.85,1.25),r.uniform(1.5,2.4)) if i%3==1 else None
            for e in (1,-1)[:1+int(r.random()<.6)]: ex=cx+e*24; ey=560+r.integers(-40,40); leaf(im,(ex,ey+60),np.pi/2-e*.22,190,34,A([70,150,120.]),.1); [cv2.line(im,(int(ex+e*36),int(ey-118)),(int(ex+e*36+r.normal(e*14,12)),int(ey-150-r.integers(0,25))),(60,92,170,255.),2) for _ in range(9)]
            for _ in range(13): a=r.uniform(-.75,.75); L=r.uniform(70,130); x=cx+lean; cv2.line(im,(int(x),top+95),(int(x+L*np.sin(a)),int(top+95-L*np.cos(a))),(92,150,186,255.),5)
        return im
    def sun():
        im=np.zeros((1024,2048,4),'f4')
        for cx,hy in ((470,190),(1120,130),(1650,215)):
            G=A([40,108,62.]); cv2.line(im,(cx,1024),(cx+r.integers(-14,14),hy+60),(58,122,88,255.),19)
            for i in range(8): y=950-i*95; s=1 if i%2 else -1; leaf(im,(cx,y),np.pi/2-s*r.uniform(.75,1.05),r.uniform(190,265)*(1-.04*i),r.uniform(58,78)*(1-.05*i),G*r.uniform(.85,1.25),r.uniform(.9,1.6))
            R0=118
            for ring,k in ((1.0,.86),(.90,1.0)):
                for j in range(26): a=2*np.pi*(j+(ring<1)*.5)/26+r.normal(0,.04); c=A([cx,hy])+A([np.cos(a),np.sin(a)])*R0*.80*ring; t=(int(R0*.34),int(R0*.105)); cv2.ellipse(im,(int(c[0]),int(c[1])),t,np.degrees(a),0,360,tuple(float(v) for v in (*(A([22,176,240.])*k*r.uniform(.88,1.06)),255)),-1)
            cv2.circle(im,(cx,hy),int(R0*.60),(24,46,74,255.),-1)
            for j in range(420): a=j*2.39996; q=R0*.58*np.sqrt(j/420); cv2.circle(im,(int(cx+q*np.cos(a)),int(hy+q*np.sin(a))),2,(*((A([40,84,122.]) if q>R0*.34 else A([34,92,92.]))*r.uniform(.7,1.3)),255.),-1)
        return im
    for f in (corn,sun):
        im=np.clip(f(),0,255); a=im[...,3:]/255; b=im[...,:3]*a; sm=cv2.resize(np.dstack([b,a]),(1024,512),interpolation=cv2.INTER_AREA); al=sm[...,3:]; c=sm[...,:3]/np.maximum(al,1e-3); g=c*al
        for s in (3,9,31): k=cv2.GaussianBlur(np.dstack([c*(al>.02),(al>.02).astype('f4')]),(0,0),s); fill=k[...,:3]/np.maximum(k[...,3:],1e-4); c=np.where(al>.02,c,fill)
        out.append(np.dstack([np.clip(c,0,255),al*255]).astype('u1'))
    cv2.imwrite('tex/crops.png',np.vstack(out+[np.zeros_like(w)]))
def cut(name): # a plant picture on plain white or grey -> colour and outline, without the pale rim
    im=cv2.imread(f'src/pictures/crops/{name}.jpg').astype('f4'); h,w=im.shape[:2]; bg=cv2.resize(cv2.GaussianBlur(cv2.dilate(cv2.resize(im,(192,192*h//w),interpolation=cv2.INTER_AREA),np.ones((9,9))),(0,0),12),(w,h))
    a=np.clip((np.maximum((bg-im).max(2)-6,(im.max(2)-im.min(2)-10)*1.3)-6)/26,0,1); n,lab,st,_=cv2.connectedComponentsWithStats((a>.4).astype('u1')); a*=cv2.dilate((st[lab,4]*(lab>0)>900).astype('u1'),np.ones((3,3)))
    n,lab,st,_=cv2.connectedComponentsWithStats((a<.5).astype('u1'),connectivity=4); a[(lab>0)&(st[lab,4]<260)]=1 # shine on a leaf, not sky
    core=(cv2.erode(a,np.ones((5,5)))>.9).astype('f4'); c=im*core[...,None]; k=core.copy(); out=im.copy(); f1,f2=cv2.GaussianBlur(c,(0,0),3),cv2.GaussianBlur(k,(0,0),3); rim=(core<.5)&(f2>.02); out[rim]=.25*im[rim]+.75*(f1[rim]/f2[rim][:,None]); ys,xs=np.where(a>.5); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; return out[y0:y1,x0:x1],cv2.GaussianBlur(a,(0,0),.7)[y0:y1,x0:x1]
def cell(layers,W=2048,H=1024): # layers from the back: (name, centre 0-1, width 0-1, height 0-1, brightness, mirrored)
    D=np.zeros((H,W,3),'f4'); A_=np.zeros((H,W),'f4')
    for n,cx,w,h,b,flip in layers:
        c,a=cut(n); c,a=(c[:,::-1],a[:,::-1]) if flip else (c,a); w,h=int(w*W),int(h*H); c=cv2.resize(c*a[...,None],(w,h),interpolation=cv2.INTER_AREA); a=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA); x=int(cx*W-w/2); X0,X1=max(0,x),min(W,x+w); c,a=c[:,X0-x:X1-x],a[:,X0-x:X1-x]; g=np.linspace(1.,.72,h)[:,None,None]
        D[H-h:,X0:X1]=D[H-h:,X0:X1]*(1-a[...,None])+c*b*g; A_[H-h:,X0:X1]=A_[H-h:,X0:X1]*(1-a)+a
    c=D/np.maximum(A_[...,None],1e-3)
    for s in (2,6,20,60): k=cv2.GaussianBlur((A_>.3).astype('f4'),(0,0),s); f=cv2.GaussianBlur(c*(A_>.3)[...,None],(0,0),s)/np.maximum(k,1e-4)[...,None]; c=np.where((A_>.3)[...,None],c,f) if s==2 else np.where((A_>.3)[...,None]|((np.abs(c).sum(2)>1)[...,None]),c,f)
    return np.dstack([np.clip(c,0,255),A_*255]).astype('u1')
def plain(name,x0=0.,x1=1.,y0=0.,y1=1.,lo=12,hi=34,grey=False): # a plant on an even backdrop of any colour: the backdrop is fitted, what differs from it is plant
    im=cv2.imread(f'src/pictures/crops/{name}.jpg').astype('f4'); h,w=im.shape[:2]; im=im[int(y0*h):int(y1*h),int(x0*w):int(x1*w)]; h,w=im.shape[:2]; Y,X=np.mgrid[0:h,0:w]/max(h,w); B=np.stack([np.ones_like(X),X,Y,X*Y,X*X,Y*Y],2).astype('f4')
    q=im.reshape(-1,3); top=np.r_[im[:h//14].reshape(-1,3),im[:,:w//40].reshape(-1,3)]; m=np.median(top,0); ok=np.abs(im-m).max(2)<34
    for t in (26,18): c=np.linalg.lstsq(B[ok][::7],im[ok][::7],rcond=None)[0]; bg=B@c; d=np.abs(im-bg).max(2); ok=d<t
    if grey: b=cv2.GaussianBlur(im,(0,0),1.2); d=np.maximum((b.max(2)-b.min(2)-20)*1.6,(b.max(2)-bg.max(2)-26)) # a grey wall with shadows on it: only colour or brightness counts
    a=np.clip((d-lo)/(hi-lo),0,1); n,lab,st,_=cv2.connectedComponentsWithStats((a>.4).astype('u1')); a*=cv2.dilate((st[lab,4]*(lab>0)>1500).astype('u1'),np.ones((3,3))); n,lab,st,_=cv2.connectedComponentsWithStats((a<.5).astype('u1'),connectivity=4); a[(lab>0)&(st[lab,4]<120)]=1
    core=(cv2.erode(a,np.ones((5,5)))>.9).astype('f4'); f1,f2=cv2.GaussianBlur(im*core[...,None],(0,0),3),cv2.GaussianBlur(core,(0,0),3); rim=(core<.5)&(f2>.02); im[rim]=.25*im[rim]+.75*(f1[rim]/f2[rim][:,None]); ys,xs=np.where(a>.5); s=np.s_[ys.min():ys.max()+1,xs.min():xs.max()+1]; return im[s],cv2.GaussianBlur(a,(0,0),.7)[s]
def ears(W=2048,H=1024,seed=4): # a card of wheat from single stalks, taken as narrow strips of the photograph, each at its own height
    r=np.random.default_rng(seed); im=cv2.imread('src/pictures/crops/wheat_row.jpg').astype('f4'); h,w=im.shape[:2]; sky=np.clip((im.min(2)-168)/50,0,1)*(np.arange(h)<h*.16)[:,None]; k=int(h*.62)
    im=np.vstack([im[:k],cv2.resize(im[k:],(w,int((h-k)*1.9)),interpolation=cv2.INTER_CUBIC)]); sky=np.vstack([sky[:k],np.zeros((len(im)-k,w),'f4')]); L=im.max(2); lum=cv2.GaussianBlur(L,(0,0),1.); gap=np.clip((lum-46)/46,0,1); a=(1-sky)*gap; im=im*A([.70,.97,1.02]); hh=len(im); D=np.zeros((H,W,3),'f4'); Al=np.zeros((H,W),'f4'); N=34
    for i in range(N): # from the back, darker and shorter, to the front
        f=i/(N-1); sw=int(r.uniform(30,74)); x=int(r.integers(0,w-sw)); c,m=im[:,x:x+sw],a[:,x:x+sw]*np.clip((sw/2-np.abs(np.arange(sw)-sw/2))/9,0,1)[None]; tw,th=int(sw*2.05*.92),int(H*r.uniform(.72,1.0)); c,m=cv2.resize(c*m[...,None],(tw,th),interpolation=cv2.INTER_AREA),cv2.resize(m,(tw,th),interpolation=cv2.INTER_AREA); px=int((i*.6180339%1)*(W+tw)-tw); X0,X1=max(0,px),min(W,px+tw)
        if X1-X0<8: continue
        c,m=c[:,X0-px:X1-px],m[:,X0-px:X1-px]; g=(.62+.38*f)*np.linspace(1.04,.70,th)[:,None,None]; D[H-th:,X0:X1]=D[H-th:,X0:X1]*(1-m[...,None])+c*g; Al[H-th:,X0:X1]=Al[H-th:,X0:X1]*(1-m)+m
    return fill(D/np.maximum(Al[...,None],1e-3),Al)
def fill(c,a): # colour under the clear parts, so small mip levels do not turn dark
    for s in (2,6,20,60): k=cv2.GaussianBlur((a>.3).astype('f4'),(0,0),s); f=cv2.GaussianBlur(c*(a>.3)[...,None],(0,0),s)/np.maximum(k,1e-4)[...,None]; c=np.where((a>.3)[...,None],c,f) if s==2 else np.where(((a>.3)|(np.abs(c).sum(2)>1))[...,None],c,f)
    return np.dstack([np.clip(c,0,255),a*255]).astype('u1')
def stand(layers,W=2048,H=1024): # like cell(), from plants already cut: (colour, outline), centre, width, height, brightness, mirrored
    D=np.zeros((H,W,3),'f4'); a_=np.zeros((H,W),'f4')
    for (c,a),cx,w,h,b,flip in layers:
        c,a=(c[:,::-1],a[:,::-1]) if flip else (c,a); w,h=int(w*W),int(h*H); c=cv2.resize(c*a[...,None],(w,h),interpolation=cv2.INTER_AREA); a=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA); x=int(cx*W-w/2); X0,X1=max(0,x),min(W,x+w); c,a=c[:,X0-x:X1-x],a[:,X0-x:X1-x]; g=np.linspace(1.,.72,h)[:,None,None]; D[H-h:,X0:X1]=D[H-h:,X0:X1]*(1-a[...,None])+c*b*g; a_[H-h:,X0:X1]=a_[H-h:,X0:X1]*(1-a)+a
    return fill(D/np.maximum(a_[...,None],1e-3),a_)
def photos(): # real pictures wherever there are any, the drawn plants otherwise
    old=cv2.imread('tex/crops.png',-1); R=[cv2.resize(old[k*old.shape[0]//4:(k+1)*old.shape[0]//4],(2048,1024),interpolation=cv2.INTER_CUBIC) for k in range(4)]; has=lambda n: os.path.exists(f'src/pictures/crops/{n}.jpg')
    if has('corn_green1'): R[1]=cell([('corn_green1',.42,.92,.90,.50,True),('corn_green1',.60,.86,.95,.68,False),('corn_green1',.50,.98,1.,1.,False)])
    if has('wheat_row'): R[0]=ears()
    if has('sun_young1'): y,b=plain('sun_young1',.16,.80,.2),plain('sun_bloom1',.035,.965,.03,.955); R[2]=stand([(b,.50,.99,.88,.62,True),(y,.50,.97,1.,1.,False)])
    if has('sun_ripe1'): a,b=plain('sun_ripe1',0,.70,grey=True),plain('sun_ripe1',.70,1.,grey=True); R[3]=stand([(a,.52,.92,.90,.62,True),(b,.79,.40,.94,.80,False),(a,.44,.86,1.,1.,False)])
    cv2.imwrite('tex/crops.png',np.vstack(R))
for n in sys.argv[1:] or ('sheet','photos','tools'):
    if n=='sheet': sheet()
    elif n=='photos': photos()
    else: cultivator(); drill(); spreader()
