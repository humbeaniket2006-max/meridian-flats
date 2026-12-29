"""Bluestem Café, inside and out: walls with real openings, counter, stools, kitchen wall, tables, porch. Same axes and size as before, floor at .5. python3 src/cafe.py"""
import numpy as np, math, sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from build import *
G=np.random.default_rng(5); F=.5
CREAM=(.64,.57,.42); LAC=(.20,.095,.040); WHITE=(.62,.60,.54); RED=(.30,.022,.016); STEEL=(.55,.56,.57)
roofy=lambda x: 5.2-abs(x)*.4268
W1,W2,DR=(-3.45,-.45,1.35,2.75),(2.35,4.05,1.35,2.70),(.5,1.55,F,2.68); SL=[(-2.3,-1.0,1.45,2.65),(.7,2.0,1.45,2.65)]
# shell
wall('z',3.5,1,-4.5,4.5,F,roofy,[W1,W2,DR],'siding',CREAM); wall('z',-3.5,-1,-4.5,4.5,F,roofy,[],'siding',CREAM)
[wall('x',s*4.5,s,-3.5,3.5,F,3.28,SL,'siding',CREAM) for s in (-1,1)]
IN=(.60,.545,.43); LOW=(.115,.175,.135)
for y0,y1,c,m in ((F,F+.95,LOW,'paint'),(F+.95,3.12,IN,'plaster')):
    f=lambda H: [(a,b,max(c0,y0),min(d,y1)) for a,b,c0,d in H if min(d,y1)>max(c0,y0)]
    wall('z',3.38,-1,-4.38,4.38,y0,y1,f([W1,W2,DR]),m,c); wall('z',-3.38,1,-4.38,4.38,y0,y1,[],m,c); [wall('x',s*4.38,-s,-3.38,3.38,y0,y1,f(SL),m,c) for s in (-1,1)]
for x in np.arange(-4.3,4.35,.20): # tongue and groove below the rail
    if not DR[0]-.05<x<DR[1]+.05: box((x,F+.47,3.372),(.004,.47,.006),A(LOW)*.45,'paint')
for z in np.arange(-3.3,3.35,.20): [box((s*4.372,F+.47,z),(.006,.47,.004),A(LOW)*.45,'paint') for s in (-1,1)]
for a,b in ((-4.38,DR[0]),(DR[1],4.38)): box(((a+b)/2,F+.96,3.35),((b-a)/2,.035,.03),PINE,grain=0); box(((a+b)/2,F+.06,3.36),((b-a)/2,.06,.02),PINE,grain=0)
[(box((s*4.35,F+.96,0),(.03,.035,3.38),PINE,grain=2),box((s*4.36,F+.06,0),(.02,.06,3.38),PINE,grain=2)) for s in (-1,1)]
N=.4875
for i in range(18): # checked floor
    for j in range(14): x,z=-4.3875+i*N,-3.4125+j*N; quad('paint',[(x,F,z),(x+N,F,z),(x+N,F,z+N),(x,F,z+N)],(0,1,0),[[x,z],[x+N,z],[x+N,z+N],[x,z+N]],A((.47,.44,.37) if (i+j)%2 else (.17,.030,.022))*(1+.10*(G.random()-.5)))
for i in range(18): x=-4.3875+i*N; [quad('plaster',[(x,3.12,z),(x+N,3.12,z),(x+N,3.12,z+1.13),(x,3.12,z+1.13)],(0,-1,0),[[x,z],[x+N,z],[x+N,z+1.13],[x,z+1.13]],(.60,.57,.50)) for z in np.arange(-3.39,3.38,1.13)]
[box((0,3.05,z),(4.38,.075,.07),PINE,grain=0) for z in (-2.2,0,2.2)]
window('z',3.5,1,W1,(4,2)); window('z',3.5,1,W2,(2,2)); [window('x',s*4.5,s,h,(2,2)) for s in (-1,1) for h in SL]
def curtain(axis,at,a,b,y0,y1): # gingham on a rod, across the lower half
    n=int((b-a)/.05); X=np.linspace(a,b,n+1); D=.022*np.sin(np.arange(n+1)*1.9); Y=np.linspace(y0,y1,7)
    for i in range(n):
        for k in range(6): c=A((.55,.52,.46)) if (i//2+k)%2 else A((.36,.030,.025)); p=[(X[i],Y[k],D[i]),(X[i+1],Y[k],D[i+1]),(X[i+1],Y[k+1],D[i+1]),(X[i],Y[k+1],D[i])]; [quad('cloth',[(u,y,at+o) if axis=='z' else (at+o,y,u) for u,y,o in p],(0,0,s) if axis=='z' else (s,0,0),[[u,y] for u,y,_ in p],c) for s in (-1,1)]
    e=lambda u: (u,y1+.012,at) if axis=='z' else (at,y1+.012,u); cyl(e(a-.05),e(b+.05),.010,(.35,.24,.09),'chrome',k=8)
curtain('z',3.32,W1[0]+.03,W1[1]-.03,1.42,1.98); curtain('z',3.32,W2[0]+.03,W2[1]-.03,1.42,1.98); [curtain('x',s*4.32,h[0]+.03,h[1]-.03,1.5,2.02) for s in (-1,1) for h in SL]
# door frame, and the door standing open inwards
for x in DR[:2]: box((x,(F+DR[3])/2,3.44),(.05,(DR[3]-F)/2+.05,.11),TRIM,'paint')
box((1.025,DR[3]+.03,3.44),(.575,.05,.11),TRIM,'paint',0); box((1.025,F+.012,3.44),(.5,.014,.12),PINE,grain=0)
def leaf(y,h,z,w,m='paint',c=TRIM): box((.585,y,z),(.022,h,w),c,m)
leaf(F+.52,.50,2.87,.47); leaf(F+2.05,.08,2.87,.47); [leaf(F+1.5,.48,z,.06) for z in (3.28,2.46)]; quad('glass',[(.585,F+1.02,2.5),(.585,F+1.02,3.24),(.585,F+1.98,3.24),(.585,F+1.98,2.5)],(1,0,0),[[0,0],[1,0],[1,1],[0,1]],(.75,.8,.8)); cyl((.61,F+1.0,2.47),(.67,F+1.0,2.47),.028,(.40,.27,.08),'chrome')
# counter
CX,CZ,CW=-.35,-.95,2.95
box((CX,F+.5,CZ),(CW,.5,.30),LOW,'paint',skip=((1,1),)); [box((x,F+.52,CZ+.315),(.035,.44,.018),PINE) for x in np.linspace(CX-CW+.04,CX+CW-.04,10)]; [box((CX,F+y,CZ+.315),(CW,.035,.020),PINE,grain=0) for y in (.12,.93)]; box((CX,F+1.03,CZ+.02),(CW+.06,.032,.40),LAC,'gel',0); cyl((CX-CW,F+.20,CZ+.42),(CX+CW,F+.20,CZ+.42),.020,(.40,.27,.08),'chrome')
T=F+1.062
def mug(x,y,z,c=WHITE): cyl((x,y,z),(x,y+.085,z),.038,c,'gel',.041,14); cyl((x,y+.078,z),(x,y+.0855,z),.035,(.05,.022,.010),'gel',k=14); [box((x+.052,y+q,z),(.014,.005,.006),c,'gel') for q in (.02,.065)]; box((x+.064,y+.043,z),(.005,.026,.006),c,'gel')
# kitchen wall
BX,BW=-1.1,3.2
box((BX,F+.43,-3.09),(BW,.43,.28),(.40,.40,.36),'paint'); [box((x,F+.45,-2.80),(.31,.34,.012),(.46,.45,.40),'paint') for x in np.linspace(BX-BW+.36,BX+BW-.36,9)]; [box((x+.22,F+.62,-2.782),(.010,.06,.010),STEEL,'chrome') for x in np.linspace(BX-BW+.36,BX+BW-.36,9)]; box((BX,F+.885,-3.08),(BW+.02,.025,.31),STEEL,'metal',0)
K=F+.91
[quad('gel',[(x,y,-3.372),(x+.148,y,-3.372),(x+.148,y+.073,-3.372),(x,y+.073,-3.372)],(0,0,1),[[0,0],[1,0],[1,1],[0,1]],A((.52,.52,.47))*(1+.12*(G.random()-.5))) for j,y in enumerate(np.arange(K,K+.60,.078)) for x in np.arange(-4.3+(j%2)*.076,2.02,.153)] # white tiles, laid like bricks
box((-3.55,F+2.2,-3.05),(.62,.16,.33),STEEL,'metal'); box((-3.55,F+2.48,-3.12),(.30,.14,.22),STEEL,'metal') # hood
for y,n in ((F+1.62,0),(F+2.02,1)): # open shelves
    box((-1.35,y,-3.24),(1.35,.018,.13),PINE,grain=0); [box((x,y-.07,-3.30),(.015,.07,.06),(.03,.03,.03),'metal') for x in (-2.6,-1.35,-.1)]; x=-2.6
    while x<-.12:
        k=G.integers(0,4) if n else G.integers(0,3); c=[WHITE,(.10,.22,.24),(.42,.30,.10),(.30,.05,.03)][G.integers(0,4)]
        if k==0: [cyl((x+.09,y+.02+.011*i,-3.23),(x+.09,y+.030+.011*i,-3.23),.07,WHITE,'gel',.088,18) for i in range(G.integers(4,9))]; x+=.22
        elif k==1: [mug(x+.05,y+.018+.09*i,-3.23,c) for i in range(G.integers(1,3))]; x+=.14
        elif k==2: h=G.uniform(.13,.21); cyl((x+.055,y+.018,-3.23),(x+.055,y+.018+h,-3.23),.048,c,'gel',k=14); cyl((x+.055,y+.018+h,-3.23),(x+.055,y+.04+h,-3.23),.050,(.35,.24,.09),'metal',k=14); x+=.14
        else: box((x+.06,y+.018+.10,-3.23),(.05,.10,.035),c,'cloth'); x+=.14
for x in (.62,1.62): box((x,F+1.92,-3.355),(.46,.44,.012),(.018,.020,.019),'paint'); [box((x+s*.47,F+1.92,-3.345),(.025,.465,.022),PINE) for s in (-1,1)]; [box((x,F+1.92+s*.45,-3.345),(.49,.025,.022),PINE,grain=0) for s in (-1,1)] # menu boards; the game writes on them
# pictures, clock, coat pegs, mat
def frame(x,y,z,w,h,ax,cs):
    s=-1 if x>0 else 1; S=lambda a,b,c: (c,b,a); box((x,y,z),S(w+.03,h+.03,.012),(.10,.055,.025)); n=len(cs)
    for i,c in enumerate(cs): box((x+s*.013,y+h-(2*i+1)*h/n,z),S(w,h/n,.003),c,'cloth',tone=0)
frame(4.362,F+2.0,-.15,.42,.26,'x',((.30,.42,.52),(.42,.46,.44),(.20,.22,.12),(.42,.30,.09))); frame(-4.362,F+1.55,-.15,.34,.24,'x',((.55,.34,.18),(.45,.20,.10),(.10,.10,.08))); frame(4.362,F+1.55,2.75,.22,.28,'x',((.35,.40,.40),(.30,.24,.15),(.12,.14,.07)))
cyl((-4.38,F+2.2,-.15),(-4.335,F+2.2,-.15),.17,(.05,.05,.05),'gel',k=26); cyl((-4.335,F+2.2,-.15),(-4.330,F+2.2,-.15),.15,(.66,.64,.56),'gel',k=26); box((-4.327,F+2.24,-.15),(.002,.05,.007),(.02,.02,.02),'paint'); box((-4.327,F+2.2,-.10),(.002,.006,.06),(.02,.02,.02),'paint')
box((2.0,F+1.62,3.36),(.32,.05,.012),PINE,grain=0); [cyl((1.78+.15*i,F+1.62,3.35),(1.78+.15*i,F+1.66,3.27),.010,(.35,.24,.09),'chrome',k=8) for i in range(4)]; box((1.02,F+.012,2.85),(.42,.010,.28),(.10,.055,.030),'cloth')
[cyl((x,3.12,z),(x,F+2.44,z),.006,(.02,.02,.02),'paint',k=6) for x,z in ((-2.4,-.75),(-.4,-.75),(1.6,-.75),(-2.6,2.55),(3.2,1.7))] # flex for the lamps
# outside: slab, roof edge comes from the old model, awnings, porch furniture, flowers, a string of lights
for x0 in np.arange(-4.75,4.7,.95): [quad('plaster',[(x0,F,z),(x0+.95,F,z),(x0+.95,F,z+.775),(x0,F,z+.775)],(0,1,0),[[x0,z],[x0+.95,z],[x0+.95,z+.775],[x0,z+.775]],(.36,.335,.285)) for z in np.arange(3.5,6.55,.775)]
wall('z',6.6,1,-4.75,4.75,-.01,F,[],'plaster',(.31,.285,.24)); [wall('x',s*4.75,s,-3.6,6.6,-.01,F,[],'plaster',(.31,.285,.24)) for s in (-1,1)]; wall('z',-3.6,-1,-4.75,4.75,-.01,F,[],'plaster',(.31,.285,.24)); [quad('plaster',[(x*4.5,F,-3.6),(x*4.75,F,-3.6),(x*4.75,F,3.5),(x*4.5,F,3.5)],(0,1,0),[[0,0],[.25,0],[.25,7],[0,7]],(.34,.31,.26)) for x in (-1,1)]
for i,(y,z) in enumerate(((.352,6.80),(.204,7.16),(.056,7.52))): box((.9,(y-.35)/2,z),(1.15,(y+.35)/2,.20 if i==0 else .19),(.33,.305,.255),'plaster',grain=0,tone=.03) # front steps down to the road
def awning(a,b,y=3.0,drop=.52,out=1.25):
    n=max(4,round((b-a)/.24)); X=np.linspace(a,b,n+1); L=math.hypot(drop,out); nn=A([0,out,drop])/L
    for i in range(n): c=TRIM if i%2 else CREAM; p=[(X[i],y,3.52),(X[i+1],y,3.52),(X[i+1],y-drop,3.52+out),(X[i],y-drop,3.52+out)]; quad('cloth',p,nn,[[0,0]]*4,c); quad('cloth',p,-nn,[[0,0]]*4,A(c)*.8); q=[(X[i],y-drop,3.525+out),(X[i+1],y-drop,3.525+out),(X[i+1],y-drop-.17,3.525+out),(X[i],y-drop-.17,3.525+out)]; [quad('cloth',q,(0,0,s),[[0,0]]*4,c) for s in (1,-1)]
    [cyl((x,y-drop+.01,3.52+out),(x,y-drop-.25,3.52),.012,(.03,.03,.03),'metal',k=6) for x in (a+.03,b-.03)]
awning(-3.65,-.25); awning(.28,1.78,3.02,.40,1.0); awning(2.15,4.25)
def flowers(x,z,w,y):
    box((x,y,z),(w,.10,.11),PINE,grain=0); box((x,y+.095,z),(w-.02,.01,.09),(.035,.022,.014),'cloth')
    for i in range(int(w*46)): a=G.uniform(-w+.05,w-.05); d=G.uniform(-.08,.08); h=G.uniform(.06,.20); c=[(.62,.05,.08),(.62,.40,.03),(.60,.57,.52),(.35,.08,.35)][G.integers(0,4)]; box((x+a,y+.10+h*.45,z+d),(.035,h*.45,.004),(.055,.16,.030),'cloth',ry=G.uniform(0,3),rx=G.uniform(-.4,.4)); cyl((x+a,y+.10+h,z+d),(x+a+.004,y+.115+h,z+d+.006),.028,c,'cloth',.012,8)
flowers(-1.95,3.66,1.3,1.12); flowers(3.2,3.66,.75,1.12)
for px in (-4.45,4.45): cyl((px,F,6.2),(px,F+.40,6.2),.21,(.20,.11,.055),'wood',.23,18); [cyl((px,F+y,6.2),(px,F+y+.03,6.2),.225,(.05,.05,.05),'metal',k=18) for y in (.08,.30)]; [box((px+G.normal()*.08,F+.52,6.2+G.normal()*.08),(.05,.16,.004),(.05,.17,.035),'cloth',ry=G.uniform(0,3),rx=G.uniform(-.6,.6)) for _ in range(34)]; [cyl((px+a,F+.62+h,6.2+b),(px+a,F+.64+h,6.2+b),.035,(.62,.40,.03),'cloth',.015,8) for a,b,h in G.normal(0,.075,(12,3))]
P=[(-4.6,3.25,3.6),(-4.6,2.95,6.45),(0,2.95,6.45),(4.6,2.95,6.45),(4.6,3.25,3.6)]; [cyl((x,F,6.45),(x,3.0,6.45),.035,TRIM,'paint',k=10) for x in (-4.6,0,4.6)]
for a,b in zip(P,P[1:]):
    a,b=A(a),A(b); n=int(np.linalg.norm(b-a)/.42); Q=[a+(b-a)*t+A([0,-.8*t*(1-t)*.6,0]) for t in np.linspace(0,1,n+1)]; [cyl(u,v,.006,(.02,.02,.02),'paint',k=5,caps=False) for u,v in zip(Q,Q[1:])]; [(cyl(q,q-A([0,.035,0]),.014,(.02,.02,.02),'paint',k=8),cyl(q-A([0,.035,0]),q-A([0,.095,0]),.022,(.80,.62,.34),'lamp',.012,10)) for q in Q[1:-1]]
ro=np.load('src/npz/cafe_roof.npz'); ps=parts()+[dict(mat='roof',pos=ro['pos'],nor=ro['nor'],uv=ro['uv'],col=ro['col'][:,:3],idx=ro['idx'])]; glb.shade(ps,rays=64,reach=1.1,floor=False)
for p in ps:
    if p['mat']=='plaster': p['col'][:,3]=.62+.38*p['col'][:,3] # few points on the flat walls, so keep the shade soft there
glb.write('cafe',ps)

# everything that stands in it is a painted object from things.py: name, x, z, turn, scale, solid half size, height above the ground slab; "out" means on the porch
H=1.5708; C0,CT,KT,TT=F,F+1.062,F+.91,F+.76; seat=[.40,.5,.36]; tb=[.36,.38,.36]
IT=[('stool',x,-.14,x*3,1,[],C0) for x in (-2.85,-1.95,-1.05,-.15)]+[('sauces',-2.4,-.88,.2,1,[],CT),('napkins',-2.18,-.90,-.1,1,[],CT),('sauces',-.58,-.90,-.3,1,[],CT),('napkins',-.38,-.88,.15,1,[],CT),
 ('breakfast',-1.95,-.72,.3,.60,[],CT),('mug',-1.70,-.72,2.2,1,[],CT),('burger',-1.05,-.72,-.4,.72,[],CT),('shake',-.82,-.76,0,1,[],CT),('mug',-2.72,-.74,.6,1,[],CT),('pie',-3.02,-.98,.7,1,[],CT),('cakestand',.18,-.95,.4,1.1,[],CT),('piecase',.98,-.95,0,1.30,[],CT),('till',2.15,-.93,2*H,1.05,[],CT),
 ('griddle',-3.55,-3.06,0,.80,[],KT),('coffeemachine',-1.75,-3.10,0,1.05,[],KT),('crate',.95,-3.10,.12,.80,[],KT),('sausages',-2.88,-3.02,.3,.95,[],KT),('steak',-2.50,-3.0,1.3,.9,[],KT),('pie',.18,-3.02,2,1,[],KT),('pie',-.18,-3.10,.4,1,[],KT),('dinerfridge',3.62,-2.92,0,1,[.40,.9,.42],C0),('sinkunit',2.66,-3.0,0,.95,[.42,.45,.32],C0),('jukebox',4.08,-.15,-H,.95,[.42,.72,.24],C0),('hatstand',2.0,3.02,.5,1,[.14,.9,.14],C0),
 ('dinertable',-2.6,2.55,0,1.05,tb,C0),('booth',-3.52,2.55,H,1.14,seat,C0),('booth',-1.68,2.55,-H,1.14,seat,C0),('burger',-2.80,2.50,1.4,.72,[],TT+.04),('breakfast',-2.38,2.60,-1.3,.60,[],TT+.04),('mug',-2.40,2.28,.4,1,[],TT+.04),('shake',-2.72,2.27,0,1,[],TT+.04),('sauces',-2.60,2.86,.1,1,[],TT+.04),('napkins',-2.78,2.87,.2,1,[],TT+.04),('flowers',-2.42,2.87,.8,.9,[],TT+.04),
 ('dinertable',3.2,1.7,0,1,tb,C0),('dinerchair',2.52,1.72,H,1,[],C0),('dinerchair',3.86,1.66,-H-.12,1,[],C0),('dinerchair',3.24,1.02,.1,1,[],C0),('sauces',3.2,1.98,0,1,[],TT),('napkins',3.02,1.99,.2,1,[],TT),('flowers',3.40,1.97,2,.9,[],TT),('mug',3.0,1.55,2.8,1,[],TT),('pie',3.34,1.62,1,.9,[],TT)]
IT+=[('pendant',x,z,i,1.05,[],F+1.96) for i,(x,z) in enumerate(((-2.4,-.75),(-.4,-.75),(1.6,-.75),(-2.6,2.55),(3.2,1.7)))]
IT+=[(*q,'out') for q in [('dinertable',2.55,5.35,.1,1,tb,C0),('dinerchair',1.90,5.45,H-.1,1,[],C0),('dinerchair',2.62,6.0,2*H,1,[],C0),('dinertable',4.0,4.9,-.1,1,tb,C0),('dinerchair',3.96,5.56,2*H+.1,1,[],C0),('dinerchair',3.95,4.24,0,1,[],C0),('flowers',2.55,5.35,1,.9,[],TT),('flowers',4.0,4.9,2,.9,[],TT),('mug',4.12,5.12,1,1,[],TT),('chalkboard',-.75,6.05,.25,1,[.28,.5,.2],C0)]]
import json; X,Y,Z=197,-.496,-119; J=json.load(open('data/layout.json')); mine={q[0] for q in IT}; J['set']=[q for q in J['set'] if q[0] not in mine]+[[n,round(X+x,3),round(Z+z,3),round(a%6.2832,4),k,b,round(Y+y,3),*o] for n,x,z,a,k,b,y,*o in IT]
for q in J['put']:
    if q[0]=='cafe': q[5]=[b for b in q[5] if b[0:3] not in ([3.55,1.4,-3.02],[-1.95,.87,2.05],[3.2,.87,1.7],[2.55,.87,5.35],[4.0,.87,4.9])]
json.dump(J,open('data/layout.json','w')); print(len(IT),'objects in the café')
