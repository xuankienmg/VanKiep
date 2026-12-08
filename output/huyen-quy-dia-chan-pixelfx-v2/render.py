from pathlib import Path
from math import sin, cos, pi, tau, exp
from random import Random
from PIL import Image,ImageOps,ImageEnhance,ImageDraw,ImageFilter,ImageChops
o=Path(__file__).resolve().parent
a=o.parents[1]/'godot/assets'
size=(820,384); origin=(583,268)
def art(path,box):
 im=Image.open(path).convert('RGBA');im=im.crop(im.getbbox());im.thumbnail(box,Image.Resampling.LANCZOS);return im
def place(f,s,x,y):f.alpha_composite(s,(round(x-s.width/2),round(y-s.height)))
bg=ImageEnhance.Brightness(ImageOps.fit(Image.open(a/'backgrounds/bg_lane.png').convert('RGB'),size)).enhance(.72).convert('RGBA')
boss=art(a/'enemies_chibi/huyen_quy.png',(225,173))
party=[(art(a/'characters_chibi'/(n+'.png'),(62,68)),x,y) for n,x,y in [('the_tu',431,273),('kiem_tu',305,241),('dan_su',196,291)]]
rng=Random(1984); paths=[];chips=[];dust=[]
for j in range(11):
 ang=(.56+j*.086)*pi
 pts=[origin]
 for k in range(1,15):
  ang+=rng.uniform(-.21,.21);x,y=pts[-1]
  pts.append((x+cos(ang)*rng.uniform(31,43),y+.31*sin(ang)*36+rng.uniform(-5,5)))
 paths.append((pts,0))
 for k in (4,8,10):
  x,y=pts[k]; twig=[(x,y)];sign=rng.choice([-1,1])
  for _ in range(3):
   x-=rng.uniform(8,24);y+=sign*rng.uniform(4,9);twig.append((x,y))
  paths.append((twig,k))
 for k in (1,4,7,10,13):
  x,y=pts[k];chips.append((x,y,22+k*2+rng.randrange(4),rng.uniform(-20,12),rng.uniform(10,32),rng.uniform(2,6)))
  dust.append((x,y,21+k*2,rng.uniform(9,22),rng.uniform(-9,9)))
def clamp(x):return max(0,min(1,x))
# PixelFX nature/quake in the earth palette, anchored by the base of each atlas cell.
import json
base=a/'fx/boss_dia_chan_tho'
atlas=Image.open(base.with_suffix('.png')).convert('RGBA')
quake=[]
for entry in json.loads(base.with_suffix('.json').read_text())['frames']:
 rect=entry['frame']
 x,y,w,h=(rect[key] for key in ('x','y','w','h'))
 quake.append(atlas.crop((x,y,x+w,y+h)))
# Successively erupt along the fissure as the front reaches each point.
eruptions=[(20,575,269,42),(32,395,271,36),(44,215,280,36)]
frames=[];layers=[]
for i in range(90):
 floor=Image.new('RGBA',size);air=Image.new('RGBA',size);mist=Image.new('RGBA',size)
 d=ImageDraw.Draw(floor);g=ImageDraw.Draw(air);m=ImageDraw.Draw(mist)
 fade=clamp((85-i)/26)
 for pts,start in paths:
  progress=max(0,(i-21)/2-start)
  for k,(p,q) in enumerate(zip(pts,pts[1:])):
   u=clamp(progress-k)
   if not u:break
   end=(p[0]+(q[0]-p[0])*u,p[1]+(q[1]-p[1])*u)
   width=max(2,round(7-(start+k)*.35))
   d.line([p,end],fill=(40,29,25,round(235*fade)),width=width)
   heat=exp(-max(0,progress-k-1)/6)*fade
   d.line([(p[0],p[1]+2),(end[0],end[1]+2)],fill=(255,190,74,round(240*heat)),width=2)
 for offset in (0,6):
  t=(i-20-offset)/36
  if 0<t<1:
   r=520*t
   d.arc((583-r,268-.28*r,583+r,268+.28*r),126,234,fill=(255,219,150,round(195*(1-t))),width=3)
 for x,y,beg,dx,h,r in chips:
  t=(i-beg)/19
  if 0<t<1:
   xx=x+dx*t;yy=y-4*h*t*(1-t);alpha=round(255*clamp((1-t)*4))
   g.polygon([(xx-r,yy),(xx-1,yy-r),(xx+r,yy-1),(xx+1,yy+r*.75)],fill=(105,78,56,alpha))
   g.line([(xx-r,yy),(xx-1,yy-r),(xx+r,yy-1)],fill=(231,195,135,alpha),width=1)
 for x,y,beg,r,dx in dust:
  t=(i-beg)/27
  if 0<t<1:
   rr=r*(.4+t);xx=x+t*dx;yy=y-t*20
   m.ellipse((xx-rr,yy-rr*.5,xx+rr,yy+rr*.5),fill=(211,182,143,round(108*sin(pi*t)*(1-t))))
 air.alpha_composite(mist.filter(ImageFilter.GaussianBlur(4)))
 for start,cx,ground,duration in eruptions:
  elapsed=i-start
  if 0<=elapsed<duration:
   idx=round(elapsed*(len(quake)-1)/(duration-1))
   layer=quake[idx]
   floor.alpha_composite(layer,(cx-layer.width//2,ground-layer.height))
 f=bg.copy();f.alpha_composite(floor)
 lift=sin(pi*clamp((i-4)/16))*10 if i<20 else -4*exp(-(i-20)/5)
 b=boss.rotate(-lift*.32,Image.Resampling.BICUBIC,center=(boss.width*.78,boss.height*.90))
 place(f,b,656,268-lift*.25)
 for s,x,y in party:
  hit=clamp((i-21-(583-x)/16)/10);place(f,s,x,y-6*sin(pi*hit))
 f.alpha_composite(air)
 if 20<=i<48:
  shake=4*exp(-(i-20)/10); f=ImageChops.offset(f,round(shake*sin(i*2.1)),round(shake*cos(i*1.7)))
 floor.alpha_composite(air);frames.append(f.convert('RGB'));layers.append(floor)
for name,seq in [('demo',frames),('vfx',layers)]:
 p=o/(name+'.webp');seq[0].save(p,save_all=True,append_images=seq[1:],duration=[33,33,34]*30,loop=0,lossless=(name=='vfx'),quality=90,method=2)
 with Image.open(p) as im:
  duration=0
  for k in range(im.n_frames):im.seek(k);im.load();duration+=im.info['duration']
  assert duration==3000
  print(name,im.size,duration)
