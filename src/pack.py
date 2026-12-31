"""Pictures for the installers, from icon.png and tex/splash.png: python3 src/pack.py writes pack/. Needs pillow, fonttools, brotli."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter; from fontTools.ttLib import TTFont; import tempfile, os
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); T=tempfile.mkdtemp()
for n in ('b6','b7'): f=TTFont(f'fonts/{n}.woff2'); f.flavor=None; f.save(f'{T}/{n}.ttf')
F=lambda s,n='b7': ImageFont.truetype(f'{T}/{n}.ttf',s); ic=Image.open('icon.png').convert('RGBA'); sp=Image.open('tex/splash.png').convert('RGB')
def mid(d,t,y,ft,W,c): d.text(((W-d.textlength(t,font=ft))/2,y),t,font=ft,fill=c)
ic.resize((256,256),Image.LANCZOS).save('pack/icon.ico',sizes=[(s,s) for s in (16,24,32,48,64,128,256)])
W,H=328,628; side=Image.new('RGB',(W,H),(23,37,31)); a=sp.crop((560,0,1010,520)); a=a.resize((W,a.height*W//a.width),Image.LANCZOS); h=a.height; m=Image.new('L',a.size,255); d=ImageDraw.Draw(m); [d.line([(0,y),(W,y)],fill=int(255*(h-y)/110)) for y in range(h-110,h)]
side.paste(a,(0,0),m); b=ic.resize((110,110),Image.LANCZOS); side.paste(b,((W-110)//2,h-6),b); d=ImageDraw.Draw(side); mid(d,'Meridian Flats',h+118,F(48),W,(244,236,216)); mid(d,'Run your own ranch',h+178,F(24,'b6'),W,(207,216,196)); side.save('pack/side.bmp') # left side of the Windows installer
s=Image.new('RGB',(147,147),(255,255,255)); q=ic.resize((140,140),Image.LANCZOS); s.paste(q,(3,3),q); s.save('pack/small.bmp')
for z,n in ((1,'mac.png'),(2,'mac@2x.png')): # the window of the Mac disk image, 660 x 420
    w,h=660*z,420*z; g=sp.crop((420,0,1237,520)).resize((w,h),Image.LANCZOS); g=Image.blend(g.filter(ImageFilter.GaussianBlur(5*z)),Image.new('RGB',(w,h),(240,232,210)),.80); d=ImageDraw.Draw(g); G=(31,60,46); y=205*z
    mid(d,'Drag Meridian Flats into Applications',46*z,F(27*z),w,G); mid(d,'Then open it from Applications. The first start can take a few minutes.',352*z,F(17*z,'b6'),w,G); d.line([(272*z,y),(376*z,y)],fill=G,width=7*z); d.polygon([(372*z,y-16*z),(398*z,y),(372*z,y+16*z)],fill=G); g.save('pack/'+n)
