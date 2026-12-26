"""Farm animals sculpted from smooth-blended shapes, with carved nostrils, mouths and split hooves. Y up, +Z forward, metres.
Run: python3 src/creatures.py [pig sheep goat hen rooster]; then node src/simplify.mjs and python3 src/glb.py. src/prev.py draws a quick preview."""
import numpy as np, json, sys, os
from skimage.measure import marching_cubes
from numba import njit, prange
O=os.path.dirname(os.path.abspath(__file__))+'/npz/'
def lin(h): c=np.array([int(h[i:i+2],16) for i in (0,2,4)])/255; return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)
# c(a,b,r1,r2,k,col): tapered limb. e(centre,radii,k,col,rx,ry,rz): ellipsoid turned about x, then y, then z. k<0 carves
def c(a,b,r1,r2,k,col): return (0,*a,*b,r1,r2,0,k,col)
def e(p,r,k,col,rx=0,ry=0,rz=0): return (1,*p,*r,rx,ry,rz,k,col)
def m(q): # both sides
    if q[0]==0: a=list(q); a[1]*=-1; a[4]*=-1; return [q,tuple(a)]
    a=list(q); a[1]*=-1; a[8]*=-1; a[9]*=-1; return [q,tuple(a)]
def pack(P): return np.array([q[:-1] for q in P],float)
@njit(cache=True)
def d1(q,x,y,z):
    if q[0]==0:
        dx,dy,dz=q[4]-q[1],q[5]-q[2],q[6]-q[3]; t=((x-q[1])*dx+(y-q[2])*dy+(z-q[3])*dz)/(dx*dx+dy*dy+dz*dz+1e-12); t=min(1.,max(0.,t))
        return np.sqrt((x-q[1]-t*dx)**2+(y-q[2]-t*dy)**2+(z-q[3]-t*dz)**2)-(q[7]+(q[8]-q[7])*t)
    X,Y,Z=x-q[1],y-q[2],z-q[3]; s,k=np.sin(q[9]),np.cos(q[9]); X,Y=k*X+s*Y,-s*X+k*Y; s,k=np.sin(q[8]),np.cos(q[8]); X,Z=k*X-s*Z,s*X+k*Z; s,k=np.sin(q[7]),np.cos(q[7]); Y,Z=k*Y+s*Z,-s*Y+k*Z
    a,b,g=X/q[4],Y/q[5],Z/q[6]; k0=np.sqrt(a*a+b*b+g*g); k1=np.sqrt((a/q[4])**2+(b/q[5])**2+(g/q[6])**2); return k0*(k0-1)/max(k1,1e-6)
@njit(parallel=True,cache=True)
def field(Q,V):
    o=np.empty(len(V))
    for i in prange(len(V)):
        x,y,z=V[i]; d=1e9
        for q in Q:
            v=d1(q,x,y,z); k=q[10]
            if k>0: h=max(k-abs(d-v),0.)/k; d=min(d,v)-h*h*k/4
            else: k=-k; h=max(k-abs(d+v),0.)/k; d=max(d,-v)+h*h*k/4
        o[i]=d
    return o
@njit(parallel=True,cache=True)
def near(Q,V): # which shape each point belongs to; carving shapes colour the hole they leave
    o=np.empty(len(V),np.int64)
    for i in prange(len(V)):
        b=1e9
        for j in range(len(Q)):
            v=d1(Q[j],V[i,0],V[i,1],V[i,2]); v=abs(v)*1.3+.0004 if Q[j][10]<0 else v
            if v<b: b=v; o[i]=j
    return o
@njit(parallel=True,cache=True)
def cells(V,s,seed=0): # distance to the nearest and second nearest cell centre: clumps of wool, patches of coat
    o=np.empty((len(V),3))
    for i in prange(len(V)):
        p=V[i]/s; b=np.floor(p); f1=f2=9.; w=0.
        for x in range(-1,2):
            for y in range(-1,2):
                for z in range(-1,2):
                    g0,g1,g2=b[0]+x,b[1]+y,b[2]+z; h=np.sin(g0*127.1+g1*311.7+g2*74.7+seed)*43758.5453; h-=np.floor(h); h2=np.sin(g0*269.5+g1*183.3+g2*246.1+seed)*43758.5453; h2-=np.floor(h2); h3=np.sin(g0*113.5+g1*271.9+g2*124.6+seed)*43758.5453; h3-=np.floor(h3)
                    d=np.sqrt((g0+h-p[0])**2+(g1+h2-p[1])**2+(g2+h3-p[2])**2)
                    if d<f1: f2=f1; f1=d; w=h
                    elif d<f2: f2=d
        o[i,0],o[i,1],o[i,2]=f1,f2,w
    return o
def noise(V,s,seed=0): # smooth value noise, 0 to 1
    p=V/s+seed*7.3; b=np.floor(p); f=p-b; f=f*f*(3-2*f); o=0
    for i in range(8):
        k=np.array([i&1,i>>1&1,i>>2&1]); g=b+k; h=np.sin(g@np.array([127.1,311.7,74.7]))*43758.5453; o=o+(h-np.floor(h))*np.prod(np.where(k,f,1-f),1)
    return o
def st(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): t=np.asarray(t); t=t[:,None] if t.ndim==1 else t; return a*(1-t)+b*t
def smooth_normals(v,f): fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); M=np.zeros_like(v); [np.add.at(M,f[:,j],fn) for j in range(3)]; return M/(np.linalg.norm(M,axis=1)[:,None]+1e-12)
def seg(v,a,b): a,b=np.array(a,float),np.array(b,float); d=b-a; t=np.clip(((v-a)@d)/(d@d+1e-12),0,1); return np.linalg.norm(v-a-t[:,None]*d,axis=1)
def build(name,P,lo,hi,h,bones,eyes,paints,bump=None,softn=3):
    P=[q for a in P for q in (a if isinstance(a,list) else [a])]; Q=pack(P); ax=[np.arange(l,u,h) for l,u in zip(lo,hi)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1)
    v,f,_,_=marching_cubes(field(Q,G.reshape(-1,3)).reshape(G.shape[:3]),0,spacing=(h,)*3); v=v+np.array(lo); f=f[:,::-1].astype('i8')
    g=lambda v,s=1e-3: np.stack([field(Q,v+np.eye(3)[i]*s)-field(Q,v-np.eye(3)[i]*s) for i in range(3)],-1)
    N=g(v); N/=np.linalg.norm(N,axis=1)[:,None]+1e-9
    if (np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])*N[f[:,0]]).sum()<0: f=f[:,::-1]
    # keep the largest piece only
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    l=connected_components(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(len(v),)*2))[1]; big=np.bincount(l).argmax(); keep=l==big; ix=np.cumsum(keep)-1; f=ix[f[keep[f].all(1)]]; v,N=v[keep],N[keep]
    w=near(Q,v); tag=np.array([q[-1] for q in P])[w]
    ao=np.ones(len(v))
    for s in (.012,.03,.08,.16): ao-=np.clip(s-field(Q,v+N*s),0,s)/s*.24
    dv=bump(v,N,tag) if bump else 0
    if bump: v0=v; v=v+N*dv[:,None]; N=smooth_normals(v,f)
    else: v0=v
    ne=len(v); th,ph=8,12; E=[]; Ef=[]; En=[]; Ec=[]
    for p,r,iris,slit in eyes: # eyeball with iris, pupil and a white glint
        a=np.linspace(0,np.pi,th)[:,None]; b=np.linspace(0,2*np.pi,ph,endpoint=False)[None]; u=np.stack([np.sin(a)*np.cos(b),np.cos(a)+0*b,np.sin(a)*np.sin(b)],-1).reshape(-1,3); base=ne+sum(len(x) for x in E)
        E.append(np.array(p)+u*r); En.append(u); q=np.arange(th-1)[:,None]*ph+np.arange(ph)[None]; j=(np.arange(ph)+1)%ph; q2=np.arange(th-1)[:,None]*ph+j[None]
        t=np.vstack([np.stack([q,q2,q2+ph],-1).reshape(-1,3),np.stack([q,q2+ph,q+ph],-1).reshape(-1,3)])+base; x=np.vstack([v]+E); fl=((np.cross(x[t[:,1]]-x[t[:,0]],x[t[:,2]]-x[t[:,0]]))*u[t[:,0]-base]).sum()<0; Ef.append(t[:,::-1] if fl else t)
        look=np.array([np.sign(p[0])*.80,.05,.60]); look/=np.linalg.norm(look); z=u@look; Ec.append(np.where((z>.80)[:,None],lin('060504'),np.where((z>.2)[:,None],lin(iris),lin('2a1d18'))))
    if E: v=np.vstack([v]+E); N=np.vstack([N]+En); f=np.vstack([f]+Ef)
    cols=[]
    fe=f[(f<ne).all(1)]; e2=np.vstack([fe[:,:2],fe[:,1:],fe[:,[0,2]]]); dg=np.bincount(e2.ravel(),minlength=ne)[:,None]+1.
    def soft(k,n): # no hard edges between painted parts
        for _ in range(n): a=k.copy(); np.add.at(a,e2[:,0],k[e2[:,1]]); np.add.at(a,e2[:,1],k[e2[:,0]]); k=a/dg
        return k
    for pt in paints: k=soft(pt(v0,N[:ne],tag,dv),softn)*np.clip(ao,.25,1)[:,None]; cols.append(np.clip(np.vstack([k]+Ec),0,1))
    W=np.stack([np.min([seg(v,a,b) for a,b in s],0) for *_,s in bones],1); side=np.array([1 if b[0][-1]=='L' else -1 if b[0][-1]=='R' else 0 for b in bones]); W=1/(W+.015)**4*np.where(side*v[:,:1]<-.02,1e-4,1); top=np.argsort(-W,1)[:,:4]; sw=np.take_along_axis(W,top,1); sw/=sw.sum(1)[:,None]
    np.savez(O+name+'.npz',pos=v.astype('f4'),nor=N.astype('f4'),idx=f.astype('u4'),cols=np.array(cols,'f4'),si=top.astype('u1'),sw=sw.astype('f4')); json.dump([[b[0],b[1],b[2]] for b in bones],open(O+name+'.json','w')); open(O+name+'.raw','wb').write(np.array([len(v),f.size],'<u4').tobytes()+np.c_[v,cols[0]].astype('<f4').tobytes()+f.astype('<u4').tobytes()); print(name,len(v),len(f))
S=lambda *p:[(p[i],p[i+1]) for i in range(len(p)-1)]
def bn(body,neck,head,tail,L): return [('body',None,body[0],S(*body[1:])),('neck','body',neck[0],S(*neck[1:])),('head','neck',head[0],S(*head[1:])),('tail','body',tail[0],S(*tail[1:]))]+L
def legs(fx,fy,fz,ky,kz,bx,by,bz,hy,hz,fe,be):
    o=[]
    for s,n in ((1,'L'),(-1,'R')): o+=[('fu'+n,'body',(s*fx,fy,fz),S((s*fx,fy-.12,fz),(s*fx,ky,kz))),('fl'+n,'fu'+n,(s*fx,ky,kz),S((s*fx,ky,kz),(s*fx,.02,fe))),('bu'+n,'body',(s*bx,by,bz),S((s*bx,by-.12,bz),(s*bx,hy,hz))),('bl'+n,'bu'+n,(s*bx,hy,hz),S((s*bx,hy,hz),(s*bx,.02,be)))]
    return o
def cloven(x,y,z,r,o='hoof'): # two toes with a gap, and dew claws behind
    return sum([m(c((x+s*r*.52,y,z),(x+s*r*.62,.012,z+r*.62),r*.62,r*.60,.004,o))+m(e((x+s*r*.7,y+.045,z-r*.95),(r*.26,r*.34,r*.26),.008,o)) for s in (-1,1)],[])
# ---- pig: long level back, deep hams, jowls, dished face, lop-forward ears
def pig():
    P=[e((0,.490,-.03),(.208,.225,.46),.06,'skin'),e((0,.41,-.05),(.182,.175,.37),.10,'belly'),c((0,.63,-.36),(0,.655,.22),.075,.085,.10,'skin'),m(e((.095,.50,.27),(.115,.185,.15),.07,'skin',.1)),m(e((.095,.50,-.35),(.118,.205,.175),.06,'skin',-.12)),m(e((.06,.63,-.42),(.08,.07,.10),.08,'skin')),
       c((0,.565,.34),(0,.555,.52),.165,.118,.09,'skin'),m(e((.062,.455,.49),(.066,.075,.105),.07,'skin')),e((0,.590,.565),(.100,.088,.085),.05,'skin'),m(e((.062,.525,.60),(.045,.055,.070),.04,'skin')),
       c((0,.535,.62),(0,.464,.755),.078,.054,.05,'snout'),c((0,.60,.60),(0,.505,.735),.030,.026,.05,'skin'),c((0,.440,.58),(0,.412,.730),.056,.032,.03,'skin'),e((0,.462,.775),(.056,.047,.014),.010,'disc',-.16),e((0,.500,.762),(.040,.012,.012),.012,'disc'),
       m(e((.020,.463,.790),(.0105,.014,.022),-.006,'hole',0,0,-.2)),m(c((.004,.4340,.790),(.046,.4400,.690),.0045,.0065,-.010,'mouth')),m(c((.046,.4400,.690),(.070,.458,.625),.0065,.004,-.010,'mouth')),
       m(e((.090,.572,.632),(.020,.014,.024),-.012,'lid',0,.5)),m(e((.080,.592,.628),(.024,.010,.030),.012,'lid',0,.5,-.02)),m(e((.086,.556,.634),(.020,.007,.024),.010,'lid',0,.5)),
       m(e((.092,.690,.560),(.060,.082,.013),.022,'ear',-.55,.25,-.52)),m(e((.105,.735,.602),(.034,.050,.010),.03,'ear',-1.05,.25,-.45)),m(e((.096,.688,.576),(.044,.062,.012),-.010,'inner',-.55,.25,-.52)),
       m(c((.118,.42,.27),(.120,.215,.305),.082,.044,.05,'skin')),m(e((.120,.205,.315),(.045,.040,.043),.03,'skin')),m(c((.120,.20,.305),(.120,.075,.292),.036,.031,.03,'leg')),m(e((.120,.070,.300),(.038,.028,.042),.02,'leg')),*[cloven(.120,.046,.305,.037)],
       m(c((.118,.44,-.34),(.120,.235,-.385),.105,.050,.06,'skin')),m(e((.120,.230,-.402),(.040,.052,.044),.03,'skin')),m(c((.120,.22,-.385),(.120,.075,-.342),.040,.032,.03,'leg')),m(e((.120,.070,-.335),(.039,.028,.042),.02,'leg')),*[cloven(.120,.046,-.332,.038)],
       c((0,.605,-.495),(.012,.575,-.545),.022,.013,.02,'skin'),c((.012,.575,-.545),(.036,.545,-.560),.013,.010,.01,'skin'),c((.036,.545,-.560),(.020,.515,-.572),.010,.009,.008,'skin'),c((.020,.515,-.572),(-.010,.530,-.585),.009,.007,.006,'skin'),c((-.010,.530,-.585),(-.012,.560,-.580),.007,.005,.006,'skin'),*[m(e((.052,.292,z),(.011,.018,.011),.018,'teat')) for z in (-.26,-.14,-.02,.10)]]
    def bump(v,N,tag): x,y,z=v.T; neck=np.exp(-((z-.42)/.09)**2)*st(.40,.55,y); return np.sin(z*95+np.sin(y*22)*1.4)*.0016*neck+np.sin(y*120+z*40)*.0012*np.exp(-((z-.70)/.05)**2)*(y>.47)+(noise(v,.055,3)-.5)*.004*(np.abs(x)>.03)
    def coat(v,N,tag,dv):
        x,y,z=np.abs(v[:,0]),v[:,1],v[:,2]; o=np.tile(lin('e2b2a0'),(len(v),1)); n=noise(v,.09,1); n2=noise(v,.025,2); o=mix(o,lin('d3907e'),st(.35,.75,n)*.55); o=mix(o,lin('eccdbd'),st(.2,.9,N[:,1])*.55); o=mix(o,lin('c98674'),st(.0,-.8,N[:,1])*.5)
        for t,k,a in (('ear','cf8877',.7),('inner','b9604f',.9),('snout','d29483',.6),('disc','bd6f62',.9),('hole','3a1713',.95),('mouth','6d3029',.9),('lid','bb7768',.8),('teat','b86a5c',.8),('belly','cf917f',.5)): o=mix(o,lin(k),(tag==t)*a)
        o=mix(o,lin('4a3a30'),(tag=='hoof')*.95); mud=st(.22,.04,y+.16*(n-.5))*.75+st(.36,.62,n)*st(-.2,-.9,N[:,1])*.45*(z<.45)+st(.60,.80,noise(v,.14,5))*.40*(y<.52)*(z<.5); return mix(o*(.90+.2*n2)[:,None],lin('5c4632'),np.clip(mud,0,.8)*(tag!='hoof'))
    def spotted(v,N,tag,dv): o=coat(v,N,tag,dv); p=cells(v+np.c_[noise(v,.05,7),noise(v,.05,8),noise(v,.05,9)]*.05,.20,4); k=(p[:,2]>.62)*st(.62,.50,p[:,0])*(v[:,1]>.27)*~np.isin(tag,['disc','hole','mouth','snout','lid']); return mix(o,lin('1d1715')*(.8+.5*noise(v,.03)[:,None]),k*.95)
    B=bn([(0,.5,0),(0,.5,-.3),(0,.5,.25)],[(0,.54,.38),(0,.55,.44),(0,.55,.52)],[(0,.55,.53),(0,.57,.58),(0,.45,.77),(0,.45,.77)]+[(.09,.70,.57)],[(0,.6,-.5),(0,.57,-.53),(0,.53,-.57)],legs(.12,.44,.28,.2,.31,.12,.46,-.33,.23,-.4,.3,-.33))
    B[2]=('head','neck',(0,.55,.53),S((0,.57,.58),(0,.45,.77))+S((-.10,.70,.57),(.10,.70,.57)))
    build('pig',P,(-.26,-.012,-.62),(.26,.82,.82),.0062,B,[((.0845,.573,.632),.0138,'4a3423',0),((-.0845,.573,.632),.0138,'3a2a1e',0)],[coat,spotted],bump)
# ---- sheep: woolly body in clumps, bare face and legs
def sheep():
    W,F='wool','face'; P=[e((0,.665,-.03),(.235,.225,.45),.08,W),e((0,.675,.25),(.205,.225,.23),.10,W),e((0,.685,-.32),(.215,.215,.21),.10,W),c((0,.75,.34),(0,.93,.52),.165,.110,.10,W),e((0,1.035,.560),(.066,.048,.062),.04,W),
       e((0,.985,.605),(.066,.072,.085),.03,F),c((0,.965,.655),(0,.895,.775),.053,.037,.03,F),c((0,1.000,.640),(0,.935,.770),.026,.020,.03,F),e((0,.888,.795),(.038,.036,.030),.02,'nose'),c((0,.905,.65),(0,.862,.770),.036,.024,.025,F),m(e((.040,.930,.665),(.024,.036,.045),.03,F)),
       m(c((.010,.902,.822),(.021,.914,.808),.0045,.0035,-.004,'hole')),c((0,.888,.828),(0,.868,.826),.0028,.0028,-.004,'mouth'),m(c((0,.868,.824),(.030,.872,.775),.0030,.0030,-.005,'mouth')),m(c((.030,.872,.775),(.040,.888,.735),.0030,.002,-.005,'mouth')),
       m(e((.060,.992,.655),(.016,.013,.022),-.010,'lid',0,.5)),m(e((.054,1.008,.652),(.018,.008,.026),.010,'lid',0,.5,.04)),m(e((.058,.976,.656),(.015,.006,.022),.010,'lid',0,.5)),
       m(e((.118,1.000,.555),(.066,.028,.011),.018,'ear',-.35,-.35,-.22)),m(e((.122,.999,.566),(.048,.017,.009),-.008,'inner',-.35,-.35,-.22)),
       m(e((.115,.50,.265),(.066,.085,.075),.04,W)),m(c((.115,.56,.26),(.115,.31,.285),.074,.034,.05,F)),m(e((.115,.300,.292),(.033,.036,.034),.02,F)),m(c((.115,.30,.285),(.115,.075,.277),.026,.021,.02,F)),m(e((.115,.072,.284),(.025,.024,.028),.015,F)),*[cloven(.115,.044,.288,.026)],
       m(e((.120,.52,-.33),(.080,.105,.095),.04,W)),m(c((.120,.57,-.31),(.115,.335,-.385),.088,.036,.05,F)),m(e((.115,.325,-.398),(.029,.043,.034),.02,F)),m(c((.115,.32,-.385),(.115,.075,-.332),.027,.021,.02,F)),m(e((.115,.072,-.325),(.025,.024,.028),.015,F)),*[cloven(.115,.044,-.320,.026)],c((0,.74,-.49),(0,.56,-.555),.045,.028,.04,W)]
    def bump(v,N,tag):
        k=np.clip((field(pack([q for a in P for q in (a if isinstance(a,list) else [a]) if q[-1]!=W]),v)+.006)/.03,0,1); q=v+np.c_[noise(v,.06,1),noise(v,.06,2),noise(v,.06,3)]*.03; a,b=cells(q,.042),cells(q,.017,5); dome=lambda t: 1-np.minimum(1,t[:,0]*1.15)**2; return ((dome(a)-.5)*.013+(dome(b)-.5)*.0045+np.sin(v[:,0]*330+np.sin(v[:,1]*160)*2)*np.sin(v[:,1]*310+v[:,2]*250)*.0010)*k*(tag==W)
    def coat(v,N,tag,dv):
        n=noise(v,.10,4); w=mix(np.tile(lin('d8cdb6'),(len(v),1)),lin('b9a98a'),st(.002,-.007,dv)*.75); w=mix(w,lin('e8e0cf'),st(.004,.012,dv)*.6); w=mix(w,lin('8a7557'),st(.52,.40,v[:,1]+.1*(n-.5))*.6+st(.62,.9,n)*.25); f=mix(np.tile(lin('d9c9b2'),(len(v),1)),lin('c2aa8e'),noise(v,.03)*.5)
        for t,k,a in (('nose','8a5f55',.75),('hole','241412',.95),('mouth','5a3530',.9),('lid','8f6f5c',.7),('ear','cdb199',.6),('inner','c08a7a',.8)): f=mix(f,lin(k),(tag==t)*a)
        f=mix(f,lin('6a5740'),st(.20,.05,v[:,1])*.6); o=np.where((tag==W)[:,None],w,f); return mix(o,lin('2b2420'),(tag=='hoof')*.95)
    B=bn([(0,.66,0),(0,.66,-.3),(0,.66,.25)],[(0,.76,.38),(0,.82,.42),(0,.92,.52)],[(0,.98,.55),(0,1.0,.6),(0,.89,.79)],[(0,.74,-.5),(0,.7,-.52),(0,.56,-.56)],legs(.115,.58,.27,.30,.285,.115,.62,-.32,.32,-.385,.28,-.33)); B[2]=('head','neck',(0,.98,.55),S((0,1.0,.6),(0,.89,.79))+S((-.17,.99,.55),(.17,.99,.55)))
    build('sheep',P,(-.30,-.012,-.62),(.30,1.12,.86),.0066,B,[((.0545,.993,.654),.0125,'a08040',1),((-.0545,.993,.654),.0125,'a08040',1)],[coat],bump)
# ---- goat: narrow deep body, hip bones, bag, ridged horns, beard
def goat():
    F='coat'; P=[e((0,.625,-.02),(.135,.170,.37),.07,F),e((0,.555,-.08),(.148,.150,.27),.09,'belly'),e((0,.640,.22),(.118,.180,.17),.08,F),e((0,.665,-.27),(.128,.150,.17),.08,F),c((0,.785,-.34),(0,.800,.16),.030,.036,.06,F),m(e((.075,.755,-.26),(.030,.026,.05),.05,F)),m(e((.085,.62,.22),(.048,.14,.10),.06,F)),
       c((0,.700,.28),(0,.965,.455),.105,.060,.08,F),m(c((.03,.68,.32),(.022,.93,.485),.045,.030,.04,F)),e((0,1.030,.505),(.056,.062,.072),.03,F),c((0,1.015,.545),(0,.935,.680),.046,.031,.03,F),c((0,1.045,.545),(0,.970,.670),.022,.018,.03,F),e((0,.928,.697),(.031,.029,.026),.018,'nose'),c((0,.965,.54),(0,.905,.665),.034,.021,.025,F),m(e((.034,.985,.548),(.020,.034,.040),.03,F)),
       m(c((.008,.942,.722),(.018,.952,.710),.0042,.003,-.004,'hole')),c((0,.930,.726),(0,.912,.722),.0025,.0025,-.004,'mouth'),m(c((0,.912,.720),(.025,.915,.675),.0027,.0027,-.005,'mouth')),m(c((.025,.915,.675),(.034,.930,.638),.0027,.002,-.005,'mouth')),
       m(e((.051,1.040,.560),(.015,.012,.020),-.010,'lid',0,.5)),m(e((.046,1.055,.556),(.017,.008,.024),.010,'lid',0,.5,.04)),m(e((.049,1.025,.562),(.014,.006,.020),.010,'lid',0,.5)),
       m(e((.105,1.030,.478),(.062,.025,.010),.016,'ear',-.35,-.30,.10)),m(e((.108,1.030,.488),(.046,.015,.008),-.007,'inner',-.35,-.30,.10)),
       m(c((.026,1.075,.485),(.036,1.165,.440),.0195,.0165,.012,'horn')),m(c((.036,1.165,.440),(.050,1.235,.365),.0165,.0125,.006,'horn')),m(c((.050,1.235,.365),(.066,1.262,.270),.0125,.0050,.006,'horn')),
       c((0,.890,.640),(0,.830,.640),.021,.016,.02,'beard'),c((0,.830,.640),(0,.760,.625),.017,.005,.010,'beard'),m(c((.010,.885,.625),(.008,.800,.618),.011,.004,.008,'beard')),
       m(c((.090,.55,.235),(.090,.330,.258),.058,.029,.05,F)),m(e((.090,.322,.266),(.028,.032,.029),.018,F)),m(c((.090,.32,.258),(.090,.072,.248),.022,.0175,.018,'leg')),m(e((.090,.068,.255),(.022,.021,.025),.014,'leg')),*[cloven(.090,.040,.258,.023)],
       m(c((.095,.58,-.27),(.092,.365,-.352),.074,.032,.05,F)),m(e((.092,.355,-.366),(.024,.040,.030),.018,F)),m(c((.092,.35,-.352),(.090,.072,-.294),.0235,.0175,.018,'leg')),m(e((.090,.068,-.287),(.022,.021,.025),.014,'leg')),*[cloven(.090,.040,-.282,.023)],
       c((0,.795,-.42),(0,.890,-.485),.024,.017,.03,F),c((0,.800,-.44),(0,.860,-.505),.012,.006,.015,F),e((0,.430,-.215),(.066,.060,.082),.05,'bag'),m(c((.030,.400,-.200),(.036,.345,-.190),.017,.009,.014,'bag'))]
    def bump(v,N,tag): y=v[:,1]; hn=tag=='horn'; rib=np.sin((v[:,2]+.15*y)*88)*.0022*np.exp(-((v[:,2]-.02)/.13)**2)*np.exp(-((y-.64)/.09)**2)*(np.abs(v[:,0])>.08); return np.where(hn,np.sin((v[:,1]*1.0-v[:,2]*.9)*430)*.0016,rib+(noise(v*[1,.45,1.2],.018,2)-.5)*.0022*(tag!='hoof')*(tag!='leg')+(tag=='beard')*np.sin(v[:,0]*900)*.0008)
    def nubian(v,N,tag,dv):
        x,y,z=np.abs(v[:,0]),v[:,1],v[:,2]; n=noise(v,.07,2); o=mix(np.tile(lin('6b442a'),(len(v),1)),lin('46291a'),n*.8); o=mix(o,lin('2a1a12'),st(.035,.012,x+.02*(n-.5))*st(.72,.78,y)*.9); o=mix(o,lin('d8c7a8'),((tag=='belly')*st(-.1,-.7,N[:,1]))*.8); o=mix(o,lin('d9c9ad'),st(.016,.030,x)*st(.055,.040,x)*(z>.53)*(y>.93)*.85); o=mix(o,lin('2c1c14'),(tag=='leg')*st(.30,.18,y)*.85)
        for t,k,a in (('nose','4a332a',.8),('hole','160c0a',.95),('mouth','3a201b',.9),('lid','3a251a',.8),('ear','6a4028',.5),('inner','b98672',.8),('horn','6a5a48',.95),('beard','3a2416',.8),('bag','cf9a8a',.9),('hoof','221c18',.95)): o=mix(o,lin(k),(tag==t)*a)
        return mix(o,lin('3a2f26'),(tag=='horn')*st(.0002,-.0014,dv)*.8)
    def cream(v,N,tag,dv):
        n=noise(v,.07,2); o=mix(np.tile(lin('ddd2bd'),(len(v),1)),lin('b8a282'),n*.6); o=mix(o,lin('8d7655'),st(.24,.06,v[:,1])*.6+st(-.3,-.9,N[:,1])*.3)
        for t,k,a in (('nose','b98a7c',.8),('hole','2a1614',.95),('mouth','6a3f38',.9),('lid','8a6a58',.7),('inner','cf9c8c',.8),('horn','7a6a55',.95),('bag','d6a394',.9),('hoof','3a302a',.95)): o=mix(o,lin(k),(tag==t)*a)
        return mix(o,lin('4a3d31'),(tag=='horn')*st(.0002,-.0014,dv)*.8)
    B=bn([(0,.62,0),(0,.62,-.25),(0,.62,.2)],[(0,.74,.32),(0,.8,.36),(0,.95,.45)],[(0,1.0,.48),(0,1.03,.52),(0,.92,.69)],[(0,.78,-.41),(0,.82,-.43),(0,.9,-.49)],legs(.09,.57,.24,.32,.255,.092,.6,-.28,.35,-.355,.25,-.29)); B[2]=('head','neck',(0,1.0,.48),S((0,1.03,.52),(0,.92,.69))+S((-.15,1.03,.47),(.15,1.03,.47))+S((0,1.1,.46),(0,1.26,.27))+S((0,.9,.64),(0,.77,.63)))
    build('goat',P,(-.19,-.012,-.54),(.19,1.29,.75),.0058,B,[((.0465,1.041,.559),.0115,'b08a3a',1),((-.0465,1.041,.559),.0115,'b08a3a',1)],[nubian,cream],bump)
# ---- hen and rooster: overlapping feathers, saw-tooth comb, wattles, scaled feet
def bird(cock):
    F='body'; P=[e((0,.232,-.005),(.078,.082,.118),.03,F,.22),e((0,.222,.062),(.070,.082,.074),.05,F),e((0,.262,-.085),(.055,.058,.075),.05,F,.5),c((0,.275,.085),(0,.372,.122),.054,.029,.05,'neck'),e((0,.398,.130),(.0255,.0265,.032),.018,'head'),m(e((.014,.392,.140),(.013,.014,.018),.012,'cheek')),
       c((0,.396,.155),(0,.388,.182),.0105,.0030,.004,'beak'),c((0,.3995,.156),(0,.3925,.186),.0065,.0022,.003,'beak'),m(e((.0225,.385,.129),(.004,.0085,.0065),.004,'lobe')),
       m(e((.0720,.243,-.018),(.017,.052,.088),.010,'wing',-.20,.10)),m(e((.0700,.236,-.088),(.011,.026,.060),.010,'tip',-.35,.12))]
    n=(5,.030,.0085) if not cock else (6,.050,.0110)
    for i in range(n[0]): t=i/(n[0]-1); z=.158-.062*t; P+=[c((0,.420+.006*np.sin(t*3.1),z),(0,.420+n[1]*(.55+.45*np.sin(t*2.6+.25)),z-.012*t-.004),n[2]*.72,n[2]*.28,.005,'comb')]
    P+=[c((0,.418,.158),(0,.428,.100),.0095,.0085,.004,'comb')]; w=.020 if not cock else .036; P+=[m(e((.0065,.376-w*.55,.158),(.0042,w*.62,.0085),.004,'wattle'))]
    if cock:
        P+=[c((0,.300,.075),(0,.378,.114),.062,.028,.03,'hackle'),c((0,.292,-.080),(0,.262,-.135),.050,.030,.04,'saddle')]
        for i,(y1,z1,y2,z2,wd) in enumerate(((.60,-.120,.470,-.365,.022),(.635,-.175,.360,-.375,.021),(.55,-.190,.300,-.345,.020),(.48,-.200,.250,-.300,.018),(.60,-.080,.575,-.300,.021))): # long curved tail feathers, flat and narrowing
            for sx in (-1,1):
                p=lambda t: np.array([sx*(.006+.030*t*(.4+.2*i)),(1-t)**2*.325+2*t*(1-t)*y1+t*t*y2,(1-t)**2*-.105+2*t*(1-t)*z1+t*t*z2])
                for t in np.linspace(.06,.97,11): d=p(t+.02)-p(t-.02); P+=[e(p(t),(.0036,wd*(.55+1.1*t*(1.25-t))*(1.05-.55*t**4),.031),.006,'sickle',-np.arctan2(d[1],d[2]))]
    else:
        for i in range(5):
            for sx in (-1,1): t=i/4; P+=[e((sx*(.005+.006*t),.322+.030*(1-t),-.138-.018*(1-t)),(.0045,.060-.012*t,.020),.006,'tail',-.62-.16*t,sx*.10)]
    k=.94 if cock else 1
    P+=[m(c((.040,.185,.004),(.040,.105,-.010),.031,.0125,.02,'thigh')),m(c((.040,.106,-.010),(.040,.020,.002),.0078,.0072,.004,'shank')),m(e((.040,.018,.003),(.0095,.0085,.0100),.004,'shank')),m(c((.040,.014,.004),(.0415,.0065,.054),.0062,.0040,.004,'toe')),m(c((.041,.014,.003),(.066,.0065,.040),.0058,.0038,.004,'toe')),m(c((.039,.014,.003),(.018,.0065,.042),.0058,.0038,.004,'toe')),m(c((.040,.014,.000),(.040,.0065,-.026),.0055,.0036,.004,'toe'))]
    if cock: P+=[m(c((.036,.045,-.004),(.030,.043,-.022),.0040,.0014,.003,'spur'))]
    soft_=['body','neck','head','cheek','hackle','saddle','wing','tip','thigh','lobe']
    def scale(v,s): # feathers as overlapping rounded tiles running nose to tail; 0 at the root, 1 at the tip
        x,y,z=v.T; a=np.arctan2(x,y-.24)*.085/s; b=(-z-.35*(y-.24))/s*.85; row=np.floor(b); a=a+(row%2)*.5; fa=a-np.floor(a)-.5; fb=b-row; r=np.floor(a)*7.1+row*3.7; r=np.sin(r)*43758.5; edge=st(.0,.22,fb-1.6*fa*fa*1.2+.12); return edge*(1-.25*fb)+.25*fb,fa,fb,r-np.floor(r)
    def bump(v,N,tag):
        big=np.isin(tag,['wing','tip']); s1=scale(v,.019)[0]; s2=scale(v,.027)[0]; o=np.where(big,s2*.0034,s1*.0026)*np.isin(tag,soft_)*st(.40,.36,v[:,1]); h=np.isin(tag,['hackle','neck']); o=np.where(h,np.abs(np.sin(np.arctan2(v[:,0],v[:,2]-.09)*11+np.sin(v[:,1]*90)))*.0028,o); o=o+(tag=='tip')*np.sin((v[:,1]+.35*v[:,2])*520)*.0012; o=o+np.isin(tag,['shank','toe'])*np.sin(v[:,1]*900+v[:,2]*500)*.0004; return o+np.isin(tag,['comb','wattle'])*(noise(v,.004)-.5)*.0010
    def look(base,edge,neck,tail,wing,barred=0):
        def f(v,N,tag,dv):
            _,fa,fb,r=scale(v,.019); _,_,gb,g=scale(v,.027); o=np.tile(lin(base),(len(v),1))*(.72+.55*r)[:,None]; o=mix(o,lin(edge),st(.55,.98,fb)*.55); w=np.isin(tag,['wing','tip']); o=np.where(w[:,None],mix(np.tile(lin(wing),(len(v),1))*(.72+.5*g)[:,None],lin(edge),st(.60,1,gb)*.5),o)
            for t,k,a in (('neck',neck,.85),('hackle',neck,.95),('saddle',neck,.85),('head',neck,.9),('cheek','a8362c',.8),('comb','a81d18',.97),('wattle','a81d18',.97),('lobe','c9b6a2',.8),('beak','c49a4a',.95),('shank','c9982f',.95),('toe','c9982f',.95),('spur','8a7a60',.9),('tail',tail,.92),('sickle',tail,.96)): o=mix(o,lin(k),(tag==t)*a)
            h=np.isin(tag,['neck','hackle','saddle']); o=np.where(h[:,None],o*(.62+.75*st(-.001,.0028,dv))[:,None],o); g2=np.isin(tag,['sickle','tail']); o=np.where(g2[:,None],o+np.clip(N[:,1:2],0,1)*np.array([.004,.030,.024])*(tail in('14181a','15191a')),o)
            return mix(o,lin('5a4a38'),st(.035,.0,v[:,1])*.35)*(.88+.24*noise(v,.012)[:,None])
        return f
    hb=[('body',None,(0,.22,0),S((0,.24,-.08),(0,.23,.06))),('neck','body',(0,.28,.09),S((0,.3,.1),(0,.36,.12))),('head','neck',(0,.38,.128),S((0,.41,.13),(0,.39,.18))),('tail','body',(0,.28,-.1),S((0,.3,-.12),(0,.38,-.17))+(S((0,.38,-.16),(0,.52,-.22),(0,.42,-.34)) if cock else []))]
    for s,q in ((1,'L'),(-1,'R')): hb+=[('bu'+q,'body',(s*.04,.17,0),S((s*.04,.15,0),(s*.04,.1,-.01))),('bl'+q,'bu'+q,(s*.04,.1,-.01),S((s*.04,.1,-.01),(s*.045,.01,.02)))]
    looks=[look('7a2f12','3a140a','c8761c','14181a','5a2410')] if cock else [look('8a4a22','d0935a','a5622e','2a1a12','73401f'),look('dcd5c6','b9b09e','e6dfd0','cfc7b7','d3cbbb')]
    ex=.0268 if cock else .0236
    build('rooster' if cock else 'hen',P,(-.11,-.004,-.38 if cock else -.24),(.11,.62 if cock else .48,.20),.0031 if cock else .0028,hb,[((ex,.4035,.1420),.0060,'8a4312',0),((-ex,.4035,.1420),.0060,'8a4312',0)],looks,bump,1)
A={'pig':pig,'sheep':sheep,'goat':goat,'hen':lambda:bird(False),'rooster':lambda:bird(True)}
if __name__=='__main__':
    for n in sys.argv[1:] or A: A[n]()
