"""Two tools the picture-to-model step kept getting wrong, built from plain shapes: a hand-cranked sausage filler and a bee smoker. python3 src/handmade.py"""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import build; from build import *
STEEL,CAST,IRON,TIN,BRASS,WOOD,HIDE,BLACK=(.50,.50,.49),(.34,.35,.35),(.10,.10,.105),(.40,.41,.41),(.48,.33,.12),(.42,.25,.115),(.20,.085,.038),(.035,.03,.028)
def lathe(P,col,mat='steel',c=(0,0,0),k=36): # a profile of (radius, height) turned round an upright axis
    P=A(P,float); d=np.gradient(P,axis=0); N=np.c_[d[:,1],-d[:,0]]; N/=np.linalg.norm(N,axis=1,keepdims=True)
    for j in range(k):
        a,b=j/k*6.28318,(j+1)/k*6.28318
        for i in range(len(P)-1): v=[(c[0]+P[q,0]*math.cos(t),c[1]+P[q,1],c[2]+P[q,0]*math.sin(t)) for q,t in ((i,a),(i,b),(i+1,b),(i+1,a))]; n=[(N[q,0]*math.cos(t),N[q,1],N[q,0]*math.sin(t)) for q,t in ((i,a),(i,b),(i+1,b),(i+1,a))]; quad(mat,v,n,[[j/k,P[i,1]*4],[(j+1)/k,P[i,1]*4],[(j+1)/k,P[i+1,1]*4],[j/k,P[i+1,1]*4]],col)
def tube(P,r,col,mat='steel',k=12): [cyl(a,b,r,col,mat,k=k) for a,b in zip(P,P[1:])]
def ball(c,r,col,mat): lathe([(max(1e-4,r*math.sin(t)),-r*math.cos(t)) for t in np.linspace(0,math.pi,9)],col,mat,c,16)
def bend(P,R,col,mat='steel',k=16): # a pipe that narrows along a curve
    P=A(P,float); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); X=A([1.,0,0]); Y=np.cross(T,X); O=[(X*math.cos(j/k*6.28318)+Y*math.sin(j/k*6.28318)) for j in range(k+1)]
    for i in range(len(P)-1):
        for j in range(k): q=((i,j),(i,j+1),(i+1,j+1),(i+1,j)); quad(mat,[P[a]+O[b][a]*R[a] for a,b in q],[O[b][a] for a,b in q],[[b/k,a/5] for a,b in q],col)
def stuffer(): # five litres, upright, on a cast foot
    box((0,.016,0),(.135,.010,.115),CAST,'metal'); box((0,.030,0),(.120,.006,.100),CAST,'metal')
    for x in (-.115,.115):
        for z in (-.095,.095): cyl((x,0,z),(x,.010,z),.014,BLACK,'metal',.011,14); cyl((x,.026,z),(x,.033,z),.008,IRON,'metal',k=6)
    for x in (-.100,.100): cyl((x,.034,-.005),(x,.585,-.005),.0105,STEEL,'steel',k=16); [cyl((x,y,-.005),(x,y+.012,-.005),.017,CAST,'metal',k=6) for y in (.036,.535,.587)]
    lathe([(.0001,.052),(.060,.052),(.074,.060),(.079,.072),(.079,.076),(.0755,.080),(.0755,.352),(.079,.356),(.081,.362),(.079,.368),(.0725,.368),(.0715,.360),(.0715,.180)],STEEL) # the barrel, open at the top
    for x in (-1,1): box((x*.090,.075,-.005),(.014,.012,.020),CAST,'metal')
    lathe([(.0001,.330),(.066,.330),(.070,.334),(.070,.344),(.066,.348),(.012,.350),(.012,.362),(.0001,.362)],(.62,.62,.60),'gel') # piston
    box((0,.560,-.005),(.122,.014,.026),CAST,'metal',grain=0); box((.012,.600,-.005),(.040,.036,.034),CAST,'metal'); box((.012,.600,.030),(.032,.028,.003),TIN,'steel'); [cyl((.012+x,.600+y,.032),(.012+x,.600+y,.036),.004,IRON,'metal',k=8) for x in (-.024,.024) for y in (-.020,.020)]
    box((-.010,.560,-.005),(.0065,.215,.0065),STEEL,'steel'); [box((-.001,.36+.0145*i,-.005),(.0035,.0036,.0065),TIN,'steel') for i in range(28)] # toothed rack
    cyl((.050,.604,-.005),(.092,.604,-.005),.009,STEEL,'steel',k=14); cyl((.086,.604,-.005),(.100,.604,-.005),.017,CAST,'metal',k=18); bar_=[(.096,.604,-.005),(.099,.545,.028),(.101,.470,.070)]; tube(bar_,.0075,STEEL); cyl((.101,.470,.070),(.112,.470,.070),.006,STEEL,'steel',k=10); lathe_h((.112,.470,.070),(.182,.470,.070),WOOD)
    cyl((0,.088,.070),(0,.088,.092),.026,CAST,'metal',.024,22); cyl((0,.088,.090),(0,.088,.108),.031,STEEL,'steel',k=24); [box((math.sin(t)*.031,.088+math.cos(t)*.031,.099),(.0035,.0035,.0085),STEEL,'steel') for t in np.arange(0,6.28,.7854)]
    cyl((0,.088,.108),(0,.088,.132),.020,STEEL,'steel',.0125,22); cyl((0,.088,.132),(0,.088,.232),.0125,STEEL,'steel',.0105,20,False); cyl((0,.088,.2315),(0,.088,.2325),.0105,BLACK,'metal',k=18)
def lathe_h(a,b,col): # a turned wooden grip lying along x
    x0,y,z=a; L=b[0]-x0; P=[(0,.007),(.08,.0125),(.35,.0155),(.65,.0140),(.92,.0125),(1,.008)]
    for (s,r),(e,q) in zip(P,P[1:]): cyl((x0+s*L,y,z),(x0+e*L,y,z),r,col,'wood',q,16,False)
    cyl((x0+L-.0005,y,z),(x0+L,y,z),.008,col,'wood',k=16)
def smoker(): # the can in front, the bellows behind it
    r=.052; lathe([(.0001,.012),(r-.004,.012),(r,.016),(r+.002,.020),(r,.024),(r,.088),(r+.0018,.092),(r,.096),(r,.176),(r+.003,.180),(r+.003,.184),(r-.001,.187)],TIN); lathe([(r+.0045,.183),(r+.0045,.197),(r+.001,.202),(.040,.224),(.029,.243),(.021,.254)],STEEL)
    bend([(0,.250,0),(0,.266,.003),(0,.282,.013),(0,.293,.030),(0,.299,.050),(0,.300,.066)],[.021,.0195,.0175,.0155,.0135,.012],STEEL); cyl((0,.300,.0645),(0,.300,.0662),.0118,BLACK,'metal',k=16)
    for x in (-1,1): cyl((x*.010,.190,-r-.006),(x*.022,.190,-r-.006),.0045,IRON,'metal',k=10)
    cyl((-.020,.190,-r-.006),(.020,.190,-r-.006),.003,BRASS,'steel',k=8); tube([(0,.205,-.046),(0,.226,-.058),(0,.236,-.050),(0,.232,-.032)],.0026,IRON,k=8) # hinge, and the ring that lifts the lid
    for t in np.arange(.55,5.9,.62): a=t-math.pi/2; tube([((r+.011)*math.cos(a),.026,(r+.011)*math.sin(a)),((r+.011)*math.cos(a),.150,(r+.011)*math.sin(a))],.0017,IRON,k=6) # wire guard: the can gets hot
    for y in (.026,.088,.150): W=[((r+.0115)*math.cos(a),y,(r+.0115)*math.sin(a)) for a in np.linspace(-1.02,4.16,26)]; tube(W,.0021,IRON,k=6)
    for x in (-1,1): box((x*.030,.090,-r-.012),(.006,.060,.0022),IRON,'metal'); box((x*.030,.036,-r-.004),(.006,.003,.010),IRON,'metal'); box((x*.030,.146,-r-.004),(.006,.003,.010),IRON,'metal')
    z0=-r-.020; box((0,.105,z0),(.052,.098,.006),WOOD); top=A([0,.200,-.034]); d=A([0,math.cos(.20),-math.sin(.20)]) # front board, and the back board that swings open at the bottom
    a,b=.200,.010; back=lambda y: z0-.018-(a-y)*.235
    for y0,y1 in ((b,a),): box((0,(y0+y1)/2,(back(y0)+back(y1))/2-.006),(.052,(y1-y0)/2/math.cos(.232),.006),WOOD,rx=.231)
    Y=np.linspace(b+.006,a-.004,9)
    for s in (-1,1): # pleated leather on both sides, the bottom and the top
        for y0,y1 in zip(Y,Y[1:]):
            for i in range(6):
                q=lambda f,y: (s*(.050-(.010 if round(f*6)%2 else 0)),y,(z0-.006)*(1-f)+(back(y)+.002)*f); f0,f1=i/6,(i+1)/6; v=[q(f0,y0),q(f1,y0),q(f1,y1),q(f0,y1)]; n=np.cross(A(v[1])-A(v[0]),A(v[3])-A(v[0])); n=n/np.linalg.norm(n); quad('cloth',v,n if n[0]*s>0 else -n,[[f0,y0*8],[f1,y0*8],[f1,y1*8],[f0,y1*8]],A(HIDE)*(1.0 if i%2 else .72))
    for y,sg in ((Y[0],-1),(Y[-1],1)):
        for i in range(6): f0,f1=i/6,(i+1)/6; yy=lambda f: y+sg*(-.008 if round(f*6)%2 else 0); zz=lambda f: (z0-.006)*(1-f)+(back(y)+.002)*f; quad('cloth',[(-.048,yy(f0),zz(f0)),(.048,yy(f0),zz(f0)),(.048,yy(f1),zz(f1)),(-.048,yy(f1),zz(f1))],(0,sg,0),[[0,f0],[1,f0],[1,f1],[0,f1]],A(HIDE)*(1.0 if i%2 else .72))
    for x in (-.044,.044): [cyl((x,y,z0+.006),(x,y,z0+.0085),.0032,BRASS,'steel',k=8) for y in (.020,.062,.105,.148,.190)]
    cyl((0,.034,z0+.004),(0,.034,-r+.004),.009,TIN,'steel',k=14); tube([(0,.150,z0+.008),(0,.168,z0+.020),(0,.176,z0+.014)],.003,IRON,k=8)
def wellin(): # the inside of the well: a dark shaft and the water in it, which also closes the pinholes in the scanned stones
    lathe([(.845,.02),(.850,.30),(.845,.60),(.80,.80)],(.055,.050,.045),'metal',k=40); lathe([(.585,.80),(.585,.55),(.585,.16)][::-1],(.13,.12,.105),'metal',k=40); lathe([(.0001,.34),(.60,.34)][::-1],(.02,.035,.035),'gel',k=40)
for n in (sys.argv[1:] or ['stuffer','smoker','wellin']):
    build.M.clear(); globals()[n](); ps=parts(); lo=min(q['pos'][:,1].min() for q in ps); [q.update(pos=q['pos']-A([0,lo,0])) for q in ps]; glb.shade(ps,rays=64,reach=.12,floor=True); glb.write('o-'+n,ps); P=np.concatenate([q['pos'] for q in ps]); print(n,np.ptp(P,axis=0).round(3),'lowest',P[:,1].min().round(3))
