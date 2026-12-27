"""The used box truck: an invented cab-over with a plywood-lined box, built from the pickup's panel tools.
python3 src/boxtruck.py && python3 -c "import sys; sys.path.insert(0,'src'); import glb; glb.static('boxtruck')" """
from pickup import *; from functools import partial; sweep=partial(sweep,out=True)
STEEL=A([.30,.31,.32]); WHITE=A([.66,.65,.60]); PLY=A([.33,.24,.14]); d=np.load('src/npz/truck_old.npz'); u,i=np.unique(d['pos'].round(4),axis=0,return_inverse=True); f=i.reshape(-1,3); n=len(u); lab=sp.csgraph.connected_components(sp.csr_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n)),False)[1][f[:,0]]
def borrow(ids,off): k=np.repeat(np.isin(lab,ids),3); [OUT[a].append(b) for a,b in (('pos',d['pos'][k]+A(off)),('nor',d['nor'][k]),('cols',d['cols'][0][k]),('mats',d['mats'][k]))]
borrow([62,66,67,87,88,92,94],(0,.45,1.90)); borrow([0,1],(-.10,.52,2.04)); borrow([111,155],(.10,.52,2.04)) # dash, seat, wheel, mirrors
flat=lambda x,y,z,c,mat='paint',flip=False: grid(np.stack(np.broadcast_arrays(x,y,z),-1).astype(float),c,mat,flip)
L=lambda a,b,n: np.linspace(a,b,n)
# ---------- cab: door skins with the front wheel arch
R=.52; Y0,Y1=.54,1.62; arch=lambda z: np.maximum(Y0,np.where(np.abs(z-2.05)<R,.44+np.sqrt(np.maximum(R*R-(z-2.05)**2,0)),0)); nose=lambda z: 1-.065*ss(2.60,2.97,z)**2
xs=lambda y,z: (np.interp(y,[.5,.62,.9,1.25,1.5,1.62],[.955,.980,1.,1.004,.985,.955])+.018*np.exp(-((np.hypot(z-2.05,y-.44)-R-.012)/.04)**2))*nose(z)
Z=np.unique(np.round(np.r_[L(1.27,2.97,44),2.05+np.sin(L(-1,1,31)*np.pi/2)*R,*[s+o for s in (1.42,2.70) for o in (-.012,-.005,0,.005,.012)]],4)); V=L(0,1,20); Y=np.sort(np.stack([np.r_[(a:=float(arch(z)))+(Y1-a)*V,np.clip([1.156,1.164,1.356,1.364],a,Y1)] for z in Z]),1); Zg=np.repeat(Z[:,None],Y.shape[1],1)
seam=np.maximum(np.exp(-((Zg-1.42)/.0055)**2),np.exp(-((Zg-2.70)/.0055)**2)); band=((Y>1.16)&(Y<1.36))[...,None]*1.; both(np.stack([xs(Y,Zg)-.012*seam,Y,Zg],-1),(BLUE*(1-band)+CREAM*band)*(1-seam[...,None])+DARK*seam[...,None],'car',True)
a=L(-.02,np.pi+.02,36)[:,None]; w=L(0,1,5)[None]; r=R-.022*ss(0,.25,w); both(np.stack([xs(.44+R*np.sin(a)+0*w,2.05+R*np.cos(a)+0*w)-w*.42,.44+r*np.sin(a),2.05+r*np.cos(a)],-1),np.where(w[...,None]<.15,BLUE,DARK)+0*a[...,None],'car',True)
# ---------- face: a wide low grille between two round lamps
q=L(-1,1,150)[:,None]; y=np.unique(np.r_[L(.58,1.62,60),1.156,1.164,1.356,1.364])[None]; X=q*.935*np.interp(y,[.58,.9,1.5,1.62],[.975,1.,.995,.965])
box2=lambda cx,cy,hx,hy,r: ss(.006,-.006,np.hypot(np.maximum(np.abs(X-cx)-hx+r,0),np.maximum(np.abs(y-cy)-hy+r,0))-r)
gr=box2(0,.94,.58,.10,.04); hl=sum(ss(.121,.111,np.hypot(X-s*.755,y-.94)) for s in (1,-1)); m=np.maximum(gr,hl)[...,None]; bd=((y>1.16)&(y<1.36))[...,None]*1.+0*q[...,None]; zf=3.02-.05*np.abs(q)**4-.05*ss(1.42,1.62,y)**2-.075*gr-.055*hl; grid(np.stack([X,y+0*q,zf],-1),(BLUE*(1-bd)+CREAM*bd)*(1-m)+DARK*m,'car')
sweep([(p[0],.94+p[1],3.022) for p in rr(1.18,.22,.045,7)],rr(.030,.022,.008,3),'chrome',CHROME,True)
for yy in (.89,.94,.99): sweep([(x,yy,2.995) for x in L(-.57,.57,7)],rr(.026,.018,.005,3),'chrome',CHROME*.9)
for s in (1,-1):
    c=(s*.755,.94,2.962); disc(c,[(.092,.030),(.098,.046),(.108,.052),(.118,.046),(.124,.028),(.124,-.005)],'chrome',CHROME); disc(c,[(.093,.032),(.082,.044),(.060,.053),(.034,.058),(.001,.060)],'lamp',(.95,.93,.86),flip=True)
    def lens(cx,cy,z0,W,H,col,g): P=rr(W,H,.02,4); P=np.vstack([P,P[:1]]); grid(np.stack([np.c_[P[:,0]*k+cx,P[:,1]*k+cy,np.full(len(P),z0+g*o)] for k,o in ((1.,0),(1.,.016),(.9,.024),(.5,.026),(.02,.026))]),A(col),'gel',g>0)
    lens(s*.755,.755,2.975,.17,.055,[.62,.20,.015],1); lens(s*.93,.845,-3.655,.24,.085,[.42,.012,.008],-1); disc((s*.93,.845,-3.678),[(.030,0),(.026,-.006),(.001,-.008)],'lamp',(.42,.012,.008))
    sweep([(s*(xs(1.47,z)+.012),1.47,z) for z in L(1.50,1.66,5)],rr(.016,.026,.006,3),'chrome',CHROME)
    sweep([(s*.905,1.60,2.93),(s*.868,1.92,2.80),(s*.832,2.25,2.66)],rr(.070,.085,.022,4),'car',BLUE) # windscreen pillar
    sweep([(s*.93,1.63,z) for z in L(1.30,2.90,6)],rr(.05,.03,.01,3),'car',BLUE)
    flat(s*(.955-.115*(L(0,1,6)[None])),1.60+.66*L(0,1,6)[None],L(1.27,1.47,4)[:,None],BLUE,'car',s>0); flat(s*(.935-.115*(L(0,1,6)[None])),1.60+.66*L(0,1,6)[None],L(1.29,1.47,4)[:,None],DARK*3,'paint',s<0); sweep([(s*.948,1.60,1.47),(s*.834,2.25,1.47)],rr(.03,.03,.008,3),'car',BLUE)
    t=L(0,1,5)[None]; flat(s*(.945-.112*t),1.62+.62*t,1.47+(2.92-.27*t-1.47)*L(0,1,8)[:,None],(.01,.01,.01),'glass',s>0)
x=L(-.93,.93,16)[:,None]; t=L(0,1,5)[None]; flat(x,1.62+.028*t,2.965-.075*t,BLUE,'car',False); flat(x*(.965-.10*t),1.64+.61*t,2.905-.245*t,(.01,.01,.01),'glass',False)
for s in (-.42,.12): sweep([(s,1.655,2.935),(s+.20,1.70,2.905),(s+.42,1.72,2.897)],rr(.012,.012,.004,2),'paint',DARK)
z=L(1.22,2.74,30)[None]; q=L(-1,1,40)[:,None]; flat(q*.865*(1-.03*ss(2.4,2.74,z)),2.235+.105*np.sqrt(np.maximum(1-np.abs(q)**4,0))*np.sqrt(np.maximum(1-np.abs((z-1.98)/.765)**7,0)),z,BLUE,'car',True); flat(q*.86,2.232,z,A([.10,.09,.08]),'paint')
x=L(-.95,.95,12)[:,None]; y=L(.60,2.25,10)[None]; k=np.interp(y,[1.6,2.25],[1.,.88]); flat(x*k,y,1.272,BLUE,'car',False); flat(x*k,y,1.295,DARK*3,'paint',True); flat(x,.97,L(1.29,2.95,6)[None],DARK*2,'paint',True); flat(x*.96,.62,L(1.29,2.95,6)[None],DARK,'paint',False)
# ---------- the box: ribbed skins outside, plywood inside, open at the back
B0,B1,ZB,ZF=.98,3.10,-3.60,1.16; z=L(ZB,ZF,170)[:,None]; y=np.r_[L(B0,B1,12)][None]; rib=.012*ss(.55,.9,np.cos((z-ZF)*2*np.pi/.476)); flat_=lambda p,c,mat='car',fl=False: both(np.stack(np.broadcast_arrays(*p),-1).astype(float),c,mat,fl)
flat_((1.120+rib,y,z),WHITE,'car',True); z=L(ZB,ZF-.07,30)[:,None]; y=L(1.04,B1-.08,8)[None]; ln=np.exp(-(((z-ZF)%1.17-.58)/.012)**2)[...,None]; flat_((1.075,y,z),PLY*(1-.6*ln)*np.ones((1,8,1)),'paint')
x=L(-1.12,1.12,26)[:,None]; z=L(ZB,ZF,24)[None]; flat(x,B1+.03*(1-(x/1.12)**4),z,WHITE,'car',True); flat(x*.96,B1-.08,z*.985,WHITE*.7,'paint'); pl=L(-1.075,1.075,90)[:,None]; g=np.exp(-((((pl+1.075)%.1955)-.0977)/.008)**2)[...,None]; flat(pl,1.04,L(ZB,ZF-.06,6)[None],PLY*.8*(1-.7*g)*np.ones((1,6,1)),'paint',True); flat(x,B0,z,DARK,'paint')
y=L(B0,B1,16)[None]; flat(x,y,ZF,WHITE,'car'); flat(x*.96,y,ZF-.07,PLY,'paint',True)
for s in (1,-1):
    for zz in (ZB+.03,ZF-.03): sweep([(s*1.095,B0-.02,zz),(s*1.095,2.0,zz),(s*1.095,B1+.02,zz)],rr(.085,.085,.018,3),'metal',STEEL)
    for yy in (B0+.03,B1): sweep([(s*1.105,yy,z) for z in L(ZB,ZF,5)],rr(.065,.085,.015,3),'metal',STEEL)
    sweep([(s*.42,.80,z) for z in L(-3.50,2.80,6)],rr(.08,.20,.01,2),'paint',DARK)
    for g in (True,False): flat(s*L(.70,1.06,4)[:,None],L(.26,.90,5)[None],-2.72,DARK*1.5,'paint',g if s>0 else not g)
    a=L(-.1,np.pi+.1,24)[:,None]; w=L(.70,1.10,4)[None]; [flat(s*w,.46+(.50)*np.sin(a),-2.05+.52*np.cos(a),DARK*1.6,'paint',g) for g in (True,False)] # mudguards
for yy,h in ((B1-.02,.12),(B0+.005,.10)): sweep([(x,yy,ZB+.01) for x in L(-1.07,1.07,5)],rr(.07,h,.012,3),'metal',STEEL)
sweep([(x,B1+.0,ZF-.01) for x in L(-1.07,1.07,5)],rr(.07,.09,.012,3),'metal',STEEL)
flat(L(-1.07,1.07,8)[:,None],L(.76,.94,4)[None],-3.615,DARK*2,'paint',True)
sweep([(.80,.68,z) for z in L(-1.15,.55,5)],[(.20*np.cos(t),.20*np.sin(t)) for t in L(0,2*np.pi,21)[:-1]],'metal',STEEL*.9); sweep([(-.80,.70,z) for z in L(-1.0,.35,4)],rr(.40,.36,.03,3),'paint',DARK*3)
def bar(z0,sg): t=L(-1,1,41); sweep([(1.02*np.sin(a*np.pi/2*.98),.62,z0+sg*(.05*(1-a*a)-.16*np.abs(a)**12)) for a in t],[(p[0]*sg,p[1]) for p in rr(.07,.20,.025,4)][::sg],'paint',A([.055,.056,.058]))
bar(3.08,1); sweep([(x,.62,-3.68) for x in L(-1.0,1.0,5)],rr(.09,.13,.02,3),'paint',A([.055,.056,.058]))
for zz,g in ((3.172,1),(-3.732,-1)): P=rr(.34,.155,.012,4); P=np.vstack([P,P[:1]]); grid(np.stack([np.c_[P[:,0]*k,P[:,1]*k+.62,np.full(len(P),zz+g*o)] for k,o in ((1.,0),(.985,.006),(.5,.007),(.02,.007))]),A([.50,.47,.38]),'paint',g>0)
O={k:np.concatenate(v) for k,v in OUT.items()}; np.savez('src/npz/boxtruck.npz',pos=O['pos'].astype('f4'),nor=O['nor'].astype('f4'),cols=O['cols'][None].astype('f4'),uv=O['pos'][:,:2].astype('f4'),mats=O['mats']); print(len(O['pos'])//3,'triangles')
