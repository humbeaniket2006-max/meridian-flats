"""Adds joints to a skinned .glb that came without them: ankles, wrists and a chest for people, hooves and a middle of the back for animals. The standing shape stays exactly the same.
Run last, after glb.py and untear.py. python3 src/joints.py hand"""
import json,struct,sys,numpy as np
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# new joint: (parent, where, which joint gives up weight, how much of it at each point)
def person(at):
    R=[('chest','body',[0,1.20,-.03],'body',lambda P: ss(1.06,1.36,P[:,1]))]
    for s,n in ((1,'L'),(-1,'R')):
        k=at['bl'+n]; R.append(('ft'+n,'bl'+n,[k[0]+s*.008,.10,-.02],'bl'+n,lambda P: ss(.155,.075,P[:,1])))
        e=at['fl'+n]; w=np.array([s*.222,.868,-.006]); a=w-e; L=np.linalg.norm(a); a=a/L; R.append(('ha'+n,'fl'+n,w.tolist(),'fl'+n,lambda P,e=e,a=a,L=L: ss(L-.045,L+.035,(P-e)@a)))
    return R,{'head':'chest','fuL':'chest','fuR':'chest'}
KIND={'hand':person}
def add(n):
    f=f'models/{n}.glb'; b=open(f,'rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); B=bytearray(b[28+L:]); N=j['nodes']; sk=j['skins'][0]; J=sk['joints']; names=[N[q]['name'] for q in J]
    if 'ftL' in names or 'hoL' in names: print(n,'has them already'); return
    T={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}; C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
    def get(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; return np.frombuffer(bytes(B),T[a['componentType']],a['count']*C[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1).copy()
    def put(a,ct,ty):
        while len(B)%4: B.append(0)
        j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':a.nbytes}); B.extend(a.tobytes()); j['accessors'].append({'bufferView':len(j['bufferViews'])-1,'componentType':ct,'count':len(a),'type':ty}); return len(j['accessors'])-1
    par={N[c]['name']:N[p]['name'] for p in range(len(N)) for c in N[p].get('children',[])}; world={}
    def at(x): return np.zeros(3) if x not in names else world.setdefault(x,np.array(N[J[names.index(x)]].get('translation',[0,0,0]),float)+at(par.get(x)))
    for x in names: at(x)
    new,move=KIND[n](world); ibm=get(sk['inverseBindMatrices']).astype('f8')
    for x,p,w,_,_ in new: N.append({'name':x}); J.append(len(N)-1); names.append(x); world[x]=np.array(w,float); par[x]=p; ibm=np.vstack([ibm,np.r_[1,0,0,0,0,1,0,0,0,0,1,0,-world[x],1.]])
    par.update({k:v for k,v in move.items() if k in names}); idx={x:J[i] for i,x in enumerate(names)}
    for x in names: N[idx[x]].pop('children',None); N[idx[x]]['translation']=(world[x]-(world[par[x]] if par.get(x) in world else 0)).tolist()
    for x in names:
        if par.get(x) in idx: N[idx[par[x]]].setdefault('children',[]).append(idx[x])
    sk['inverseBindMatrices']=put(ibm.astype('<f4'),5126,'MAT4')
    for p in (p for m in j['meshes'] for p in m['primitives']):
        A=p['attributes']; P,K,W=get(A['POSITION']).astype(float),get(A['JOINTS_0']).astype(int),get(A['WEIGHTS_0']).astype(float); F=np.zeros((len(P),len(names))); np.add.at(F,(np.arange(len(P))[:,None],K),W)
        for x,_,_,src,g in new: i,o=names.index(x),names.index(src); t=F[:,o]*g(P); F[:,i]+=t; F[:,o]-=t
        o=np.argsort(-F,1)[:,:4]; w=np.take_along_axis(F,o,1); w/=w.sum(1,keepdims=True); o=np.where(w>0,o,0); A['JOINTS_0']=put(o.astype('u1'),5121,'VEC4'); A['WEIGHTS_0']=put(w.astype('<f4'),5126,'VEC4')
    while len(B)%4: B.append(0)
    j['buffers'][0]['byteLength']=len(B); s=json.dumps(j).encode(); s+=b' '*(-len(s)%4); open(f,'wb').write(struct.pack('<III',0x46546C67,2,20+len(s)+8+len(B))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(B),0x004E4942)+bytes(B)); print(n,len(names),'joints')
if __name__=='__main__': [add(n) for n in sys.argv[1:] or KIND]
