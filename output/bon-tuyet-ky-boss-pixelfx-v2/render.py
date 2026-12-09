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
  start,end={'huyet_trao':(21,52),'vi_phong':(19,56),'ho_phong':(12,72),'huyen_giap':(12,132)}[name]
  if start<=i<end:
   p=(i-start)/(end-start)
   idx=(i-start)%len(atlas) if name=='huyen_giap' else min(len(atlas)-1,int(p*len(atlas)))
   cx,cy,scale={'huyet_trao':(258,193,1),'vi_phong':(389,204,2),'ho_phong':(246,130,1),'huyen_giap':(398,159,2)}[name]
   art=atlas[idx]
   if scale>1:art=art.resize((art.width*scale,art.height*scale),Image.Resampling.NEAREST)
   fx.alpha_composite(art,(cx-art.width//2,cy-art.height//2))
  if name=='ho_phong':
   for j in range(9):
    row,col=divmod(j,3);t=i-33-col*6-row*2
    if t>=0:
     cx=678-t*5.6+row*11;cy=180+row*35
     place(f,cubs[(t//3+j)%4],cx,cy)
  f.alpha_composite(fx);frames.append(f.convert('RGB'));layers.append(fx)
 for suffix,seq in [('demo',frames),('vfx',layers)]:
  dest=o/(name+'-'+suffix+'.webp')
  seq[0].save(dest,save_all=True,append_images=seq[1:],duration=([33,33,34]*(count//3)),loop=0,lossless=(suffix=='vfx'),quality=90,method=1)
  with Image.open(dest) as im:
   dur=0
   for k in range(im.n_frames):im.seek(k);im.load();dur+=im.info['duration']
   assert dur==count*1000//30
 print(name,'OK',flush=True)
