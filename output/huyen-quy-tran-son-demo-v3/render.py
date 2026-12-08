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
 if 4<=i<57:
  power=min(1,(i-4)/12)*min(1,(57-i)/6)
  seal=Image.new('RGBA',(512,512))
  ink=ImageDraw.Draw(seal)
  gold=(255,220,131,round(245*power))
  amber=(255,189,58,round(230*power))
  phase=.42*(i-4)/47
  def point(angle,r,side=0):
   return (256+r*cos(angle)-side*sin(angle),256+r*sin(angle)+side*cos(angle))
  def polygon_ring(radius,angle,color,width):
   pts=[point(angle+k*tau/8,radius) for k in range(8)]
   ink.line(pts+[pts[0]],fill=color,width=width,joint='curve')
  polygon_ring(247,phase,(238,163,38,round(175*power)),4)
  ink.ellipse((24,24,488,488),fill=(110,67,10,round(69*power)),outline=gold,width=3)
  polygon_ring(150,phase,amber,4)
  polygon_ring(104,-phase,gold,4)
  for k,bits in enumerate((7,3,5,1,0,4,2,6)):
   angle=phase+k*tau/8
   for level in range(3):
    radius=168+level*16
    segments=[(-31,31)] if bits & (1<<level) else [(-31,-7),(7,31)]
    for u,v in segments:
     ink.line([point(angle,radius,u),point(angle,radius,v)],fill=gold,width=8)
   ink.line([point(angle,113),point(angle,144)],fill=amber,width=4)
  # Angular mountain seal in the rotating inner octagon.
  ink.line([(182,277),(213,239),(232,256),(257,204),(286,254),(302,236),(333,277),(182,277)],fill=gold,width=8,joint='curve')
  ink.line([(213,292),(299,292)],fill=amber,width=5)
  seal=seal.resize((248,86),Image.Resampling.LANCZOS)
  under.alpha_composite(seal.filter(ImageFilter.GaussianBlur(3)),(x-124,y-43))
  under.alpha_composite(seal,(x-124,y-43))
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


