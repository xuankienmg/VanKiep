from pathlib import Path
import json
from math import sin,cos,pi,tau
from PIL import Image,ImageDraw,ImageOps,ImageEnhance,ImageFilter
o=Path(__file__).resolve().parent
a=o.parents[1]/'godot/assets'
size=(640,300)
bg=ImageEnhance.Brightness(ImageOps.fit(Image.open(a/'backgrounds/bg_lane.png').convert('RGB'),size)).enhance(.66).convert('RGBA')
def sprite(path,height):
 im=Image.open(path).convert('RGBA');im=im.crop(im.getbbox())
 return im.resize((round(im.width*height/im.height),height),Image.Resampling.LANCZOS)
def place(frame,im,x,y):frame.alpha_composite(im,(round(x-im.width/2),round(y-im.height)))
def clip(x):return min(1,max(0,x))
def sheet(name):
 base=a/'fx'/('boss_'+name)
 atlas=Image.open(base.with_suffix('.png')).convert('RGBA')
 out=[]
 for entry in json.loads(base.with_suffix('.json').read_text())['frames']:
  r=entry['frame'];x,y,w,h=[r[k] for k in ('x','y','w','h')]
  out.append(atlas.crop((x,y,x+w,y+h)))
 return out
hero=sprite(a/'characters_chibi/the_tu.png',64)
howl=sprite(o/'ho_hu.png',148)
cub_sheet=Image.open(a/'anim/phong_ho_run.png').convert('RGBA')
cubs=[cub_sheet.crop((j%2*320,j//2*160,j%2*320+320,j//2*160+160)).resize((86,43),Image.Resampling.LANCZOS) for j in range(4)]
for name,boss,element in [('huyet_trao','lang_vuong','hoa'),('vi_phong','ho_vuong','moc'),('ho_phong','ho_vuong','moc'),('huyen_giap','huyen_quy','tho')]:
 character=sprite(a/'enemies_chibi'/(boss+'.png'),148)
 atlas=sheet(name+'_'+element)
 count=150 if name=='huyen_giap' else 120 if name=='ho_phong' else 90
 frames=[];layers=[]
 for i in range(count):
  f=bg.copy();fx=Image.new('RGBA',size);d=ImageDraw.Draw(fx)
  x,y=397,235
  if name=='ho_phong':x=260
  if name=='huyet_trao':x-=26*sin(pi*clip((i-19)/27))
  ang=-8*sin(tau*clip((i-19)/35)) if name=='vi_phong' else 0
  actor=howl if name=='ho_phong' and 12<=i<65 else character
  if ang:actor=actor.rotate(ang,Image.Resampling.BICUBIC,expand=False)
  place(f,actor,x,y)
  if name!='ho_phong':
   hit=sin(pi*clip((i-30)/10)) if name=='huyet_trao' else sin(pi*clip((i-38)/12)) if name=='vi_phong' else 0
   place(f,hero,255-10*hit if name!='huyen_giap' else 163,235-4*hit)
  start,end={'huyet_trao':(21,52),'vi_phong':(19,56),'ho_phong':(12,72),'huyen_giap':(12,132)}[name]
  if start<=i<end:
   p=(i-start)/(end-start)
   idx=(i-start)%len(atlas) if name=='huyen_giap' else min(len(atlas)-1,int(p*len(atlas)))
   cx,cy,scale={'huyet_trao':(258,193,1),'vi_phong':(389,204,2),'ho_phong':(246,130,1),'huyen_giap':(398,159,2)}[name]
   art=atlas[idx]
   if scale>1:art=art.resize((art.width*scale,art.height*scale),Image.Resampling.NEAREST)
   fx.alpha_composite(art,(cx-art.width//2,cy-art.height//2))
  if name=='huyet_trao':
   for claw in range(3):
    phase=(i-24-2*claw)/8
    if 0<phase<2.4:
     tip=min(1,phase);tail=clip((phase-.5)/1.9)
     pts=[]
     for k in range(15):
      u=tail+(tip-tail)*k/14
      pts.append((228+52*u+6*claw,158+58*u-7*sin(pi*u)+2*claw))
     alpha=round(245*clip(2.4-phase))
     d.line(pts,fill=(187,14,46,alpha),width=4)
     d.line(pts,fill=(255,197,157,alpha),width=1)
    q=(i-33-2*claw)/13
    if 0<q<1:
     for j in range(4):
      ang=2.6+j*.44+claw*.18
      xx=266+cos(ang)*q*(21+j*6);yy=202+sin(ang)*q*26+12*q*q
      d.line([(xx,yy),(xx+4*(1-q),yy-2)],fill=(255,111,82,round(210*(1-q))),width=2)
  if name=='vi_phong' and 19<i<61:
   q=(i-19)/42
   for j in range(18):
    angle=tau*(q*1.25+j/18);radius=95+(j%4)*13+15*q
    xx=x+radius*cos(angle);yy=211+radius*.26*sin(angle)-10*sin(pi*q+j)
    dx=-sin(angle)*5;dy=cos(angle)*2
    d.polygon([(xx-dx,yy-dy),(xx+dy,yy-dx*.35),(xx+dx,yy+dy)],fill=(140+j%3*27,223,143,round(210*sin(pi*q))))
  if name=='huyen_giap':
   for impact in (54,98):
    flight=(i-impact+10)/10
    if 0<=flight<=1:
     xx=182+133*flight;yy=191-18*flight
     d.line([(xx-11,yy+2),(xx,yy)],fill=(255,219,140,240),width=3)
    q=(i-impact)/15
    if 0<=q<1:
     for j in range(7):
      ang=pi*.6+j*.42
      xx=315+cos(ang)*q*32;yy=173+sin(ang)*q*32+9*q*q
      d.line([(xx,yy),(xx+cos(ang)*5,yy+sin(ang)*5)],fill=(255,223,147,round(245*(1-q))),width=2)
     rr=5+q*23
     d.arc((315-rr,173-rr,315+rr,173+rr),103,265,fill=(255,243,196,round(225*(1-q))),width=2)
  if name=='ho_phong':
   for pulse in range(3):
    q=(i-14-pulse*8)/19
    if 0<q<1:
     rr=9+q*56
     d.arc((201-rr,126-rr,201+rr,126+rr),190,252,fill=(159,253,216,round(206*sin(pi*q))),width=2)
   for j in range(9):
    row,col=divmod(j,3);t=i-33-col*6-row*2
    if t>=0:
     cx=678-t*5.6+row*11;cy=180+row*35
     place(f,cubs[(t//3+j)%4],cx,cy)
     for k in range(3):
      q=((t+4*k)%13)/13
      xx=cx+13+q*19;yy=cy-2-q*5
      d.ellipse((xx,yy,xx+2+q*4,yy+2),fill=(208,185,144,round(124*(1-q))))
  f.alpha_composite(fx);frames.append(f.convert('RGB'));layers.append(fx)
 for suffix,seq in [('demo',frames),('vfx',layers)]:
  dest=o/(name+'-'+suffix+'.webp')
  seq[0].save(dest,save_all=True,append_images=seq[1:],duration=([33,33,34]*(count//3)),loop=0,lossless=(suffix=='vfx'),quality=90,method=1)
  with Image.open(dest) as im:
   dur=0
   for k in range(im.n_frames):im.seek(k);im.load();dur+=im.info['duration']
   assert dur==count*1000//30
 print(name,'OK',flush=True)
