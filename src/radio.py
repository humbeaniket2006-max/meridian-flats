"""Three short loops for the vehicle radio, composed and synthesised here. python3 src/radio.py -> snd/radio1..3.ogg"""
import numpy as np, subprocess; from scipy.signal import butter,sosfilt,lfilter
R=32000; g=np.random.default_rng(7); hz=lambda n: 440*2**((n-69)/12)
def pluck(n,d,bright=.5): # a string: a burst of noise in a damped loop
    p=int(R/hz(n)); x=np.zeros(int(d*R)); b=g.uniform(-1,1,p); x[:p]=np.convolve(b,[bright,1-bright],'same'); a=np.zeros(p+2); a[0]=1; a[p]=-.498; a[p+1]=-.498; return lfilter([1],a,x)*np.minimum(1,np.linspace(8,0,len(x)))
def bow(n,d): q=np.arange(int(d*R))/R; f=hz(n)*(1+.005*np.sin(2*np.pi*5.4*q)*np.minimum(1,q*3)); ph=np.cumsum(f)/R; x=sum(np.sin(2*np.pi*h*ph)/h**1.15*(1 if h%2 else .8) for h in range(1,11)); return x*np.minimum(1,q*14)*np.minimum(1,(d-q)*9)*.32
def keys(n,d): q=np.arange(int(d*R))/R; f=hz(n); return (np.sin(2*np.pi*f*q+1.4*np.exp(-q*5)*np.sin(2*np.pi*f*q))+.12*np.sin(2*np.pi*f*7*q)*np.exp(-q*22))*np.exp(-q*1.5)*np.minimum(1,q*200)*np.minimum(1,(d-q)*20)*(1+.12*np.sin(2*np.pi*4.6*q))*.4
def bass(n,d): q=np.arange(int(d*R))/R; f=hz(n); return (np.sin(2*np.pi*f*q)+.35*np.sin(4*np.pi*f*q))*np.exp(-q*2.6)*np.minimum(1,q*120)*np.minimum(1,(d-q)*20)*.8
def brush(d,lo,hi,k): q=np.arange(int(d*R))/R; return sosfilt(butter(2,[lo,hi],'band',fs=R,output='sos'),g.normal(size=len(q)))*np.exp(-q*k)
def song(k,secs,notes):
    n=int(secs*R); x=np.zeros(n)
    for t,a,v in notes: i=(int(t*R)+np.arange(len(a)))%n; np.add.at(x,i,a*v) # tails wrap round, so the loop has no seam
    y=x+.22*np.roll(x,int(.083*R))+.14*np.roll(x,int(.137*R)); y=sosfilt(butter(2,[90,9000],'band',fs=R,output='sos'),np.r_[y,y])[n:]; y=np.tanh(y/np.abs(y).max()*1.5)*.62
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','1','-map_metadata','-1',f'snd/radio{k}.ogg'],input=y.astype('<f4').tobytes(),check=True); print(k,round(secs,1),'s')
# 1. a two-step in G: bass and strum in turn, a picked tune over it
b=60/112; C={'G':(43,[55,59,62,67]),'C':(48,[55,60,64,67]),'D':(50,[54,57,62,66]),'e':(40,[55,59,64,67])}; bars='G G C G G e D D G G C C G D G G'.split(); N=[]; tune=[67,69,71,74,71,69,67,62, 64,67,69,67,64,62,0,0]; pent=[62,64,67,69,71,74,76]
for i,c in enumerate(bars):
    r,h=C[c]; t=i*2*b*2
    for j in range(4): u=t+j*b; N+=[(u,bass(r if j%2==0 else r+7-(12 if r>46 else 0),b*.9),.55)] if j%2==0 else [(u+.006*q,pluck(n,.5,.6),.20) for q,n in enumerate(h)]+[(u,brush(.12,1800,9000,40),.20)]
    for j in range(8):
        n=tune[(i*8+j)%16] if i%4<2 else (0 if g.random()<.3 else int(g.choice([p for p in pent if p%12 in [q%12 for q in h] or j%2])))
        if n: N.append((t+j*b/2+(.04 if j%2 else 0),pluck(n,.8,.85),.42))
song(1,16*4*b,N)
# 2. a waltz in D for fiddle and guitar
b=60/126; H=[(38,[57,62,66]),(38,[57,62,66]),(43,[59,62,67]),(38,[57,62,66]),(35,[59,62,66]),(43,[59,62,67]),(45,[57,61,64]),(38,[57,62,66])]*2; T=[(74,2),(78,1),(81,3),(79,2),(78,1),(74,3),(71,2),(74,1),(79,2),(78,1),(76,3),(74,3),(78,1),(79,1),(81,1),(86,3),(83,2),(81,1),(78,3),(74,1),(76,1),(78,1),(79,2),(76,1),(73,3),(74,3)]; N=[]
for i,(r,h) in enumerate(H): t=i*3*b; N+=[(t,bass(r,b*1.6),.6)]+[(t+j*b+.007*q,pluck(n,.55,.5),.19) for j in (1,2) for q,n in enumerate(h)]
t=0
for n,d in T: N+=[(t*b,bow(n,d*b*.97),.34),(t*b,bow(n-12 if n>80 else n-5 if False else n-12,d*b*.9),.10)]; t+=d
song(2,48*b,N)
# 3. late evening: slow electric piano, soft bass and brushes
b=60/76; H=[(45,[55,60,64,71]),(50,[54,60,64,69]),(43,[54,59,62,69]),(48,[55,59,64,71]),(42,[57,60,64,69]),(47,[57,62,63,69]),(40,[55,59,62,66]),(40,[56,59,62,68])]; N=[]; sc=[64,67,69,71,72,74,76]; n=71
for i,(r,h) in enumerate(H):
    t=i*4*b; N+=[(t+.02*q,keys(m,b*2.6),.26) for q,m in enumerate(h)]+[(t+2.66*b+.015*q,keys(m,b*1.1),.15) for q,m in enumerate(h[1:])]+[(t,bass(r,b*1.7),.55),(t+2*b,bass(r+7,b*.9),.38),(t+3.66*b,bass(r+(5 if i%2 else -1),b*.33),.3)]
    N+=[(t+j*b,brush(.30,2500,10000,11),.13) for j in range(4)]+[(t+(j+.66)*b,brush(.10,4000,11000,35),.10) for j in (1,3)]
    for j in range(6):
        if g.random()<.62: n=int(np.clip(sc[int(np.clip(sc.index(n)+g.integers(-2,3),0,6))],64,76)); N.append((t+[0,.66,1,2,2.66,3][j]*b+.02,keys(n+12 if g.random()<.2 else n,b*1.2),.30))
song(3,32*b,N)
