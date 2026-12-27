"""The ranch pickup: an invented two-tone body in smooth pressed panels, round the cabin, seat, frame and bed floor of the older model.
python3 src/pickup.py && python3 -c "import sys; sys.path.insert(0,'src'); import glb; glb.static('truck')" """
import numpy as np, scipy.sparse as sp, sys, os
A=np.array; BLUE=A([.030,.085,.150]); CREAM=A([.62,.56,.44]); DARK=A([.006,.006,.007]); CHROME=A([.80,.80,.79]); OUT={k:[] for k in 'pos nor cols mats'.split()}
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def grid(P,C,mat,flip=False,only=None): # P: (n,m,3) smooth sheet, C: colour of each point
    n,m=P.shape[:2]; du=np.gradient(P,axis=0); dv=np.gradient(P,axis=1); N=np.cross(du,dv); N/=np.maximum(np.linalg.norm(N,axis=-1,keepdims=True),1e-9); N=-N if flip else N; C=np.broadcast_to(C,P.shape); i=np.arange(n*m).reshape(n,m); a,b,c,d=i[:-1,:-1],i[1:,:-1],i[1:,1:],i[:-1,1:]; k=np.ones(a.shape,bool) if only is None else only
    f=np.vstack([np.stack([x[k] for x in t],1) for t in ((a,b,c),(a,c,d))]); f=f[:,::-1] if flip else f; f=f.ravel(); OUT['pos'].append(P.reshape(-1,3)[f]); OUT['nor'].append(N.reshape(-1,3)[f]); OUT['cols'].append(C.reshape(-1,3)[f]); OUT['mats'].append(np.full(len(f),mat))
def both(P,C,mat,flip=False,only=None): grid(P,C,mat,flip,only); grid(P*A([-1,1,1]),C,mat,not flip,only)
def sweep(path,sec,mat,col,closed=False,out=False): # a cross section (right, up) carried along a path; out: skin faces outwards
    p=A(path,float); t=np.gradient(p,axis=0) if not closed else np.roll(p,-1,0)-np.roll(p,1,0); t/=np.linalg.norm(t,axis=1,keepdims=True); up=A([0,1.,0]) if np.abs(t[:,1]).max()<.8 else A([0,0,1.]); r=np.cross(t,up); r/=np.linalg.norm(r,axis=1,keepdims=True); u=np.cross(r,t); s=A(sec,float); s=np.vstack([s,s[:1]]); P=p[:,None]+r[:,None]*s[None,:,:1]+u[:,None]*s[None,:,1:]; P=np.concatenate([P,P[:1]]) if closed else P; grid(P,A(col,float),mat,not out)
    if not closed:
        for q,g in ((P[0],False),(P[-1],True)): c=q.mean(0); grid(np.stack([np.broadcast_to(c,q.shape)+(q-c)*k for k in (.02,.5,1.)]),A(col,float),mat,g)
def rr(w,h,r,n=5): # rounded rectangle, counter-clockwise
    return A([(sx*(w/2-r)+r*np.cos(a),sy*(h/2-r)+r*np.sin(a)) for (sx,sy),a0 in zip(((1,1),(-1,1),(-1,-1),(1,-1)),(0,np.pi/2,np.pi,3*np.pi/2)) for a in a0+np.linspace(0,np.pi/2,n)])
def disc(c,prof,mat,col,n=40,axis='z',flip=False): # turned part; prof: (radius, forward)
    a=np.linspace(0,2*np.pi,n+1); q=A(prof,float); P=np.stack([q[:,None,0]*np.cos(a),q[:,None,0]*np.sin(a),np.broadcast_to(q[:,None,1],(len(q),n+1))],-1); P=P if axis=='z' else P[...,[2,1,0]]; grid(P+A(c),A(col,float),mat,flip)
if __name__=='__main__': # boxtruck.py borrows the tools above
    # ---------- what stays from the older model
    old='src/npz/truck_old.npz'
    if not os.path.exists(old): os.rename('src/npz/truck.npz',old)
    d=np.load(old); u,i=np.unique(d['pos'].round(4),axis=0,return_inverse=True); f=i.reshape(-1,3); n=len(u); lab=sp.csgraph.connected_components(sp.csr_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n)),False)[1][f[:,0]]
    KEEP=[0,1,48,51,52,53,54,55,57,58,60,62,63,65,66,67,68,69,70,72,81,84,86,87,88,90,91,92,93,94,96,97,98,102,103,104,105,106,107,110,111,155]; k=np.repeat(np.isin(lab,KEEP),3); col=d['cols'][0][k].copy(); mt=d['mats'][k]; car=mt=='car'; col[car]*=(BLUE/A([.04,.09,.18])); [OUT[a].append(b) for a,b in (('pos',d['pos'][k]),('nor',d['nor'][k]),('cols',col),('mats',mt))]
    # ---------- side skin: fender, door, bed, with the wheel arches cut out of its lower edge
    R=.475; arch=lambda z: np.maximum.reduce([.45+0*z]+[np.where(np.abs(z-q)<R,.40+np.sqrt(np.maximum(R*R-(z-q)**2,0)),0) for q in (1.55,-1.5)])
    top=lambda z: np.where(z<-.60,1.135,np.where(z<.86,1.165,1.165-.075*ss(.86,2.45,z)))
    nose=lambda z: 1-.055*ss(2.12,2.47,z)**2
    def xs(y,z): # how far out the metal stands
        b=np.interp(y,[.43,.52,.66,.70,.86,.90,.94,1.06,1.14,1.20],[.885,.918,.938,.945,.951,.955,.947,.934,.905,.86]); s=np.minimum(np.hypot(z-1.55,y-.40),np.hypot(z+1.5,y-.40)); return (b+.020*np.exp(-((s-R-.012)/.040)**2))*nose(z)
    th=np.linspace(-1,1,33); Z=np.unique(np.round(np.r_[np.linspace(-2.585,2.44,90),*[q+np.sin(th*np.pi/2)*R for q in (1.55,-1.5)],*[s+o for s in (-.60,-.44,.90) for o in (-.012,-.005,0,.005,.012)]],4)); V=np.unique(np.r_[np.linspace(0,1,22),.0,.03])
    SE=[-.60,-.44,.90]; Zg=np.repeat(Z[:,None],len(V)+4,1); Y=[]
    for z in Z:
        y0,y1=float(arch(z)),float(top(z)); y=np.r_[y0+(y1-y0)*V]; q=np.r_[y,np.clip([.695,.703,.893,.901],y0,y1)]; Y.append(np.sort(q))
    Y=A(Y); X=xs(Y,Zg); seam=np.max([np.exp(-((Zg-s)/.0055)**2) for s in SE],0); seam=np.where((Zg>.7)|(Zg<-.55)|(Y>.55),seam,0); sill=np.exp(-((Y-.56)/.005)**2)*(Zg>-.44)*(Zg<.90); seam=np.maximum(seam,sill); X=X-.012*seam
    band=((Y>.699)&(Y<.897))[...,None]*1.; C=BLUE*(1-band)+CREAM*band; C=C*(1-seam[...,None])+DARK*seam[...,None]; both(np.stack([X,Y,Zg],-1),C,'car',True)
    lip=[]; # rolled lip and dark well inside each arch
    for q in (1.55,-1.5):
        a=np.linspace(-.02,np.pi+.02,40)[:,None]; w=np.linspace(0,1,6)[None]; r=R-.022*ss(0,.25,w); y,z=.40+r*np.sin(a),q+r*np.cos(a); both(np.stack([xs(.40+R*np.sin(a)+0*w,q+R*np.cos(a)+0*w)-w*.42,y,z],-1),np.where(w[...,None]<.15,BLUE,DARK)+0*y[...,None],'car',True)
    # ---------- bed: rolled rail, inner wall, tailgate, front wall
    zb=np.linspace(-2.56,-.625,30)[:,None]; s=A([(.905,1.135),(.900,1.150),(.886,1.158),(.830,1.158),(.812,1.150),(.803,1.130),(.800,1.0),(.800,.86),(.800,.71)]); both(np.stack([s[None,:,0]+0*zb,s[None,:,1]+0*zb,zb+0*s[None,:,0]],-1),BLUE,'car',True)
    for zz,g in ((-.632,False),): x=np.linspace(-.80,.80,30)[:,None]; y=np.linspace(.70,1.15,9)[None]; rib=.008*np.cos(x*30); grid(np.stack([x+0*y,y+0*x,zz+rib+0*y],-1),BLUE,'car',not g)
    x=np.linspace(-.935,.935,120)[:,None]; y=np.unique(np.r_[np.linspace(.60,1.135,36)])[None]; inn=ss(.60,.585,np.abs(x))*ss(.775,.795,y)*ss(1.055,1.035,y); gap=np.exp(-((np.abs(x)-.775)/.0055)**2); zt=-2.605+.018*inn+.012*gap+.05*ss(.86,.94,np.abs(x))**2+.03*ss(1.10,1.135,y)**2; bnd=((y>.775)&(y<1.055)&(np.abs(x)<.60))[...,None]*1.; c=(BLUE*(1-bnd)+CREAM*bnd)*(1-gap[...,None])+DARK*gap[...,None]; grid(np.stack([x+0*y,y+0*x,zt],-1),c,'car',True)
    x=np.linspace(-.80,.80,20)[:,None]; y=np.linspace(.70,1.15,6)[None]; grid(np.stack([x+0*y,y+0*x,-2.535+0*x*y],-1),BLUE,'car',False); x=np.linspace(-.90,.90,20)[:,None]; w=np.linspace(0,1,5)[None]; grid(np.stack([x+0*w,1.135+.018*np.sin(w*np.pi)+0*x,-2.60+w*.065+0*x],-1),BLUE,'car',True)
    sweep([(-.09,.98,-2.605),(-.07,.98,-2.63),(.07,.98,-2.63),(.09,.98,-2.605)],rr(.018,.028,.007,3),'chrome',CHROME)
    # ---------- bonnet, scuttle and nose
    xe=lambda z: xs(top(z),z); z=np.linspace(.80,2.47,70)[None]; q=np.unique(np.r_[np.linspace(-1,1,61),[s*(.86+o) for s in (1,-1) for o in (-.012,-.005,0,.005,.012)],[s*o for s in (1,-1) for o in (.93,.96,.98,.99)]])[:,None]; H=1.205-.062*ss(.8,2.5,z)-.055*ss(2.30,2.47,z)**2; T=top(z); y=T+(H-T)*np.sqrt(np.maximum(1-np.abs(q)**5,0)); y=y+.016*ss(.40,.33,np.abs(q))*ss(2.42,2.2,z)*ss(.86,1.0,z); g=np.exp(-((np.abs(q)-.86)/.006)**2)*(z>.88); y=y-.010*g; x=q*xe(z); grid(np.stack([x,y,z+0*q],-1),BLUE*(1-g[...,None])+DARK*g[...,None],'car',True)
    yf=np.unique(np.r_[np.linspace(.60,1.10,70)])[None]; q=np.linspace(-1,1,170)[:,None]; w=q*(.955*nose(2.47))*np.interp(yf,[.6,.9,1.06,1.10],[.982,1.,.985,.965]); ht=np.interp(np.abs(q[:,0]),[0,.9,1],[1.10,1.092,1.075])[:,None]; yy=.60+(yf-.60)*(ht-.60)/.50
    def box2(x,y,cx,cy,hx,hy,r,e): d=np.hypot(np.maximum(np.abs(x-cx)-hx+r,0),np.maximum(np.abs(y-cy)-hy+r,0))-r; return ss(e,-e,d)
    gr=box2(w,yy,0,.905,.555,.112,.05,.006); hl=sum(ss(.121,.111,np.hypot(w-s*.705,yy-.905)) for s in (1,-1)); zz=2.505-.055*np.abs(q)**4-.035*ss(1.04,1.10,yy)**2-.075*gr-.055*hl-.02*ss(.72,.66,yy); c=BLUE*np.ones(3); m=np.maximum(gr,hl)[...,None]; grid(np.stack([w,yy,zz],-1),c*(1-m)+DARK*m,'car')
    # ---------- brightwork and lamps
    fr=lambda hx,hy,r,z0: [(p[0],.905+p[1],z0) for p in rr(hx*2,hy*2,r,7)]
    sweep(fr(.562,.118,.055,2.507),rr(.030,.022,.008,3),'chrome',CHROME,True)
    for y in (.842,.905,.968): sweep([(x,y,2.488-.006*(x/.55)**2) for x in np.linspace(-.548,.548,9)],rr(.030,.020,.006,3),'chrome',CHROME)
    for x in np.linspace(-.50,.50,21): sweep([(x,.80,2.462),(x,.905,2.462),(x,1.01,2.462)],rr(.006,.02,.002,2),'chrome',CHROME*.45)
    for s in (1,-1):
        c=(s*.705,.905,2.452); disc(c,[(.092,.030),(.098,.046),(.108,.052),(.118,.046),(.124,.028),(.124,-.005)],'chrome',CHROME); disc(c,[(.093,.032),(.082,.044),(.060,.053),(.034,.058),(.001,.060)],'lamp',(.95,.93,.86),flip=True)
        P=rr(.17,.052,.018,4); P=np.vstack([P,P[:1]]); L=[(1.,0),(1.,.016),(.90,.024),(.5,.026),(.02,.026)]; grid(np.stack([np.c_[P[:,0]*k+s*.705,P[:,1]*k+.742,np.full(len(P),2.462+o)] for k,o in L]),A([.62,.20,.015]),'gel',True)
        P=rr(.100,.300,.022,5); P=np.vstack([P,P[:1]]); L=[(1.,0),(1.,.020),(.90,.030),(.5,.032),(.02,.032)]; Q=np.stack([np.c_[P[:,0]*k+s*.848,P[:,1]*k+.930,np.full(len(P),-2.585-o)] for k,o in L]); cc=np.where(Q[...,1:2]<.845,A([.55,.53,.48]),A([.42,.012,.008])); grid(Q,cc,'gel'); sweep([(p[0]*1.05+s*.848,p[1]*1.03+.930,-2.592) for p in rr(.100,.300,.022,5)],rr(.016,.012,.004,2),'chrome',CHROME,True); disc((s*.848,.985,-2.612),[(.034,-.0),(.030,-.006),(.001,-.008)],'lamp',(.42,.012,.008))
        sweep([(s*(xs(.98,z)+.012),.985,z) for z in np.linspace(-.36,-.21,5)],rr(.016,.024,.006,3),'chrome',CHROME); both_=None
        for y in (.699,.897):
            for a,b in ((-2.56,-.615),(-.585,-.455),(-.425,.885),(.915,2.40)):
                Zs=np.linspace(a,b,max(3,int((b-a)*18))); Zs=Zs[arch(Zs)<y-.012]; [sweep([(s*(xs(y,z)+.003),y,z) for z in G],rr(.010,.014,.004,2),'chrome',CHROME) for G in np.split(Zs,np.flatnonzero(np.diff(Zs)>.2)+1) if len(G)>2]
        disc((s*.930,.98,-2.18),[(.055,-.004),(.055,.010),(.047,.016),(.001,.017)] if s>0 else [(.055,.004),(.055,-.010),(.047,-.016),(.001,-.017)],'car',BLUE*.8,axis='x',flip=s>0) if s<0 else None
    def bumper(z0,y0,sg): # pressed steel, wrapped round the corners
        t=np.linspace(-1,1,41); x=1.0*np.sin(t*np.pi/2*.98)/np.sin(np.pi/2*.98); bow=1-np.abs(t)**9; p=[(a,y0,z0+sg*(.055*(1-(a/1.0)**2)-.17*(1-b)**1.3)) for a,b,tt in zip(x,bow,t)]; h=.088; sec=[(-.024,-h),(.012,-h*.86),(.030,-h*.50),(.034,-.018),(.024,0),(.034,.018),(.030,h*.50),(.012,h*.86),(-.024,h),(-.030,h*.8),(-.030,-h*.8)]; sec=[(a*(-sg),b) for a,b in sec]; sweep(p,sec if sg<0 else sec[::-1],'chrome',CHROME)
    bumper(2.585,.575,1); bumper(-2.715,.575,-1)
    for s in (1,-1): sweep([(s*.40,.48,2.665),(s*.40,.575,2.690),(s*.40,.675,2.665)],rr(.052,.050,.018,4),'tyre',(.012,.012,.013)); sweep([(s*.45,.50,2.30),(s*.45,.53,2.45),(s*.45,.57,2.60)],rr(.06,.04,.008,3),'paint',DARK); sweep([(s*.45,.50,-2.40),(s*.45,.53,-2.55),(s*.45,.57,-2.70)],rr(.06,.04,.008,3),'paint',DARK)
    for zz,g in ((2.700,1),(-2.812,-1)): P=rr(.34,.155,.012,4); P=np.vstack([P,P[:1]]); L=[(1.,0),(.985,.006),(.5,.007),(.02,.007)]; grid(np.stack([np.c_[P[:,0]*k,P[:,1]*k+.575,np.full(len(P),zz+g*o)] for k,o in L]),A([.50,.47,.38]),'paint',g>0)
    # ---------- roof, cabin floor and back
    z=np.linspace(-.52,.47,40)[None]; q=np.linspace(-1,1,50)[:,None]; w=.752*(1-.03*ss(.2,.47,z)); y=1.765+.088*np.sqrt(np.maximum(1-np.abs(q)**4,0))*np.sqrt(np.maximum(1-np.abs((z+.025)/.505)**7,0))+.0012*np.cos(q*18)*ss(.8,.6,np.abs(q)); grid(np.stack([q*w,y,z+0*q],-1),CREAM,'car',True); grid(np.stack([q*w,1.762+0*y,z+0*q],-1),A([.10,.09,.08]),'paint')
    x=np.linspace(-.86,.86,6)[:,None]; z=np.linspace(-.56,.95,6)[None]; grid(np.stack([x+0*z,.54+0*x*z,z+0*x],-1),DARK*2,'paint',True); y=np.linspace(.54,1.17,8)[None]; x=np.linspace(-.90,.90,20)[:,None]; grid(np.stack([x+0*y,y+0*x,-.590+0*x*y],-1),BLUE,'car'); grid(np.stack([x+0*y,y+0*x,-.575+0*x*y],-1),DARK*3,'paint',True)
    # engine bay, so nothing shows through under the bonnet
    grid(np.stack([x*.5+0*y,.45+(y-.54)*.9+0*x,2.30+0*x*y],-1),DARK,'paint'); 
    O={k:np.concatenate(v) for k,v in OUT.items()}; np.savez('src/npz/truck.npz',pos=O['pos'].astype('f4'),nor=O['nor'].astype('f4'),cols=O['cols'][None].astype('f4'),uv=O['pos'][:,:2].astype('f4'),mats=O['mats']); print(len(O['pos'])//3,'triangles')
