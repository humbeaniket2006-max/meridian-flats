"""Finer pickup and wheels: the same design as the web game, rebuilt with smooth panels, a real cabin and proper tyres. Run: python3 src/truckhi.py"""
import re
L=open('/home/claude/game/build/hard.py').read().split('\n'); i=next(k for k,l in enumerate(L) if l.startswith("W,RED")); a=next(k for k,l in enumerate(L) if l.startswith('# ---- pickup')); z=next(k for k,l in enumerate(L) if l.startswith("save('truck'")); h=next(k for k,l in enumerate(L) if k>40 and re.match(r"^\S",l) and k>L.index("    if ao:") )
head='\n'.join(L[:h]).replace("'build/","'src/npz/").replace('"build/','"src/npz/').replace('1-.8*h/28','1-.62*h/40').replace('range(28)]\n        for i','range(40)]\n        for i').replace('segments=28,radius1=r','segments=56,radius1=r')
body='\n'.join([L[i]]+L[a:z]).replace(",1.9,'car',P,.075)",",1.9,'car',P,.085,seg=5)" if 'seg' in head.split('def prism')[1][:80] else ",1.9,'car',P,.085)").replace('seg=22','seg=40').replace('seg=20','seg=32').replace("range(10)]","range(19)]").replace("math.pi*i/9","math.pi*i/18")
exec(head); exec(body)
# cabin and trim the web version left out
box(.03,.03,.5,.36,1.2,.62,'paint','16181a',.008,rx=-.5); [box(.012,.42,.5,s*.80,.97,.1,'paint','3a2c20',.004) for s in (1,-1)]; box(.09,.02,.02,0,1.62,.36,'paint','0d0f11'); box(.22,.07,.02,0,1.66,.33,'paint','2a2c2e',.008)
[box(.05,.11,.02,s*.95,.80,2.40,'paint','b5651f',.006) for s in (1,-1)]; [box(.36,.012,.40,s*.70,.40,z,'paint','111213') for s in (1,-1) for z in (1.58,-1.55)]
[box(.27,.26,.015,s*.80,.36,-2.06,'paint','141516',.004) for s in (1,-1)]; tube((-.55,.33,-1.9),(-.55,.33,-2.72),.032,mat='metal',col='8a8d90',seg=14)
save('truck',.20,aod=.7)
q=math.pi/2; R,w=.4,.25
lathe([(R*.60,-w*.40),(R*.66,-w*.49),(R*.80,-w*.52),(R*.91,-w*.47),(R*.965,-w*.38),(R*.975,-w*.2),(R*.975,w*.2),(R*.965,w*.38),(R*.91,w*.47),(R*.80,w*.52),(R*.66,w*.49),(R*.60,w*.40),(R*.60,-w*.40)],'tyre','1b1a19',56,T(rz=q))
lathe([(R*.70,w*.515),(R*.72,w*.525),(R*.76,w*.525),(R*.78,w*.518)],'tyre','cfcac0',56,T(rz=-q))
n=44
for i in range(n):
    for s in (1,-1): aa=2*math.pi*(i+(s>0)*.5)/n; box(w*.42,R*.035,R*.085,s*w*.235,R*.975*math.cos(aa),R*.975*math.sin(aa),'tyre','1f1e1d',0,rx=aa,ry=0)
for s in (1,-1): lathe([(R*.61,w*.46),(R*.585,w*.44),(R*.56,w*.30),(R*.46,w*.16),(R*.40,w*.13),(R*.30,w*.24),(R*.26,w*.25)],'metal','c3c6c8',48,T(rz=-q*s)); lathe([(R*.27,w*.24),(R*.25,w*.36),(R*.17,w*.45),(.001,w*.48)],'metal','dfe2e4',40,T(rz=-q*s))
for i in range(12): a=2*math.pi*i/12; box(.012,R*.10,R*.055,w*.17,R*.43*math.cos(a),R*.43*math.sin(a),'paint','0b0b0c',.004,rx=a); 
save('wheel',.5,gao=False,aod=.12)
