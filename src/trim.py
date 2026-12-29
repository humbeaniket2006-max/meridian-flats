"""Finishing touches for the buildings: corner boards, gutters, brackets, battens, tools on the wall. Each set becomes its own model, trim-<name>.glb, that stands exactly where its building stands. python3 src/trim.py"""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import build; from build import *; import scipy.sparse as sp
WHITE,CREAM,TAR,IRON,TIN,PLANK,OLD,RED,HAY,LAMP=(.62,.60,.54),(.55,.51,.42),(.10,.055,.028),(.06,.06,.062),(.30,.31,.32),(.24,.15,.075),(.33,.29,.23),(.185,.036,.024),(.33,.23,.075),(.75,.68,.50)
def bar(a,b,w,h,col,mat='wood',up=(0,1,0)): # a straight board between two points; w sideways, h along up
    a,b=A(a,float),A(b,float); d=b-a; L=np.linalg.norm(d); d/=L; s=np.cross(A(up,float),d); s/=np.linalg.norm(s); u=np.cross(d,s); c=(a+b)/2; t=1+.05*(G.random()-.5)*2; ou,ov=G.random(2)*3
    for ax,hx,ay,hy,az,hz in ((s,w,u,h,d,L/2),(u,h,d,L/2,s,w),(d,L/2,s,w,u,h)):
        for g in (-1,1): p=[c+ax*hx*g+ay*hy*q+az*hz*r for q,r in ((-1,-1),(1,-1),(1,1),(-1,1))]; quad(mat,p,ax*g,[[np.dot(v-c,s+u)+ou,np.dot(v-c,d)+ov] for v in p],A(col)*t)
def tube(P,r,col,mat='metal',k=10): [cyl(a,b,r,col,mat,k=k) for a,b in zip(P,P[1:])]
def lamp(x,y,z,o,r=.13): tube([(x,y,z),(x+o[0]*.18,y+.16,z+o[1]*.18),(x+o[0]*.42,y+.12,z+o[1]*.42)],.012,IRON); c=(x+o[0]*.42,y,z+o[1]*.42); cyl((c[0],y+.12,c[2]),(c[0],y+.02,c[2]),.03,(.05,.12,.09),'metal',r,18,False); cyl((c[0],y+.03,c[2]),(c[0],y-.02,c[2]),.035,LAMP,'gel',k=12) # a gooseneck lamp with a tin shade
def rake(x0,y0,x1,y1,z,w,h,col): bar((x0,y0,z),(x1,y1,z),w,h,col,up=(0,1,0))
def gutter(x,y,z0,z1,wall,foot=.12,ends=(0,)): # half-round tin along the eaves and pipes down the corners; wall is where the pipe runs
    k=8; O=[(math.cos(j/k*math.pi),-math.sin(j/k*math.pi)) for j in range(k+1)]
    for s in (1,.86): [quad('metal',[(x+.075*s*O[j][0],y+.075*s*O[j][1],z) for j,z in ((i,z0),(i+1,z0),(i+1,z1),(i,z1))],(0,-1,0) if s==1 else (0,1,0),[[0,0]]*4,TIN) for i in range(k)]
    for e in ends: z=(z0+.10,z1-.10)[e]; tube([(x,y-.06,z),(wall,y-.42,z),(wall,foot+.12,z),(wall+math.copysign(.16,x-wall if abs(x-wall)>.01 else x),foot,z)],.04,TIN); [cyl((wall,q,z),(wall,q+.03,z),.05,IRON,'metal',k=10) for q in (y-.9,(y+foot)/2,foot+.5)]
def comps(name,mats):
    for p in read(name):
        if p['mat'] in mats:
            P=p['pos']; I=p['idx'].reshape(-1,3); key=np.unique(P.round(3),axis=0,return_inverse=True)[1].ravel(); J=key[I]; m=key.max()+1; lab=sp.csgraph.connected_components(sp.csr_matrix((np.ones(len(J)*2),(np.r_[J[:,0],J[:,1]],np.r_[J[:,1],J[:,2]])),(m,m)),False)[1][key]
            for l in np.unique(lab[I[:,0]]): q=P[lab==l]; yield q.min(0),q.max(0)
def rack(x,y,z,L,ax='z'): # a ladder hung flat on a wall
    for q in (0,.36): bar((x,y+q,z),(x,y+q,z+L),.018,.03,OLD)
    [bar((x,y,z+t),(x,y+.36,z+t),.012,.016,OLD,up=(0,0,1)) for t in np.arange(.18,L,.30)]; [cyl((x-.02,y+.38,z+t),(x+.12,y+.38,z+t),.012,IRON,'metal',k=8) for t in (.4,L-.4)]
def fork(x,z,s=1): # a pitchfork leaning on a wall at x, away to the side s
    a,b=A([x+s*.34,.42,z]),A([x+s*.03,1.62,z+.06]); cyl(a,b,.017,OLD,'wood',k=8); d=(a-b)/np.linalg.norm(a-b)
    bar(a+A([0,0,-.10]),a+A([0,0,.10]),.010,.010,IRON,'metal'); [tube([a+A([0,0,q]),a+d*.18+A([-s*.02,0,q]),a+d*.40+A([s*.02,0,q*.9])],.006,IRON,k=6) for q in (-.09,-.03,.03,.09)]
def spade(x,z,s=1): a,b=A([x+s*.30,.30,z]),A([x+s*.03,1.45,z-.05]); cyl(a,b,.017,PLANK,'wood',k=8); bar(b+A([0,0,-.06]),b+A([0,0,.06]),.014,.014,PLANK); d=(a-b)/np.linalg.norm(a-b); bar(a-d*.02,a+d*.28,.095,.007,IRON,'metal',up=(s*.96,.25,0))
def wheel(c,n,r,col=OLD): # a wagon wheel leaning on something; n points out of its face
    c,n=A(c,float),A(n,float); n/=np.linalg.norm(n); x=np.cross(n,[0,1,0]); x/=np.linalg.norm(x); y=np.cross(n,x); P=[c+(x*math.cos(t)+y*math.sin(t))*r for t in np.linspace(0,6.28318,25)]
    [bar(a,b,.030,.034,col,up=n) for a,b in zip(P,P[1:])]; [cyl(c,c+(x*math.cos(t)+y*math.sin(t))*r*.97,.017,col,'wood',k=7) for t in np.arange(0,6.28,6.28318/10)]; cyl(c-n*.09,c+n*.09,.075,col,'wood',k=14); cyl(c-n*.10,c+n*.10,.03,IRON,'metal',k=10)
def bench(x,y,z,w,o=1): # a plain slatted bench against a wall behind it
    [box((x,y+.44,z+o*q),(w,.016,.062),PLANK,grain=0) for q in (.10,.24,.38)]; [bar((x-w,y+q,z+o*.02),(x+w,y+q,z+o*.02),.012,.045,PLANK) for q in (.60,.74,.88)]
    for s in (-w+.06,w-.06): box((x+s,y+.22,z+o*.40),(.03,.22,.03),PLANK); box((x+s,y+.47,z+o*.05),(.03,.47,.03),PLANK); box((x+s,y+.64,z+o*.22),(.035,.016,.22),PLANK,grain=2); box((x+s,y+.53,z+o*.40),(.03,.10,.03),PLANK)
def logs(x,y,z,n,rows,r=.075): # split wood, ends out
    for j in range(rows):
        for i in range(n-j%2): c=(x+(i+.5*(j%2))*r*2.04,y+r+j*r*1.76); q=r*(.86+.18*G.random()); e=G.random()*.05; cyl((c[0],c[1],z+e),(c[0],c[1],z+.42+e),q,(.13,.085,.05),'wood',k=8,caps=False); cyl((c[0],c[1],z+.42+e),(c[0],c[1],z+.421+e),q,(.46,.32,.17),'wood',k=8)
def house():
    for x in (-1,1):
        for z in (-1,1): box((x*4.03,3.2,z*4.785),(.10,2.72,.028),WHITE,'paint'); box((x*4.055,3.2,z*4.71),(.028,2.72,.10),WHITE,'paint')
        box((x*4.41,5.79,0),(.02,.10,5.2),WHITE,'paint',grain=2); box((x*4.20,5.72,0),(.21,.012,5.18),WHITE,'paint',grain=2); gutter(x*4.50,5.86,-5.2,5.2,x*4.13,ends=(0,1))
        for z in (-1,1): bar((x*4.42,5.74,z*5.19),(0,8.70,z*5.19),.022,.10,WHITE,'paint'); bar((x*4.02,5.92,z*4.79),(0,8.55,z*4.79),.02,.09,WHITE,'paint')
    for z in (-1,1): box((0,3.34,z*4.79),(4.0,.07,.025),WHITE,'paint',grain=0)
    for x in (-3.93,-1.40,1.40,3.93): # turned posts, caps and brackets
        box((x,1.9,7.15),(.07,1.28,.07),WHITE,'paint'); box((x,.70,7.15),(.105,.10,.105),WHITE,'paint'); box((x,2.62,7.15),(.09,.025,.09),WHITE,'paint'); box((x,3.02,7.15),(.11,.035,.11),WHITE,'paint')
        for s in (-1,1):
            if abs(x+s*.4)<4.05: tube([(x+s*.05,2.62,7.15),(x+s*.12,2.80,7.15),(x+s*.25,2.93,7.15),(x+s*.42,3.02,7.15)],.022,WHITE,'paint',8)
    box((0,3.09,7.15),(4.08,.055,.065),WHITE,'paint',grain=0); [box((x,3.10,5.95),(.05,.05,1.25),WHITE,'paint',grain=2) for x in (-3.93,3.93)]
    for a,b in ((-4.15,-1.24),(1.24,4.15)): [box((x,.22,7.27),(.028,.22,.010),WHITE,'paint') for x in np.arange(a+.05,b,.115)]
    for s in (-1,1): [box((s*4.18,.22,z),(.010,.22,.028),WHITE,'paint') for z in np.arange(4.9,7.25,.115)]
    for s in (-1,1): bar((s*1.26,1.42,7.20),(s*1.26,.92,8.20),.030,.035,WHITE,'paint'); box((s*1.26,.46,8.16),(.045,.52,.045),WHITE,'paint'); [cyl((s*1.26,.0,z),(s*1.26,1.32-(z-7.25)*.52,z),.016,WHITE,'paint',k=8) for z in (7.45,7.65,7.85,8.02)]
    bench(-2.5,.60,4.86,.72); logs(1.95,.60,4.88,8,5); box((0,.612,5.35),(.42,.010,.26),(.13,.10,.055),'cloth'); lamp(-.86,2.42,4.80,(0,1),.10); cyl((0,3.06,6.1),(0,2.98,6.1),.10,LAMP,'gel',k=16)
    for x in (-2.3,2.3): cyl((x,9.30,-1.6),(x,9.62,-1.6),.12,(.20,.09,.055),'brick',.10,14) if x<0 else None
def barn():
    B=[(a,b) for a,b in comps('barn',('wood','glass','metal')) if (b-a).max()<4.6]
    def free(ax,at,u,y0,y1): return not any(a[ax]-.12<at<b[ax]+.12 and a[2-ax]-.06<u<b[2-ax]+.06 and a[1]<y1 and b[1]>y0 for a,b in B)
    for s in (-1,1):
        for z in np.arange(-8.7,8.8,.58):
            for y0,y1 in ((.26,1.5),(1.5,2.9),(2.9,4.3)):
                if free(0,s*6.10,z,y0,y1) and not (s<0 and y0>2.8): box((s*6.085,(y0+y1)/2,z),(.014,(y1-y0)/2,.03),RED)
        for x in np.arange(-5.7,5.8,.58):
            top=min(4.35+(6.05-abs(x))*1.48,7.4+(4.2-abs(x))*.5)-.25
            for y0 in np.arange(.26,top,1.2):
                y1=min(y0+1.2,top)
                if y1-y0>.2 and free(2,s*9.10,x,y0,y1) and not (abs(x)<5.1 and y0<4.2): box((x,(y0+y1)/2,s*9.085),(.03,(y1-y0)/2,.014),RED)
        box((s*6.06,.13,0),(.07,.15,9.05),(.21,.195,.17),'plaster',grain=2); [box((q*5.5,.13,s*9.06),(.55,.15,.07),(.21,.195,.17),'plaster',grain=0) for q in (-1,1)]
        box((0,4.40,s*9.27),(5.05,.045,.025),IRON,'metal',grain=0); [box((q*x,4.30,s*9.27),(.022,.13,.03),IRON,'metal') for q in (-1,1) for x in (3.0,4.6)]
    gutter(6.24,4.36,-9.4,9.4,6.16,ends=(0,1))
    for z in (-7.4,-3.6,3.6,7.4): cyl((0,9.40,z),(0,10.25,z),.013,TIN,'metal',.006,8); cyl((0,9.72,z),(0,9.82,z),.05,(.16,.24,.26),'gel',k=12)
    box((0,9.02,9.85),(.075,.10,.85),PLANK,grain=2); [bar((q*.95,8.72,z),(0,9.42,z),.02,.05,CREAM) for q in (-1,1) for z in (9.45,10.58)] # hay hood with its beam, pulley and rope
    for q in (-1,1): bar((q*.52,9.10,9.35),(q*.52,9.10,10.62),.62,.03,(.17,.155,.13),'roof',up=(q*.59,.81,0))
    cyl((-.05,8.80,10.45),(.05,8.80,10.45),.11,IRON,'metal',k=16); cyl((.10,8.80,10.45),(.10,5.35,10.45),.012,HAY,'cloth',k=6); tube([(.10,5.38,10.45),(.10,5.25,10.45),(.16,5.18,10.45),(.20,5.25,10.45)],.014,IRON)
    for s in (-1,1): lamp(0,4.95,s*9.10,(0,s),.20)
    rack(-6.14,1.75,-4.6,3.2); fork(-6.10,1.2,-1); spade(-6.10,1.75,-1); wheel((-6.24,.56,3.4),(-1,.16,0),.56); [cyl((-6.10,1.62,z),(-6.24,1.66,z),.012,IRON,'metal',k=8) for z in (5.4,5.9)]
    for z,r in ((5.4,.17),(5.9,.14)): [tube([(-6.20-.012*i,1.62-r+r*math.cos(t)*1.12,z+r*math.sin(t)*(.80+.05*i)) for t in np.linspace(0,6.28,17)],.011,HAY,'cloth',6) for i in range(3)]
def coop():
    for x in (-1,1):
        for z in (-1,1): box((x*1.615,1.6,z*1.245),(.055,.95,.016),CREAM,'paint'); box((x*1.645,1.6,z*1.20),(.016,.95,.055),CREAM,'paint')
        for s in (-1,1): bar((x*1.72,2.42,s*1.46),(0,3.24,s*1.46),.018,.06,CREAM,'paint')
        for s in (-1,1): box((x*1.665,1.70,s*.52),(.014,.46,.15),(.045,.10,.085)); [box((x*1.68,1.70+q,s*.52),(.008,.025,.14),(.045,.10,.085),grain=2) for q in (-.3,.3)]
    for x in (-1,1): [box((x*1.668,1.70,z),(.014,.49,.03),CREAM,'paint') for z in (-.35,.35)]; [box((x*1.668,y,0),(.014,.03,.38),CREAM,'paint',grain=2) for y in (1.23,2.17)]; box((x*1.668,1.70,0),(.010,.45,.014),CREAM,'paint')
    for s in (-1,1): box((s*.39,1.10,1.26),(.045,.48,.02),CREAM,'paint')
    box((0,1.60,1.26),(.46,.045,.02),CREAM,'paint',grain=0); box((0,3.27,0),(.10,.022,1.52),TIN,'metal',grain=2); box((-.62,1.12,1.265),(.24,.42,.016),RED); [box((-.62,1.12+q,1.285),(.23,.03,.008),CREAM,'paint',grain=0) for q in (-.3,.3)]
    box((0,1.62,-1.262),(.44,.90,.018),RED); [box((0,1.62+q,-1.285),(.42,.05,.010),CREAM,'paint',grain=0) for q in (-.72,0,.72)]; bar((-.36,.98,-1.285),(.36,1.56,-1.285),.010,.045,CREAM,'paint',up=(-.6,.8,0)); cyl((.33,1.55,-1.29),(.33,1.55,-1.34),.02,IRON,'metal',k=8)
    [box((s*.62,.30,-1.55-.0),(.02,.02,.02),IRON,'metal') for s in ()]; [box((0,.18+.18*i,-1.80+.18*i),(.36,.02,.10),PLANK,grain=0) for i in range(3)]; [bar((s*.36,.0,-1.92),(s*.36,.58,-1.32),.02,.06,PLANK) for s in (-1,1)]
def shelter():
    Y=lambda z: 3.66+z*.125
    for x in np.arange(-4.1,4.2,1.366): bar((x,Y(-3.1),-3.1),(x,Y(3.1),3.1),.04,.075,PLANK)
    box((0,Y(2.6)-.15,2.6),(4.25,.09,.06),PLANK,grain=0); box((0,Y(-2.6)-.15,-2.55),(4.25,.09,.06),PLANK,grain=0)
    for x in (-4,0,4):
        for s in (-1,1):
            if abs(x+s*.6)<4.1: bar((x+s*.09,3.15,2.6),(x+s*.62,Y(2.6)-.22,2.6),.04,.045,PLANK)
    for y in (.55,1.10): [box((s*4.03,y,0),(.016,.09,2.5),OLD,grain=2) for s in (-1,1)]; box((0,y,-2.645),(4.0,.09,.016),OLD,grain=0)
    gutter_back=[(x,Y(-3.28)-.02,-3.34) for x in (-4.5,4.5)]; cyl(*gutter_back,.055,TIN,'metal',k=10)
    x0=2.0 # a slatted hay rack on the back wall
    for y,z in ((1.30,-2.50),(1.98,-2.02)): box((x0,y,z),(.95,.03,.03),PLANK,grain=0)
    [cyl((x0+q,1.30,-2.50),(x0+q,1.98,-2.02),.014,IRON,'metal',k=7) for q in np.arange(-.88,.9,.16)]; [bar((x0+s*.93,1.98,-2.02),(x0+s*.93,1.98,-2.62),.025,.03,PLANK) for s in (-1,1)]
    for i in range(16): c=(x0-.8+1.6*G.random(),1.66+.30*G.random(),-2.40+.16*G.random()); box(c,(.16+.10*G.random(),.07,.08),A(HAY)*(.8+.4*G.random()),'hay',ry=G.random()*3,rx=(G.random()-.5)*.9,grain=0)
    for z in (-1.6,-1.15,-.7): cyl((-4.02,1.75,z),(-3.88,1.80,z),.014,IRON,'metal',k=8) # tack: a halter, a lead rope, a lantern
    [tube([(-3.93-.012*i,1.75-.20+.20*math.cos(t),-1.6+.15*math.sin(t)) for t in np.linspace(0,6.28,17)],.012,(.20,.10,.05),'cloth',6) for i in range(3)]; tube([(-3.93,1.78,-1.15),(-3.92,1.35,-1.26),(-3.92,1.02,-1.15),(-3.92,1.35,-1.04),(-3.93,1.78,-1.15)],.011,(.16,.045,.03),'cloth',6)
    cyl((-3.90,1.44,-.7),(-3.90,1.62,-.7),.055,LAMP,'gel',k=12); [cyl((-3.90,y,-.7),(-3.90,y+.03,-.7),.07,IRON,'metal',k=12) for y in (1.41,1.62)]; tube([(-3.90,1.65,-.7),(-3.90,1.80,-.7)],.006,IRON,k=6)
    fork(4.0,1.6,-1); spade(4.0,1.0,-1); wheel((4.42,.55,1.2),(1,.16,0),.55)
def hoghut():
    Y=lambda z: 1.76+z*.10
    for x in np.arange(-2.25,2.3,.9): bar((x,Y(-1.7),-1.7),(x,Y(1.95),1.95),.03,.05,PLANK)
    box((0,1.86,1.6),(2.35,.06,.05),PLANK,grain=0)
    for y in (.45,1.05): [box((s*2.24,y,0),(.014,.07,1.55),OLD,grain=2) for s in (-1,1)]; box((0,y,-1.53),(2.2,.07,.014),OLD,grain=0)
    for s in (-1,1): box((s*2.36,.75,-1.62),(.045,.76,.045),OLD)
def store():
    for x in (-1,1):
        box((x*7.98,2.1,6.125),(.11,2.05,.022),CREAM,'paint'); box((x*8.10,2.1,6.02),(.022,2.05,.11),CREAM,'paint'); box((x*7.98,2.1,-6.10),(.11,2.05,.022),CREAM,'paint'); box((x*8.10,2.1,-6.0),(.022,2.05,.11),CREAM,'paint')
    for x in np.arange(-8.0,8.05,1.6): box((x,6.50,6.24),(.05,.16,.10),CREAM,'paint'); box((x,6.36,6.20),(.05,.06,.05),CREAM,'paint') # brackets under the cornice
    for x in (-7.6,-2.6,2.6,7.6):
        box((x,.30,8.9),(.11,.14,.11),CREAM,'paint'); box((x,2.98,8.9),(.12,.045,.12),CREAM,'paint')
        for s in (-1,1):
            if abs(x+s*.5)<8: bar((x+s*.07,2.48,8.9),(x+s*.55,2.98,8.9),.035,.04,CREAM,'paint')
    box((0,3.04,8.9),(8.0,.055,.055),CREAM,'paint',grain=0)
    for x in (-5.1,5.1): lamp(x,2.98,6.12,(0,1),.15)
    lamp(0,7.05,6.2,(0,1),.0001) if 0 else None; bench(-5.0,.18,6.18,.85); wheel((7.35,.74,6.36),(0,.18,1),.55)
    for x in (-1.98,1.98): box((x,1.5,6.125),(.07,1.52,.025),CREAM,'paint')
    box((0,3.02,6.125),(2.05,.07,.025),CREAM,'paint',grain=0); cyl((5.2,4.3,-3.0),(5.2,5.5,-3.0),.12,TIN,'metal',k=14); cyl((5.2,5.5,-3.0),(5.2,5.68,-3.0),.20,TIN,'metal',.02,14)
    for z in (11.3,): [box((x,.55,z),(.07,.60,.07),OLD) for x in (-6.8,-4.6)]; cyl((-7.1,1.02,z),(-4.3,1.02,z),.055,OLD,'wood',k=10) # hitching rail
def tone(n,mat,to): # repaint one material of a building, keeping its own light and dark
    ps=read(n); q=next(q for q in ps if q['mat']==mat); q['col']=q['col'].copy(); q['col'][:,:3]*=A(to)/q['col'][:,:3].mean(0); glb.write(n,ps)
for n in (sys.argv[1:] or ['house','barn','coop','shelter','hoghut','store']):
    if n=='coop': # its panes lay in the same plane as the boards and flickered
        ps=read(n); q=next(q for q in ps if q['mat']=='window'); x=q['pos'][:,0].copy(); q['pos']=q['pos'].copy(); q['pos'][:,0]=np.sign(x)*np.where(abs(x)>1.62,1.662,1.60); glb.write(n,ps)
    if n=='store': tone('store','siding',(.44,.395,.30))
    build.M.clear(); globals()[n](); new=parts(); old=[dict(q,col=q['col'].copy()) for q in read(n)]; glb.shade(new+old,rays=48,reach=1.2,floor=True); glb.write('trim-'+n,new); print(n,sum(len(q['idx'])//3 for q in new),'triangles',[q['mat'] for q in new])
