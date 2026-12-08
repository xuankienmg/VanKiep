from pathlib import Path
from math import sin,cos,pi,tau
from random import Random
from PIL import Image,ImageDraw,ImageEnhance,ImageOps,ImageFilter
o=Path(__file__).resolve().parent;a=o.parents[1]/'godot/assets'
def sprite(path,sz):
 im=Image.open(path).convert('RGBA');im=im.crop(im.getchannel('A').point(lambda x:255 if x>30 else 0).getbbox())
 im.thumbnail(sz,Image.Resampling.LANCZOS);return im
def put(f,s,x,y):
 f.alpha_composite(s,(round(x-s.width/2),round(y-s.height)))
bg=ImageEnhance.Brightness(ImageOps.fit(Image.open(a/'backgrounds/bg_lane.png').convert('RGB'),(800,386))).enhance(.65).convert('RGBA')
boss=sprite(a/'enemies_chibi/huyen_quy.png',(218,170))
rock=sprite(o/'mountain.png',(234,211))
units=[(sprite(a/'characters_chibi'/p,(62,70)),x,y) for p,x,y in [('kiem_tu.png',188,250),('the_tu.png',299,272),('dan_su.png',245,296),('loi_phu_su.png',77,286)]]
rng=Random(8);stones=[(rng.uniform(0,tau),rng.uniform(62,165),rng.uniform(35,110),rng.uniform(2,6)) for _ in range(39)]
frames=[];layers=[]
for i in range(90):
 f=bg.copy();under=Image.new('RGBA',f.size);fx=Image.new('RGBA',f.size);g=ImageDraw.Draw(under);d=ImageDraw.Draw(fx)
 x,y=246,268
 if 4<=i<53:
  k=min(1,(i-4)/10); pulse=.65+.35*sin(i*.35)
  g.ellipse((x-119,y-40,x+119,y+40),fill=(186,115,31,int(50*k)),outline=(255,195,86,int(220*k)),width=2)
  for j in range(8):
   g.arc((x-113,y-36,x+113,y+36),j*45+i*1.4,j*45+i*1.4+25,fill=(255,222,119,int(210*pulse)),width=3)
 if 12<i<51:
  for j in range(5):
   xx=653+13*j; yy=214-6*sin(j)
   d.arc((xx-10,yy-16,xx+10,yy+5),180,330,fill=(255,201,76,int(150+80*sin(i*.3+j))),width=2)
 if 27<=i<68:
  progress=min(1,(i-27)/24);bottom=round(-10+(y+10)*progress**2)
  opacity=1 if i<56 else max(0,(68-i)/12)
  obj=rock.copy();obj.putalpha(obj.getchannel('A').point(lambda v:round(v*opacity)))
  put(fx,obj,x,bottom)
 if 51<=i<84:
  p=(i-51)/33
  for j in range(2):
   q=max(0,min(1,(p-j*.09)*2.45));r=12+108*q
   if q<1:d.ellipse((x-r,y-r*.335,x+r,y+r*.335),outline=(255,209-j*45,115-j*50,int(255*(1-q))),width=4-j)
  for ang,v,h,r in stones:
   xx=x+cos(ang)*v*p; yy=y+sin(ang)*v*p*.36-4*h*p*(1-p)
   d.polygon([(xx-r,yy),(xx,yy-r*1.4),(xx+r,yy),(xx+1,yy+r*.6)],fill=(170,137,88,int(255*(1-p))))
 f.alpha_composite(under);put(f,boss,660,278)
 for idx,(s,xx,yy) in enumerate(units):
  hit=idx<3 and 51<=i<66
  if hit:
   s=s.copy();tint=Image.new('RGBA',s.size,(255,117,65));tint.putalpha(s.getchannel('A'));s=Image.blend(s,tint,.48*(1-(i-51)/15));yy-=6*sin(pi*(i-51)/15)
  put(f,s,xx,yy)
 f.alpha_composite(fx)
 if 54<=i<74:
  d2=ImageDraw.Draw(f)
  for _,xx,yy in units[:3]:
   d2.text((xx-3,yy-77-(i-54)*.55),'!',fill=(255,218,130),stroke_width=1,stroke_fill=(109,48,28))
 under.alpha_composite(fx);layers.append(under);frames.append(f.convert('RGB'))
for n,seq in [('demo',frames),('vfx',layers)]:
 path=o/(n+'.webp');seq[0].save(path,save_all=True,append_images=seq[1:],duration=[33,33,34]*30,loop=0,quality=90,method=2)
 with Image.open(path) as im:
  duration=0
  for j in range(im.n_frames):im.seek(j);im.load();duration+=im.info['duration']
  assert duration==3000
  print(n,im.size,duration)
