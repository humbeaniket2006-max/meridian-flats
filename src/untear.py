"""Cuts the threads of skin between hand and jacket that stretch when an arm swings. Run after glb.skinned('hand'). python3 src/untear.py [name] [only below this height]"""
import json,struct,sys,numpy as np
n=(sys.argv[1:] or ['hand'])[0]; Y=float((sys.argv[2:] or [1.12])[0]); f=f'models/{n}.glb'; b=bytearray(open(f,'rb').read()); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); base=28+L
def acc(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; return np.frombuffer(b,t,a['count']*k,base+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
J=[j['nodes'][q]['name'] for q in j['skins'][0]['joints']]; arms=np.array([q[:2] in ('fu','fl') for q in J])
for p in (p for m in j['meshes'] for p in m['primitives']):
    P,W,K,I=(acc(p['attributes']['POSITION']),acc(p['attributes']['WEIGHTS_0']),acc(p['attributes']['JOINTS_0']),acc(p['indices']))
    fore=np.array([q[:2]=='fl' for q in J]); lo=(W*fore[K]).sum(1)/W.sum(1); up=(W*arms[K]).sum(1)/W.sum(1) # forearm and hand; the whole arm
    T=I.reshape(-1,3); web=(lo[T].max(1)-lo[T].min(1)>.30)&(up[T].min(1)<.55)&(P[T][:,:,1].max(1)<Y); T[web]=T[web][:,:1]; print(n,'cut',int(web.sum()),'of',len(T),'faces')
open(f,'wb').write(b)
