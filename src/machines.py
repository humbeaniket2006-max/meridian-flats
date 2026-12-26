"""Tractor, harvester, header, grain trailer and farm tyres. Original designs in our own red-orange and cream. Run: python3 src/machines.py"""
import re
L=open('/home/claude/game/build/hard.py').read().split('\n'); h=next(k for k,l in enumerate(L) if k>L.index("    if ao:") and re.match(r"^\S",l))
exec('\n'.join(L[:h]).replace("'build/","'src/npz/").replace('"build/','"src/npz/').replace('1-.8*h/28','1-.62*h/28').replace("name in ('combine','tractor','atv')","False"))
pi=math.pi; q=pi/2; RED,CRM,CH,BLK,DK,GR,STL='b23a1c','e6dcc3','2b2d2f','141516','1d1f21','8d9194','b9bdc0'
def loft(S,mat,col,n=32,cap=True): # rounded-box rings along Z: (z, centre y, half width, half height, squareness, narrowing at the top)
    bm=bmesh.new(); R=[]
    for z,cy,hw,hh,p,t in S:
        r=[]
        for i in range(n):
            a=2*pi*(i+.5)/n; c,s=math.cos(a),math.sin(a); x=abs(c)**(2/p)*(1 if c>0 else -1); y=abs(s)**(2/p)*(1 if s>0 else -1); r.append(bm.verts.new((x*hw*(1-t*(y+1)/2),cy+y*hh,z)))
        R.append(r)
    for a,b in zip(R,R[1:]):
        for i in range(n): bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
    if cap: bm.faces.new(R[0]); bm.faces.new(R[-1])
    return add(bm,mat,col,smooth=True)
def pipe(P,r,mat='metal',col=STL,seg=12):
    for a,b in zip(P,P[1:]): tube(a,b,r,mat=mat,col=col,seg=seg)
def glass(P): quad(P,'glass','9fb0b4')
def arc(x,y,z,r,a0,a1,w,th,mat,col,n=16,lip=.05): # curved fender
    p=[(z+(r+k)*math.cos(a),y+(r+k)*math.sin(a)) for k,A in ((0,1),(th,-1)) for a in [a0+(a1-a0)*i/n for i in range(n+1)][::A]]; prism(p,w,mat,col,x=x)
    for s in (-1,1): p=[(z+(r+k)*math.cos(a),y+(r+k)*math.sin(a)) for k,A in ((-lip,1),(th,-1)) for a in [a0+(a1-a0)*i/n for i in range(n+1)][::A]]; prism(p,.018,mat,col,x=x+s*w/2)
def agtyre(name,R,w,rim,lug,dish):
    f=R*.60
    lathe([(f,-w*.42),(R*.68,-w*.50),(R*.80,-w*.53),(R*.89,-w*.48),(R*.93,-w*.38),(R*.94,-w*.15),(R*.945,0),(R*.94,w*.15),(R*.93,w*.38),(R*.89,w*.48),(R*.80,w*.53),(R*.68,w*.50),(f,w*.42),(f,-w*.42)],'tyre','1c1b1a',60,T(rz=q))
    for i in range(lug): # chevron bars, two halves meeting off-centre
        for s in (1,-1):
            a=2*pi*(i+(.5 if s>0 else 0))/lug
            bm=bmesh.new(); rows=[]
            for k in range(5): # one curved bar from the centre line to the shoulder
                u=k/4; aa=a+u*.40+u*u*.05; x=s*w*(-.03+.52*u); r1=R*(1.0 if k<4 else .955); r0=R*(.925 if k<4 else .86); wd=(.030+.012*u)*R/r1; rows.append([bm.verts.new((x,rr*math.cos(aa+t),rr*math.sin(aa+t))) for rr,t in ((r0,-wd*1.35),(r1,-wd),(r1,wd),(r0,wd*1.35))])
            for A,B in zip(rows,rows[1:]): [bm.faces.new((A[q1],A[q1+1],B[q1+1],B[q1])) for q1 in range(3)]
            bm.faces.new(rows[0]); bm.faces.new(rows[-1]); add(bm,'tyre','282624')
    lathe([(f*1.02,w*.44),(f*.97,w*.42),(f*.95,w*.2),(f*.90,dish),(f*.62,dish-.02),(f*.52,dish+.05),(f*.30,dish+.07),(.001,dish+.07)],'paint',rim,56,T(rz=-q)); lathe([(f*1.02,w*.44),(f*.97,w*.42),(f*.94,-w*.1),(.001,-w*.1)],'paint',rim,40,T(rz=q))
    for i in range(8): a=2*pi*i/8; tube((dish+.05,f*.42*math.cos(a),f*.42*math.sin(a)),(dish+.095,f*.42*math.cos(a),f*.42*math.sin(a)),.022,mat='metal',col='6e7174',seg=6)
    for i in range(6): a=2*pi*(i+.5)/6; tube((dish-.03,f*.77*math.cos(a),f*.77*math.sin(a)),(dish+.006,f*.77*math.cos(a),f*.77*math.sin(a)),f*.085,mat='paint',col='17181a',seg=14)
    tube((dish+.05,0,0),(dish+.15,0,0),f*.2,f*.17,'metal','85888b',20); save(name,9,gao=False,aod=.16)
agtyre('agrear',.86,.50,CRM,22,.06); agtyre('agfront',.58,.36,CRM,18,.05); agtyre('agbig',.95,.66,CRM,22,.10); agtyre('agsmall',.52,.34,CRM,16,.05)
# ---------------- tractor: front axle z 1.45, rear axle z -.85, wheels are separate
loft([(.42,1.46,.40,.36,5,.10),(.60,1.47,.43,.385,5,.12),(1.2,1.455,.425,.375,5,.14),(1.75,1.43,.405,.355,4.6,.15),(2.02,1.40,.38,.33,4,.16),(2.12,1.385,.345,.30,3.4,.16),(2.165,1.375,.29,.245,3,.16)],'car',RED,40)
box(.60,.50,.05,0,1.33,2.14,'paint',BLK,.03); [box(.54,.012,.03,0,1.13+i*.045,2.168,'metal','55585b',.004) for i in range(10)]; box(.10,.52,.035,0,1.34,2.172,'metal',CRM,.012)
for s in (1,-1):
    box(.012,.17,1.15,s*.432,1.36,1.15,'paint',BLK,.004); [box(.014,.10,.016,s*.437,1.36,.65+i*.07,'metal','4a4d50') for i in range(15)]; box(.010,.05,1.42,s*.424,1.56,1.15,'car',CRM,.003)
    box(.17,.10,.03,s*.24,1.57,2.13,'paint',BLK,.02); tube((s*.29,1.57,2.12),(s*.29,1.57,2.155),.042,mat='lamp',col='f3eee0',seg=18); tube((s*.19,1.57,2.12),(s*.19,1.57,2.158),.042,mat='lamp',col='f3eee0',seg=18)
    box(.16,.42,.55,s*.46,.86,.42,'paint',DK,.04)
loft([(-1.35,.86,.30,.34,6,0),(-.3,.88,.30,.34,6,0),(.4,.92,.24,.30,6,0),(1.7,.98,.21,.24,6,0),(2.0,1.0,.24,.22,6,0)],'paint',CH,24)
box(.62,.36,.34,0,.92,2.24,'paint',DK,.05); [box(.052,.40,.36,-.28+i*.07,.92,2.30,'paint',CH if i%2 else DK,.014) for i in range(9)]; tube((-.2,1.17,2.4),(.2,1.17,2.4),.018,col='3a3c3e')
box(1.18,.13,.17,0,.60,1.45,'paint',CH,.03); [tube((s*.50,.50,1.45),(s*.50,.76,1.45),.055,mat='paint',col=CH,seg=12) for s in (1,-1)]; [tube((s*.12,.66,1.36),(s*.46,.62,1.33),.026,col='c9ccce') for s in (1,-1)]; tube((-.72,.58,1.45),(.72,.58,1.45),.07,mat='paint',col=CH,seg=14)
tube((-1.0,.86,-.85),(1.0,.86,-.85),.13,mat='paint',col=CH,seg=18); [lathe([(.001,-.1),(.24,-.1),(.26,0),(.2,.12),(.001,.12)],'paint',CH,24,T(s*.42,.86,-.85,rz=q)) for s in (1,-1)]
# exhaust and air intake
tube((.47,1.55,.62),(.47,1.66,.62),.05,mat='metal',col='4b4d4f',seg=16); tube((.47,1.66,.62),(.47,2.42,.62),.062,mat='metal',col='77797b',seg=18); tube((.47,2.42,.62),(.47,2.72,.62),.034,mat='metal',col='4b4d4f',seg=14); tube((.47,2.72,.62),(.47,2.80,.56),.034,mat='metal',col='4b4d4f',seg=14); [box(.13,.02,.015,.47,1.78+i*.08,.685,'metal','55585a') for i in range(8)]
# cab
box(1.42,.07,1.52,0,1.22,-.36,'paint',DK,.02); loft([(-1.12,1.36,.70,.16,8,.02),(.36,1.36,.70,.16,8,.02)],'car',RED,28)
F=[(.70,1.50,.36),(.66,2.60,.20)]; B_=[(.70,1.50,-1.12),(.64,2.60,-1.06)]; Mi=[(.72,1.50,-.50),(.67,2.60,-.48)]
for s in (1,-1):
    m=lambda p:(p[0]*s,p[1],p[2])
    tube(m(F[0]),m(F[1]),.032,.028,'paint',BLK,10); tube(m(B_[0]),m(B_[1]),.045,.04,'paint',BLK,10); tube(m(Mi[0]),m(Mi[1]),.028,mat='paint',col=BLK,seg=8); glass([m(F[0]),m(Mi[0]),m(Mi[1]),m(F[1])]); glass([m(Mi[0]),m(B_[0]),m(B_[1]),m(Mi[1])])
    tube((s*.76,2.0,-.42),(s*.76,1.78,-.42),.012,col=BLK); pipe([(s*.70,2.25,.30),(s*.98,2.32,.42)],.014,'paint',BLK,8); box(.05,.30,.19,s*1.02,2.20,.43,'paint',BLK,.03); box(.012,.25,.15,s*1.02,2.20,.40,'metal','c9d2d6',.01)
    arc(s*.99,.86,-.85,.98,.42,2.75,.50,.035,'car',RED,22); box(.10,.12,.03,s*1.12,1.62,-1.62,'paint','8c1712',.012); box(.06,.05,.03,s*1.12,1.52,-1.66,'paint','c2661a',.01); box(.40,.03,.20,s*.90,.62,.18,'paint',CH,.01); box(.40,.03,.20,s*.86,.92,.12,'paint',CH,.01); [tube((s*x,.62,.10),(s*x,1.2,.06),.014,mat='paint',col=CH) for x in (.74,1.06)]; tube((s*.76,1.45,.32),(s*.74,2.15,.26),.013,col=CRM)
glass([(.70,1.50,.36),(-.70,1.50,.36),(-.66,2.60,.20),(.66,2.60,.20)]); glass([(.70,1.50,-1.12),(-.70,1.50,-1.12),(-.64,2.60,-1.06),(.64,2.60,-1.06)])
loft([(-1.24,2.69,.60,.05,6,.05),(-1.18,2.70,.74,.09,6,.08),(-.4,2.715,.77,.10,6,.10),(.28,2.70,.75,.09,6,.10),(.38,2.69,.62,.055,6,.05)],'car',CRM,36); box(1.36,.05,1.40,0,2.61,-.42,'paint',DK,.02)
for s in (1,-1):
    for z,r in ((.39,0),(-1.24,pi)): box(.17,.10,.05,s*.50,2.68,z,'paint',BLK,.02); tube((s*.50,2.68,z),(s*.50,2.68,z+(.032 if z>0 else -.032)),.038,mat='lamp',col='f3eee0',seg=16)
tube((-.58,2.79,-1.0),(-.58,2.84,-1.0),.045,mat='paint',col=BLK,seg=14); lathe([(.05,0),(.052,.09),(.035,.12),(.001,.125)],'paint','e07a12',18,T(-.58,2.84,-1.0))
box(.46,.11,.46,0,1.56,-.62,'paint','2a2624',.05); box(.46,.62,.11,0,1.92,-.86,'paint','2a2624',.05,rx=-.10); [box(.07,.05,.34,s*.27,1.76,-.62,'paint','2a2624',.02) for s in (1,-1)]; tube((0,1.35,.10),(0,1.92,-.10),.035,mat='paint',col=BLK); bm=bmesh.new(); 
for i in range(20): a,b=2*pi*i/20,2*pi*(i+1)/20; f=lambda t:(.19*math.cos(t),1.94+.19*math.sin(t)*.42,-.11+.19*math.sin(t)*-.9); tube(f(a),f(b),.014,mat='paint',col=BLK,seg=6)
box(.62,.20,.16,0,1.70,.22,'paint',DK,.04)
# hitch, arms, triangle sign
box(.10,.06,.70,0,.50,-1.55,'paint',CH,.015); tube((0,.44,-1.86),(0,.60,-1.86),.022,col=STL); 
for s in (1,-1): pipe([(s*.26,.62,-1.05),(s*.36,.55,-1.72)],.032,'paint',CH); pipe([(s*.30,1.18,-1.18),(s*.34,.60,-1.55)],.016,'metal',STL); pipe([(s*.18,1.15,-1.12),(s*.34,1.22,-1.36)],.04,'paint',CH)
prism([(-.17,0),(.17,0),(0,.29)],.012,'paint','d2571a',axis='z',x=0,y=1.36,z=-1.32); prism([(-.10,.045),(.10,.045),(0,.215)],.014,'paint','b32014',axis='z',x=0,y=1.36,z=-1.322)
save('tractor',.32,aod=.8)
# ---------------- harvester body: front axle z .55, rear axle z -2.55
loft([(-3.55,2.35,1.05,.42,7,.05),(-3.45,2.45,1.32,.70,8,.05),(-3.0,2.55,1.40,.92,9,.05),(-1.2,2.60,1.42,.98,10,.04),(.7,2.60,1.42,.98,10,.04),(.95,2.60,1.38,.94,10,.04)],'car',RED,44)
loft([(-2.6,1.45,.95,.42,8,0),(.9,1.35,.95,.42,8,0)],'paint',CH,28); box(.70,.20,5.2,0,1.12,-1.0,'paint',CH,.04)
for s in (1,-1):
    box(.014,.05,4.1,s*1.415,2.95,-1.15,'car',CRM,.004); [box(.012,1.25,.018,s*1.418,2.45,z,'paint','1a0f0b') for z in (-2.7,-1.25,.25)]; box(.016,.62,1.05,s*1.42,2.35,-2.0,'paint',BLK,.02); [box(.02,.016,.98,s*1.426,2.10+i*.075,-2.0,'metal','505356') for i in range(8)]
    box(.10,.16,.05,s*1.10,2.75,-3.50,'paint','8c1712',.015); box(.10,.08,.05,s*1.10,2.62,-3.52,'paint','c2661a',.012); box(.40,.05,.9,s*1.25,1.52,.55,'paint',CH,.02); tube((s*.95,1.0,.55),(s*1.45,1.0,.55),.16,mat='paint',col=CH,seg=18)
loft([(-3.05,3.72,1.02,.24,8,-.16),(-1.1,3.72,1.02,.24,8,-.16)],'car',RED,28,cap=False); box(1.9,.04,1.85,0,3.60,-2.05,'paint',DK)
# operator cab
loft([(.95,2.02,.92,.16,8,0),(2.35,2.02,.90,.16,8,0),(2.5,2.02,.80,.12,6,0)],'car',RED,28); box(1.7,.06,1.5,0,2.20,1.68,'paint',DK,.02)
Fc=[(.86,2.20,2.48),(.84,3.62,2.62)]; Bc=[(.88,2.20,.98),(.86,3.62,.98)]
for s in (1,-1):
    m=lambda p:(p[0]*s,p[1],p[2]); tube(m(Fc[0]),m(Fc[1]),.035,mat='paint',col=BLK,seg=10); tube(m(Bc[0]),m(Bc[1]),.05,mat='paint',col=BLK,seg=10); glass([m(Fc[0]),m(Bc[0]),m(Bc[1]),m(Fc[1])]); pipe([(s*.88,3.3,2.5),(s*1.30,3.35,2.72)],.018,'paint',BLK,8); box(.06,.42,.24,s*1.34,3.15,2.73,'paint',BLK,.03); box(.012,.36,.19,s*1.34,3.15,2.695,'metal','c9d2d6',.01)
glass([(.86,2.20,2.48),(-.86,2.20,2.48),(-.84,3.62,2.62),(.84,3.62,2.62)])
loft([(.80,3.74,.86,.07,7,.05),(.9,3.75,.95,.12,7,.07),(2.6,3.75,.95,.12,7,.07),(2.78,3.73,.84,.07,6,.05)],'car',CRM,32); [tube((x,3.74,2.76),(x,3.74,2.81),.055,mat='lamp',col='f3eee0',seg=16) for x in (-.7,-.42,.42,.7)]; lathe([(.05,0),(.052,.09),(.035,.12),(.001,.125)],'paint','e07a12',18,T(.7,3.87,1.0))
box(.46,.12,.46,0,2.60,1.45,'paint','2a2624',.05); box(.46,.66,.11,0,2.95,1.22,'paint','2a2624',.05); tube((0,2.2,2.2),(0,2.85,2.02),.04,mat='paint',col=BLK)
for i in range(18): a,b=2*pi*i/18,2*pi*(i+1)/18; f=lambda t:(.2*math.cos(t),2.88+.09*math.sin(t),2.0-.18*math.sin(t)); tube(f(a),f(b),.015,mat='paint',col=BLK,seg=6)
# ladder, platform and rails on the left
box(.55,.04,1.2,1.22,2.12,1.65,'paint',CH,.01); [box(.50,.035,.14,1.52+i*.05,1.88-i*.30,2.05,'metal','6b6e71',.008) for i in range(5)]; [pipe([(1.40,2.15,z),(1.70,.62,z)],.02,'metal',CRM,8) for z in (1.94,2.16)]; pipe([(1.47,2.14,1.08),(1.47,3.02,1.08),(1.47,3.02,1.9),(1.72,1.55,2.0)],.018,'metal',CRM,8); tube((1.47,2.6,1.08),(1.47,2.6,1.8),.014,col=CRM)
tube((-.85,3.5,-3.1),(-.85,4.02,-3.1),.07,mat='metal',col='6a6c6e',seg=18); tube((-.85,4.02,-3.1),(-.85,4.12,-3.22),.07,mat='metal',col='4b4d4f',seg=18)
loft([(-4.05,1.55,.92,.26,7,0),(-3.75,1.85,.98,.42,7,0),(-3.3,2.0,1.0,.5,7,0)],'paint',CH,24); [tube((x,1.33,-4.05),(x,1.33,-3.98),.03,col='6b6e71') for x in (-.6,-.2,.2,.6)]
prism([(1.0,1.95),(1.0,1.05),(2.9,.55),(2.9,1.15)],1.25,'car',RED,.05); [box(.02,.06,1.9,s*.64,1.18,1.9,'paint',CRM,.01,rx=.24) for s in (1,-1)]; [tube((s*.45,.95,.9),(s*.45,.62,2.5),.04,mat='metal',col=STL) for s in (1,-1)]
tube((-1.2,.6,-2.55),(1.2,.6,-2.55),.10,mat='paint',col=CH,seg=16)
save('combine2',.45,aod=1.1)
# ---------------- unloading pipe, folded back along the body; pivot at its base
tube((0,-.4,0),(0,.35,0),.19,mat='car',col=RED,seg=24); pipe([(0,.30,0),(0,.52,-.12),(0,.56,-.4)],.17,'car',RED,24); tube((0,.55,-.35),(0,.72,-4.1),.155,mat='car',col=RED,seg=24); tube((0,.72,-4.1),(0,.70,-4.38),.17,.15,'paint',BLK,24); tube((0,.70,-4.36),(0,.42,-4.55),.15,.13,'paint',BLK,24); [tube((0,.565+.045*i,-.7-1.1*i),(0,.567+.045*i,-.76-1.1*i),.168,mat='metal',col=CRM,seg=24) for i in range(3)]; save('pipe',.7,gao=False,aod=.4)
# ---------------- cutting header, 7.2 m, origin at the feeder mouth; reel separate
HW=7.2
prism([(.0,.10),(.0,1.15),(.10,1.22),(.18,1.15),(.30,.42),(.62,.16),(1.28,.10),(1.34,.05),(1.28,.02)],HW,'car',RED,.012); box(HW,.10,.12,0,1.20,.05,'paint',CRM,.02)
tube((-HW/2+.1,.40,.62),(HW/2-.1,.40,.62),.13,mat='metal',col='9a9da0',seg=20)
bm=bmesh.new(); N=168; ring=[]
for i in range(N+1): # spiral feed screw, both halves pushing to the middle
    x=-HW/2+.12+(HW-.24)*i/N; a=(abs(x))*7.5; ring.append([bm.verts.new((x,.40+r*math.sin(a),.62+r*math.cos(a))) for r in (.13,.27)])
for a,b in zip(ring,ring[1:]): bm.faces.new((a[0],a[1],b[1],b[0])); bm.faces.new((b[0],b[1],a[1],a[0])) if False else None
add(bm,'screw','c3a24a',smooth=True)
for i in range(72): x=-HW/2+.05+i*.1; prism([(1.24,.045),(1.24,.085),(1.50,.055)],.026,'metal','b9bdc0',x=x)
for s in (1,-1): prism([(-.05,.05),(-.05,1.15),(.5,1.0),(1.2,.55),(2.15,.07),(2.15,.03)],.10,'car',RED,.02,x=s*(HW/2+.02)); box(.12,.05,1.25,s*(HW/2+.02),.90,.55,'car',CRM,.01,rx=.45); pipe([(s*(HW/2-.08),1.18,.05),(s*(HW/2-.08),1.12,1.05)],.045,'paint',CH); box(.05,.15,.10,s*(HW/2-.2),1.30,.02,'paint','c2661a',.01)
save('header',.9,aod=.6)
tube((-HW/2+.15,0,0),(HW/2-.15,0,0),.055,mat='metal',col='8d9194',seg=14)
for k in range(6):
    a=2*pi*k/6; y,z=.52*math.sin(a),.52*math.cos(a); tube((-HW/2+.15,y,z),(HW/2-.15,y,z),.026,mat='paint',col=CRM,seg=8)
    for j in range(5): x=-HW/2+.17+j*(HW-.34)/4; tube((x,0,0),(x,y,z),.018,mat='paint',col=CRM,seg=6)
    a2=2*pi*(k+1)/6; [tube((x,y,z),(x,.52*math.sin(a2),.52*math.cos(a2)),.013,mat='paint',col=CRM,seg=6) for x in (-HW/2+.17,HW/2-.17)]
save('reel2',9,gao=False,ao=False)
# ---------------- grain trailer: hopper sides flare out, tandem axle at z -.65 and .65, eye at z 4.0
OR='c98a1e'; bm=bmesh.new(); pr=[(-1.02,.98),(1.02,.98),(1.22,2.35),(-1.22,2.35)]
def wall(A,B,C,D,t=.05): bm=bmesh.new(); f=[bm.verts.new(p) for p in (A,B,C,D)]; bm.faces.new(f); bmesh.ops.solidify(bm,geom=bm.faces[:],thickness=t); add(bm,'car',lin and OR,0)
for s in (1,-1): wall((s*1.02,1.0,-2.5),(s*1.02,1.0,2.5),(s*1.22,2.35,2.62),(s*1.22,2.35,-2.62)); [pipe([(s*1.045,.98,z*1.0),(s*1.27,2.37,z*1.045)],.035,'car',OR,8) for z in (-2.45,-1.65,-.82,0,.82,1.65,2.45)]; box(.09,.10,5.36,s*1.24,2.38,0,'car',CRM,.02); box(.10,.12,5.0,s*1.03,.98,0,'paint',CH,.02); box(.05,.07,.5,s*1.05,.92,-1.9,'paint','c2661a',.01); box(.16,.10,.05,s*.85,.86,-2.62,'paint','8c1712',.012); arc(s*1.0,.52,0,.62,.35,2.79,.36,.025,'paint',CH,14,.03)
wall((-1.02,1.0,2.5),(1.02,1.0,2.5),(1.22,2.35,2.62),(-1.22,2.35,2.62)); wall((-1.02,1.0,-2.5),(1.02,1.0,-2.5),(1.22,2.35,-2.62),(-1.22,2.35,-2.62)); box(2.04,.05,5.0,0,1.0,0,'car',OR); [box(2.5,.10,.09,0,2.38,z,'car',CRM,.02) for z in (2.63,-2.63)]; [box(.05,1.25,.03,x,1.68,-2.60,'car',CRM,.01,rx=.087) for x in (-.55,.55)]
box(.14,.18,5.0,.42,.84,0,'paint',CH,.02); box(.14,.18,5.0,-.42,.84,0,'paint',CH,.02); [tube((-.95,.52,z),(.95,.52,z),.06,mat='paint',col=CH,seg=12) for z in (.66,-.66)]; [box(.10,.12,1.7,s*.42,.66,0,'paint',DK,.02) for s in (1,-1)]
pipe([(.42,.80,2.4),(.06,.55,3.75)],.055,'paint',CH); pipe([(-.42,.80,2.4),(-.06,.55,3.75)],.055,'paint',CH); box(.16,.07,.40,0,.54,3.85,'paint',CH,.02); lathe([(.05,-.02),(.095,-.02),(.095,.02),(.05,.02),(.05,-.02)],'metal',STL,20,T(0,.54,4.06)); pipe([(.18,.1,3.2),(.18,.95,3.2)],.03,'metal',STL); pipe([(-.9,1.0,2.66),(-1.05,2.35,2.76)],.018,'metal',CRM,8); pipe([(-.55,1.0,2.66),(-.7,2.35,2.76)],.018,'metal',CRM,8); [tube((-.9-i*.022,1.15+i*.2,2.68+i*.015),(-.56-i*.022,1.15+i*.2,2.68+i*.015),.014,col=CRM) for i in range(6)]
prism([(-.17,0),(.17,0),(0,.29)],.012,'paint','d2571a',axis='z',y=1.05,z=-2.66)
save('graintrailer',.6,aod=.9)
