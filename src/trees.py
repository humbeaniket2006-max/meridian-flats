"""Leaf, needle and bark pictures plus branching tree meshes. Everything is generated here."""
import numpy as np, cv2, math
try: import cairo
except ImportError: import cairocffi as cairo
import sys; sys.path.insert(0,'src'); from glb import write
T='tex/'; r=np.random.default_rng(4)
def surf(n): s=cairo.ImageSurface(cairo.FORMAT_ARGB32,n,n); return s,cairo.Context(s)
def arr(s,n): a=np.frombuffer(bytes(s.get_data()),'u1').reshape(n,n,4).astype(float); al=a[...,3:]/255; return np.dstack([a[...,:3]/np.maximum(al,1e-3),a[...,3]])
def bleed(rgb,a): # colour behind the cut-out, so mipmaps do not fringe
    m=(a>60).astype('u1'); f=rgb.astype('f4')*m[...,None]; w=m.astype('f4'); out=f.copy(); 
    for s in (3,9,27,81,243): b=cv2.blur(f,(s,s)); bw=cv2.blur(w,(s,s)); k=(out.sum(2)==0)&(bw>1e-4); out[k]=(b/np.maximum(bw,1e-5)[...,None])[k]
    return out
def leaves(n=1024):
    A,a=surf(n); N,b=surf(n); L=[]
    def twig(x,y,an,l,d):
        k=int(l/9); 
        for i in range(k):
            t=i/k; an+=r.normal(0,.05); x2=x+math.cos(an)*9; y2=y+math.sin(an)*9
            for c in (a,b): c.set_source_rgb(*((.27,.21,.15) if c is a else (.5,.5,1))); c.set_line_width(max(1.5,(4.5-d*1.3)*(1-t))); c.move_to(x,y); c.line_to(x2,y2); c.stroke()
            x,y=x2,y2
            if d<2 and i>2 and r.random()<.085: twig(x,y,an+r.choice([-1,1])*r.uniform(.45,1.05),l*(1-t)*.75+40,d+1)
            if t>.12 or d:
                for s in (-1,1):
                    if r.random()<.8: L.append((x,y,an+s*r.uniform(.5,1.3),r.uniform(38,66)*(1-.25*t),r.random()))
    for q in (-2.35,-1.95,-1.57,-1.15,-.8): twig(n/2+r.normal(0,8),n-14,q+r.normal(0,.06),n*(.78 if abs(q+1.57)<.5 else .6),0)
    r.shuffle(L); L.sort(key=lambda q:q[4])
    for x,y,an,l,z in L:
        w=l*r.uniform(.27,.36); h=r.random(); base=np.array([.20,.31,.09])*(1-h)+np.array([.37,.44,.13])*h; base=base*(.42+.68*z)*r.uniform(.85,1.12); tilt=np.array([r.normal(0,.38),r.normal(0,.38)])
        for c in (a,b): c.save(); c.translate(x,y); c.rotate(an)
        for side in (-1,1):
            col=np.clip(base*(1.13 if side>0 else .87),0,1); nx,ny=tilt+np.array([-math.sin(an),math.cos(an)])*side*.22; nz=math.sqrt(max(.05,1-min(.94,nx*nx+ny*ny)))
            for c,k in((a,col),(b,(nx*.5+.5,-ny*.5+.5,nz*.5+.5))):
                c.set_source_rgb(*k[:3]); c.move_to(0,0); c.curve_to(l*.25,side*w,l*.65,side*w*.95,l,0); c.line_to(0,0); c.fill_preserve(); c.set_line_width(.8); c.stroke()
        a.set_source_rgba(.50,.56,.30,.6); a.set_line_width(1.1); a.move_to(0,0); a.line_to(l*.94,0); a.stroke()
        for c in (a,b): c.restore()
    p=arr(A,n); q=arr(N,n); return p,q
def needles(n=1024):
    A,a=surf(n); N,b=surf(n)
    def tw(x,y,an,l,d):
        k=int(l/5)
        for i in range(k):
            t=i/k; an+=r.normal(0,.02); x2=x+math.cos(an)*5; y2=y+math.sin(an)*5
            for s in (-1,1,-1,1):
                q=an+s*r.uniform(.35,1.0); L=r.uniform(26,46)*(1-.3*t); g=r.random(); c=np.array([.13,.24,.10])*(.55+.7*g)+np.array([.02,.05,.05])*r.random(); a.set_source_rgb(*c); a.set_line_width(2.1); a.move_to(x,y); a.line_to(x+math.cos(q)*L,y+math.sin(q)*L); a.stroke()
                b.set_source_rgb(.5+r.normal(0,.13),.5+r.normal(0,.13),.9); b.set_line_width(2.1); b.move_to(x,y); b.line_to(x+math.cos(q)*L,y+math.sin(q)*L); b.stroke()
            a.set_source_rgb(.22,.16,.1); a.set_line_width(3*(1-t)+1); a.move_to(x,y); a.line_to(x2,y2); a.stroke(); x,y=x2,y2
            if d<2 and i>6 and i%(9 if d==0 else 11)==0:
                for s in (-1,1): tw(x,y,an+s*r.uniform(.6,.85),(l*(1-t)*.55+50)*(1 if d==0 else .6),d+1)
    tw(n/2,n-8,-math.pi/2,n*.9,0); return arr(A,n),arr(N,n)
for nm,(p,q) in (('leaf',leaves()),('needle',needles())):
    cv2.imwrite(T+nm+'.png',np.dstack([np.clip(bleed(p[...,:3],p[...,3]),0,255),p[...,3]]).astype('u1')); f=bleed(q[...,:3],q[...,3]); cv2.imwrite(T+nm+'_n.png',np.clip(f,0,255).astype('u1'))
# bark: vertical plates split by dark furrows, with a matching normal map
n=1024; yy,xx=np.mgrid[0:n,0:n]/n; F=np.zeros((n,n))
def tn(fx,fy,s): q=np.random.default_rng(s).random((fy,fx)); q=np.tile(q,(3,3)); return cv2.resize(q.astype('f4'),(3*n,3*n),interpolation=cv2.INTER_CUBIC)[n:2*n,n:2*n]
g=np.random.default_rng(8); gx_,gy_=14,5; J=g.random((gy_,gx_,2)); d1=np.full((n,n),9.); d2=d1.copy(); u_=xx*gx_+(tn(5,7,1)-.5)*.9+(tn(26,14,2)-.5)*.35; v_=yy*gy_+(tn(12,5,3)-.5)*.8
ci=np.floor(u_).astype(int); cj=np.floor(v_).astype(int)
for a in (-1,0,1):
    for b in (-1,0,1):
        q=J[(cj+b)%gy_,(ci+a)%gx_]; d=np.hypot(ci+a+q[...,0]-u_,(cj+b+q[...,1]-v_)*1.1); d2=np.where(d<d1,d1,np.minimum(d2,d)); d1=np.minimum(d,d1)
ht=np.clip((d2-d1)*2.6,0,1)**.6*(.72+.28*tn(120,26,4))+.10*tn(256,64,5); ht=cv2.GaussianBlur(ht.astype('f4'),(0,0),1.3)
c=np.array([66,82,98])[None,None]*(.35+.85*ht[...,None])*(.85+.3*tn(5,5,6)[...,None]); cv2.imwrite(T+'bark.jpg',np.clip(c,0,255).astype('u1'),[1,92]); gx=np.roll(ht,-1,1)-np.roll(ht,1,1); gy=np.roll(ht,-1,0)-np.roll(ht,1,0); m=np.dstack([-gx*7,gy*7,np.ones_like(gx)]); m/=np.linalg.norm(m,axis=2,keepdims=True); cv2.imwrite(T+'bark_n.jpg',((m*.5+.5)*255)[...,::-1].astype('u1'),[1,92])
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
    def card(s,o,d,up,w,h,cen,R,bend=.18):
        x=U(np.cross(d,up)); z=np.cross(x,d); b=len(s.p)
        for v in (0,.5,1):
            for u in (-.5,.5):
                p=o+x*u*w+d*v*h-z*bend*h*(abs(u)*2*.35+v*v*.9); q=(p-cen)/R; ln=np.linalg.norm(q); s.p.append(p); s.n.append(U(q*np.array([1,.9,1])+np.array([0,.25,0])+z*.25)); s.u.append([u+.5,1-v]); s.c.append([np.clip(.28+.72*ln**1.6,0,1)*np.clip(.7+.35*(p[1]-cen[1])/R[1],.5,1),min(1,p[1]/14)**2*.5,.25+.75*v])
        for v in (0,2): s.i+=[b+v,b+v+1,b+v+2,b+v+1,b+v+3,b+v+2]
    def prim(s,mat): return dict(mat=mat,pos=np.array(s.p),nor=np.array(s.n),uv=np.array(s.u),col=np.array(s.c),idx=np.array(s.i))
def broad(name,seed,H,spread,lean=0,cards=1000,far=False):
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
            d=U(g.normal(0,1,3)+np.array([0,.25,0])); o=c+d*rad*g.uniform(.25,.8); up=U(g.normal(0,1,3)+np.array([0,.9,0])); k=g.uniform(.95,1.5)*s*(1 if not far else 1.75); b=len(f.p); f.card(o-d*k*.3,d,up,k,k,cen,R)
            for q in range(b,len(f.p)):
                p=f.p[q]; l=(p-c)/rad; crown=(p-cen)/R; f.n[q]=U(U(l)*.75+U(crown)*.55+np.array([0,.2,0])); in_=np.clip(np.linalg.norm(l),0,1.2)/1.2; f.c[q][0]=np.clip((.30+.70*in_)*(.72+.30*np.clip(l[1],-1,1))*(.62+.42*np.clip(np.linalg.norm(crown),0,1))*hue,.12,1)
    write(name,[w.prim('bark'),f.prim('leaf')]); a=np.array(w.p+f.p); print(name,a.min(0).round(1),a.max(0).round(1))
def pine(name,seed,H,far=False):
    g=np.random.default_rng(seed); w=Mesh(); f=Mesh(); ys=np.linspace(-.4,H,8); P=[np.array([math.sin(y*.5+seed)*.06,y,math.cos(y*.4)*.06]) for y in ys]; w.tube(P,np.linspace(H*.022,.03,8),8 if not far else 5); y=H*.14; cen=np.array([0,H*.35,0]); R=np.array([H*.24,H*.7,H*.24])
    while y<H*.985:
        t=(y-H*.14)/(H*.85); L=(H*.235*(1-t)**.85+.35)*g.uniform(.85,1.1); k=max(4,int((9 if not far else 5)*(1-t*.55))); a0=g.random()*6.3
        for i in range(k):
            a=a0+i/k*6.283+g.normal(0,.15); dr=-.18-.25*(1-t)+t*.75+g.normal(0,.08); d=U(np.array([math.cos(a),dr,math.sin(a)])); l=L*g.uniform(.8,1.12); f.card(np.array([0,y+g.normal(0,.1),0])+d*.05,d,U(np.array([g.normal(0,.35),1,g.normal(0,.35)])),l*(.75 if not far else 1.1),l,cen,R,.12)
        y+=(H*.036*(1-t*.45)+.05)*(1 if not far else 1.9)
    write(name,[w.prim('bark'),f.prim('needle')])
broad('oak',11,11.5,1.15); broad('oakf',11,11.5,1.15,cards=230,far=True); broad('cotton',23,14.5,.8,.05,1150); broad('cottonf',23,14.5,.8,.05,260,True); broad('elm',5,9.5,1.0,-.06,850); broad('elmf',5,9.5,1.0,-.06,200,True)
pine('fir',2,15); pine('firf',2,15,True); pine('fir2',7,11.5); pine('fir2f',7,11.5,True)

def shrub(name,seed):
    g=np.random.default_rng(seed); w=Mesh(); f=Mesh(); cen=np.array([0,.35,0]); R=np.array([1.2,.8,1.2])
    for i in range(7):
        a=i*2.4; r_=g.uniform(.1,.75); c=np.array([math.cos(a)*r_,g.uniform(.35,.85)*(1.1-r_*.5),math.sin(a)*r_]); w.tube([np.zeros(3)-[0,.1,0],c*.5,c],[.04,.03,.015],4); rad=np.array([.5,.4,.5])*g.uniform(.8,1.2)
        for _ in range(12):
            d=U(g.normal(0,1,3)+np.array([0,.4,0])); o=c+d*rad*g.uniform(.2,.7); k=g.uniform(.5,.8); b=len(f.p); f.card(o-d*k*.3,d,U(g.normal(0,1,3)+np.array([0,.9,0])),k,k,cen,R)
            for q in range(b,len(f.p)): l=(f.p[q]-c)/rad; f.n[q]=U(U(l)+np.array([0,.5,0])); f.c[q][0]=np.clip(.42+.5*np.linalg.norm(l)*.7+.25*l[1],.25,1); f.c[q][1]*=.2
    write(name,[w.prim('bark'),f.prim('leaf')])
shrub('bush',3)
