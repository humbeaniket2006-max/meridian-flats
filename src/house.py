"""Ground floor of the ranch house opened up: real windows and door, living room, kitchen and bedroom. Starts from the closed house in src/npz/house.glb. python3 src/house.py"""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from build import *
F,C=.60,3.20; WH=(.60,.585,.53); ps=read('../src/npz/house')
def drop(m,test):
    p=next(q for q in ps if q['mat']==m); T=p['pos'][p['idx'].reshape(-1,3)]; k=test(T); p['idx']=p['idx'].reshape(-1,3)[~k].ravel(); return k.sum()
sd=next(q for q in ps if q['mat']=='siding'); COL=sd['col'][:,:3].mean(0)
up=lambda T: T[:,:,1].max(1); wallish=lambda T: ((abs(abs(T[:,:,0])-4.04)<.10).all(1)|(abs(abs(T[:,:,2])-4.79)<.09).all(1))
print('taken out',drop('siding',lambda T: (up(T)<3.27)|(abs(abs(T[:,:,2])-4.75)<.01).all(1)),drop('window',lambda T: up(T)<3.3),drop('paint',lambda T: (up(T)<3.3)&wallish(T)),drop('wood',lambda T: (up(T)<2.85)&(T[:,:,1].min(1)>.55)&(abs(T[:,:,0]).max(1)<.6)&(abs(T[:,:,2]-4.78)<.08).all(1)))
Wn=(1.45,2.95); FR=[(-3,-2,*Wn),(2,3,*Wn)]; DR=(-.52,.52,F,2.78); BK=[(-2.5,-1.5,*Wn),(1.5,2.5,*Wn)]; SD=[(z-.5,z+.5,*Wn) for z in (-2.8,0,2.8)]
gable=lambda x: 8.6-abs(x)*.65
wall('z',4.75,1,-4,4,.5,gable,FR+[DR],'siding',COL); wall('z',-4.75,-1,-4,4,.5,gable,BK,'siding',COL); [wall('x',s*4,s,-4.75,4.75,.5,3.25,SD,'siding',COL) for s in (-1,1)]
[window('z',4.75,1,h,TRIM=WH) for h in FR]; [window('z',-4.75,-1,h,TRIM=WH) for h in BK]; [window('x',s*4,s,h,TRIM=WH) for s in (-1,1) for h in SD]
CREAM,GREEN,BLUE=(.60,.535,.40),(.40,.455,.36),(.38,.43,.45); X,Z=3.88,4.63
def inner(axis,at,n,lo,hi,holes,c): # painted wall with a skirting board and a rail
    wall(axis,at,n,lo,hi,F,C,holes,'plaster',c); cut=sorted((h[0],h[1]) for h in holes if h[2]<=F+.01); a=lo; S=[]
    for u,v in cut: S.append((a,u)); a=v
    S.append((a,hi))
    for u,v in S:
        if v-u<.05: continue
        q=((u+v)/2,F+.07,at+n*.012) if axis=='z' else (at+n*.012,F+.07,(u+v)/2); box(q,((v-u)/2,.07,.012) if axis=='z' else (.012,.07,(v-u)/2),WH,'paint',grain=0 if axis=='z' else 2)
PX,PZ=-.20,-.90; BD=(-2.25,-1.30,F,2.70) # the bedroom's walls and its doorway
fb=lambda H,a,b: [h for h in H if a<=(h[0]+h[1])/2<=b]
inner('z',Z,-1,-X,X,FR+[DR],CREAM); inner('x',-X,1,PZ+.06,Z,fb(SD,PZ,9),CREAM); inner('x',X,-1,-Z,Z,SD,GREEN if 0 else CREAM); inner('z',-Z,1,PX+.06,X,fb(BK,PX,9),GREEN); inner('z',-Z,1,-X,PX-.06,fb(BK,-9,PX),BLUE); inner('x',-X,1,-Z,PZ-.06,fb(SD,-9,PZ),BLUE)
inner('z',PZ+.06,1,-X,PX+.06,[],CREAM); inner('z',PZ-.06,-1,-X,PX-.06,[],BLUE); inner('x',PX+.06,1,-Z,PZ+.06,[BD],GREEN); inner('x',PX-.06,-1,-Z,PZ-.06,[BD],BLUE)
for z in BD[:2]: box((PX,(F+BD[3])/2,z),(.085,(BD[3]-F)/2+.04,.045),WH,'paint')
box((PX,BD[3]+.03,(BD[0]+BD[1])/2),(.085,.045,.56),WH,'paint',grain=2)
for x in DR[:2]: box((x,(F+DR[3])/2,4.69),(.05,(DR[3]-F)/2+.05,.10),WH,'paint')
box((0,DR[3]+.03,4.69),(.57,.05,.10),WH,'paint',grain=0)
def leaf(y,h,z,w): box((-.44,y,z),(.022,h,w),(.10,.20,.17),'paint') # the front door stands open
leaf(F+.55,.53,4.12,.46); leaf(F+2.06,.08,4.12,.46); [leaf(F+1.53,.46,z,.07) for z in (4.51,3.73)]; quad('glass',[(-.44,F+1.08,3.8),(-.44,F+1.08,4.44),(-.44,F+1.98,4.44),(-.44,F+1.98,3.8)],(1,0,0),[[0,0],[1,0],[1,1],[0,1]],(.75,.8,.8)); cyl((-.41,F+1.05,3.72),(-.36,F+1.05,3.72),.027,(.40,.27,.08),'chrome')
w=.155; n=int(2*X/w)+1 # floorboards run front to back, with staggered ends
for i in range(n):
    x0=-X+i*w; x1=min(x0+w-.004,X); z=-Z-G.uniform(0,1.6)
    while z<Z: e=z+G.uniform(1.4,2.6); a,b=max(z,-Z),min(e-.004,Z); t=A((.36,.215,.105))*G.uniform(.82,1.15); z=e; b>a and quad('wood',[(x0,F,a),(x1,F,a),(x1,F,b),(x0,F,b)],(0,1,0),[[x0+i*.37,a],[x1+i*.37,a],[x1+i*.37,b],[x0+i*.37,b]],t)
quad('paint',[(-X,F-.012,-Z),(X,F-.012,-Z),(X,F-.012,Z),(-X,F-.012,Z)],(0,1,0),[[0,0]]*4,(.03,.02,.012))
for a in np.linspace(-X,X,9)[:-1]:
    for b in np.linspace(-Z,Z,11)[:-1]: quad('plaster',[(a,C,b),(a+.97,C,b),(a+.97,C,b+.926),(a,C,b+.926)],(0,-1,0),[[a,b],[a+1,b],[a+1,b+1],[a,b+1]],(.60,.58,.52))
def rug(x,z,w,d,c1,c2): # braided stripes
    k=9
    for i in range(k): f=1-i/k; quad('cloth',[(x-w*f,F+.006+i*.0012,z-d*f),(x+w*f,F+.006+i*.0012,z-d*f),(x+w*f,F+.006+i*.0012,z+d*f),(x-w*f,F+.006+i*.0012,z+d*f)],(0,1,0),[[0,0],[1,0],[1,1],[0,1]],c1 if i%2==0 else c2)
rug(-2.0,1.75,1.25,.85,(.26,.055,.040),(.42,.36,.25)); rug(-1.25,-2.6,.55,.85,(.10,.17,.23),(.44,.40,.32)); rug(1.55,1.7,1.05,.95,(.13,.20,.13),(.40,.35,.24))
def drapes(axis,at,o,h,c): # a pair of curtains on a rod
    a,b,y0,y1=h; e=lambda u,y,k: (u,y,at+o*k) if axis=='z' else (at+o*k,y,u); cyl(e(a-.22,y1+.13,.10),e(b+.22,y1+.13,.10),.012,(.30,.20,.08),'chrome',k=8)
    for u0,u1 in ((a-.20,a+.13),(b-.13,b+.20)):
        n=14; U=np.linspace(u0,u1,n+1); D=.10+.028*np.sin(np.arange(n+1)*2.1); V=np.linspace(y0-.18,y1+.12,6)
        for i in range(n):
            for j in range(5): p=[e(U[i],V[j],D[i]),e(U[i+1],V[j],D[i+1]),e(U[i+1],V[j+1],D[i+1]),e(U[i],V[j+1],D[i])]; [quad('cloth',p,(0,0,s) if axis=='z' else (s,0,0),[[u,v] for u,v in ((0,0),(1,0),(1,1),(0,1))],A(c)*(.8+.4*(D[i]-.072)/.056)) for s in (1,-1)]
RUST,OAT,NAVY=(.36,.085,.050),(.50,.45,.34),(.15,.21,.27)
[drapes('z',Z,-1,h,RUST if h[0]<0 else OAT) for h in FR]; drapes('x',-X,1,SD[2],RUST); drapes('x',-X,1,SD[1],RUST) if 0 else None; [drapes('x',X,-1,h,OAT) for h in SD[1:]]; drapes('z',-Z,1,BK[0],NAVY); drapes('x',-X,1,SD[0],NAVY)
# kitchen units along the back wall, shelf, pictures, stove pipe, lamp shades
box((2.62,F+.44,-4.32),(1.24,.40,.28),(.42,.45,.38),'paint'); box((2.62,F+.86,-4.31),(1.27,.025,.32),(.34,.20,.095),grain=0); [box((x,F+.46,-4.032),(.27,.32,.010),(.47,.50,.43),'paint') for x in (1.73,2.32,2.91,3.50)]; [cyl((x+.20,F+.66,-4.02),(x+.20,F+.66,-3.99),.014,(.35,.24,.09),'chrome',k=8) for x in (1.73,2.32,2.91,3.50)]
box((3.72,F+1.55,-3.9),(.14,.015,.50),PINE,grain=2); [cyl((3.72,F+1.565,-4.3+.14*i),(3.72,F+1.565+h,-4.3+.14*i),.045,c,'gel',k=14) for i,(h,c) in enumerate(zip((.17,.13,.20,.15,.18,.12,.16),((.40,.30,.12),(.12,.24,.24),(.55,.52,.45),(.36,.08,.05),(.42,.30,.10),(.55,.52,.45),(.14,.26,.16))))]
def pic(axis,at,o,u,y,w,h,cs):
    P=lambda a,b,k: (a,b,at+o*k) if axis=='z' else (at+o*k,b,a); S=lambda a,b,k: (a,b,k) if axis=='z' else (k,b,a); box(P(u,y,.012),S(w+.035,h+.035,.012),(.10,.055,.025)); m=len(cs)
    for i,c in enumerate(cs): box(P(u,y+h-(2*i+1)*h/m,.026),S(w,h/m,.003),c,'cloth',tone=0)
pic('z',PZ+.06,1,-2.3,F+1.62,.42,.27,((.34,.46,.55),(.45,.50,.47),(.16,.22,.12),(.40,.33,.12))); pic('x',PX-.06,-1,-3.4,F+1.5,.26,.20,((.55,.36,.20),(.42,.20,.11),(.09,.10,.08))); pic('z',Z,-1,-1.25,F+1.72,.24,.30,((.44,.46,.44),(.32,.27,.18),(.12,.14,.08)))
cyl((-3.45,F+.82,1.15),(-3.45,C,1.15),.065,(.05,.05,.052),'metal',k=16); cyl((-3.45,C-.04,1.15),(-3.45,C,1.15),.12,(.05,.05,.052),'metal',k=18); box((-3.38,F+.012,1.15),(.46,.012,.50),(.16,.075,.055),'brick') # hearth and pipe
for x,z in ((-2.0,1.75),(1.55,1.7),(1.7,-2.6),(-2.2,-2.8)): cyl((x,C-.03,z),(x,C,z),.07,(.35,.24,.09),'chrome',k=16); quad('gel',[(x-.001,C-.2,z)]*4,(0,1,0),[[0,0]]*4,WH) if 0 else cyl((x,C-.12,z),(x,C-.03,z),.15,(.62,.58,.48),'gel',.07,22,False)
new=parts(); glb.shade(new,rays=64,reach=1.0,floor=False); have={q['mat']:q for q in ps}
for q in new:
    if q['mat']=='plaster': q['col'][:,3]=.62+.38*q['col'][:,3]
    o=have.get(q['mat'])
    if o is None: ps.append(q); continue
    o['idx']=np.r_[o['idx'],q['idx']+len(o['pos'])]
    for k in ('pos','nor','uv','col'): o[k]=np.r_[o[k],q[k]]
for q in ps: # a white farmhouse; thin rails were baked far too dark
    if q['mat']=='siding': q['col'][:,:3]*=A([.60,.58,.52])/COL
    if q['mat']=='paint': k=q['pos'][:,2]>6.9; q['col'][k,3]=.55+.45*q['col'][k,3]
glb.write('house',ps)
