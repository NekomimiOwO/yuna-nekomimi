"""Yuna's feral swipe. Authored in pixels, anchored to the feet, 30 Hz."""
import math
import xml.etree.ElementTree as ET
from PIL import Image
from yuna_ink import Ink, INK, paper
from yuna_head import SKIN
from yuna_limbs import SHADOW, CREASE
from generate_yuna_sprites import calibrate_dst_gamma
from yuna_hood import key, FACING
import dst_compiler as dc

TICKS = 31
CONTACT = 8
TRAIL_START = CONTACT - 1
TRAIL_END = CONTACT + 6


def claw_hand(extended):
    """A human hand opening out of a curled grip, with three long nails on the swipe."""
    a = Ink(88, 92)
    if extended:
        a.path("M34 20 L54 20 Q55 30 63 33 L72 39 C76 43 72 47 68 45 "
               "L57 40 L65 55 Q66 61 60 60 L50 46 L53 64 Q51 69 46 66 "
               "L41 48 L37 63 Q34 68 30 64 L31 46 L22 56 Q17 59 15 54 "
               "L23 39 Q26 34 32 31 Z", SKIN, INK, 3.0)
        a.path("M34 24 L53 24 L57 32 Q48 28 43 32 L34 30 L24 43 L26 37 Z",
               SHADOW, None)
        a.path("M42 34 Q52 36 55 42", None, CREASE, 1.9)
        a.path("M31 41 L42 39", None, CREASE, 1.7)
        a.path("M59 58 Q66 63 68 70 Q69 60 64 54 Z", "#fff6db", INK, 2.3)
        a.path("M46 65 Q51 70 52 78 Q56 70 52 62 Z", "#fff6db", INK, 2.3)
        a.path("M30 61 Q28 67 29 75 Q34 67 37 63 Z", "#fff6db", INK, 2.3)
    else:
        a.path("M33 19 L55 20 Q55 26 62 30 L67 40 L64 49 Q59 52 57 46 "
               "L56 39 L53 41 L52 54 Q49 60 44 56 L43 45 L40 57 Q35 61 32 55 "
               "L33 44 L28 52 Q22 56 21 49 L23 38 Q24 33 30 30 Z", SKIN, INK, 3.1)
        a.path("M33 24 L54 24 L57 31 Q50 29 45 32 L34 30 L26 41 L27 35 Z", SHADOW, None)
        a.path("M56 42 Q53 32 43 34", None, CREASE, 2)
        a.path("M32 40 Q37 38 42 39", None, CREASE, 1.7)
    return calibrate_dst_gamma(paper(a.finish()))


def slash(view, index):
    """Ink a curved trail behind each claw. The ivory sliver flashes at frame 8."""
    a = Ink(256, 230)
    start, end, weight = [(0,.23,.40), (0,.69,1), (.035,.91,1), (.12,1,.92),
                          (.26,1,.74), (.46,1,.56), (.66,1,.36), (.85,1,.20)][index]
    # In screen space the tip of the swiping hand sweeps across, forward or away.
    x0,y0,cx,cy,x1,y1 = ((212,59,213,180,37,177), (127,18,213,126,81,207),
                         (98,32,228,108,85,190))[view]
    for i in (-1,0,1):
        def edge(t, width):
            u = 1-t
            x = u*u*x0 + 2*u*t*cx + t*t*x1
            y = u*u*y0 + 2*u*t*cy + t*t*y1
            dx,dy = u*(cx-x0)+t*(x1-cx),u*(cy-y0)+t*(y1-cy)
            r = (19*i+width)/math.hypot(dx,dy)
            return x+dy*r, y-dx*r

        def cut(s,e,size,color):
            points = []
            for j in range(21):
                p = j/20
                points.append(edge(s+(e-s)*p, size*math.sin(math.pi*p)**.7))
            for j in range(20,-1,-1):
                p = j/20
                points.append(edge(s+(e-s)*p, -.45*size*math.sin(math.pi*p)))
            a.path("M" + " L".join(f"{x:.2f} {y:.2f}" for x,y in points) + " Z", color, None)
        w = weight*(10 if i==0 else 8)
        s, e = start+.022*abs(i),end-.02*abs(i)
        cut(s,e,w+1.9,"#59232e")
        cut(s+.004,e-.004,w,"#e04a3e")
        cut(s+.012,e-.008,w*.60,"#fff4d3")
    if 1 <= index <= 3:
        # Three tiny flecks moving away from the outer edge at contact.
        px,py = ((210,147),(196,114),(191,107))[view]
        for dx,dy in ((9,-15),(16,1),(8,12)):
            x,y = px+dx*index*.64,py+dy*index*.72
            a.path(f"M{x} {y} L{x+dx*.58} {y+dy*.55} L{x-2} {y+3} Z", "#fff5d4", "#a13930", 1)
    alpha = (168,247,249,237,206,158,102,52)[index]
    im = a.finish()
    im.putalpha(im.getchannel("A").point(lambda v: v*alpha//255))
    return im


def make_frames(export):
    path = export / "yuna.scml"
    rig = ET.parse(path)
    root = rig.getroot()
    def folder(name, images, pivot):
        collection = root.find(f"folder[@name='{name}']")
        if collection is None:
            folders = root.findall("folder")
            collection = ET.Element("folder", id=str(max(int(f.get("id")) for f in folders)+1), name=name)
            root.insert(list(root).index(folders[-1])+1, collection)
        (export/name).mkdir(exist_ok=True)
        for i,im in enumerate(images):
            file = f"{name}/{name}-{i}.png"
            im.save(export/file)
            entry = collection.find(f"file[@id='{i}']")
            if entry is None:
                entry = ET.SubElement(collection,"file",id=str(i))
            entry.attrib.update(name=file,width=str(im.width),height=str(im.height),
                                pivot_x=str(pivot[0]/im.width),pivot_y=str(1-pivot[1]/im.height))
    folder("yuna_claw", [claw_hand(False),claw_hand(True)], (44,23))
    folder("yuna_sweep", [slash(view,i) for view in range(3) for i in range(8)], (128,115))
    ET.indent(rig, space="    ")
    rig.write(path, encoding="utf-8", xml_declaration=True)

# Shoulder motion comes from the torso. These are elbow, wrist and palm angles
# for the pullback, sweep across the target, and recovery.
TIMES = (0, 3, 5, 7, 8, 10, 13, 18, 24, 30)
FRONT = (
    (33,-81,40,-53,0), (54,-86,75,-104,-1.3), (60,-104,68,-138,-2.95),
    (74,-98,79,-114,-2.6), (61,-84,32,-71,-.2), (18,-89,-30,-64,.96),
    (22,-79,-1,-62,.7), (38,-80,41,-53,-.1), (33,-81,40,-53,0), (33,-81,40,-53,0))
SIDE = (
    (-22,-85,-28,-52,0), (-49,-89,-51,-107,-1.7), (-49,-104,-28,-133,-2.74),
    (36,-103,78,-121,-2.03), (55,-93,98,-94,-1.43), (47,-83,90,-58,-.78),
    (33,-79,60,-52,-.32), (-16,-82,-16,-50,.16), (-23,-85,-28,-52,0), (-22,-85,-28,-52,0))
BACK = (
    (33,-81,40,-53,0), (56,-90,75,-108,-1.85), (67,-109,94,-138,-2.9),
    (78,-120,104,-159,-2.78), (78,-116,116,-145,-2.12), (64,-93,92,-117,-1.56),
    (54,-82,75,-80,-.74), (42,-80,48,-52,.07), (33,-81,40,-53,0), (33,-81,40,-53,0))


def pose(view, tick):
    side, back = view==1, view==2
    def track(vals):
        return key(tick,list(zip(TIMES,vals)))
    wind = track((0,.68,1,.35,0,0,0,0,0,0))
    strike = track((0,0,0,.6,1,.93,.57,.07,0,0))
    bend = track((0,.45,.2,.52,.92,1,.8,.19,-.06,0))
    ex,ey,wx,wy,turn = [track(v) for v in zip(*(FRONT,SIDE,BACK)[view])]
    items = []
    def put(name, frame, x, y, z, angle=0, sx=1, sy=1, layer=None):
        c,s = math.cos(angle),math.sin(angle)
        items.append(dict(symbol=name, frame=frame, layer=layer or name,
                          matrix=(c*sx,s*sx,-s*sy,c*sy,x,y),z=z))

    # Feet stay on the floor. Only the leading foot takes a short step.
    for sign in (-1,1):
        leg = (1 if sign<0 else 2) if side else (3 if back else 0)
        scale = 1 if side else -sign
        stride = (16 if sign==1 else -4) if side else (7*sign)
        x = sign*(3 if side else 6)+stride*(strike+.4*wind)
        y = (-14-2*sign) if side else -11
        put("foot",leg,x,y,2.25+.1*sign,0,scale)
        put("leg",leg,x,y-30+5*bend,2.65+.1*sign,.06*bend,scale,1-.09*bend)

    tx = 2+17*strike-6*wind if side else 5*wind-4*strike
    ty = -45+6*bend
    lean = .32*strike-.15*wind if side else .13*wind-.17*strike
    put("torso",view*3,tx,ty,.6,lean,1,1-.10*bend)
    for i,name in enumerate(("SWAP_BODY","SWAP_BODY_TALL")):
        put(name,view*3,tx,ty,.3-.06*i,lean,1,1-.10*bend)
        if not back:
            put(name,view+9,tx,ty,3.3+.06*i,lean,1,1-.10*bend)
    tail = track((0,.09,.25,.13,-.06,-.33,-.18,.12,-.055,0))
    put("tail",0,tx+(2 if back else -9),ty,-.3 if back else 4,
        (.59+.24*strike if back else -.59)+tail*.57,-1 if back else 1)

    # Keep the mouth and hat anchors in head space during the dip.
    nx = (13+39*strike-14*wind) if side else (2+10*wind-15*strike)
    ny = -121+17*bend-5*wind
    theta = .245*strike-.14*wind if side else .14*wind-.16*strike
    flip = -1 if back else 1
    sy = 1-.044*bend
    for sym,layer,z in (("headbase","head",-1.4),("headbase_hat","HEAD_HAT",-1.48),
                        ("swap_hat","HAT",-2.20)):
        put(sym,view,nx,ny,z,theta,flip,sy,layer)
    if not back:
        if 3 <= tick < 7:
            idx = 44 if side else 42
        elif 7 <= tick <= 12:
            idx = 45 if side else 43
        else:
            idx = 4 if side else 0
        fx,fy = (44 if side else 5.5), -63*sy
        put("face",idx,nx+fx*math.cos(theta)-fy*math.sin(theta),
            ny+fx*math.sin(theta)+fy*math.cos(theta),-1.77,theta,1,sy,"yuna_mouth")

    def segment(symbol,x0,y0,x1,y1,z,flip,length):
        dx,dy=x1-x0,y1-y0
        put(symbol,0,x0,y0,z,math.atan2(-dx,dy),flip,max(.63,math.hypot(dx,dy)/length),
            "yuna_sleeve")

    def cuff(x0,y0,x1,y1,z,flip):
        dx,dy=x1-x0,y1-y0
        put("arm_lower_cuff",0,x1-.08*dx,y1-.08*dy,z,math.atan2(-dx,dy),flip*.86,.86,
            "arm_lower_cuff")

    # Counterbalance the strike with the opposite arm.
    ox = 1 if side else -1
    bx = tx+ox*(23 if side else 32+13*wind+18*strike)
    by = -81+9*bend
    gx = bx+ox*(6 if side else 8+9*wind+17*strike)
    gy = by+28-14*wind-6*strike
    z = 3.12 if side else 1.46
    segment("arm_upper",tx+ox*20,-109+12*bend,bx,by,z,-ox,33)
    segment("arm_upper_skin",tx+ox*20,-109+12*bend,bx,by,z+.04,-ox,33)
    segment("arm_lower",bx,by,gx,gy,z-.18,-ox,30)
    cuff(bx,by,gx,gy,z-.26,-ox)
    put("hand",3 if side else 0,gx,gy,z-.36,-ox*(.22*wind+.6*strike),-ox,1,"yuna_grip")

    active = 3<=tick<=15
    sx = (tx-12+23*strike) if side else tx+21
    ay = -109+12*bend
    depth = 1.54 if back else (-2.75 if side else -.55)
    flip_arm = 1 if side else -1
    segment("arm_upper",sx,ay,ex,ey,depth,flip_arm,36)
    segment("arm_upper_skin",sx,ay,ex,ey,depth+.04,flip_arm,36)
    segment("arm_lower",ex,ey,wx,wy,1 if back else -3.0,flip_arm,35)
    cuff(ex,ey,wx,wy,.85 if back else -3.18,flip_arm)
    if active:
        put("yuna_claw",int(5<=tick<=12),wx,wy,-.5 if back else -3.3,turn,.84,.86,"yuna_grip")
    else:
        put("hand",2 if side else 0,wx,wy,1 if back else -3.3,turn,1 if side else -1,1,"yuna_grip")
    if TRAIL_START <= tick <= TRAIL_END:
        x,y,scale = ((0,-91,1.0),(136,-96,.92),(113,-151,.79))[view]
        put("yuna_sweep",view*8+tick-TRAIL_START,x,y,-3.14,0,scale,scale,"yuna_claw_trail")
    return dict(bbox=(34,-143,500,406),elements=items)


def motions():
    return [dict(name="yuna_claw_swipe",bank="wilson",facing=facing,fps=30,
                 frames=[pose(view,i) for i in range(TICKS)]) for view,facing in enumerate(FACING)]

def render_preview(symbols, clips, path):
    """Show one swing in each outfit, using the same hidden layers as the player."""
    frames, delays = [], []
    for hood in (True, False):
        for tick in range(TICKS):
            sheet = Image.new("RGB",(960,324),"#e5d1b3")
            for view,clip in enumerate(clips):
                elements=[]
                for el in clip["frames"][tick]["elements"]:
                    if el["layer"] in ("HEAD_HAT","HAT"):
                        continue
                    if hood and el["symbol"] in ("headbase","torso"):
                        el = dict(el, symbol="yuna_hood_"+el["symbol"])
                    elements.append(el)
                origin = (184,338) if view!=1 else (165,338)
                im = dc.render_anim_frame_preview(dict(elements=elements),symbols,(406,392),origin)
                im = im.resize((320,309),Image.Resampling.LANCZOS)
                sheet.paste(im,(320*view,10),im)
            frames.append(sheet)
            delays.append(550 if tick==TICKS-1 else (30,40,30)[tick%3])
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=delays, loop=0, disposal=2)
