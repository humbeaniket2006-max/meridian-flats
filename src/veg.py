"""Garden plants: cut out of their pictures onto one sheet, then set in rows that fit the planter. python3 src/veg.py <folder with veg_*.jpg>"""
import sys, os, cv2, numpy as np, math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import glb
K=['tomato2','pepper2','cabbage2','lettuce2','carrot2','potato2','strawberry2','pumpkin1']; BOT={'pepper2':.93,'strawberry2':.60,'tomato2':.94,'carrot2':.93} # below this lies a pot or a root, which soil hides
def cut(n):
    a=cv2.imread(f'{sys.argv[1]}/veg_{n}.jpg').astype('f4'); h,w=a.shape[:2]; bg=np.median(np.vstack([a[:h//12].reshape(-1,3),a[:,:w//16].reshape(-1,3)]),0); ch=a.max(2)-a.min(2)-np.ptp(bg); dk=bg.mean()-a.mean(2); m=np.clip(np.maximum((ch-14)/26,(dk-88)/30),0,1); m[int(h*BOT.get(n,1)):]=0
    k=cv2.connectedComponentsWithStats((m>.4).astype('u1')); big=[i for i in range(1,k[0]) if k[2][i,4]>h*w*.0004]; m*=cv2.dilate(np.isin(k[1],big).astype('u1'),np.ones((5,5))); ys,xs=np.where(m>.5); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; s=max(y1-y0,x1-x0); o=np.zeros((512,512,4),'f4'); f=496/s; c=np.dstack([a,m*255])[y0:y1,x0:x1]; c=cv2.resize(c,(max(1,round((x1-x0)*f)),max(1,round((y1-y0)*f))),interpolation=cv2.INTER_AREA); H,W=c.shape[:2]; u=(512-W)//2; o[512-H:,u:u+W]=c
    solid=(o[...,3]>200).astype('u1'); from scipy.ndimage import distance_transform_edt as edt; i=edt(solid==0,return_distances=False,return_indices=True); o[...,:3]=o[i[0],i[1],:3]; return o,W/496,H/496
R=[cut(n) for n in K]; cv2.imwrite('tex/veg.png',np.vstack([np.hstack([r[0] for r in R[:4]]),np.hstack([r[0] for r in R[4:]])]).clip(0,255).astype('u1'))
G=np.random.default_rng(3); X,Z,Y=(float(v) for v in sys.argv[2:5]) # half length, half width and height of the soil
def bed(name,rows): # rows: (plant, height, how many) from back to front
    p,n,u,c,ix=[],[],[],[],[]
    for r,(k,h,m) in enumerate(rows):
        z=-Z+(r+.5)*2*Z/len(rows); cw=1/4; cx,cy=k%4*cw,k//4*.5; q=h/R[k][2]
        for i in range(m):
            x=-X+(i+.5)*2*X/m+G.normal()*.02; s=q*G.uniform(.88,1.1); a0=G.uniform(0,3.14)
            for j in range(3):
                a=a0+j*1.047; dx,dz=math.cos(a)*s/2,math.sin(a)*s/2; b=len(p); zz=z+G.normal()*.01
                for sx,sy in ((-1,0),(1,0),(1,1),(-1,1)): p.append([x+sx*dx,Y-.015+sy*s,zz+sx*dz]); n.append([sx*dx*.8/s,1,sx*dz*.8/s]); u.append([cx+(.5+.496*sx)*cw,cy+.5-.002-sy*.492]); c.append([1,1,1,.45+.55*sy])
                ix+=[b,b+1,b+2,b,b+2,b+3]
    n=np.array(n,float); n/=np.linalg.norm(n,axis=1,keepdims=True); glb.write(name,[dict(mat='veg',pos=np.array(p,float),nor=n,uv=np.array(u,float),col=np.array(c,float),idx=np.array(ix))])
bed('o-veg0',[(0,1.30,4),(0,1.22,4)]); bed('o-veg1',[(1,.66,5),(3,.30,7),(3,.30,7)]); bed('o-veg2',[(2,.36,4),(2,.36,4),(2,.36,4)]); bed('o-veg3',[(4,.46,9),(4,.44,9),(6,.30,6)]); bed('o-veg4',[(7,.95,3),(7,.85,3)]); bed('o-veg5',[(5,.55,5),(5,.52,5),(5,.52,5)])
