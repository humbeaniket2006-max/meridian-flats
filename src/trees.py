"""Trees. Branches and whole trees are photographed from Poly Haven scans (CC0) with src/snap.py, then hung on generated trunks. Needs the scans in /opt/ph (src/tools/ph.py)."""
import numpy as np, cv2, math, sys; sys.path.insert(0,'src'); from glb import write; from snap import *
r=np.random.default_rng(4)
def fit(c,a,n,W,H,base=True): # crop to the plant, keep its proportions, stand it on the bottom edge
    ys,xs=np.where(a>.3); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1; k=min((W-12)/(x1-x0),(H-12)/(y1-y0)); w,h=int((x1-x0)*k),int((y1-y0)*k); out=[]
    for q in (c,a[...,None],n): z=cv2.resize(q[y0:y1,x0:x1],(w,h),interpolation=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC).reshape(h,w,-1); o=np.zeros((H,W,z.shape[2]),'f4'); X=(W-w)//2; Y=H-h-2; o[Y:Y+h,X:X+w]=z; out.append(o)
    A=np.clip(out[1][...,0],0,1); return bleed(out[0],A),A,bleed(out[2],A)
def tiles(L,cols): R=[[np.concatenate([L[i+j][k] for j in range(cols)],1) for k in range(3)] for i in range(0,len(L),cols)]; return [np.concatenate([q[k] for q in R],0) for k in range(3)]
def branch(P,y,which,size,ln,dy=.42):
    q=np.concatenate([p[1][::50] for p in P if 'twig' in p[0]]); rr=np.hypot(q[:,0],q[:,2]); m=(np.abs(q[:,1]-y)<.35)&(rr>1); h,e=np.histogram(np.arctan2(q[m,0],-q[m,2]),72,(-np.pi,np.pi)); h=np.convolve(np.r_[h[-2:],h,h[:2]],np.ones(5),'same')[2:-2]
    for t in range(which+1): k=h.argmax(); th=(e[k]+e[k+1])/2; h[np.arange(k-9,k+10)%72]=0
    keep=lambda p:(np.abs(p[:,1]-y)<dy)&(np.abs(np.angle(np.exp(1j*(np.arctan2(p[:,0],-p[:,2])-th))))<np.maximum(.33,.25/np.maximum(np.hypot(p[:,0],p[:,2]),.1)))&(np.hypot(p[:,0],p[:,2])>.12)
    return shoot(P,UP@ry(th),(-ln*.3,-.05,ln*.3,ln*1.05),size,keep,.5)
def pictures():
    F_=parts('fir_tree_01',lambda n:'_a_' in n); S_=parts('fir_sapling_medium',lambda n:'_a_' in n); P_=parts('pine_tree_01',lambda n:'_a_' in n); nt=lambda P:[p for p in P if 'trunk' not in p[0]]; z=(620,1140)
    L=[branch(nt(P),y,w,z,l) for P,y,w,l in ((F_,8.6,0,3.3),(F_,10.2,0,3.3),(F_,10.2,1,3.3),(F_,12,0,3.3),(S_,1.6,0,2.6),(S_,2.6,0,2.6),(P_,10,0,3.6),(P_,12,0,3.6))]; save('tex/needle',*tiles([fit(*q,512,1024) for q in L],4))
    T=parts('tree_small_02'); lf=np.concatenate([p[1][::40] for p in T if 'leaves' in p[0]]); g=np.random.default_rng(3); C=[]
    for c in lf[g.permutation(len(lf))]: # four sprays from the outside of the crown
        if len(C)<4 and all(np.linalg.norm(c-d)>1.0 for d in C) and np.linalg.norm(c-lf.mean(0))>1.15: C.append(c)
    out=[]
    for c in C:
        d=c-lf.mean(0); d/=np.linalg.norm(d); f=np.cross(d,[.2,1,.3]); f/=np.linalg.norm(f); M=np.array([np.cross(d,f),d,f]); o=M@c; out.append(fit(*shoot([p for p in T if 'leaves' in p[0]],M,(o[0]-.62,o[1]-.75,o[0]+.62,o[1]+.55),(1240,1300),lambda p,c=c,d=d:(np.linalg.norm(p-c+d*.12,axis=1)<.52),.55),1024,1024))
    save('tex/leaf',*tiles(out,2))
    I=[]
    for a,s,t in (('fir_tree_01','a',.4),('fir_tree_01','b',2),('fir_tree_01','a',3.3),('pine_tree_01','a',.4),('pine_tree_01','b',1.2),('pine_tree_01','c',.4),('fir_sapling_medium','a',.4),('fir_sapling_medium','b',2.)):
        P=parts(a,lambda n:f'_{s}_' in n); h=max(p[1][:,1].max() for p in P)+.05; w=h*.26 if 'tree' in a else h*.33; c,al,n=shoot(P,ry(t),(-w,-.05,w,h),(512,1024),None,.75); I.append((c,al,n)); print(a,s,round(h,1),round(w,2))
    save('tex/pines',*tiles(I,8))
def twigs(): # single sprays for the trees you stand next to: five of fir, three of pine, stem in the middle of the lower edge
    old=cv2.imread('tex/needle.png',-1); L=[]
    for a,B,h in (('fir_tree_01',((.18,.03,.44,.325),(.375,.255,.64,.41),(.645,.03,.95,.38),(.30,.395,.645,.785),(.625,.445,.965,.84)),old[:1024]),('pine_tree_01',((.03,.03,.225,.45),(.65,.335,.945,.53)),old[1024:,1024:])):
        q=lambda k,e,f=1:cv2.imread(f'/opt/ph/{a}_{k}.{e}',f); C=q('twig_diff','jpg'); C=cv2.resize(C,(2048,2048)).astype('f4')/255; A=cv2.resize(q('twig_alpha','png',0),(2048,2048)).astype('f4')/255; N=cv2.resize(q('twig_nor_gl','jpg'),(2048,2048)).astype('f4')/255; m=A>.5; C*=(h[...,:3][h[...,3]>128].mean(0)/255)/C[m].mean(0)
        for x0,y0,x1,y1 in B:
            z=[v[int(y0*2048):int(y1*2048),int(x0*2048):int(x1*2048)] for v in (C,A,N)]; n,l,st,_=cv2.connectedComponentsWithStats((z[1]>.35).astype('u1')); k=1+st[1:,4].argmax(); z[1]=z[1]*cv2.dilate((l==k).astype('u1'),np.ones((5,5)))
            if x0>.6 and a[0]=='p': M=cv2.getRotationMatrix2D((0,0),78,1); H_,W_=z[1].shape; M[:,2]+=[40,W_+40]; z=[cv2.warpAffine(v,M,(H_+300,W_+120)) for v in z]
            ys,xs=np.where(z[1]>.3); low=ys>ys.max()-(np.ptp(ys))*.03; mid=xs[low].mean(); hw=max(mid-xs.min(),xs.max()-mid)+3; p=400; z=[np.pad(v,((p,p),(p,p))+((0,0),)*(v.ndim-2)) for v in z]; ys0,ys1=ys.min()+p,ys.max()+p; mid+=p; k=min(506/(ys1-ys0),250/hw)
            M=np.float32([[k,0,256-mid*k],[0,k,510-ys1*k]]); w=[cv2.warpAffine(v,M,(512,512),flags=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC) for v in z]; al=np.clip(w[1],0,1); L.append((bleed(w[0],al),al,bleed(w[2],al)))
    c,al,n=L[5]; f=n[:,::-1].copy(); f[...,2]=1-f[...,2]; L.append((c[:,::-1],al[:,::-1],f)); C,A,N=tiles(L,4); q=lambda v:(np.clip(v,0,1)*255).astype('u1'); cv2.imwrite('tex/twig.png',np.dstack([q(C),q(A)])); cv2.imwrite('tex/twig_n.png',q(N))
U=lambda v:v/max(1e-9,np.linalg.norm(v))
class Mesh:
    def __init__(s): s.p=[];s.n=[];s.u=[];s.c=[];s.i=[]
    def tube(s,P,Rr,k,v0=0):
        b=len(s.p); v=v0; P=np.array(P); x=U(np.cross(P[1]-P[0],[.3,.1,1.])); 
        for j in range(len(P)):
            d=U(P[min(j+1,len(P)-1)]-P[max(j-1,0)]); x=U(x-d*x.dot(d)); y=np.cross(d,x); v+=np.linalg.norm(P[j]-P[j-1])/2.2 if j else 0
            for q in range(k+1): a=q/k*2*math.pi; o=x*math.cos(a)+y*math.sin(a); s.p.append(P[j]+o*Rr[j]); s.n.append(o); s.u.append([q/k*max(1,round(Rr[0]*4)),v]); s.c.append([1,min(1,P[j][1]/14)**2*.5,0])
        for j in range(len(P)-1):
            for q in range(k): a=b+j*(k+1)+q; s.i+=[a,a+1,a+k+1,a+1,a+k+2,a+k+1]
    def card(s,o,d,up,w,h,cen,R,bend=.18,T=(0,0,1,1)):
        x=U(np.cross(d,up)); z=np.cross(x,d); b=len(s.p)
        for v in (0,.5,1):
            for u in (-.5,.5):
                p=o+x*u*w+d*v*h-z*bend*h*(abs(u)*2*.35+v*v*.9); q=(p-cen)/R; ln=np.linalg.norm(q); s.p.append(p); s.n.append(U(q*np.array([1,.9,1])+np.array([0,.25,0])+z*.25)); s.u.append([T[0]+(u+.5)*T[2],T[1]+(1-v)*T[3]]); s.c.append([np.clip(.28+.72*ln**1.6,0,1)*np.clip(.7+.35*(p[1]-cen[1])/R[1],.5,1),min(1,p[1]/14)**2*.5,.25+.75*v])
        for v in (0,2): s.i+=[b+v,b+v+1,b+v+2,b+v+1,b+v+3,b+v+2]
    def bough(s,o,d,w,h,cen,R,T,droop,sag): # one branch: arched along its length, roof-shaped across it
        x=U(np.cross(d,[0,1.,0])); b=len(s.p); K=4
        for j in range(K+1):
            v=j/K
            for u in (-1,0,1):
                p=o+x*u*w*.5+d*v*h-np.array([0,1,0])*(droop*h*v*v+abs(u)*sag*w*(.35+.65*v)); q=(p-cen)/R; ln=np.linalg.norm(q); s.p.append(p); out=np.array([p[0]-cen[0],0,p[2]-cen[2]]); s.n.append(U(np.array([0,.95,0])+U(out+1e-6)*.55+x*u*.45)); s.u.append([T[0]+(u*.5+.5)*T[2],T[1]+(1-v)*T[3]]); s.c.append([np.clip(.34+.66*v,0,1)*np.clip(.72+.3*(p[1]-cen[1])/R[1],.55,1),min(1,p[1]/18)**2*.5,.15+.85*v])
        for j in range(K):
            for k in (0,1): a=b+j*3+k; s.i+=[a,a+1,a+3,a+1,a+4,a+3]
    def frond(s,w,g,o,d,wd,l,cen,R,droop,size,kinds): # the same bough built from real twigs, for close by
        up=np.array([0,1.,0]); x=U(np.cross(d,up)); at=lambda v:o+d*v*l-up*droop*l*v*v; w.tube([at(0),at(.5),at(.96)],[.012+.007*l,.010+.003*l,.004],3); q=[(at(.93),d,1.)]
        for v in np.arange(max(.16,.25/l),.95,size*.62/l):
            for sg in (-1,1):
                a=U(x*sg*.80+d*.62-up*.10); n=max(1,int(round(wd*.5*(1-.6*v)*min(1,.35+2.2*v)/(size*.72))))
                for j in range(n): q.append((at(v)+a*size*.70*j+g.normal(0,.03,3)-up*.05*j*j,a,.72+.28*(j+1)/n))
        for b0,a,tip in q:
            h=size*g.uniform(.85,1.25); z=U(up+g.normal(0,.34,3)); y=U(np.cross(a,z)); z=np.cross(y,a); T=int(g.choice(kinds)); b=len(s.p); out=U(np.array([b0[0],0,b0[2]])+1e-6); far=np.hypot(b0[0],b0[2])/max(R[0]*.8*max(.15,1-(b0[1]-cen[1]+R[1]*.4)/(R[1]*1.4)),.3); hue=g.uniform(.82,1.12)
            for v in (0,.55,1):
                for u in (-.5,.5):
                    s.p.append(b0+a*h*v+y*u*h-z*h*(.10*abs(u)*2+.16*v*v)); s.n.append(U(up*.55+out*.45+z*.55+y*u*.5)); s.u.append([(T%4+u+.5)*.25,(T//4+1-v)*.5]); s.c.append([np.clip((.16+.62*min(far,1.1)+.26*v)*hue*tip,.10,1),min(1,b0[1]/18)**2*.5,.3+.7*v])
            for v in (0,2): s.i+=[b+v,b+v+1,b+v+2,b+v+1,b+v+3,b+v+2]
    def prim(s,mat): return dict(mat=mat,pos=np.array(s.p),nor=np.array(s.n),uv=np.array(s.u),col=np.array(s.c),idx=np.array(s.i))
def broad(name,seed,H,spread,lean=0,cards=1000,big=1.25,far=False):
    g=np.random.default_rng(seed); w=Mesh(); f=Mesh(); tips=[]
    def grow(p,d,l,rad,dep):
        k=5 if dep<2 else 3; P=[p]; q=p.copy(); 
        for i in range(k): d=U(d+g.normal(0,.13+.05*dep,3)+np.array([0,.10 if dep else .05,0])); q=q+d*l/k; P.append(q.copy())
        end=rad*(.62 if dep else .7); Rr=np.linspace(rad,end,k+1); 
        if dep==0: Rr[0]*=1.55; Rr[1]*=1.08; P[0]=P[0]-np.array([0,.4,0])
        if not far or dep<2: w.tube(P,Rr,(9 if dep==0 else 6 if dep==1 else 4) if not far else 5)
        if dep>=2: tips.extend(P[1:])
        if dep==3: return
        nb=[4,4,3][dep]; a0=g.random()*6.3
        for i in range(nb):
            t=(i+1)/nb if dep else .55+.45*(i+1)/nb; s=P[min(k,int(round(t*k)))]; a=a0+i*2.4; side=np.array([math.cos(a),0,math.sin(a)]); an=g.uniform(.55,1.0) if dep else g.uniform(.5,.95); nd=U(d*math.cos(an)+side*math.sin(an)*spread); grow(s.copy(),nd,l*g.uniform(.62,.8),end*g.uniform(.55,.72),dep+1)
        if dep<2: grow(P[-1].copy(),d,l*.7,end*.85,dep+1)
    grow(np.zeros(3),U(np.array([lean,1,0])),H*.34,H*.030,0); tips=np.array(tips); cen=tips.mean(0)-np.array([0,.4,0]); R=np.abs(tips-cen).max(0)+1.2
    # leaves hang in clumps around the branch ends; each clump is lit as its own ball, with sky between them
    s=H/12; order=g.permutation(len(tips)); C=[]
    for i in order:
        if all(np.linalg.norm(tips[i]-c)>1.15*s for c in C): C.append(tips[i])
        if len(C)>=(64 if not far else 40): break
    C=np.array(C); per=max(3,int(cards/len(C)))
    for c in C:
        rad=np.array([1.25,.85,1.25])*s*g.uniform(.8,1.25); hue=g.uniform(.86,1.1)
        for _ in range(per):
            d=U(g.normal(0,1,3)+np.array([0,.25,0])); o=c+d*rad*g.uniform(.25,.8); up=U(g.normal(0,1,3)+np.array([0,.9,0])); k=g.uniform(.95,1.5)*s*big*(1 if not far else 1.75); b=len(f.p); q_=int(g.integers(4)); f.card(o-d*k*.3,d,up,k,k,cen,R,.18,((q_%2)*.5,(q_//2)*.5,.5,.5))
            for q in range(b,len(f.p)):
                p=f.p[q]; l=(p-c)/rad; crown=(p-cen)/R; f.n[q]=U(U(l)*.75+U(crown)*.55+np.array([0,.2,0])); in_=np.clip(np.linalg.norm(l),0,1.2)/1.2; f.c[q][0]=np.clip((.30+.70*in_)*(.72+.30*np.clip(l[1],-1,1))*(.62+.42*np.clip(np.linalg.norm(crown),0,1))*hue,.12,1)
    write(name,[w.prim('bark'),f.prim('leaf')]); a=np.array(w.p+f.p); print(name,a.min(0).round(1),a.max(0).round(1))
def conifer(name,seed,H,bare,wide,kinds,top=.0,step=.055,far=False,twig=None): # whorls of photographed boughs; dead lower trunk
    g=np.random.default_rng(seed); g2=np.random.default_rng(seed+50); w=Mesh(); f=Mesh(); ys=np.linspace(-.4,H*.985,9); P=[np.array([math.sin(y*.35+seed)*.10,y,math.cos(y*.3)*.10]) for y in ys]; w.tube(P,np.r_[H*.0215,np.linspace(H*.0165,.025,8)],9 if not far else 5); cen=np.array([0,H*(bare*.5+.3),0]); R=np.array([H*wide,H*.6,H*wide]); y=H*bare; at=lambda y:np.array([math.sin(y*.35+seed)*.10,y,math.cos(y*.3)*.10])
    while y<H*.98:
        t=(y/H-bare)/(1-bare); L=H*wide*min(1,.62+1.6*t)*max(.0,1-t)**(.72 if top==0 else top)+.45; k=max(3,int(round((8 if not far else 5)*(1-.45*t)))); a0=g.random()*6.3
        for i in range(k):
            a=a0+i/k*6.283+g.normal(0,.22); rise=-.12-.30*(1-t)+.95*t**2+g.normal(0,.07); d=U(np.array([math.cos(a),rise,math.sin(a)])); l=L*g.uniform(.78,1.14); q=int(g.choice(kinds)); T=((q%4)*.25+.004,(q//4)*.5,.242,.5); o=at(y+g.normal(0,H*step*.25)); f.frond(w,g2,o,d,l*.66,l,cen,R,.16*(1-t),*twig) if twig else f.bough(o,d,l*.66,l,cen,R,T,.16*(1-t),.14)
        y+=H*step*(1-.45*t)*(1 if not far else 1.7)
    if twig: [f.frond(w,g2,at(H*.90),U(np.array([math.cos(a)*.25,1,math.sin(a)*.25])),.5,H*.075,cen,R,0,*twig) for a in (0,2.1,4.2)]; write(name,[w.prim('bark'),f.prim('twig')]); print(name,len(f.i)//3,len(w.i)//3); return
    q=int(kinds[0]); f.card(at(H*.93),np.array([0,1.,0]),np.array([1.,0,0]),H*.055,H*.085,cen,R,0,((q%4)*.25,(q//4)*.5,.25,.5)); f.card(at(H*.93),np.array([0,1.,0]),np.array([0.,0,1]),H*.055,H*.085,cen,R,0,((q%4)*.25,(q//4)*.5,.25,.5))
    write(name,[w.prim('bark'),f.prim('needle')]); print(name,len(f.i)//3)
def shrub(name,seed):
    g=np.random.default_rng(seed); w=Mesh(); f=Mesh(); cen=np.array([0,.35,0]); R=np.array([1.2,.8,1.2])
    for i in range(7):
        a=i*2.4; r_=g.uniform(.1,.75); c=np.array([math.cos(a)*r_,g.uniform(.35,.85)*(1.1-r_*.5),math.sin(a)*r_]); w.tube([np.zeros(3)-[0,.1,0],c*.5,c],[.04,.03,.015],4); rad=np.array([.5,.4,.5])*g.uniform(.8,1.2)
        for _ in range(12):
            d=U(g.normal(0,1,3)+np.array([0,.4,0])); o=c+d*rad*g.uniform(.2,.7); k=g.uniform(.5,.8); b=len(f.p); f.card(o-d*k*.3,d,U(g.normal(0,1,3)+np.array([0,.9,0])),k,k,cen,R,.18,((_%2)*.5,(_//2%2)*.5,.5,.5))
            for q in range(b,len(f.p)): l=(f.p[q]-c)/rad; f.n[q]=U(U(l)+np.array([0,.5,0])); f.c[q][0]=np.clip(.42+.5*np.linalg.norm(l)*.7+.25*l[1],.25,1); f.c[q][1]*=.2
    write(name,[w.prim('bark'),f.prim('leaf')])
def near(): conifer('firn',2,18,.24,.17,[0,1,2,3],twig=(.62,[0,2,3,3,4])); conifer('fir2n',7,9.5,.05,.25,[4,5,2,3],.9,.05,twig=(.50,[0,2,3,4])); conifer('pinen',5,18.5,.30,.19,[6,7],.45,.062,twig=(.60,[5,6,7]))
if 'near' in sys.argv: twigs(); near(); sys.exit()
if 'pics' in sys.argv or len(sys.argv)<2: pictures()
broad('oak',11,11.5,1.15,cards=900); broad('oakf',11,11.5,1.15,cards=230,far=True); broad('cotton',23,14.5,.8,.05,1000); broad('cottonf',23,14.5,.8,.05,260,True); broad('elm',5,9.5,1.0,-.06,760); broad('elmf',5,9.5,1.0,-.06,200,True)
conifer('fir',2,18,.24,.17,[0,1,2,3]); conifer('fir2',7,9.5,.05,.25,[4,5,2,3],.9,.05); conifer('pine',5,18.5,.30,.19,[6,7],.45,.062)
shrub('bush',3)
twigs(); near()
