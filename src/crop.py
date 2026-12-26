"""Wheat pictures: standing stalks, the field seen from above, and straw. Drawn from scratch."""
import numpy as np, cv2, math
try: import cairo
except ImportError: import cairocffi as cairo
r=np.random.default_rng(12)
def surf(w,h): s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h); return s,cairo.Context(s)
def arr(s,w,h): a=np.frombuffer(bytes(s.get_data()),'u1').reshape(h,s.get_stride()//4,4)[:,:w].astype('f4'); al=a[...,3:]/255; return np.dstack([a[...,:3]/np.maximum(al,1e-3),a[...,3]])
def bleed(p):
    f=p[...,:3]*(p[...,3:]>60); w=(p[...,3]>60).astype('f4'); out=f.copy()
    for k in (3,9,27,81,243): b=cv2.blur(f,(k,k)); bw=cv2.blur(w,(k,k)); z=(out.sum(2)==0)&(bw>1e-4); out[z]=(b/np.maximum(bw,1e-5)[...,None])[z]
    return np.dstack([np.clip(out,0,255),p[...,3]]).astype('u1')
def ear(c,x,y,an,l,k,awn=1.0):
    n=9
    for i in range(n):
        t=i/n; px,py=x+math.cos(an)*l*t,y+math.sin(an)*l*t; w=l*.105*(1-.45*t)
        for sd in (-1,1):
            q=k*r.uniform(.82,1.12); c.save(); c.translate(px+math.cos(an+1.57)*sd*w*.55,py+math.sin(an+1.57)*sd*w*.55); c.rotate(an+sd*.38); c.scale(l*.095,w*.62); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(min(1,.90*q),.72*q,.36*q); c.fill()
            if awn: a2=an+sd*r.uniform(.12,.34); c.set_source_rgba(min(1,.95*q),.80*q,.46*q,.95); c.set_line_width(1.5); c.move_to(px,py); c.line_to(px+math.cos(a2)*l*.75*awn,py+math.sin(a2)*l*.75*awn); c.stroke()
W,H=1024,512; s,c=surf(W,H); st=sorted([(r.random(),r.uniform(12,W-12)) for _ in range(64)])
for z,x in st:
    k=.55+.5*z; top=r.uniform(.10,.27)*H; bend=r.normal(0,26); P=[(x+bend*(t**2.2)+r.normal(0,.6),H-t*(H-top)) for t in np.linspace(0,1,12)]
    for (a,b),(a2,b2),t in zip(P,P[1:],np.linspace(0,1,11)): g=k*(.55+.5*t); c.set_source_rgb(.82*g,(.66+.04*(1-t))*g,.33*g); c.set_line_width(4.2-1.4*t); c.move_to(a,b); c.line_to(a2,b2); c.stroke()
    for _ in range(3):
        i=r.integers(2,8); a,b=P[i]; sd=r.choice([-1,1]); l=r.uniform(50,105); g=k*r.uniform(.6,.95); c.set_source_rgb(.76*g,.64*g,.32*g); c.move_to(a,b); c.curve_to(a+sd*l*.3,b-l*.55,a+sd*l*.75,b-l*.5,a+sd*l,b+r.uniform(-10,45)); c.curve_to(a+sd*l*.7,b-l*.4,a+sd*l*.3,b-l*.42,a,b+7); c.fill()
    a,b=P[-1]; an=math.atan2(P[-1][1]-P[-3][1],P[-1][0]-P[-3][0])+r.normal(0,.25); ear(c,a,b,an,r.uniform(50,68),k)
cv2.imwrite('tex/wheat.png',bleed(arr(s,W,H)))
def tile(n,count,draw,bg):
    s,c=surf(n,n); c.set_source_rgb(*bg); c.paint()
    for i in range(count):
        x,y=r.uniform(0,n,2); z=i/count
        for ox in (-n,0,n):
            for oy in (-n,0,n):
                if -90<x+ox<n+90 and -90<y+oy<n+90: st_=r.bit_generator.state; draw(c,x+ox,y+oy,z); last=r.bit_generator.state; r.bit_generator.state=st_
        r.bit_generator.state=last
    return arr(s,n,n)[...,:3]
def top(c,x,y,z): ear(c,x,y,r.uniform(0,6.28) if r.random()<.35 else r.normal(-1.2,.5),r.uniform(26,36),.42+.62*z,.8)
cv2.imwrite('tex/canopy.jpg',tile(1024,5200,top,(.20,.14,.06)).astype('u1'),[1,90])
def straw(c,x,y,z): a=r.uniform(0,6.28); l=r.uniform(24,80); q=(.45+.62*z)*r.uniform(.85,1.12); c.set_source_rgb(min(1,.90*q),.74*q,.42*q); c.set_line_width(r.uniform(2,4.2)); c.move_to(x,y); b=r.normal(0,.25); c.curve_to(x+math.cos(a)*l*.3,y+math.sin(a)*l*.3,x+math.cos(a+b)*l*.6,y+math.sin(a+b)*l*.6,x+math.cos(a+b*1.6)*l,y+math.sin(a+b*1.6)*l); c.stroke()
t=tile(1024,6500,straw,(.24,.17,.08)); cv2.imwrite('tex/straw.jpg',t.astype('u1'),[1,90]); g=cv2.GaussianBlur(cv2.cvtColor(t.astype('u1'),cv2.COLOR_BGR2GRAY).astype('f4')/255,(0,0),1.0); m=np.dstack([-(np.roll(g,-1,1)-np.roll(g,1,1))*3.2,(np.roll(g,-1,0)-np.roll(g,1,0))*3.2,np.ones_like(g)]); m/=np.linalg.norm(m,axis=2,keepdims=True); cv2.imwrite('tex/straw_n.jpg',((m*.5+.5)*255)[...,::-1].astype('u1'),[1,90])
s,c=surf(512,256)
for i in range(620):
    z=i/620; x=r.normal(256,105); mx=max(8,205*math.exp(-((x-256)/150)**2)); y=256-r.uniform(0,mx); a=r.normal(0,.6)+(3.14 if r.random()<.5 else 0); l=r.uniform(24,84); q=(.5+.55*z)*r.uniform(.85,1.1); c.set_source_rgb(min(1,.92*q),.76*q,.43*q); c.set_line_width(r.uniform(2.2,4)); c.move_to(x,y); c.curve_to(x+math.cos(a)*l*.4,y+math.sin(a)*l*.4-8,x+math.cos(a)*l*.7,y+math.sin(a)*l*.6-6,x+math.cos(a)*l,y+math.sin(a)*l*.7); c.stroke()
cv2.imwrite('tex/clump.png',bleed(arr(s,512,256)))
