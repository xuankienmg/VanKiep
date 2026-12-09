from pathlib import Path
from math import sin, cos, pi, tau
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageOps
out=Path(__file__).resolve().parent
assets=out.parents[1]/'godot/assets'
size=(820,384)
bg=ImageOps.fit(Image.open(assets/'backgrounds/bg_lane.png').convert('RGB'),size)
bg=ImageEnhance.Brightness(bg).enhance(.60).convert('RGBA')
boss=Image.open(assets/'enemies_chibi/ho_vuong.png').convert('RGBA').resize((260,260),Image.Resampling.LANCZOS)
atlas=Image.open(assets/'anim/phong_ho_run.png').convert('RGBA')
fox=[atlas.crop((k%2*320,k//2*160,k%2*320+320,k//2*160+160)).resize((108,54),Image.Resampling.LANCZOS) for k in range(4)]
idle=Image.open(assets/'enemies_chibi/phong_ho.png').convert('RGBA').resize((54,54),Image.Resampling.LANCZOS)
def ease(u):
 u=max(0,min(1,u));return u*u*(3-2*u)
targets=[(290+70*col+12*row,162+64*row) for row in range(3) for col in range(3)]
def curve(u,j):
 start=(596,129); end=targets[j]; ctrl=(end[0]+60+18*(j%3),end[1]-98+15*(j//3))
 return tuple((1-u)**2*a+2*(1-u)*u*b+u*u*c for a,b,c in zip(start,ctrl,end))
def dot(d,x,y,r,c):d.ellipse((x-r,y-r,x+r,y+r),fill=c)
def tinted(sprite,color,opacity):
 s=Image.new('RGBA',sprite.size,color);s.putalpha(sprite.getchannel('A').point(lambda v:round(v*opacity)));return s
frames=[];layers=[]
for i in range(90):
 t=i/30; f=bg.copy();f.alpha_composite(boss,(417,68))
 light=Image.new('RGBA',size); d=ImageDraw.Draw(light)
 charge=ease(i/19)*(1-ease((i-24)/11))
 for j,(x,y) in enumerate([(555,118),(580,108),(601,119),(620,137),(636,159)]):
  if charge:
   r=charge*(2.8+.7*sin(t*12+j));dot(d,x,y,r,(186,255,221,230))
   for k in range(5):
    a=k*tau/5+t*3+j;dist=(1-ease(i/26))*21+3
    dot(d,x+cos(a)*dist,y+sin(a)*dist*.7,1,(127,245,197,int(195*charge)))
 for j,(px,py) in enumerate(targets):
  tick=i-(j%3)*2
  p=ease((tick-22)/28)
  if 22<tick<58:
   fade=1-ease((tick-49)/9)
   for strand in range(3):
    pts=[]
    for k in range(30):
     u=max(0,p-.34*(1-k/29));x,y=curve(u,j)
     wave=sin(pi*k/29)*sin(13*u+strand*2+t*4)
     pts.append((x,y+wave*(3+strand*2)))
    d.line(pts,fill=[(37,197,164),(94,244,193),(219,255,220)][strand]+(int(230*fade),),width=3-strand//2)
   x,y=curve(p,j);dot(d,x,y,3,(233,255,222,int(255*fade)))
  swell=ease((tick-43)/12)*(1-ease((tick-61)/14))
  if swell:
   for k in range(3):
    pts=[]
    for step in range(32):
     u=step/31;angle=t*7+k*tau/3+u*2.7
     pts.append((px+cos(angle)*(19+13*u)*swell,py-8+sin(angle)*(6+7*u)-16*u))
    d.line(pts,fill=(107+40*k,255,215,int(220*swell)),width=2)
   ghost=tinted(idle,(149,255,210),swell);light.alpha_composite(ghost,(px-27,py-44))
  appear=ease((tick-53)/10)
  if appear:
   age=max(0,tick-61);x=px-round(age*1.675)
   spr=(fox[int(age/6)%4] if age else idle).copy()
   spr.putalpha(spr.getchannel('A').point(lambda a:round(a*appear)))
   f.alpha_composite(spr,(x-spr.width//2,py-44))
 fx=light.filter(ImageFilter.GaussianBlur(7));fx.alpha_composite(light.filter(ImageFilter.GaussianBlur(2)));fx.alpha_composite(light)
 f.alpha_composite(fx);frames.append(f.convert('RGB'));layers.append(fx)
for name,seq in [('demo',frames),('vfx',layers)]:
 path=out/(name+'.webp')
 seq[0].save(path,save_all=True,append_images=seq[1:],duration=[33,33,34]*30,loop=0,quality=90,method=2)
 with Image.open(path) as im:
  total=0
  for k in range(im.n_frames):
   im.seek(k);im.load();total+=im.info['duration']
  assert total==3000
  print(name,im.size,total)

