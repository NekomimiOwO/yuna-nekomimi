"""Foreshortened hoodie cutouts for Yuna's end-on, four-footed poses."""
from math import sin, pi
import xml.etree.ElementTree as ET

from yuna_ink import Ink, INK, paper
from yuna_head import CREAM, FOLD, RED, SEAM, SHADE
from yuna_outfit import bell

STEPS = 10
PIVOT = (52, 86)


def cloth_frame(back, extension):
    # Shoulder height above the hips, measured in rig pixels. As the hands
    # take the load, the back rounds and the pocket turns away from the camera.
    bend = max(0, min(1, (76 - extension) / (62 if back else 76)))
    return round(STEPS * bend) + (STEPS + 1 if back else 0)


def ribbing(art, back, bend):
    # The band wraps around the hip, with stitches crowded towards the sides.
    w = 35 + (5 if back else -5)*bend
    y = 88 - 8*bend if back else 88 + 4*bend**3
    bow = 5 + (10 if back else 7)*bend
    height = 10 - (1 if back else 2)*bend
    x0, x1 = 52-w, 52+w
    bottom = y + height
    art.path(f"M{x0} {y} Q52 {y+2*bow} {x1} {y} L{x1-1} {bottom} "
             f"Q52 {bottom+2*bow} {x0+1} {bottom} Z", "#ebbc92", width=3.4)
    for i in range(-6, 7):
        u = sin(pi*i/15)
        x = 52 + (w-1)*u
        v = y + bow*(1-u*u)
        art.path(f"M{x} {v+1} L{x-u} {v+height-1}", stroke="#905847", width=1.25)

    # Cloth patch on her left. The patch and stitches follow the same curve.
    sign = -1 if back else 1
    def point(dx, dy):
        u = .58*sign + dx / 35
        return f"{52+w*u:.2f} {y+bow*(1-u*u) + (dy-.28*dx)*(height/10):.2f}"
    art.path(f"M{point(-11,-11)} L{point(6,-12)} L{point(11,3)} L{point(-6,4)} Z",
             RED, width=2.5)
    for i in (-8, -1, 5):
        art.path(f"M{point(i-1,-14)} L{point(i+1,-9)}", width=1.6)
        art.path(f"M{point(i+3,1)} L{point(i+5,6)}", width=1.6)


def back_panel(art, hood, t):
    # Perspective from behind: the rump is the nearest arc. The hood
    # recedes as the neck drops, exposing the curved spine and tension folds.
    shoulder = 14 + 16*t
    w = 35 + 5*t
    hem = 88 - 8*t
    crest = shoulder - 7
    art.path(f"M{52-w} {hem+3} L{49-w} {hem-4} "
             f"C{51-w} {59-11*t} {27-8*t} {38+8*t} 24 {shoulder+7} "
             f"Q28 {crest-3} 51 {crest} Q76 {crest-3} 81 {shoulder+8} "
             f"C{77+8*t} {44+8*t} {53+w} {58-11*t} {55+w} {hem-3} "
             f"L{52+w} {hem+3} Q52 {98+12*t} {52-w} {hem+3} Z", CREAM, width=4.1)
    art.path(f"M{52-w} {hem-2} Q{54-w} {60-8*t} 28 {shoulder+9} "
             f"L38 {shoulder+22} Q25 60 {56-w} {hem-8} L29 {hem-14} L22 {hem+1} Z",
             SHADE, None)
    art.path(f"M78 {shoulder+9} Q{52+w} 64 {52+w} {hem-3} L83 {hem} L70 {hem-12} "
             f"L82 {hem-7} Q79 60 66 {shoulder+23} Z", "#e4b395", None)
    art.path(f"M27 {hem-7} Q51 {hem+4} 78 {hem-6} L65 {hem+5} "
             f"Q51 {hem+12} 21 {hem+1} Z", "#e9b58e", None)
    art.path(f"M51 {shoulder+6} Q{46-7*t} 60 52 {93+6*t}", stroke=SHADE, width=1.65)
    art.path(f"M27 {hem-11} Q43 {hem-5} 56 {hem-6} L39 {hem-5} Z", "#fff9da", None)
    art.hatch(29, 61+2*t, 4, 3, -8, 11, "#865246")
    # Roll the fabric under the hips and gather it around the tail.
    art.path(f"M{54-w} {hem-5} Q51 {hem+5+12*t} {51+w} {hem-6} "
             f"L{51+w} {hem} Q52 {hem+11+20*t} {53-w} {hem} Z", "#d89c77", None)
    art.path("M33 72 Q46 71 50 76 L40 77 Z", SHADE, None)
    art.path("M36 84 Q40 77 54 80 L44 81 Z", "#935a48", None)
    art.oval((40, 64, 62, 82), "#613637", INK, 3.3)
    ribbing(art, True, t)
    y = shoulder
    if hood:
        art.path(f"M26 {y+8} Q48 {y+24} 78 {y+8} Q48 {y+35} 26 {y+8} Z", SHADE, None)
        art.path(f"M25 {y+3} Q53 {y+21} 78 {y+4} L74 {y+11} Q54 {y+26} 26 {y+11} Z",
                 FOLD, width=2.2)
        art.path(f"M51 {crest+1} L51 {y+13}", stroke=SEAM, width=1.3)
    else:
        tip = 54 + 2*t
        art.path(f"M20 {y+4} Q52 {y+19} 84 {y+4} Q73 {tip+6} 49 {tip+6} "
                 f"Q27 {tip-1} 20 {y+4} Z", SHADE, None)
        art.path(f"M19 {y} Q50 {y+7+8*t} 84 {y} "
                 f"Q85 {tip-10} 51 {tip} Q18 {tip-8} 19 {y} Z", CREAM, width=3.6)
        art.path(f"M22 {y+5} Q49 {y+20} 81 {y+4} Q74 {tip-14} 51 {tip-9} "
                 f"Q34 {tip-14} 22 {y+5} Z", FOLD, None)
        art.path(f"M22 {y+11} Q39 {tip-12} 51 {tip-9} Q71 {tip-14} 80 {y+10}", width=1.9)
        art.hatch(58, tip-21+4*t, 4, 4, -5, 8, SEAM)


def chest(art, hood, t):
    # Looking towards the face, the shoulders come forward and the hem
    # rolls behind the belly. The pouch follows the tilt of the chest.
    w = 35-5*t
    y = 88+4*t**3
    art.path(f"M{24-9*t} 25 Q18 5 51 7 Q85 3 {80+9*t} 25 "
             f"Q{73+10*t} 44 {56+w} {y-4} L{52+w} {y+3} "
             f"Q52 {y+12+14*t} {52-w} {y+2} L{48-w} {y-5} Q{29-11*t} 46 {24-9*t} 25 Z",
             CREAM, width=4.2)
    art.path(f"M{26-9*t} 27 Q36 48 {54-w} {y-5} L{52-w} {y-7} Z", SHADE, None)
    art.path(f"M{78+9*t} 25 Q69 50 {50+w} {y-6} L{52+w} {y-8} Z", "#e8ac85", None)
    art.path(f"M21 {y-16} Q52 {y} 81 {y-16} L{50+w} {y+1} Q52 {y+14+11*t} {54-w} {y} Z",
             "#e6ac81", None)
    p = 66+9*t**3
    art.path(f"M31 {p} Q52 {p+4+6*t} 72 {p} L{49+w} {y-9} L{46+w} {y-3} "
             f"Q52 {y+6+13*t} {58-w} {y-3} L{55-w} {y-9} Z", "#ffe0ae", width=2.15)
    art.path(f"M{57-w} {y-9} L33 {p+4}", stroke=SHADE, width=2.1)
    art.hatch(57, p+6, 4, 3, -7, 10-6*t, "#a57459")
    ribbing(art, False, t)
    # Short cast shadow from the head, deepening on palm contact.
    art.path(f"M19 30 Q52 20 85 30 L79 {44+10*t} Q50 {59+15*t} 24 {44+10*t} Z",
             "#d29b7c", None)
    edge = 34 if hood else 42
    art.path(f"M18 30 Q13 5 46 12 L52 26 L59 12 Q88 5 86 32 L76 27 L52 {edge} L29 27 Z",
             CREAM, width=3.5)
    art.path(f"M23 23 L51 {edge-4} L78 22 L53 24 Z", FOLD, None)
    art.path("M30 12 Q51 18 74 12 L74 23 Q51 32 30 23 Z", RED, width=3.3)
    bell(art, 52, 30)


def make_frames(export):
    from generate_yuna_sprites import add_folder, write_frame
    rig = ET.parse(export / "yuna.scml")
    root = rig.getroot()
    for hood, symbol in enumerate(("yuna_feral_torso", "yuna_hood_feral_torso")):
        folder = root.find(f"folder[@name='{symbol}']")
        if folder is None:
            folder = add_folder(root, symbol, 2*(STEPS+1))
        for node in folder.findall("file"):
            view, step = divmod(int(node.get("id")), STEPS+1)
            art = Ink(104, 116)
            (chest, back_panel)[view](art, hood, step / STEPS)
            write_frame(node, paper(art.finish()), *PIVOT)
    # A short fabric lip sits in front of the cut edge of the tail.
    # It is attached to the garment, not to the swinging tip.
    lip = root.find("folder[@name='yuna_tail_seam']")
    if lip is None:
        lip = add_folder(root, "yuna_tail_seam", 1)
    art = Ink(44, 42)
    art.path("M7 17 Q7 6 21 5 Q11 9 14 18 Q16 26 30 23 "
             "L23 29 L9 26 Z", CREAM, None)
    art.path("M8 14 Q12 5 23 5 Q11 11 14 18 Q18 25 29 23 "
             "Q17 29 10 20 Z", SHADE, None)
    art.path("M23 5 C6 10 10 29 31 23", width=3.4)
    art.path("M4 20 L10 19 L7 21 Z", SEAM, None)
    write_frame(lip[0], paper(art.finish()), 22, 32)
    ET.indent(rig, space="    ")
    rig.write(export / "yuna.scml", encoding="utf-8", xml_declaration=True)
