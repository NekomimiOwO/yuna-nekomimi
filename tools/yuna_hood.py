"""Hood motion for Yuna. Coordinates are pixels from the ground, Y down."""
import math
import xml.etree.ElementTree as ET

from PIL import Image, ImageChops
import dst_compiler as dc
from yuna_head import CREAM, INK, FOLD, SEAM, NECK, SIZE, head_parts
from yuna_ink import Ink, paper
from generate_yuna_sprites import calibrate_dst_gamma

SYMBOL = "yuna_hood_pull"
STEPS = 8
TICKS = 25
FACING = (8, 5, 2)  # down, mirrored side, up


def folded_head(view, step, bare, covered):
    """The rim unfolds from the nape. At the crown the ear pockets pop up."""
    if step == 0:
        return bare.copy()
    if step == STEPS:
        return covered.copy()
    t = step / STEPS
    a = Ink(*SIZE)
    exposed = Ink(*SIZE)
    y = round(196 - 162*t)
    if view == 0 and step < 5:
        for flip in (False, True):
            strip = Ink(*SIZE)
            sy = 191 - step*20
            ex = 47 - 6*step
            strip.path(f"M103 198 Q{ex+3} 209 {ex} {sy+17} Q{ex-1} {sy-10} {ex+17} {sy} "
                       f"Q{ex+34} {sy+6} {ex+26} {sy+19} Q63 181 103 198 Z", CREAM, INK, 4)
            strip.path(f"M99 201 Q{ex+14} 192 {ex+12} {sy+6} Q{ex+28} {sy+6} {ex+25} {sy+19} "
                       "Q74 194 99 201 Z", FOLD, INK, 2)
            layer = strip.canvas
            if flip:
                layer = layer.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            a.canvas.alpha_composite(layer)
        # As each cheek folds up, tuck the lower tufts behind its leading edge.
        exposed.path(f"M0 0 L228 0 L228 {sy-13} "
                     f"Q215 {sy+2} {214-ex} {sy+8} L149 193 L114 199 "
                     f"L79 193 L{ex+14} {sy+8} Q13 {sy+2} 0 {sy-13} Z", "#fff", None)
    elif view == 1 and step < 7:
        end = round(46+178*t)
        ridge = round(184-146*t)
        edge = round(181-98*t)
        a.path(f"M129 201 Q21 208 19 {ridge} C26 {y-17} {end-47} {y-30} {end} {edge} "
               f"Q{end-74*t} {edge+23} 116 174 L139 194 Z", CREAM, INK, 4)
        a.path(f"M123 198 Q{end-107*t} {edge-5} {end} {edge} "
               f"Q{end-72*t} {edge+12} 132 191 Z", FOLD, INK, 3)
        a.hatch(54, round(y+(179-y)*.58), 4, 3, -5, 10)
        exposed.path("M0 0 L228 0 L228 195 L131 195 L106 183 "
                     f"L34 {ridge+6} Q12 {ridge-13} 0 {ridge-14} Z", "#fff", None)
    elif view == 2:
        left = max(15,round(53-84*t))
        a.path(f"M{left} {y+13} Q109 {y-20} {228-left} {y+13} "
               f"Q{218-left//2} 203 114 201 Q{left//2+10} 203 {left} {y+13} Z", CREAM, INK, 4)
        a.path(f"M{left} {y+13} Q111 {y-23} {228-left} {y+13} L{225-left} {y+22} "
               f"Q128 {y-10} {left+2} {y+23} Z", FOLD, INK, 3)
        a.path(f"M113 {y+10} Q124 165 114 195", None, SEAM, 2)
        a.hatch(60, min(172,y+23), 4, 3, -5, 8)
        exposed.path(f"M0 0 L228 0 L228 {y-7} L{222-left} {y+19} "
                     f"Q111 {y-14} {left+6} {y+19} L0 {y-7} Z", "#fff", None)
    if view == 2 or step < (5 if view == 0 else 7):
        result = bare.copy()
        result.putalpha(ImageChops.multiply(result.getchannel("A"), exposed.finish().getchannel("A")))
        result.alpha_composite(calibrate_dst_gamma(paper(a.finish())))
    else:
        lift = (STEPS-step) * (12 if view == 0 else 15)
        parts = head_parts(view, True, lift)
        result = Image.new("RGBA", SIZE)
        for layer in parts.values():
            result.alpha_composite(calibrate_dst_gamma(layer))
    return result


def make_frames(export):
    rig = ET.parse(export / "yuna.scml")
    root = rig.getroot()
    folder = root.find(f"folder[@name='{SYMBOL}']")
    if folder is None:
        folders = root.findall("folder")
        folder = ET.Element("folder", id=str(max(int(f.get("id")) for f in folders)+1), name=SYMBOL)
        root.insert(list(root).index(folders[-1])+1, folder)
    (export / SYMBOL).mkdir(exist_ok=True)
    for view in range(3):
        bare = Image.open(export / "headbase" / f"headbase-{view}.png").convert("RGBA")
        covered = Image.open(export / "yuna_hood_headbase" / f"yuna_hood_headbase-{view}.png").convert("RGBA")
        for step in range(STEPS+1):
            index = view*(STEPS+1)+step
            path = f"{SYMBOL}/{SYMBOL}-{index}.png"
            folded_head(view, step, bare, covered).save(export / path)
            if folder.find(f"file[@id='{index}']") is None:
                ET.SubElement(folder, "file", id=str(index), name=path, width=str(SIZE[0]), height=str(SIZE[1]),
                              pivot_x=str(NECK[0]/SIZE[0]), pivot_y=str(1-NECK[1]/SIZE[1]))
    ET.indent(rig, space="    ")
    rig.write(export / "yuna.scml", encoding="utf-8", xml_declaration=True)

def key(tick, track):
    for (t0,v0),(t1,v1) in zip(track, track[1:]):
        if tick <= t1:
            p = (tick-t0)/(t1-t0)
            return v0+(v1-v0)*(p*p*(3-2*p))
    return track[-1][1]


def pose(view, tick, raising):
    # Reach, pull, settle. Lowering leads with the wrists, then flicks the hair free.
    reach = key(tick, [(0,0), (2,.09), (8,1), (15,1), (22,.04), (24,0)])
    bend = key(tick, [(0,0), (5,.24), (12,1), (16,.64), (21,-.09), (24,0)])
    tug = key(tick, [(0,0), (8,0), (14,1), (19,0)])
    fabric = max(0,min(STEPS,tick-8))
    if not raising:
        fabric = STEPS-fabric
    hand_height = reach * (fabric/STEPS)
    side, back = view == 1, view == 2
    neck_x = (13+11*bend) if side else (-2 if back else 2)+3*math.sin(tick*math.pi/12)
    neck_y = -121+17*bend
    theta = (.22 if side else -.045)*bend + (.025 if not side else .05)*tug
    items = []

    def put(name, frame, x, y, z, angle=0, sx=1, sy=1, layer=None):
        c,s = math.cos(angle),math.sin(angle)
        items.append(dict(symbol=name, frame=frame, layer=layer or name,
                          matrix=(c*sx,s*sx,-s*sy,c*sy,x,y),z=z))

    # Planted feet; the weight settles through the tunic into the knees.
    for sign in (-1,1):
        if side:
            i=1 if sign==-1 else 2
            put("foot",i,sign*3,-14-2*sign,2.3+sign*.1)
            put("leg",i,sign*3,-46+4*bend-2*sign,2.6+sign*.1,sy=1-.1*bend)
        else:
            i=3 if back else 0
            put("foot",i,sign*6,-11,2.3+sign*.1,sx=-sign)
            put("leg",i,sign*6,-41+5*bend,2.6+sign*.1,sx=-sign,sy=1-.09*bend)
    tx = 2+4*bend if side else 0
    ty = -45+5*bend
    put("torso",3*view,tx,ty,.8,.09*bend if side else 0,sy=1-.13*bend)
    put("SWAP_BODY",3*view,tx,ty,.4,sy=1-.13*bend)
    put("SWAP_BODY_TALL",3*view,tx,ty,.35,sy=1-.13*bend)
    if not back:
        put("SWAP_BODY",9+view,tx,ty,3.1,sy=1-.13*bend)
        put("SWAP_BODY_TALL",9+view,tx,ty,3.2,sy=1-.13*bend)
    swish = .12*math.sin(tick*math.pi/12)*reach
    put("tail",0,2 if back else (-10 if side else -6),ty,-.5 if back else 4,
        (.59 if back else -.59)+swish, -1 if back else 1)
    put(SYMBOL,view*(STEPS+1)+fabric,neck_x,neck_y,-1.6,theta,
        -1 if back else 1,1-(.04 if side else .085)*bend,layer="head")
    if not back:
        fx,fy = (44,-63) if side else (5.5,-63)
        fy *= 1-(.04 if side else .085)*bend
        put("face",4 if side else 0,neck_x+fx*math.cos(theta)-fy*math.sin(theta),
            neck_y+fx*math.sin(theta)+fy*math.cos(theta),-1.9,theta,layer="yuna_mouth")

    for sign in (-1,1):
        # Bend each elbow outward between the shoulder and the moving wrist.
        far = side and sign==1
        x0 = (sign*12+6*bend) if side else sign*21
        y0 = -109+12*bend
        rest = sign*(28 if side else 40)
        grip = (neck_x-25+26*hand_height if side else neck_x+sign*(60+16*hand_height))
        wx = rest+(grip-rest)*reach
        wy = -53-76*reach-32*hand_height + 6*bend + (3*reach if sign<0 else 0)
        elbow_x = sign*((23 if side else 33)*(1-reach)+(42 if side else 65)*reach)+tx
        elbow_y = -81-4*reach-24*hand_height+3*bend
        if far:
            elbow_x,wx = 18,21
        z = 3.5 if far else -3.2+sign*.15

        def segment(symbol, x1,y1,x2,y2,length,depth):
            dx,dy = x2-x1,y2-y1
            put(symbol,0,x1,y1,depth,math.atan2(-dx,dy),-sign,math.hypot(dx,dy)/(length+5*reach),
                layer="yuna_sleeve")
        upper_depth = z+.7 if far or side else -.8
        segment("arm_upper",x0,y0,elbow_x,elbow_y,32,upper_depth)
        segment("arm_upper_skin",x0,y0,elbow_x,elbow_y,32,upper_depth+.04)
        segment("arm_lower",elbow_x,elbow_y,wx,wy,30,z+.35)
        dx, dy = wx-elbow_x, wy-elbow_y
        put("arm_lower_cuff",0,wx-.08*dx,wy-.08*dy,z+.12,math.atan2(-dx,dy),-.86*sign,.86,
            layer="arm_lower_cuff")
        turn = sign*(2.97*reach-.32*tug)
        put("hand",1 if reach>.5 else (2 if side else 0),wx,wy,z,turn,
            -.92*sign,.92,layer="yuna_grip")

    return {"bbox":(0,-146,364,362), "elements":items}


def motions():
    return [dict(name="yuna_hood_on" if raising else "yuna_hood_off", bank="wilson",
                 facing=facing, fps=30, frames=[pose(view,i,raising) for i in range(TICKS)])
            for raising in (True,False) for view,facing in enumerate(FACING)]


def render_preview(symbols, clips, path):
    frames = []
    for tick in range(TICKS*2):
        raising = tick<TICKS
        t = tick % TICKS
        sheet = Image.new("RGB",(888,353),"#eedcc2")
        for view in range(3):
            sample = clips[view+(0 if raising else 3)]["frames"][t]
            elements = [dict(e,symbol="yuna_hood_torso")
                        if e["symbol"]=="torso" and (raising == (t>=12)) else e
                        for e in sample["elements"]]
            tile = dc.render_anim_frame_preview(dict(elements=elements),symbols,(330,368),(160,331))
            tile.thumbnail((296,353),Image.Resampling.LANCZOS)
            sheet.paste(tile,(296*view,9),tile)
        frames.append(sheet)
    delays = [760 if i%TICKS==TICKS-1 else [30,40,30][i%3] for i in range(2*TICKS)]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=delays, loop=0, disposal=2)
