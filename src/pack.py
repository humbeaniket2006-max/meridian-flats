"""Pictures for the installers, from pack/badge.png and tex/splash.png: python3 src/pack.py writes pack/, icon.png, tex/icon*. Needs pillow, scipy, fonttools, brotli."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter; from fontTools.ttLib import TTFont; import tempfile, os
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); T=tempfile.mkdtemp()
for n in ('b6','b7'): f=TTFont(f'fonts/{n}.woff2'); f.flavor=None; f.save(f'{T}/{n}.ttf')
def badge(): # the whole badge, pack/badge.png, without its empty edge
    from scipy.ndimage import label,binary_dilation as grow; import numpy as np; a=np.array(Image.open('pack/badge.png').convert('RGBA')); l,_=label(a[...,3]>40); a[~grow(l==np.bincount(l[l>0]).argmax(),iterations=2)]=0; a=Image.fromarray(a) # the badge alone, not the specks around it
    x0,y0,x1,y1=a.getchannel('A').point(lambda v:255*(v>128)).getbbox(); r=max(x1-x0,y1-y0)//2+4; x,y=(x0+x1)//2,(y0+y1)//2; return a.crop((x-r,y-r,x+r,y+r)).resize((1024,1024),Image.LANCZOS)
def bull(x=513,y=309,r=174): # only the bull's head in a plain ring, for small sizes
    S=2048; a=Image.open('pack/badge.png').convert('RGB').crop((x-r,y-r,x+r,y+r)).resize((S,S),Image.LANCZOS).convert('RGBA'); d=ImageDraw.Draw(a); d.ellipse((8,8,S-8,S-8),outline=(74,42,24),width=205); d.ellipse((66,66,S-66,S-66),outline=(150,98,52),width=90); m=Image.new('L',(S,S),0); ImageDraw.Draw(m).ellipse((8,8,S-8,S-8),fill=255); a.putalpha(m); return a.resize((1024,1024),Image.LANCZOS)
F=lambda s,n='b7': ImageFont.truetype(f'{T}/{n}.ttf',s); full=badge(); ic=full.resize((256,256),Image.LANCZOS); sp=Image.open('tex/splash.png').convert('RGB')
def mid(d,t,y,ft,W,c): d.text(((W-d.textlength(t,font=ft))/2,y),t,font=ft,fill=c)
ic.save('icon.png'); small=bull(); pick=lambda s: (small if s<=48 else full).resize((s,s),Image.LANCZOS); ico=[pick(s) for s in (256,128,64,48,40,32,24,20,16)]; ico[0].save('tex/icon.ico',append_images=ico[1:],sizes=[i.size for i in ico]) # Windows: the bull up to 48, above that the whole badge
icns=[pick(s) for s in (1024,512,256,128,64,32,16)]; icns[0].save('tex/icon.icns',append_images=icns[1:]); pick(32).save('pack/web32.png'); pick(180).save('pack/web180.png'); small.resize((192,192),Image.LANCZOS).save('pack/web192.png')
t=Image.new('RGBA',(432,432)); q=full.resize((284,284),Image.LANCZOS); t.paste(q,(74,74),q); t.save('tex/icon_front.png'); Image.new('RGB',(432,432),(244,214,140)).save('tex/icon_back.png') # Android cuts its own shape out of these two
W,H=328,628; side=Image.new('RGB',(W,H),(23,37,31)); a=sp.crop((560,0,1010,520)); a=a.resize((W,a.height*W//a.width),Image.LANCZOS); h=a.height; m=Image.new('L',a.size,255); d=ImageDraw.Draw(m); [d.line([(0,y),(W,y)],fill=int(255*(h-y)/110)) for y in range(h-110,h)]
side.paste(a,(0,0),m); b=ic.resize((110,110),Image.LANCZOS); side.paste(b,((W-110)//2,h-6),b); d=ImageDraw.Draw(side); mid(d,'Meridian Flats',h+118,F(48),W,(244,236,216)); mid(d,'Run your own ranch',h+178,F(24,'b6'),W,(207,216,196)); side.save('pack/side.bmp') # left side of the Windows installer
s=Image.new('RGB',(147,147),(255,255,255)); q=ic.resize((140,140),Image.LANCZOS); s.paste(q,(3,3),q); s.save('pack/small.bmp')
for z,n in ((1,'mac.png'),(2,'mac@2x.png')): # the window of the Mac disk image, 660 x 420
    w,h=660*z,420*z; g=sp.crop((420,0,1237,520)).resize((w,h),Image.LANCZOS); g=Image.blend(g.filter(ImageFilter.GaussianBlur(5*z)),Image.new('RGB',(w,h),(240,232,210)),.80); d=ImageDraw.Draw(g); G=(31,60,46); y=205*z
    mid(d,'Drag Meridian Flats into Applications',46*z,F(27*z),w,G); mid(d,'Then open it from Applications. The first start can take a few minutes.',352*z,F(17*z,'b6'),w,G); d.line([(272*z,y),(376*z,y)],fill=G,width=7*z); d.polygon([(372*z,y-16*z),(398*z,y),(372*z,y+16*z)],fill=G); g.save('pack/'+n)
