"""Market pictures of the animals: ./shot.sh e lite tier=2, then python3 src/thumbs.py. Trims /tmp/s/t-*.png into tex/."""
import cv2,numpy as np,glob,os
for f in sorted(glob.glob('/tmp/s/t-*.png')):
    p=cv2.imread(f,-1).astype('f4'); a=p[...,3]; ys,xs=np.where(a>20); p=p[ys.min():ys.max()+1,xs.min():xs.max()+1]; h,w=p.shape[:2]; s=int(max(h,w)*1.08); q=np.zeros((s,s,4),'f4'); y,x=(s-h)//2,(s-w)//2; q[y:y+h,x:x+w]=p
    k=q[...,3:]/255; q[...,:3]*=k; q=cv2.resize(q,(192,192),interpolation=cv2.INTER_AREA); k=q[...,3:]/255; q[...,:3]=q[...,:3]/np.maximum(k,1e-3); cv2.imwrite('tex/'+os.path.basename(f),np.clip(q,0,255).astype('u1')); print(os.path.basename(f),w,h)
