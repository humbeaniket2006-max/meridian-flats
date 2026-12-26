"""Relief maps, animal hair, and the alpha-cut plant sheet."""
import numpy as np, cv2, cairocffi as cairo, math
def norm(h,a=1,b=99): lo,hi=np.percentile(h,[a,b]); return np.clip((h-lo)/(hi-lo),0,1)
def height(f,n=512): # heights from a normal map (Frankot-Chellappa), so relief and lighting agree
    m=cv2.resize(cv2.imread(f),(n,n),interpolation=cv2.INTER_AREA)[...,::-1]/127.5-1; z=np.maximum(m[...,2],.2); p,q=-m[...,0]/z,m[...,1]/z
    u,v=np.meshgrid(np.fft.fftfreq(n),np.fft.fftfreq(n)); d=u*u+v*v; d[0,0]=1; F=(-1j*u*np.fft.fft2(p)-1j*v*np.fft.fft2(q))/d; F[0,0]=0; F*=1-np.exp(-(d/(2.2/n)**2)); return norm(np.fft.ifft2(F).real,.5,99.5)
def relief(): d,g=height('tex/dirt_n.jpg'),height('tex/grass_n.jpg'); cv2.imwrite('tex/relief.png',(np.dstack([g*0,g,d])*255).astype('u1'))
def hair(n=512): # short coat: thousands of overlapping strokes that wrap round the edges
    r=np.random.default_rng(4); a=np.zeros((n,n),'f4'); cl=cv2.GaussianBlur(np.tile(r.normal(size=(n,n)),(3,3)),(0,0),40)[n:2*n,n:2*n]; cl/=cl.std()
    for i in range(26000):
        x,y=r.integers(0,n,2); t=cl[y,x]*.35+r.normal()*.10; l=r.uniform(14,34); v=float(r.uniform(.25,1)); dx,dy=math.sin(t)*l,math.cos(t)*l
        for ox in (0,-n,n) if (x<40 or x>n-40) else (0,):
            for oy in (0,-n) if y>n-40 else (0,): cv2.line(a,(int((x+ox)*8),int((y+oy)*8)),(int((x+ox+dx)*8),int((y+oy+dy)*8)),v,1,cv2.LINE_AA,3)
    a=cv2.GaussianBlur(a,(0,0),.7); cv2.imwrite('tex/hair.png',(norm(a)*255).astype('u1'))
def plants(W=2048,H=1024,T=512): # 4 x 2 cards: seed grass, green tuft, daisies, yellow flowers, purple spikes, broad leaves, reeds, dry weed
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(s); r=np.random.default_rng(9); R=lambda a,b: float(r.uniform(a,b))
    def blade(x,y,l,a,w,col,bend=.5):
        ex,ey=x+math.sin(a)*l,y-math.cos(a)*l; mx,my=x+math.sin(a*(1-bend))*l*.55,y-math.cos(a*(1-bend))*l*.6; nx,ny=w,0
        g=cairo.LinearGradient(x,y,ex,ey); g.add_color_stop_rgb(0,*[k*.45 for k in col]); g.add_color_stop_rgb(.5,*col); g.add_color_stop_rgb(1,*[min(1,k*1.35) for k in col]); c.set_source(g)
        c.move_to(x-nx,y); c.curve_to(mx-nx*.9,my,mx-nx*.4,my,ex,ey); c.curve_to(mx+nx*.6,my,mx+nx*.9,my,x+nx,y); c.fill()
        c.set_source_rgba(1,1,.8,.12); c.set_line_width(max(.8,w*.25)); c.move_to(x,y); c.curve_to(mx,my,mx,my,ex,ey); c.stroke(); return ex,ey
    def dot(x,y,q,col,sy=1): c.save(); c.translate(x,y); c.scale(1,sy); c.set_source_rgb(*col); c.arc(0,0,q,0,7); c.fill(); c.restore()
    def leaf(x,y,l,w,a,col):
        c.save(); c.translate(x,y); c.rotate(a); g=cairo.LinearGradient(-w,0,w,0); g.add_color_stop_rgb(0,*[k*.72 for k in col]); g.add_color_stop_rgb(.49,*[k*1.1 for k in col]); g.add_color_stop_rgb(.51,*[k*.6 for k in col]); g.add_color_stop_rgb(1,*col); c.set_source(g); c.move_to(0,0); c.curve_to(-w*1.3,-l*.3,-w*.9,-l*.8,0,-l); c.curve_to(w*.9,-l*.8,w*1.3,-l*.3,0,0); c.fill()
        c.set_source_rgba(.8,.9,.5,.35); c.set_line_width(1.4)
        for k in range(5): c.move_to(0,-l*(.15+k*.15)); c.line_to(w*.55,-l*(.28+k*.15)); c.move_to(0,-l*(.15+k*.15)); c.line_to(-w*.55,-l*(.28+k*.15))
        c.stroke(); c.restore()
    for k in range(8):
        X,Y=(k%4)*T,(k//4)*T; c.save(); c.rectangle(X+3,Y+3,T-6,T-6); c.clip(); base=Y+T-4; cx=X+T/2; G=lambda: [R(.16,.26),R(.30,.42),R(.06,.10)]
        if k in(0,1):
            for i in range(46 if k else 34): blade(cx+R(-120,120),base,R(150,400 if k else 300),R(-.55,.55),R(3.2,6.5),G())
            if k==0:
                for i in range(15):
                    a=R(-.32,.32); ex,ey=blade(cx+R(-90,90),base,R(330,480),a,1.9,[.62,.55,.28],.3)
                    for q in range(22): t=q/22; dot(ex-math.sin(a)*95*t+R(-1,1)*(2+4*t),ey+math.cos(a)*95*t,R(2.0,3.0),[R(.58,.72),R(.52,.62),R(.34,.44)],1.9)
        elif k in(2,3):
            for i in range(20): blade(cx+R(-120,120),base,R(90,230),R(-.7,.7),R(3,6),G())
            for i in range(15 if k==2 else 18):
                ex,ey=blade(cx+R(-110,110),base,R(190,430),R(-.42,.42),2.2,[.24,.38,.12],.3); q=R(15,24)
                if k==2:
                    for j in range(13): an=j/13*6.283+R(-.1,.1); c.save(); c.translate(ex,ey); c.scale(1,.72); c.rotate(an); c.set_source_rgb(R(.86,.97),R(.86,.95),R(.84,.94)); c.scale(1,.3); c.arc(q*.62,0,q*.46,0,7); c.fill(); c.restore()
                    dot(ex,ey,q*.30,[.88,.62,.08],.75)
                else:
                    for j in range(9): an=j/9*6.283; dot(ex+math.cos(an)*q*.42,ey+math.sin(an)*q*.32,q*.32,[R(.90,.98),R(.66,.78),R(.05,.12)],.8)
                    dot(ex,ey,q*.26,[.62,.36,.04],.8)
        elif k==4:
            for i in range(22): blade(cx+R(-110,110),base,R(110,250),R(-.7,.7),R(3,6),G())
            for i in range(9):
                a=R(-.25,.25); ex,ey=blade(cx+R(-100,100),base,R(300,470),a,2.4,[.26,.38,.16],.25)
                for q in range(60): t=(q/60)**.9; dot(ex-math.sin(a)*150*t+R(-1,1)*(4+13*t),ey+math.cos(a)*150*t,R(3.5,6.5),[R(.46,.60),R(.36,.48),R(.62,.78)])
        elif k==5:
            for i in range(24): a=R(-1.25,1.25); leaf(cx+R(-40,40),base,R(150,310)*(1-.3*abs(a)),R(22,40),a,[R(.14,.24),R(.32,.46),R(.07,.13)])
        elif k==6:
            for i in range(30): blade(cx+R(-130,130),base,R(300,500),R(-.24,.24),R(4,7.5),[R(.24,.36),R(.36,.46),R(.12,.17)],.7)
            for i in range(7): a=R(-.12,.12); ex,ey=blade(cx+R(-110,110),base,R(380,480),a,2.6,[.42,.42,.20],.2); c.set_line_cap(1); c.set_source_rgb(.30,.17,.08); c.set_line_width(15); c.move_to(ex-math.sin(a)*16,ey+math.cos(a)*16); c.line_to(ex-math.sin(a)*78,ey+math.cos(a)*78); c.stroke(); c.set_source_rgba(.55,.36,.2,.5); c.set_line_width(4); c.move_to(ex-math.sin(a)*16-4,ey+16); c.line_to(ex-math.sin(a)*78-4,ey+78); c.stroke()
        else:
            for i in range(26): blade(cx+R(-110,110),base,R(120,300),R(-.8,.8),R(2.6,5),[R(.55,.68),R(.46,.54),R(.24,.30)])
            for i in range(9):
                ex,ey=blade(cx+R(-60,60),base,R(240,430),R(-.45,.45),2.2,[.44,.33,.18],.2)
                for q in range(7): x2,y2=ex+R(-46,46),ey+R(-10,90); c.set_source_rgb(.42,.31,.17); c.set_line_width(1.6); c.move_to(ex,ey+100); c.line_to(x2,y2); c.stroke(); dot(x2,y2,R(4,7),[.52,.36,.18])
        c.restore()
    a=np.frombuffer(bytes(s.get_data()),'u1').reshape(H,W,4).astype('f4'); al=a[...,3:]/255; rgb=a[...,:3]/np.maximum(al,1e-3); m=al>.4; f=rgb*m; w=m.astype('f4'); o=f.copy(); ow=w.copy()
    for sg in (2,6,18,60): b=cv2.GaussianBlur(f,(0,0),sg); bw=cv2.GaussianBlur(w,(0,0),sg)[...,None]; o=np.where(ow>.5,o,b/np.maximum(bw,1e-4)); ow=np.where((ow>.5)|(bw>.02),1,0)
    cv2.imwrite('tex/plants.png',cv2.resize(np.dstack([np.clip(o,0,255),a[...,3]]).astype('u1'),(W//2,H//2),interpolation=cv2.INTER_AREA))
def turf(W=2048,H=256): # a strip of fine mixed grass that repeats sideways; every card shows a different piece of it
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(s); r=np.random.default_rng(5); R=lambda a,b: float(r.uniform(a,b))
    for i in range(1500):
        t=i/1500; x=R(0,W); l=H*R(.30,.62+.36*t)*R(.7,1); a=R(-.75,.75); w=R(1.1,2.3); k=r.random(); col=[R(.17,.27),R(.24,.34),R(.09,.14)] if k<.50 else ([R(.40,.55),R(.36,.46),R(.22,.30)] if k<.80 else [R(.25,.33),R(.30,.36),R(.17,.22)]); y=H-1; ex,ey=x+math.sin(a)*l*.8,y-math.cos(a)*l; mx,my=x+math.sin(a*.3)*l*.5,y-math.cos(a*.3)*l*.62
        for ox in (-W,0,W):
            g=cairo.LinearGradient(0,y,0,ey); g.add_color_stop_rgb(0,*[q*.66 for q in col]); g.add_color_stop_rgb(.35,*col); g.add_color_stop_rgb(1,*[min(1,q*1.3) for q in col]); c.set_source(g); c.move_to(x-w+ox,y); c.curve_to(mx-w*.8+ox,my,mx-w*.3+ox,my,ex+ox,ey); c.curve_to(mx+w*.5+ox,my,mx+w*.8+ox,my,x+w+ox,y); c.fill()
    a=np.frombuffer(bytes(s.get_data()),'u1').reshape(H,W,4).astype('f4'); al=a[...,3:]/255; f=a[...,:3]; m=f.sum((0,1))/al.sum(); b=cv2.GaussianBlur(f,(0,0),5)+m*.02; bw=cv2.GaussianBlur(al,(0,0),5)[...,None]+.02; o=np.where(al>.5,f/np.maximum(al,1e-3),b/bw); cv2.imwrite('tex/turf.png',np.dstack([np.clip(o,0,255),a[...,3]]).astype('u1'))
def noise(): cv2.imwrite('tex/noise.png',np.random.default_rng(1).integers(0,256,(256,256),dtype='u1'))
def rough(): # raised, bright and worn parts are smoother; pits and dark stains stay matt
    for n,k in dict(wood=.6,siding=.8,roof=.35,corr=1,rust=.9,boulder=.5,hay=.3,bark=.4).items():
        a=cv2.imread(f'tex/{n}.jpg',0).astype('f4'); z=a.shape[0]; h=height(f'tex/{n}_n.jpg',z); l=norm(a-cv2.GaussianBlur(a,(0,0),z/12)); cv2.imwrite(f'tex/{n}_r.jpg',np.clip(127+255*k*(.5-(.55*h+.45*l)),0,255).astype('u1'))
if __name__=='__main__': noise(); rough(); turf(); relief(); hair(); plants()
