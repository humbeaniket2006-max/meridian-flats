"""npz models from the web game -> .glb with named materials, so Godot builds LODs, shadow meshes and skeletons on import."""
import numpy as np, json, struct, os, sys, cv2
G='/home/claude/game/build/'; OUT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/models/'
def write(name,prims,joints=None,ibm=None,nodes=None,tex=None):
    buf=bytearray(); views=[]; acc=[]
    def add(a,ct,ty,tgt=None,mm=False):
        while len(buf)%4: buf.append(0)
        views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,**({'target':tgt} if tgt else {})}); buf.extend(a.tobytes())
        d={'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':ty}
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        acc.append(d); return len(acc)-1
    mats=[]; ps=[]
    for p in prims:
        at={'POSITION':add(p['pos'].astype('<f4'),5126,'VEC3',34962,True),'NORMAL':add(p['nor'].astype('<f4'),5126,'VEC3',34962)}
        if p.get('uv') is not None: at['TEXCOORD_0']=add(p['uv'].astype('<f4'),5126,'VEC2',34962)
        if p.get('uv2') is not None: at['TEXCOORD_1']=add(p['uv2'].astype('<f4'),5126,'VEC2',34962)
        if p.get('col') is not None: at['COLOR_0']=add(np.c_[p['col'],np.ones(len(p['col'])) if p['col'].shape[1]==3 else np.zeros((len(p['col']),0))].astype('<f4'),5126,'VEC4',34962)
        if p.get('si') is not None: at['JOINTS_0']=add(p['si'].astype('u1'),5121,'VEC4',34962); at['WEIGHTS_0']=add(p['sw'].astype('<f4'),5126,'VEC4',34962)
        ps.append({'attributes':at,'indices':add(p['idx'].astype('<u4').ravel(),5125,'SCALAR',34963),'material':len(mats)}); mats.append({'name':p['mat'],'pbrMetallicRoughness':{'metallicFactor':0},'doubleSided':p['mat'] in('leaf','needle','glass')})
    g={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':name,'mesh':0}],'meshes':[{'name':name,'primitives':ps}],'materials':mats}
    if joints:
        g['skins']=[{'joints':list(range(1,len(joints)+1)),'inverseBindMatrices':add(ibm.astype('<f4').reshape(len(joints),16),5126,'MAT4')}]; g['nodes'][0]['skin']=0
        for i,(b,par,_) in enumerate(joints):
            n={'name':b,'translation':nodes[i]}; ch=[k+1 for k,j in enumerate(joints) if j[1]==b]
            if ch: n['children']=ch
            g['nodes'].append(n)
        g['nodes'].append({'name':'rig','children':[0]+[i+1 for i,j in enumerate(joints) if not j[1]]}); g['scenes'][0]['nodes']=[len(g['nodes'])-1]
    g['bufferViews']=views; g['accessors']=acc; g['buffers']=[{'byteLength':len(buf)}]
    while len(buf)%4: buf.append(0)
    j=json.dumps(g).encode(); j+=b' '*(-len(j)%4); open(OUT+name+'.glb','wb').write(struct.pack('<III',0x46546C67,2,12+8+len(j)+8+len(buf))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(buf),0x004E4942)+buf)
    print(name,sum(len(p['idx'].ravel())//3 for p in prims),'tris')
def weld(p):
    k=[p['pos'].round(4),p['nor'].round(2),p['uv'].round(4)]+([p['col'].round(3)] if p.get('col') is not None else [])
    _,f,inv=np.unique(np.hstack(k),axis=0,return_index=True,return_inverse=True); return {**{a:(v[f] if isinstance(v,np.ndarray) else v) for a,v in p.items()},'idx':inv.ravel()}
def thick(pos,nor,idx,rounds=2): # body thickness behind each vertex, smoothed, for light through ears and nostrils
    import ctypes; lib=ctypes.CDLL(__file__.replace('glb.py','thick.so')); p=np.ascontiguousarray(pos,'f4'); q=np.ascontiguousarray(nor,'f4'); i=np.ascontiguousarray(idx.reshape(-1),'i4'); o=np.zeros(len(p),'f4'); F=ctypes.c_void_p
    lib.thick(p.ctypes.data_as(F),q.ctypes.data_as(F),len(p),i.ctypes.data_as(F),len(i)//3,o.ctypes.data_as(F)); t=i.reshape(-1,3); e=np.vstack([t[:,:2],t[:,1:],t[:,[0,2]]])
    for _ in range(rounds): a=o.copy(); c=np.ones(len(p),'f4'); np.add.at(a,e[:,0],o[e[:,1]]); np.add.at(a,e[:,1],o[e[:,0]]); np.add.at(c,e[:,0],1); np.add.at(c,e[:,1],1); o=a/c
    return o
def shade(ps,rays=96,reach=2.2,floor=True): # ambient occlusion: how much of the sky half-sphere each vertex sees
    import ctypes; lib=ctypes.CDLL(__file__.replace('glb.py','thick.so')); P=np.vstack([p['pos'] for p in ps]).astype('f4'); N=np.vstack([p['nor'] for p in ps]).astype('f4'); o=np.cumsum([0]+[len(p['pos']) for p in ps]); solid=[p['idx'].reshape(-1)+o[i] for i,p in enumerate(ps) if p['mat'] not in('glass','leaf','needle')]
    if not solid: return
    I=np.concatenate(solid).astype('i4'); out=np.zeros(len(P),'f4'); F=ctypes.c_void_p; lib.occlude.argtypes=[F,F,ctypes.c_int,F,ctypes.c_int,F,ctypes.c_int,ctypes.c_float,ctypes.c_float]; P,N=np.ascontiguousarray(P),np.ascontiguousarray(N)
    lib.occlude(P.ctypes.data_as(F),N.ctypes.data_as(F),len(P),I.ctypes.data_as(F),len(I)//3,out.ctypes.data_as(F),rays,reach,float(P[:,1].min()) if floor else -99.)
    for i,p in enumerate(ps): p['col']=np.c_[p['col'][:,:3],out[o[i]:o[i+1]]]
def static(n,out=None):
    f='src/npz/'+n+'.npz'; d=np.load(f if os.path.exists(f) else G+n+'.npz'); uv=d['uv'].copy()
    if n in('fence','gate'): # rails run sideways, so their grain must too
        c=d['pos'].reshape(-1,3,3).mean(1); lo=d['pos'].reshape(-1,3,3); k=np.ptp(lo[...,0],1)>.25; k|=(c[:,0]>-1.85); k=np.repeat(k,3); uv[k]=np.c_[uv[k][:,1]*.5+.1,uv[k][:,0]*.45]
    col=d['cols'][0].astype(float).copy()
    if n=='atv': k=(col[:,1]>col[:,0]*1.05)&(col[:,1]>col[:,2]*1.5); col[k]=col[k][:,1:2]*[1.75,.55,.14] # orange bodywork
    ps=[]
    for m in sorted(set(d['mats'].tolist())):
        s=d['mats']==m; ps.append(weld(dict(mat=m,pos=d['pos'][s],nor=d['nor'][s],uv=uv[s]*[1,-1]+[0,1],col=col[s])))
    shade(ps,floor=n not in('wheel','rotor','vane','header','reel2','pipe','bigwheel','agrear','agfront','agbig','agsmall','rifle'))
    write(out or n,ps)
def skinned(n):
    B='src/npz/' if os.path.exists('src/npz/'+n+'.npz') else G; d=np.load(B+n+'.npz'); J=json.load(open(B+n+'.json')); P={b:np.array(p) for b,_,p in J}; T=[(P[b]-(P[a] if a else 0)).tolist() for b,a,_ in J]
    ibm=np.array([np.r_[1,0,0,0,0,1,0,0,0,0,1,0,-P[b],1.] for b,_,_ in J]); sw=d['sw'].astype(float); sw/=sw.sum(1,keepdims=True)
    th=thick(d['pos'],d['nor'],d['idx']); z=d['pos'][:,2]/3+.5
    write(n,[dict(mat='skin',pos=d['pos'],nor=d['nor'],uv=d['uv']*[1,-1]+[0,1],uv2=d['pos'][:,:2],col=np.c_[z,z,z,th],si=d['si'],sw=sw,idx=d['idx'])],J,ibm,T)
def beast(n):
    B='src/npz/' if os.path.exists('src/npz/'+n+'.npz') else G # sculpted here, or older ones from the web game
    d=np.load(B+n+'.npz'); J=json.load(open(B+n+'.json')); ix=np.fromfile('src/npz/'+n+'.idx','<u4'); u,inv=np.unique(ix,return_inverse=True); P={b:np.array(p) for b,_,p in J}; Tn=[(P[b]-(P[a] if a else 0)).tolist() for b,a,_ in J]
    ibm=np.array([np.r_[1,0,0,0,0,1,0,0,0,0,1,0,-P[b],1.] for b,_,_ in J]); sw=d['sw'][u].astype(float); sw/=sw.sum(1,keepdims=True)
    th=thick(d['pos'][u],d['nor'][u],inv)
    for k,c in enumerate(d['cols']): write(n+(str(k) if k else ''),[dict(mat='hide',pos=d['pos'][u],nor=d['nor'][u],uv=d['pos'][u][:,:2],uv2=np.c_[d['pos'][u][:,2],th],col=c[u],si=d['si'][u],sw=sw,idx=inv)],J,ibm,Tn)
if __name__=='__main__':
    if sys.argv[1:]: [skinned(n) for n in sys.argv[1:]]; sys.exit() # only these skinned ones
    for n in 'pig hen rooster sheep goat cat doe buck moose coyote'.split(): beast(n)
    for n in 'truck wheel barn house shelter silo windpump rotor vane fence gate haystack trough pole light rock1 rock2 grainbin tank round bale barrel coop hoghut dairy bunk stocktrailer tractor bigwheel elevator store crate cafe elevator agrear agfront agbig agsmall combine2 pipe header reel2 graintrailer atv broken can rifle muck'.split(): static(n)
    for n in ('horse','cow','hand'): skinned(n)
