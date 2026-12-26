"""Top-down map for the round minimap and the big map, painted from the real layout. 1 pixel = 1 m."""
import numpy as np, cv2, json, math
L=json.load(open('data/layout.json')); H=np.fromfile('data/heights.bin','<f4').reshape(513,513); h=cv2.resize(H,(1024,1024),interpolation=cv2.INTER_CUBIC); sh=np.clip(1+(np.roll(h,4,1)-h+np.roll(h,4,0)-h)*.05,.72,1.25)[...,None]
n=cv2.resize(np.random.default_rng(1).random((64,64)).astype('f4'),(1024,1024),interpolation=cv2.INTER_CUBIC)[...,None]; im=(np.array([58,122,96])*(1-n*.35)+np.array([70,140,128])*n*.35)*sh
d=cv2.imread('tex/dirtmask.png')[...,:1]/255.; im=im*(1-d*.92)+np.array([126,166,196])*d*.92; P=lambda x,z:(int(x+512),int(z+512))
f=np.zeros((1024,1024),'u1'); cv2.rectangle(f,P(-372,40),P(-113,279),255,-1); st=((np.arange(1024)//6)%2)[None,:,None]; k=(f>0)[...,None]; im=np.where(k,np.array([72,170,214])*(.94+.06*st),im)
im=np.ascontiguousarray(im.clip(0,255).astype('u1')); 
for z in range(-512,512,2):
    x=338+math.sin(z*.0062)*70+math.sin(z*.017+2)*22; cv2.circle(im,P(x,z),11,(150,120,70),-1)
S=4; big=cv2.resize(im,None,fx=S,fy=S,interpolation=cv2.INTER_CUBIC); Q=lambda x,z:(int((x+512)*S),int((z+512)*S))
for a in L['inst']['fence']: c=np.array([a[12],a[14]]); v=np.array([a[0],a[2]])*2; cv2.line(big,Q(*(c-v)),Q(*(c+v)),(96,140,170),3,cv2.LINE_AA)
for t,r,c in (('oak',6,(46,92,58)),('cotton',5,(50,98,66)),('elm',5,(46,96,72)),('fir',3.6,(44,72,44)),('fir2',3.2,(48,78,50))):
    for a in L['inst'][t]: cv2.circle(big,Q(a[0]+1,a[2]+1),int(r*a[4]*S),(34,60,44),-1,cv2.LINE_AA); cv2.circle(big,Q(a[0],a[2]),int(r*a[4]*S*.9),c,-1,cv2.LINE_AA)
B={'barn':(12.4,19,(52,58,168)),'house':(9,11,(215,220,225)),'grainbin':(7.4,7.4,(190,195,198)),'silo':(5,5,(190,195,198)),'store':(17,13,(92,120,150)),'cafe':(9.5,8,(110,100,170)),'coop':(4,3,(70,80,160)),'hoghut':(4,3,(80,90,130)),'elevator':(32,18,(205,210,212)),'shelter':(9,6.5,(120,130,138))}
for q in L['put']:
    if q[0] in B:
        w,dd,c=B[q[0]]; b=cv2.boxPoints((Q(q[1]+1.5,q[3]+1.5),(w*S,dd*S),-math.degrees(q[4]))).astype(int); cv2.fillPoly(big,[b],(40,60,50),cv2.LINE_AA); b=cv2.boxPoints((Q(q[1],q[3]),(w*S,dd*S),-math.degrees(q[4]))).astype(int); cv2.fillPoly(big,[b],c,cv2.LINE_AA); cv2.polylines(big,[b],True,(30,40,36),2,cv2.LINE_AA)
cv2.imwrite('tex/map.jpg',cv2.resize(big,(2048,2048),interpolation=cv2.INTER_AREA),[1,90])
