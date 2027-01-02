"""Takes the bits of yellow ear tag out of the cow skins. They come from the source photographs and ended up on shoulder, neck and legs.
Run once after src/fit.py has made the skins anew: python3 src/specks.py. What is on the ears stays. All four skins share one layout, so cow0 tells where."""
import json,struct,numpy as np,cv2
T={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'};C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
b=open('models/cow.glb','rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); B=b[28+L:]
def get(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; return np.frombuffer(B,T[a['componentType']],a['count']*C[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1)
p=j['meshes'][0]['primitives'][0]; P,U,I=get(p['attributes']['POSITION']),get(p['attributes']['TEXCOORD_0']),get(p['indices']).reshape(-1,3).astype(int)
im=cv2.imread('tex/cow0.jpg'); N=im.shape[0]; used=np.zeros((N,N),'u1'); ear=used.copy()
for t in I:
    q=np.round(U[t]*N-.5).astype(np.int32); cv2.fillConvexPoly(used,q,1); c=P[t].mean(0)
    if abs(c[0])>.17 and c[1]>1.2 and c[2]>.85: cv2.fillConvexPoly(ear,q,1)
h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV).astype(int); m=((h[...,0]>=19)&(h[...,0]<=36)&(h[...,1]>84)&(h[...,2]>120)&(ear==0)).astype('u1')
n,lab,st,_=cv2.connectedComponentsWithStats(cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((5,5),'u1'))); keep=np.isin(lab,[i for i in range(1,n) if st[i,4]>=14]).astype('u1'); 
pale=((h[...,0]>=14)&(h[...,0]<=36)&(h[...,1]>48)&(h[...,2]>135)&(ear==0)).astype('u1'); n2,l2,s2,_=cv2.connectedComponentsWithStats(pale) # slivers of the tag that lie in brown hair
for i in range(1,n2):
    if 25<=s2[i,4]<=2500:
        x,y,w,q=s2[i,:4]; x0,y0=max(0,x-9),max(0,y-9); box=(l2[y0:y+q+9,x0:x+w+9]==i).astype('u1'); ring=(cv2.dilate(box,np.ones((13,13),'u1'))>0)&(box==0)
        if np.percentile(h[y0:y+q+9,x0:x+w+9,2][ring],80)<125: keep[y0:y+q+9,x0:x+w+9]|=box
m=cv2.dilate(keep,np.ones((11,11),'u1'))
print('%d spots, %.2f %% of the used skin'%(sum(st[i,4]>=14 for i in range(1,n)),100*(m&used).sum()/used.sum()))
for k in range(4):
    f='tex/cow%d.jpg'%k; a=cv2.imread(f); cv2.imwrite(f,cv2.inpaint(a,m,7,cv2.INPAINT_TELEA),[1,93])
cv2.imwrite('/tmp/specks.png',m*255)
