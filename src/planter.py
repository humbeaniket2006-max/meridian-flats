"""A raised garden bed: two boards high, posts in the corners, filled with soil. python3 src/planter.py"""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from build import *
C=(.40,.27,.155)
for y in (.095,.255):
    for s in (-1,1): box((0,y,s*.80),(.86,.077,.022),C,grain=0,tone=.25); box((s*.84,y,0),(.022,.077,.78),C,grain=2,tone=.25)
[box((x*.795,.18,z*.755),(.035,.19,.035),C) for x in (-1,1) for z in (-1,1)]
g=np.random.default_rng(6); n=22; X,Z=np.meshgrid(np.linspace(-.82,.82,n),np.linspace(-.78,.78,n)); Y=.285+.02*np.sin(X*22+g.normal(0,.3,X.shape))+g.normal(0,.007,X.shape)
gy,gx=np.gradient(Y,Z[:,0],X[0]); N=np.dstack([-gx,np.ones_like(Y),-gy]); T=1+.16*np.sin(X*9+Z*7)+g.normal(0,.05,X.shape)
for i in range(n-1):
    for j in range(n-1): k=((i,j),(i,j+1),(i+1,j+1),(i+1,j)); q=[(X[a],Y[a],Z[a]) for a in k]; quad('cloth',q,A([N[a] for a in k]),[(p[0],p[2]) for p in q],A((.075,.047,.030))); M['cloth'][3][-1]=A([A((.075,.047,.030))*T[a] for a in k])
ps=parts(); glb.shade(ps,rays=64,reach=.25,floor=True); glb.write('o-planter',ps)
