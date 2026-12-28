"""Joint angles for the rider on the quad: hands on the grips, feet on the boards. Angles go into the "bars" pose in rig.gd."""
import numpy as np
from scipy.optimize import minimize
def R(x,y,z):
    c,s=np.cos,np.sin; X=np.array([[1,0,0],[0,c(x),-s(x)],[0,s(x),c(x)]]);Y=np.array([[c(y),0,s(y)],[0,1,0],[-s(y),0,c(y)]]);Z=np.array([[c(z),-s(z),0],[s(z),c(z),0],[0,0,1]]); return X@Y@Z
A=np.array; body=A([0,1.0,0]); o=A([0,.02,-.19]); bp=.13; B=R(bp,0,0)
def limb(up,lo,end,v): # x,y? ,z ; lower x
    p=body+B@(A(up)-body); r=B@R(v[0],0,v[1]); k=p+r@(A(lo)-A(up)); e=k+r@R(v[2],0,0)@(A(end)-A(lo)); return k+o,e+o
def solve(up,lo,end,goal,v0,reg):
    f=lambda v: 100*np.sum((limb(up,lo,end,v)[1]-goal)**2)+reg*np.sum((v-v0)**2); r=minimize(f,v0); return r.x,limb(up,lo,end,r.x)
print('leg',solve((.1,.9618,-.01),(.12,.525,.003),(.12,.06,.05),A([.33,.40,.10]),A([-1.15,.45,1.2]),.002))
print('arm',solve((.213,1.5168,-.085),(.2435,1.2158,-.076),(.27,.88,-.02),A([.36,1.17,.20]),A([-.7,.1,-.8]),.002))
