"""Objects from TripoSG + six painted views (see fit.py) -> still models with their own picture. python3 src/things.py [names]   reads src/tripo, writes models/<name>.glb and tex/o-<name>.jpg"""
from fit import *; import glb
# name: file, height in metres, faces, picture size, turned (made facing left), how far shade reaches
LIST={'well':('well32',2.75,15000,1024,0,.5),'stove':('stove32',1.22,13000,1024,0,.3),'fridge':('fridge32',1.62,7000,512,0,.3),'sink':('sink32',1.22,13000,1024,0,.3),'table':('table32',.76,8000,1024,0,.4),'chair':('chair32',.98,3600,512,0,.3),'bed':('bed31',1.02,6000,1024,0,.4),'sofa':('sofa31',.88,6000,1024,0,.3),'woodstove':('woodstove31',.86,10000,512,0,.3),'dresser':('dresser31',1.12,5000,1024,0,.3),'lamp':('lamp32',.62,2200,512,0,.15),'hive':('hive31',1.05,8000,512,0,.3),'extractor':('extractor31',1.15,4500,512,0,.3),'grinder':('grinder32',.46,8000,512,0,.12),'cooler':('cooler31',.42,7000,512,0,.15),'campfire':('campfire31',.34,4500,512,0,.2),'scarecrow':('scarecrow31',2.05,6000,1024,0,.3),'barrow':('barrow32',.72,5000,512,0,.3),'hopper':('hopper32',1.9,3600,512,0,.4),'canopy':('tent32',2.7,3000,512,0,.6),
 'sedan':('sedan31',1.40,14000,1024,1,.5),'wagon':('wagon31',1.46,14000,1024,1,.5),'farmtruck':('farmtruck31',2.15,15000,1024,1,.6),'quad':('quad31',1.28,14000,1024,1,.4),
 'stool':('stool32',.78,3000,512,0,.3),'coffeemachine':('coffeemachine31',.52,6000,512,0,.15),'till':('till31',.42,7000,1024,0,.15),'piecase':('piecase31',.50,7000,512,0,.15),'griddle':('griddle31',.30,3500,512,0,.15),'dinerfridge':('dinerfridge31',1.80,4000,512,0,.4),'dinertable':('dinertable31',.76,2500,512,0,.4),'dinerchair':('dinerchair31',.88,5200,512,0,.3),
 'booth':('booth32',1.08,3500,512,0,.4),'jukebox':('jukebox32',1.50,8000,1024,0,.3),'mug':('mug31',.095,1500,256,0,.05),'burger':('burger32',.085,2600,512,0,.05),'breakfast':('breakfast31',.05,2200,512,0,.05),'pie':('pie31',.075,2600,512,0,.05),'cakestand':('cakestand31',.32,4000,512,0,.1),'shake':('shake32',.24,2200,256,0,.05),'napkins':('napkins32',.15,1400,256,0,.05),
 'sauces':('sauces32',.21,3600,512,0,.05),'flowers':('flowers31',.26,2600,512,0,.05),'pendant':('pendant32',.50,1800,256,0,.2),'sinkunit':('sinkunit32',1.20,6000,512,0,.3),'crate':('crate31',.42,6000,512,0,.15),'hatstand':('hatstand32',1.85,6000,512,0,.3),'chalkboard':('chalkboard31',1.05,1800,512,0,.3),
 'feedsack':('feedsack31',.70,2600,512,0,.15),'milkcan':('milkcan32',.67,3200,512,0,.15),'eggbasket':('eggbasket31',.34,9000,512,0,.08),'bucket':('bucket32',.40,3000,512,0,.15),'pot':('pot32',.26,3000,512,0,.1),'sausages':('sausages32',.045,3200,512,0,.05),'steak':('steak32',.24,1400,512,0,.05),
 'honeyjar':('honeyjar31',.13,2600,512,0,.05),'smoker':('smoker34',.27,4500,512,0,.1),'milker':('milker33',.62,6000,512,0,.15),'stuffer':('stuffer34',.62,5000,512,0,.15),'tent':('tent33',1.75,9000,1024,0,.6),'wateringcan':('wateringcan31',.36,5000,512,0,.1),'beeframe':('beeframe32',.26,1800,512,0,.05),'jump':('jump31',1.35,6000,1024,0,.4)}
LAID={'feedsack':(-.118,1.),'steak':(0.,.26)} # made standing, wanted on its back: how low it lies, and how thick it stays
TYRE={'sedan':(.33,.19,[(x,.34,z) for x in (-.76,.76) for z in (1.42,-1.24)],0),'wagon':(.33,.19,[(x,.33,1.38) for x in (-.75,.75)],1)}; THIN=('eggbasket','honeyjar','beeframe','bucket','pot','smoker','milker','stuffer','tent','wateringcan','jump','well','stove','fridge','sink','table','woodstove','hive','cooler','griddle','dinerfridge','dinertable','piecase','sinkunit','chalkboard','booth','jukebox','coffeemachine','dinerchair','mug','till','napkins') # keeps legs and wires that the other one drops
def wheels(r,w,hubs,rims): # tyres, for cars whose own came loose in the shape step
    p=[];n=[];u=[];ix=[]; prof=[(.66,-.5),(.80,-.52),(.93,-.47),(1,-.34),(1,.34),(.93,.47),(.80,.52),(.66,.5)]
    for x,y,z in hubs:
        for i in range(33):
            a=i/32*6.28318; b=len(p)
            for k,(q,t) in enumerate(prof): d=np.gradient(A(prof),axis=0)[k]; m=A([-d[0]*0+d[0]*0,0,0]); p.append([x+t*w,y+q*r*np.sin(a),z+q*r*np.cos(a)]); s=[np.sign(t)*(1. if q<.95 else .3),(q>.9)*np.sin(a)+.01,(q>.9)*np.cos(a)]; n.append(s/np.linalg.norm(s)); u.append([i/32*6,t])
            if i<32:
                for k in range(len(prof)-1): c=b+k; e=c+len(prof); ix+=[c,e,c+1,c+1,e,e+1]
    p,n,ix=A(p),A(n),A(ix).reshape(-1,3); o=[]
    if rims: # a plain steel wheel inside
        q=[];m=[];v=[];jx=[]
        for x,y,z in hubs:
            sg=np.sign(x); b=len(q); R=[(.0,.36),(.12,.36),(.20,.20),(.52,.26),(.68,.44)]
            for i in range(25):
                a=i/24*6.28318
                for k,(e,t) in enumerate(R): q.append([x+sg*t*w,y+e*r*np.sin(a),z+e*r*np.cos(a)]); m.append([sg,0,0]); v.append([e,i/24])
                if i<24:
                    for k in range(len(R)-1): c=b+i*len(R)+k; e=c+len(R); jx+=[c,e,c+1,c+1,e,e+1]
        q,m,jx=A(q),A(m,float),A(jx).reshape(-1,3); g=np.cross(q[jx[:,1]]-q[jx[:,0]],q[jx[:,2]]-q[jx[:,0]]); s=(g*m[jx[:,0]]).sum(1)<0; jx[s]=jx[s][:,[0,2,1]]; o=[dict(mat='metal',pos=q,nor=m,uv=A(v,float),col=np.tile([.52,.53,.54],(len(q),1)),idx=jx.ravel())]
    f=np.cross(p[ix[:,1]]-p[ix[:,0]],p[ix[:,2]]-p[ix[:,0]]); flip=(f*n[ix[:,0]]).sum(1)<0; ix[flip]=ix[flip][:,[0,2,1]]; return [dict(mat='tyre',pos=p,nor=n,uv=A(u),col=np.tile([.035,.035,.037],(len(p),1)),idx=ix.ravel())]+o
def slim(v,f,n):
    import meshoptimizer as mo; v=np.ascontiguousarray(v,'f4'); i=np.ascontiguousarray(f,'u4').ravel(); o=np.zeros(len(i),'u4'); k=mo.simplify(o,i,v,target_index_count=n*3,target_error=.02,options=mo.SIMPLIFY_PRUNE); u,j=np.unique(o[:k],return_inverse=True); return v[u],j.reshape(-1,3)
def blend(C,k,to,much): return C*(1-k[:,None]*much)+(C.mean(1,keepdims=True)/255*.35+.65)*A(to,float)*k[:,None]*much
FIX={ # C blue green red, p and n in the finished model's metres: paint that the views got wrong
 'dinertable':lambda C,p,n: blend(blend(C,((p[:,1]<.12)&(p[:,1]>.004))*1.,(24,24,24),1),((n[:,1]>.8)&(p[:,1]>.7))*1.,(176,205,214),1),
 'jukebox':lambda C,p,n: blend(C,((abs(n[:,0])>.45)&(p[:,2]<.12)&(C.max(1)-C.min(1)<60)&(C.mean(1)>85))*1.,(32,62,118),1),
 'griddle':lambda C,p,n: blend(C,((n[:,2]>.6)&(p[:,2]>.2)&(p[:,1]<.24)&(p[:,1]>.06)&~((np.minimum(abs(p[:,0]-p[:,0].mean()+.17),abs(p[:,0]-p[:,0].mean()-.17))<.0)))*(C.mean(1)>35),(172,174,176),1)}
def thing(name):
    n,h,faces,size,turn,reach=LIST[name]; m=load(n,h,bool(turn))
    if name in LAID: low,thick=LAID[name]; R=A([[1.,0,0],[0,0,-1],[0,1,0]])*A([1,thick,1]); q=m['v']@R*m['k']; b=q[np.unique(m['f'])]; m['M']=R; m['off']=A([-(b[:,0].min()+b[:,0].max())/2,low-b[:,1].min(),-(b[:,2].min()+b[:,2].max())/2]); m['p']=q+m['off']
    used=np.unique(m['f']); re=np.zeros(len(m['p']),int); re[used]=np.arange(len(used)); V=m['v'][used]; s,t=slim(V,re[m['f']],faces) if name in THIN else fast_simplification.simplify(V.astype('f4'),re[m['f']].astype('i4'),target_count=faces,agg=5); s=s.astype(float); t=np.asarray(t).astype('i8')
    near=cKDTree(V).query(s,k=4)[1]; Nh=normals(m['v'],m['f'])[used]; ln=normals(s,t); g=(Nh[near]*ln[:,None]).sum(2).clip(.02); g/=g.sum(1,keepdims=True); sn=unit((Nh[near]*g[...,None]).sum(1))
    at=xatlas.Atlas(); at.add_mesh(s.astype('f4'),t.astype('u4')); po=xatlas.PackOptions(); po.resolution=size; po.padding=4; po.bilinear=True; co=xatlas.ChartOptions(); co.max_cost=6; at.generate(co,po); vm,tt,uv=at[0]; tt=tt.astype('i8')
    P=np.zeros((size,size,3)); N=np.zeros((size,size,3)); mark=np.full((size,size),-1e9); bake(uv.astype(float)*size,tt,s[vm],size,P,N,sn[vm],mark); ok=mark>-1e8
    C=paint(m,P[ok],unit(N[ok]),[(pictures(n),0.,.5/np.abs(m['v']).max(),lambda q: np.ones(len(q)),1.6)],1); W=P[ok]@m['M']*m['k']+m['off']; C=FIX[name](C.astype(float),W,unit(N[ok])@m['M']) if name in FIX else C; T=np.zeros((size,size,3),'f4'); T[ok]=C; from scipy.ndimage import distance_transform_edt as edt; fill=edt(~ok,return_distances=False,return_indices=True); cv2.imwrite(f'tex/o-{name}.jpg',np.clip(T[fill[0],fill[1]],0,255).astype('u1'),[1,90])
    tyres=TYRE.get(name)
    ps=[dict(mat='o-'+name,pos=s[vm]@m['M']*m['k']+m['off'],nor=sn[vm]@m['M'],uv=uv.astype(float),col=np.ones((len(vm),3)),idx=tt.ravel())]
    if tyres: ps+=wheels(*tyres)
    glb.shade(ps,rays=64,reach=reach,floor=True); glb.write('o-'+name,ps); p=ps[0]['pos']; print(name,'size',np.ptp(p,axis=0).round(2),'middle',((p.min(0)+p.max(0))/2).round(2),flush=True)
def quadwheels(): # the quad's own wheels, cut off so they can steer and turn; the hub becomes the middle of each
    from build import read; p=read('o-quad')[0]; I=p['idx'].reshape(-1,3); C=p['pos'][I].mean(1); on=lambda z: (np.hypot(C[:,1]-.312,C[:,2]-z)<.335)&(abs(C[:,0])>.272)
    def keep(name,k,mid): u,j=np.unique(I[k],return_inverse=True); glb.write(name,[dict(mat='o-quad',pos=p['pos'][u]-A(mid),nor=p['nor'][u],uv=p['uv'][u],col=p['col'][u],idx=j.ravel())])
    f,r=on(.62),on(-.63); keep('o-quadf',f&(C[:,0]>0),(.408,.312,.62)); keep('o-quadr',r&(C[:,0]>0),(.408,.312,-.63)); keep('o-quad',~(f|r),(0,0,0))
if __name__=='__main__':
    for k in (sys.argv[1:] or LIST): thing(k); k=='quad' and quadwheels()
