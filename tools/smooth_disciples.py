"""Sample the seven existing chibi cutouts in their 256 px foot coordinates."""
from math import sin, cos, pi
import cv2
import numpy as np
from smooth_yeu import ROOT, save_clip, transition

# Rear foot, leading foot, hip, face, rear hand, leading hand, robe hem, hair.
RIG = {
    "kiem_tu": [(102,229),(157,229),(136,145),(151,65),(108,151),(185,107),(73,184),(55,99)],
    "the_tu": [(55,224),(185,225),(114,150),(131,62),(74,145),(208,96),(47,165),(84,81)],
    "loi_phu_su": [(77,228),(157,228),(127,145),(135,69),(76,138),(187,72),(63,189),(61,87)],
    "dan_su": [(104, 230), (160, 230), (155, 136), (162, 70), (111, 131), (197, 102), (80, 188), (68, 110)],
    "tran_su": [(111, 230), (162, 230), (154, 132), (159, 67), (121, 145), (197, 102), (80, 190), (76, 105)],
    "ngu_thu": [(104, 230), (159, 230), (144, 132), (154, 65), (111, 150), (194, 100), (75, 186), (73, 82)],
    "khoi_loi": [(103, 230), (159, 230), (143, 131), (151, 61), (154, 109), (182, 106), (70, 195), (69, 94)],
}
# Travel of each casting hand in pixels. Relics follow the wrist.
CAST = {"the_tu": (22,-5), "loi_phu_su": (11,-13), "tran_su": (12,-9),
        "ngu_thu": (16,-12), "khoi_loi": (15,8), "dan_su": (9,-9)}
GRID = np.indices((256,256),dtype=np.float32)[::-1].transpose(1,2,0)
LOW = cv2.resize(GRID, (64,64))


def source(path):
    a = cv2.imread(str(path), -1).astype(np.float32)
    a[:,:,:3] *= a[:,:,3:] / 255
    return a


def pose(name, art, phase=0., force=0., follow=0.):
    rear, front, hip, face, off, hand, hem, hair = RIG[name]
    joints, motion = [], []
    def pin(point, dx, dy):
        joints.append(point)
        motion.append((dx,dy))
    # Swing the trailing foot clear of the floor, plant the other, then reverse.
    step, lift = sin(phase), cos(phase)
    length = 16 if name == "the_tu" else 12
    for side, ankle in [(-1,rear),(1,front)]:
        dx = side*step*length
        dy = -max(0.,side*lift)**2*12*min(1.,abs(step)*3.)
        pin(ankle,dx,dy)
        pin((ankle[0]+side*9,ankle[1]),dx,dy)
        pin(((ankle[0]+hip[0])/2+side*9,ankle[1]-36),dx*.64-dy*.35,dy*.6)
    bob = -4*step**2
    pin(hip, 2*force, bob*.5)
    # Head stays rigid through recoil. The top ornaments must stay in bounds.
    lean = 4*step**2 + 6*force
    for x,y in [(0,0),(18,11),(-23,-8),(-6,-32)]:
        pin((face[0]+x,face[1]+y),lean,bob*.55+2*force)
    pin((hip[0],110),lean*.7,bob)
    pin(off, 6*step-5*force,bob-4*force)
    tx,ty = CAST.get(name,(6,-3))
    dx,dy = tx*force-5*step, ty*force+bob-3*step
    pin(hand,dx,dy)
    # Extra control points keep a fist or a held prop from stretching.
    for x,y in {"the_tu":[(-14,6),(10,0)],"loi_phu_su":[(12,-23)],
                "tran_su":[(8,-28)],"ngu_thu":[(6,-27),(10,13)],
                "dan_su":[(5,-12)],"kiem_tu":[(29,-48),(29,26)],
                "khoi_loi":[(9,8)]}.get(name,[]):
        pin((hand[0]+x,hand[1]+y),dx if x>=-20 else -dx*.6,dy*.7)
    pin(hem,-7*step**2-5*follow,4*step-3*follow)
    pin(hair,-4*step**2-5*follow,bob+3*step-3*follow)
    p, v = np.float32(joints), np.float32(motion)
    dist = np.sum((LOW[:,:,None,:]-(p+v))**2,axis=3)
    w = 1/(dist+45)**1.55
    field = cv2.resize((w@v)/w.sum(axis=2,keepdims=True),(256,256),interpolation=cv2.INTER_CUBIC)
    return cv2.remap(art, GRID-field,None,cv2.INTER_LINEAR)


def pack(name, action, frames, fps, loop):
    images = [cv2.resize(f,(192,192),interpolation=cv2.INTER_AREA) for f in frames]
    save_clip(name,action,images,fps,6,loop)


def build(name):
    art = source(ROOT.parent / "characters_chibi" / (name+".png"))
    # Frames 0 and 18 have both feet planted for seamless starts and stops.
    run = [pose(name,art,phase=2*pi*i/36) for i in range(36)]
    pack(name,"step",run,60,True)
    if name in ("tran_su", "khoi_loi", "ngu_thu", "dan_su"):
        count = 36 if name == "dan_su" else 24
        idle = [pose(name,art,follow=.45*sin(2*pi*i/count)) for i in range(count)]
        save_clip(name,"idle",idle,15 if count == 36 else 12,6,True)
    key = {"kiem_tu":"kiem_chi"}.get(name)
    if key:
        target = source(ROOT.parent / "characters_pose" / (key+".png"))
        attack = list(transition(art,target,7)) + [target]*4 + list(transition(target,art,12)) + [art]
    else:
        attack = []
        for i in range(24):
            t = i/23
            k = np.interp(t,[0,.10,.34,.44,.72,1],[0,-.22,1,1,.18,0])
            drag = sin(pi*t)*sin(1.5*pi*t)
            attack.append(pose(name,art,force=k,follow=drag))
    pack(name,"attack",attack,60,False)


if __name__ == "__main__":
    for model in RIG:
        build(model)
