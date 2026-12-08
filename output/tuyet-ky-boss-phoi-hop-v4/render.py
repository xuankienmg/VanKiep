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
for name,boss,element in [('huyet_trao','lang_vuong','hoa'),('vi_phong','ho_vuong','moc'),('cuu_vi_hieu_lenh','ho_vuong','moc')]:
 character=sprite(a/'enemies_chibi'/(boss+'.png'),148)
 atlas=sheet(name+'_'+element) if name!='cuu_vi_hieu_lenh' else []
 count=150 if name=='huyen_giap' else 120 if name=='cuu_vi_hieu_lenh' else 90
 frames=[];layers=[]
 for i in range(count):
  f=bg.copy();fx=Image.new('RGBA',size);d=ImageDraw.Draw(fx)
  x,y=397,235
  if name=='cuu_vi_hieu_lenh':x=260
  if name=='huyet_trao':x-=26*sin(pi*clip((i-19)/27))
  ang=-8*sin(tau*clip((i-19)/35)) if name=='vi_phong' else 0
  actor=howl if name=='cuu_vi_hieu_lenh' and 12<=i<65 else character
  if ang:actor=actor.rotate(ang,Image.Resampling.BICUBIC,expand=False)
  place(f,actor,x,y)
  if name!='cuu_vi_hieu_lenh':
   hit=sin(pi*clip((i-30)/10)) if name=='huyet_trao' else sin(pi*clip((i-38)/12)) if name=='vi_phong' else 0
   place(f,hero,255-10*hit if name!='huyen_giap' else 163,235-4*hit)
  if name in ('huyet_trao','vi_phong') and 20<=i<59:
   local=(i-20)/38
   accent=atlas[min(len(atlas)-1,round(local*(len(atlas)-1)))]
   def ribbon(points,widths,edge,core,opacity):
    left=[];right=[]
    for k,(xx,yy) in enumerate(points):
     ax,ay=points[max(0,k-1)];bx,by=points[min(len(points)-1,k+1)]
     length=max(.001,((bx-ax)**2+(by-ay)**2)**.5)
     nx,ny=-(by-ay)/length,(bx-ax)/length
     left.append((xx+widths[k]*nx,yy+widths[k]*ny))
     right.append((xx-widths[k]*nx,yy-widths[k]*ny))
    mask=Image.new('L',size);md=ImageDraw.Draw(mask);md.polygon(left+right[::-1],fill=round(255*opacity))
    box=mask.getbbox()
    if not box:return
    paint=Image.new('RGBA',size,edge)
    tex=accent.resize((box[2]-box[0],box[3]-box[1]),Image.Resampling.NEAREST)
    paint.alpha_composite(tex,box[:2]);ImageDraw.Draw(paint).line(points,fill=core,width=2)
    paint.putalpha(mask);fx.alpha_composite(paint)
   if name=='huyet_trao':
    for stroke in range(2):
     elapsed=i-22-5*stroke
     end=clip(elapsed/7);alpha=clip((53-i)/12)
     if end<=0 or alpha<=0:continue
     points=[];widths=[]
     for k in range(49):
      u=end*k/48
      xx=211+90*u if stroke==0 else 301-90*u
      points.append((xx,148+83*u));widths.append(1+4.5*sin(pi*u)**.8)
     ribbon(points,widths,(178,23,48,255),(255,206,167,255),alpha)
   else:
    head=clip((i-20)/18);alpha=clip((56-i)/13)
    if head>0 and alpha>0:
     points=[];widths=[]
     for k in range(81):
      u=head*k/80;theta=pi/2+pi*u
      points.append((391+153*cos(theta),211+58*sin(theta)))
      widths.append(.6+8*sin(pi*u)**.85)
     ribbon(points,widths,(57,179,146,255),(204,255,218,255),alpha)
  if name=='cuu_vi_hieu_lenh':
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
