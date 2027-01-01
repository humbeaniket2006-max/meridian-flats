"""The mountain ring. Erodes real terrain (src/range.c), then writes the mesh, its wrap-around pictures and the forest that covers the foothills."""
import numpy as np, cv2, ctypes as ct, subprocess, sys; sys.path.insert(0,'src'); from glb import write
subprocess.run('gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC src/range.c -o /tmp/range.so -lm',shell=True,check=True); L=ct.CDLL('/tmp/range.so'); F=lambda a:a.ctypes.data_as(ct.c_void_p); fl=ct.c_float
N=2048; H=np.zeros((N,N),'f4'); L.heights(F(H)); L.erode(F(H),900000,5); H=np.minimum(H,cv2.GaussianBlur(H,(0,0),4)+16); H=cv2.GaussianBlur(np.maximum(H,cv2.GaussianBlur(H,(0,0),5)-45),(0,0),.6); print('heights',H.min(),H.max())
def at(x,z): q=np.stack([x,z],-1).astype('f4').reshape(-1,2).copy(); o=np.zeros(len(q),'f4'); L.sample(F(H),F(q),F(o),len(q)); return o.reshape(np.shape(x))
R0,R1=600.,4400.; W,V=8192,1536; A=np.zeros((V,W,3),'u1'); M=A.copy(); B1=cv2.GaussianBlur(H,(0,0),7); B2=cv2.GaussianBlur(H,(0,0),34); L.bake(F(H),F(B1),F(B2),F(A),F(M),W,V,fl(R0),fl(R1))
cv2.imwrite('tex/range.jpg',A,[1,90]); cv2.imwrite('tex/range_n.jpg',M,[1,92])
nu,nv=896,96; u=np.linspace(0,1,nu+1); v=np.linspace(0,1,nv+1); vv,uu=np.meshgrid(v,u,indexing='ij'); r=R0*(R1/R0)**vv; x=np.sin(uu*2*np.pi)*r; z=-np.cos(uu*2*np.pi)*r; y=at(x,z); y[-1]-=200
p=np.stack([x,y,z],-1).reshape(-1,3); a=(np.arange(nv)[:,None]*(nu+1)+np.arange(nu)).ravel(); i=np.stack([a,a+nu+1,a+1,a+1,a+nu+1,a+nu+2],1)
write('range',[dict(mat='range',pos=p,nor=np.tile([0,1.,0],(len(p),1)),uv=np.stack([uu,vv],-1).reshape(-1,2),idx=i)]); np.save('/tmp/range.npy',H); print(len(p),'verts')
import forest; forest.plant(at); forest.belt()
