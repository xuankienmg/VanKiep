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
  if name!='ho_phong':place(f,hero,255 if name!='huyen_giap' else 163,235)
  start,end={'huyet_trao':(21,52),'vi_phong':(19,56),'ho_phong':(15,53),'huyen_giap':(12,132)}[name]
  if start<=i<end:
   p=(i-start)/(end-start)
   idx=int((p*3%1 if name=='huyen_giap' else p)*len(atlas))
   w,h,cx,cy={'huyet_trao':(157,103,258,193),'vi_phong':(298,105,392,212),'ho_phong':(106,68,246,112),'huyen_giap':(224,184,398,159)}[name]
   art=atlas[idx].resize((w,h),Image.Resampling.LANCZOS)
   fx.alpha_composite(art,(cx-w//2,cy-h//2))
   if name=='huyet_trao':
    for j in range(3):
     q=clip((i-23-j*2)/7);fade=clip((45+j*2-i)/12)
     if q and fade:
      path=[(224+u*57+j*7,159+u*55+j*2-9*sin(pi*u)) for u in [q*k/16 for k in range(17)]]
      d.line(path,fill=(232,31,49,int(245*fade)),width=4);d.line(path,fill=(255,191,154,int(215*fade)),width=1)
   elif name=='vi_phong':
    for j in range(3):
     pts=[(x+(147-j*9)*cos(tau*p-1.4+k*.06+j*.15),211+(39-j*4)*sin(tau*p-1.4+k*.06+j*.15)) for k in range(22)]
     d.line(pts,fill=(121+j*35,248,202,int(230*sin(pi*p))),width=3-j)
   elif name=='huyen_giap':
    for hit in [48,88]:
     q=(i-hit)/13
     if 0<=q<1:
      for j in range(7):
       theta=pi+(j-3)*.34
       d.line([(307+cos(theta)*q*13,170+sin(theta)*q*13),(307+cos(theta)*(5+q*24),170+sin(theta)*(5+q*24))],fill=(255,222,134,int(240*(1-q))),width=2)
  if name=='ho_phong':
   for j in range(9):
    row,col=divmod(j,3);t=i-33-col*6-row*2
    if t>=0:
     cx=678-t*5.6+row*11;cy=180+row*35
     place(f,cubs[(t//3+j)%4],cx,cy)
     for k in range(3):
      q=((t+3*k)%12)/12
      d.ellipse((cx+13+q*16,cy-5*q,cx+17+q*16,cy+2-5*q),fill=(173,194,154,round(95*(1-q))))
  f.alpha_composite(fx);frames.append(f.convert('RGB'));layers.append(fx)
 for suffix,seq in [('demo',frames),('vfx',layers)]:
  dest=o/(name+'-'+suffix+'.webp')
  seq[0].save(dest,save_all=True,append_images=seq[1:],duration=([33,33,34]*(count//3)),loop=0,quality=90,method=1)
  with Image.open(dest) as im:
   dur=0
   for k in range(im.n_frames):im.seek(k);im.load();dur+=im.info['duration']
   assert dur==count*1000//30
 print(name,'OK',flush=True)
