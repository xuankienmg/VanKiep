"""Samurai cutout rig. Source coordinates in pixels, positive angles lift the sword."""
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import make_anim as ma

src = Image.open(ma.ROOT/'godot/assets/enemies_chibi/samurai.png').convert('RGBA')
assert src.size == (1254,1254)
out = ma.ROOT/'output/samurai'
out.mkdir(exist_ok=True,parents=True)
mask = Image.new('L',src.size)
d=ImageDraw.Draw(mask)
d.polygon([(28,1085),(155,1068),(275,1047),(410,1014),(530,976),(574,957),(588,998),(448,1039),(276,1084),(133,1111),(74,1109),(29,1095)],255)
d.ellipse((531,908,634,1041),255)
weapon=src.copy()
weapon.putalpha(ImageChops.multiply(mask,src.getchannel('A')))
body=src.copy()
hole=mask.filter(ImageFilter.MaxFilter(7))
body.paste((0,0,0,0),(0,0,*src.size),hole)
# Dark underskirt behind the moving sword
lining=Image.new('RGBA',src.size)
ImageDraw.Draw(lining).polygon([(265,1057),(350,988),(560,880),(680,958),(580,1054),(395,1105),(302,1105)],(31,22,27,255))
lining.alpha_composite(body)
N=768
def padded(im):
    layer=Image.new('RGBA',(N,N))
    layer.paste(im.resize((627,627),Image.Resampling.LANCZOS),(70,135))
    return layer.convert('RGBa')
base,blade=map(padded,(lining,weapon))
def ease(v):
    u=max(0,min(1,v))
    return u*u*(3-2*u)
def curve(t,keys):
    for (a,v),(b,w) in zip(keys,keys[1:]):
        if t<=b: return v+(w-v)*ease((t-a)/(b-a))
    return keys[-1][1]
def render(kind,t):
    p=2*pi*t
    dx=dy=step=lift=angle=hand=arm=lean=fall=0
    wind=1
    if kind=='idle':
        dy=-19*sin(p)
        dx=6*sin(p)
        angle=3*sin(p)
    elif kind in ('walk','run'):
        fast=kind=='run'
        step=(96 if fast else 73)*cos(p)
        lift=(100 if fast else 65)*sin(p)
        dy=-(46 if fast else 24)*sin(p)**2
        lean=-85 if fast else -24
        arm=30*cos(p)
        angle=6+6*sin(p)
        wind=1.5
    elif kind in ('strike','scratch','skill'):
        power=kind=='skill'
        back=curve(t,[(0,0),(.29,1),(.46,0),(1,0)])
        hit=curve(t,[(0,0),(.29,0),(.49,1),(.61,.86),(1,0)])
        dx=45*back-65*hit
        lean=35*back-60*hit
        dy=-32*back+27*hit
        arm=32*back-65*hit
        hand=-115*back-42*hit
        angle=(99 if power else 75)*back-8*hit
        if kind=='scratch':
            angle=9*back+73*hit
            hand=14*back-145*hit
        wind=1+hit
    elif kind=='guard':
        a=curve(t,[(0,0),(.25,1),(.72,1),(1,0)])
        angle=66*a
        hand=-76*a
        dy=42*a
        arm=-40*a
    elif kind=='hurt':
        a=curve(t,[(0,0),(.2,1),(.55,-.14),(1,0)])
        lean=115*a
        dx=43*a
        angle=23*a
        dy=38*a
    elif kind=='death':
        fall=ease((t-.12)/.62)
        lean=85*sin(pi*t)-70*fall
        dy=72*fall
        angle=32*sin(pi*t)-6*fall
        hand=-34*fall
    def source(x,y):
        X,Y=x*2-140,y*2-270
        torso=ease((1235-Y)/365)
        head=ease((995-Y)/490)
        side=1 if X<610 else -1
        boots=ease((Y-930)/205)
        grip=ease((340-abs(Y-975))/245)*ease((440-abs(X-605))/270)
        scarf=ease((X-738)/440)*ease((925-Y)/160)
        u=dx*torso+lean*head+step*side*boots+arm*grip
        v=dy*torso-max(0,lift*side)*ease((Y-910)/205)+hand*grip
        v+=scarf*wind*38*sin(p*2-(X-740)/93)
        return x-u/2,y-v/2
    mesh=[]
    for y in range(0,N,16):
        for x in range(0,N,16):
            mesh.append(((x,y,x+16,y+16),sum((source(a,b) for a,b in ((x,y),(x,y+16),(x+16,y+16),(x+16,y))),())))
    im=base.transform((N,N),Image.Transform.MESH,mesh,Image.Resampling.BILINEAR).convert('RGBA')
    cx,cy=361,622
    tx,ty=cx,cy
    for _ in range(6):
        a,b=source(tx,ty)
        tx+=cx-a
        ty+=cy-b
    sword=blade.rotate(-angle,Image.Resampling.BICUBIC,center=(cx,cy),translate=(tx-cx,ty-cy)).convert('RGBA')
    im.alpha_composite(sword)
    if kind=='death':
        import numpy as np
        y,x=np.indices((N,N))
        noise=np.sin(x*.08+y*.11)*9+np.sin(y*.29-x*.15)*5
        edge=(t-.35)*1010-30
        dist=y-160+noise-edge
        pixels=np.array(im)
        pixels[(dist<14)&(dist>0),:3]=[255,148,49]
        pixels[:,:,3]=(pixels[:,:,3]*np.clip(dist/9,0,1)*(1-ease((t-.77)/.23))).astype('uint8')
        im=Image.fromarray(pixels)
    return im.resize((384,384),Image.Resampling.LANCZOS)

clips=dict(idle=(32,20),walk=(24,32),run=(18,36),strike=(20,44),scratch=(20,44),guard=(20,24),skill=(28,30),hurt=(12,36),death=(26,26))
if __name__=='__main__':
    contact=Image.new('RGB',(5*192,len(clips)*192),'#68717a')
    for row,(kind,(n,fps)) in enumerate(clips.items()):
        loop=kind in ('idle','walk','run')
        frames=[render(kind,i/(n if loop else n-1)) for i in range(n)]
        for i,f in enumerate(frames):
            box=f.getbbox()
            if box and (min(box[:2])==0 or max(box[2:])==384): print('edge',kind,i,box)
        for j,t in enumerate((0,.28,.45,.65,.9)):
            f=frames[int(t*n)].resize((192,192))
            contact.paste(f,(192*j,192*row),f)
        contact.save(out/'check.png')
        ma.write('samurai_'+kind,frames,fps,loop)

def bundle():
    import json
    ext,sub,actions=[],[],[]
    preview=[]
    for k,(n,fps) in clips.items():
        path=ma.ANIM_DIR/('samurai_'+k)
        meta=json.loads(path.with_suffix('.json').read_text())
        sheet=Image.open(path.with_suffix('.png'))
        c=meta['cols']
        assert sheet.size==(384*c,384*((n+c-1)//c)) and meta['frames']==n
        res=path.with_suffix('.tres').read_text().replace('1_tex','tex_'+k).replace('AtlasTexture_',k+'_')
        defs,anim=res.split('[resource]')
        ext.append(defs.splitlines()[2])
        sub.append(defs[defs.index('[sub_resource'):])
        actions.append(anim.split('animations = [')[1].strip()[:-1].replace('default',k))
        frames=[]
        for i in range(n):
            x,y=i%c*384,i//c*384
            f=sheet.crop((x,y,x+384,y+384))
            b=f.getbbox()
            assert (b and min(b[:2])>0 and max(b[2:])<384) or (k=='death' and i==n-1),(k,i,b)
            frames.append(f.crop((0,56,384,384)).resize((240,205),Image.Resampling.LANCZOS))
        preview.append((frames,fps,meta['loop']))
    resource=['[gd_resource type="SpriteFrames" format=3]',*ext,*sub,'[resource]','animations = ['+',\n'.join(actions)+']']
    (ma.ANIM_DIR/'samurai.tres').write_text('\n'.join(resource)+'\n')
    gif=[]
    for i in range(40):
        bg=Image.new('RGB',(720,615),'#202734')
        for j,(frames,fps,loop) in enumerate(preview):
            n=len(frames)
            idx=int(i*fps/25)%n if loop else min(n-1,max(0,int((i-6)*fps/25)))
            f=frames[idx]
            bg.paste(f,(j%3*240,j//3*205),f)
        gif.append(bg)
    gif[0].save(out/'samurai.gif',save_all=True,append_images=gif[1:],duration=40,loop=0)
if __name__=='__main__':
    bundle()
