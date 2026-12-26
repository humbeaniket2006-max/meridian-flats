"""Wind and birds, engine loop, hoof and boot steps. All synthesised."""
import numpy as np; from scipy.io import wavfile; from scipy.signal import butter,sosfilt
R=22050; g=np.random.default_rng(2)
def bp(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=R,output='sos'),x)
def loop(x,f): f=int(f*R); w=np.linspace(0,1,f); y=x[:-f].copy(); y[:f]=y[:f]*np.sqrt(w)+x[-f:]*np.sqrt(1-w); return y
def out(n,x,p=.8): x=x/np.abs(x).max()*p; wavfile.write(f'snd/{n}.wav',R,(x*32767).astype('<i2')); print(n,len(x)/R)
n=16*R; t=np.arange(n)/R; w=bp(g.normal(size=n),120,650)*(.55+.45*np.sin(t*2*np.pi/7.5)*np.sin(t*.9+1))+.18*bp(g.normal(size=n),1800,5200)*(.5+.5*np.sin(t*.8)); w/=np.abs(w).max(); b=np.zeros(n)
for _ in range(17):
    s=int(g.uniform(.5,14.5)*R); f=g.uniform(2600,5200); k=g.integers(2,6)
    for i in range(k): d=int(g.uniform(.05,.11)*R); q=np.arange(d)/R; a=s+int(i*g.uniform(.11,.17)*R); b[a:a+d]+=np.sin(2*np.pi*(f*q+g.uniform(-9000,9000)*q*q))*np.hanning(d)*g.uniform(.05,.16)
out('field',loop(w*.5+b,1.5),.6)
m=int(1.6*R); t=np.arange(m)/R; f0=30; e=sum(np.sin(2*np.pi*f0*h*t+g.uniform(0,6.3))*a for h,a in ((1,.6),(2,1),(3,.35),(4,.9),(5,.25),(6,.4),(8,.45),(10,.2),(12,.22),(16,.12))); pul=(.5+.5*np.sin(2*np.pi*f0*4*t))**3; e=np.tanh(e*.55)+bp(g.normal(size=m),90,1500)*pul*1.3; out('engine',loop(e,.2),.7)
def hit(f,d,lo,hi,k): q=np.arange(int(.22*R))/R; return np.sin(2*np.pi*(f*q-f*1.4*q*q))*np.exp(-q*d)*1.2+bp(g.normal(size=len(q)),lo,hi)*np.exp(-q*k)*1.6
out('hoof',hit(95,38,300,2200,60)); out('boot',hit(70,60,700,4200,45),.5); q=np.arange(int(.7*R))/R; out('crack',bp(g.normal(size=len(q)),400,5000)*(np.exp(-q*16)+.6*(q>.09)*np.exp(-(q-.09).clip(0)*26)+.4*(q>.2)*np.exp(-(q-.2).clip(0)*20)))

q=np.arange(int(1.0*R))/R; e=np.minimum(1,np.minimum(q*30,(1.0-q)*12)); out('horn',np.tanh(2.2*(np.sin(2*np.pi*392*q)+.8*np.sin(2*np.pi*494*q)+.3*np.sin(2*np.pi*784*q)))*e,.6)
m=int(3*R); out('grain',loop(bp(g.normal(size=m),900,6500)*(.7+.3*np.convolve(g.normal(size=m),np.ones(400)/20,'same').clip(-1,1)),.6),.5)
def note(f,d,k=1): q=np.arange(int(d*R))/R; return (np.sin(2*np.pi*f*q)+.35*np.sin(2*np.pi*f*2.76*q)*np.exp(-q*9)+.2*np.sin(2*np.pi*f*2*q))*np.exp(-q*4.2)*np.minimum(1,q*300)*k
def seq(L,n): x=np.zeros(int(n*R)); [x.__setitem__(slice(int(t*R),int(t*R)+len(a)),x[int(t*R):int(t*R)+len(a)]+a[:len(x)-int(t*R)]) for t,a in L]; return x
out('chime',seq([(0,note(659,.9)),(.11,note(880,.9)),(.22,note(1109,1.0))],1.3),.5); out('cash',seq([(0,note(1480,.35,.6)),(.07,note(1976,.6,.6))],.8),.45)
q=np.arange(int(.35*R))/R; out('radio',bp(g.normal(size=len(q)),700,3000)*np.exp(-((q-.12)/.09)**2)+.5*np.sin(2*np.pi*1180*q)*(q>.2)*(q<.29),.45); out('thud',hit(62,22,120,900,30),.7); m=int(1.4*R); q=np.arange(m)/R; out('pour',bp(g.normal(size=m),500,3800)*np.minimum(1,q*8)*np.minimum(1,(1.4-q)*4)*(.7+.3*np.sin(2*np.pi*11*q)),.5)
q=np.arange(int(2.6*R))/R; f=430+190*np.sin(np.clip(q/2.4,0,1)*np.pi)**.6; ph=2*np.pi*np.cumsum(f)/R; w=(np.sin(ph)+.3*np.sin(2*ph)+.12*np.sin(3*ph))*np.sin(np.clip(q/2.6,0,1)*np.pi)**.5*(1+.06*np.sin(2*np.pi*5.5*q)); out('howl',w+np.r_[np.zeros(int(.5*R)),w[:-int(.5*R)]]*.5,.5)
q=np.arange(int(.55*R))/R; ph=2*np.pi*np.cumsum(190-60*q)/R; v=sum(np.sin(h*ph)*a for h,a in ((1,.6),(2,.8),(3,1),(4,.7),(5,.5),(6,.3),(8,.2))); out('shout',bp(v,350,1900)*np.minimum(1,q*40)*np.minimum(1,(.55-q)*7),.6)
q=np.arange(int(4.5*R))/R; out('thunder',bp(g.normal(size=len(q)),28,300)*(np.exp(-q*1.1)*(1+.8*np.sin(q*7)*np.sin(q*2.3)))+bp(g.normal(size=len(q)),200,2500)*np.exp(-q*9)*.8,.9); q=np.arange(int(1.3*R))/R; out('shot',bp(g.normal(size=len(q)),60,6000)*np.exp(-q*22)*2+bp(g.normal(size=len(q)),60,700)*np.exp(-q*4.5)*.9,.9)
m=int(5*R); out('rain',loop(bp(g.normal(size=m),900,7500)+.5*bp(g.normal(size=m),200,900),.8),.5)
