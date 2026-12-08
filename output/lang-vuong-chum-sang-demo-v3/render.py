from pathlib import Path
from math import sin, cos, pi, exp
from PIL import Image,ImageDraw,ImageFilter,ImageEnhance,ImageOps
import random
out=Path(__file__).resolve().parent
assets=out.parents[1]/'godot/assets'
W,H=1424,352
bg=ImageOps.fit(Image.open(assets/'backgrounds/bg_lane.png').convert('RGB'),(W,H))
bg=ImageEnhance.Brightness(bg).enhance(.57).convert('RGBA')
atlas=Image.open(assets/'anim/lang_vuong_bite.png').convert('RGBA')
poses=[atlas.crop((i%2*384,i//2*384,i%2*384+384,i//2*384+384)).resize((288,288),Image.Resampling.LANCZOS) for i in range(4)]
def ease(v):
 v=max(0,min(1,v));return v*v*(3-2*v)
rng=random.Random(29)
motes=[(rng.random()*6.28,rng.random(),rng.uniform(.7,1.2)) for _ in range(24)]
frames=[];fxframes=[]
for i in range(90):
 t=i/30
 pose=0 if i<6 or i>=82 else 1 if i<43 else 2 if i<69 else 3
 bx=1117+(4 if pose==2 else 0);by=42
 jaw=[(61,263),(67,262),(43,254),(60,265)][pose]
 x=bx+jaw[0]*.75;y=by+jaw[1]*.75
 charge=ease((i-5)/28)*(1-ease((i-67)/11))
 glow=Image.new('RGBA',(W,H));g=ImageDraw.Draw(glow)
 sharp=Image.new('RGBA',(W,H));d=ImageDraw.Draw(sharp)
 def circle(ctx,x,y,r,col):ctx.ellipse((x-r,y-r,x+r,y+r),fill=col)
 reach=ease((i-42)/10)
 power=reach*(1-ease((i-62)/8))
 if power>0:
  length=1050*reach
  for width,col in [(42,(251,12,69,235)),(20,(255,38,82,255))]:
   g.line((x,y,x-length,y-4*reach),fill=col,width=max(1,int(2*width*power)))
  for amp,col in [(10,(213,20,59,250)),(6,(255,90,102,255)),(2.7,(255,245,206,255))]:
   upper=[];lower=[]
   for k in range(74):
    u=k/73;half=2*amp*power*(.48+.65*sin(u*pi*.6))*(1+.16*sin(u*39-i*.97))
    cy=y-4*u*reach+1.2*sin(u*18-i*.8)*u
    upper.append((x-length*u,cy-half));lower.append((x-length*u,cy+half))
   d.polygon(upper+lower[::-1],fill=col)
 if charge:
  r=(3+12*charge)*(1+.045*sin(i*1.1))
  circle(g,x,y,r*1.85,(255,16,66,230))
  for a,p,speed in motes:
   q=(p-i*.031*speed)%1;dist=r+q*44
   ang=a+q*.65
   if q<charge:
    circle(d,x+cos(ang)*dist,y+sin(ang)*dist*.75,.65+1.1*(1-q),(255,155,104,205))
  for f,c in [(1,(217,24,63,255)),(.8,(255,93,84,255)),(.53,(255,197,122,255)),(.29,(255,249,221,255))]:circle(d,x,y,r*f,c)
  for k in range(2):
   a=i*11+180*k
   d.arc((x-r-3,y-r*.8-2,x+r+3,y+r*.8+2),a,a+115,fill=(255,194,133,245),width=2)
 fx=glow.filter(ImageFilter.GaussianBlur(7));fx.alpha_composite(sharp)
 frame=bg.copy();frame.alpha_composite(poses[pose],(bx,by));frame.alpha_composite(fx)
 frames.append(frame.convert('RGB'));fxframes.append(fx)
dur=[33,33,34]*30
for name,seq in [('demo',frames),('vfx',fxframes)]:
 seq[0].save(out/(name+'.webp'),save_all=True,append_images=seq[1:],duration=dur,loop=0,quality=88,method=2)
 with Image.open(out/(name+'.webp')) as chk:
  total=0
  for k in range(chk.n_frames):
   chk.seek(k);chk.load();total+=chk.info['duration']
  assert total==3000
  print(name,chk.n_frames,total)


