"""Adds joints to a skinned .glb that came without them: ankles, wrists and a chest for people, hooves and a middle of the back for animals. The standing shape stays exactly the same.
Run last, after glb.py and untear.py. python3 src/joints.py, or with the names of the models that were made again"""
import json,struct,sys,numpy as np
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# new joint: (parent, where, which joint gives up weight, how much of it at each point)
def person(at,P,W,nm):
    R=[('chest','body',[0,1.20,-.03],'body',lambda P: ss(1.06,1.36,P[:,1]))]
    for s,n in ((1,'L'),(-1,'R')):
        k=at['bl'+n]; R.append(('ft'+n,'bl'+n,[k[0]+s*.008,.10,-.02],'bl'+n,lambda P: ss(.155,.075,P[:,1])))
        e=at['fl'+n]; w=np.array([s*.222,.868,-.006]); a=w-e; L=np.linalg.norm(a); a=a/L; R.append(('ha'+n,'fl'+n,w.tolist(),'fl'+n,lambda P,e=e,a=a,L=L: ss(L-.045,L+.035,(P-e)@a)))
    return R,{'head':'chest','fuL':'chest','fuR':'chest'}
def beast(at,P,W,nm): # a joint above each hoof or paw (fo: front, ho: hind) and one in the loin, which carries the hind legs and the tail
    z=(at['buL'][2]+at['buR'][2])/2; R=[('loin','body',[0,at['buL'][1]*.97,z*.38],'body',lambda P: ss(z*.02,z*.80,P[:,2]))]
    for l in ('fuL','buL','fuR','buR'):
        low=l[0]+'l'+l[2]; h=at[l][1]*.115; Q=P[(W[:,nm.index(low)]>.5)&(abs(P[:,1]-h)<h*.35)]; c=(Q.min(0)+Q.max(0))/2
        R.append((('fo' if l[0]=='f' else 'ho')+l[2],low,[c[0],h,c[2]],low,lambda P,h=h: ss(h*1.28,h*.72,P[:,1])))
    N,H=np.array(at['neck']),np.array(at['head']); d=H-N; h=P[W[:,nm.index('head')]>.6]; far=h[:,2]
    if NAME=='calf': h=h[(h[:,1]<np.median(h[:,1]))&(h[:,2]>H[2])]; far=np.hypot(h[:,0],h[:,2]-H[2]) # it was modelled looking aside; horns spoil this for others
    tip=h[np.argsort(-far)[:max(5,len(h)//100)]].mean(0)
    R.append(('nape','neck',(N+d*.5).tolist(),'neck',lambda P: ss(.18,.78,(P-N)@d/(d@d)))) # the neck bends in two places
    R.append(('nose','head',[float(tip[0]),float(tip[1]),float(tip[2])],'head',lambda P: np.zeros(len(P)))) # moves nothing: tells where the mouth is
    return R,{'buL':'loin','buR':'loin','tail':'loin','head':'nape'}
STUCK='bear boar cat coyote fox kid lamb piglet ram sheep wolf'.split() # feet that were partly bound to the belly or the neck go to their own leg
def unstick(at,P,F,nm):
    zm=(at['fuL'][2]+at['buL'][2])/2
    for l in ('fuL','buL','fuR','buR'):
        low=l[0]+'l'+l[2]; u,k,t=nm.index(l),nm.index(low),nm.index('tail'); H=at[l][1]; kn=at[low][1]; s=1 if l[2]=='L' else -1; mine=((P[:,2]>zm)==(l[0]=='f'))&(P[:,0]*s>0)&(P[:,1]<H*.85)
        ys=np.linspace(0,kn,7); ax=[]
        for y in ys:
            q=mine&(abs(P[:,1]-y)<H*.06); w=q&((F[:,k]+F[:,u])>.5); w=w if w.sum()>12 else q; ax.append(np.median(P[w][:,[0,2]],0) if w.any() else [np.nan]*2)
        ax=np.array(ax); ok=~np.isnan(ax[:,0]); ys,ax=ys[ok],ax[ok]; c=np.c_[np.interp(P[:,1],ys,ax[:,0]),np.interp(P[:,1],ys,ax[:,1])]; d=np.linalg.norm(P[:,[0,2]]-c,axis=1)
        R=H*np.interp(P[:,1],[.15*H,.5*H],[.30,.16]); a=mine*ss(1.5*R,R,d)*ss(.80*H,.45*H,P[:,1])*np.where(F[:,t]>.5,d<.07*H,1.); up=ss(kn-.07*H,kn+.07*H,P[:,1]); F*=(1-a)[:,None]; F[:,u]+=a*up; F[:,k]+=a*(1-up)
HORNED='goat billy ram buck moose bull'.split() # horns and antlers curve back over the neck and belong to the head all the same
def horns(at,P,F,nm): k=nm.index('head'); h=at['fuL'][1]; o=-.03 if NAME=='goat' else .05; a=ss(at['head'][1]+o*h,at['head'][1]+(o+.07)*h,P[:,1])*(P[:,2]>at['neck'][2]-.35*h); F*=(1-a)[:,None]; F[:,k]+=a
HERD='bear billy boar buck bull calf cat cow coyote doe foal fox goat horse kid lamb moose pig piglet ram sheep wolf'.split()
KIND={'hand':person,**dict.fromkeys(HERD,beast)}
def add(n):
    f=f'models/{n}.glb'; b=open(f,'rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); B=bytearray(b[28+L:]); N=j['nodes']; sk=j['skins'][0]; J=sk['joints']; names=[N[q]['name'] for q in J]
    if 'ftL' in names or 'loin' in names: print(n,'has them already'); return
    T={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}; C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
    def get(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; return np.frombuffer(bytes(B),T[a['componentType']],a['count']*C[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1).copy()
    def put(a,ct,ty):
        while len(B)%4: B.append(0)
        j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':a.nbytes}); B.extend(a.tobytes()); j['accessors'].append({'bufferView':len(j['bufferViews'])-1,'componentType':ct,'count':len(a),'type':ty}); return len(j['accessors'])-1
    par={N[c]['name']:N[p]['name'] for p in range(len(N)) for c in N[p].get('children',[])}; world={}
    def at(x): return np.zeros(3) if x not in names else world.setdefault(x,np.array(N[J[names.index(x)]].get('translation',[0,0,0]),float)+at(par.get(x)))
    for x in names: at(x)
    A0=j['meshes'][0]['primitives'][0]['attributes']; P0=get(A0['POSITION']).astype(float); W0=np.zeros((len(P0),len(names))); np.add.at(W0,(np.arange(len(P0))[:,None],get(A0['JOINTS_0']).astype(int)),get(A0['WEIGHTS_0']).astype(float))
    if n in STUCK: unstick(world,P0,W0,names)
    if n in HORNED: horns(world,P0,W0,names)
    globals()['NAME']=n; new,move=KIND[n](world,P0,W0,names); ibm=get(sk['inverseBindMatrices']).astype('f8')
    for x,p,w,_,_ in new: N.append({'name':x}); J.append(len(N)-1); names.append(x); world[x]=np.array(w,float); par[x]=p; ibm=np.vstack([ibm,np.r_[1,0,0,0,0,1,0,0,0,0,1,0,-world[x],1.]])
    par.update({k:v for k,v in move.items() if k in names}); idx={x:J[i] for i,x in enumerate(names)}
    for x in names: N[idx[x]].pop('children',None); N[idx[x]]['translation']=(world[x]-(world[par[x]] if par.get(x) in world else 0)).tolist()
    for x in names:
        if par.get(x) in idx: N[idx[par[x]]].setdefault('children',[]).append(idx[x])
    sk['inverseBindMatrices']=put(ibm.astype('<f4'),5126,'MAT4')
    for p in (p for m in j['meshes'] for p in m['primitives']):
        A=p['attributes']; P,K,W=get(A['POSITION']).astype(float),get(A['JOINTS_0']).astype(int),get(A['WEIGHTS_0']).astype(float); F=np.zeros((len(P),len(names))); np.add.at(F,(np.arange(len(P))[:,None],K),W)
        if n in STUCK+HORNED: F[:,:W0.shape[1]]=W0
        for x,_,_,src,g in new: i,o=names.index(x),names.index(src); t=F[:,o]*g(P); F[:,i]+=t; F[:,o]-=t
        o=np.argsort(-F,1)[:,:4]; w=np.take_along_axis(F,o,1); w/=w.sum(1,keepdims=True); o=np.where(w>0,o,0); A['JOINTS_0']=put(o.astype('u1'),5121,'VEC4'); A['WEIGHTS_0']=put(w.astype('<f4'),5126,'VEC4')
    while len(B)%4: B.append(0)
    j['buffers'][0]['byteLength']=len(B); s=json.dumps(j).encode(); s+=b' '*(-len(s)%4); open(f,'wb').write(struct.pack('<III',0x46546C67,2,20+len(s)+8+len(B))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(B),0x004E4942)+bytes(B)); print(n,len(names),'joints')
if __name__=='__main__': [add(n) for n in sys.argv[1:] or KIND]
