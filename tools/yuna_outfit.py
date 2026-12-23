"""Draw the cat hoodie's three views, sleeves, and the curled tail."""
from PIL import Image

from yuna_head import CREAM, SHADE, FOLD, SEAM, GOLD, HAIR, DEEP, RED, WARM, SKIN
from yuna_ink import INK, Ink, paper


def bell(art, x, y):
    art.oval((x-3, y-13, x+3, y-5), GOLD, INK, 1.9)
    art.oval((x-9, y-9, x+9, y+9), GOLD, INK, 2.4)
    art.path(f"M{x-6} {y+2} Q{x} {y+8} {x+7} {y-1} Q{x+4} {y+11} {x-6} {y+2} Z",
             "#c16429", None)
    art.oval((x-3, y-1, x+3, y+4), INK)
    art.path(f"M{x} {y+3} L{x} {y+8}", width=1.8)
    art.oval((x-5, y-5, x-1, y-2), "#fff9df")


def hood_neck(art, view):
    """A short fold overlaps the moving head while the clasp stays on the tunic."""
    if view == 0:
        art.path("M14 13 Q28 4 47 8 Q66 5 81 14 L77 25 Q64 31 49 37 "
                 "L30 30 L17 29 Z", CREAM, width=3.0)
        art.path("M16 18 Q27 25 45 28 L47 33 Q27 24 19 27 Z", FOLD, None)
        art.path("M55 30 Q66 21 78 19 L75 23 Z", FOLD, None)
        art.path("M22 13 Q48 16 72 13 L66 26 L47 31 L26 25 Z", RED, width=2.9)
        bell(art,47,31)
    elif view == 1:
        art.path("M10 19 Q35 6 73 9 L82 24 L72 33 Q46 31 15 26 Z", CREAM, width=3.0)
        art.path("M14 17 L44 26 L24 24 Z", FOLD, None)
        art.path("M36 12 Q64 14 77 14 L78 28 Q53 24 38 22 Z", RED, width=2.8)
        bell(art,74,30)
    else:
        # The back of the hood is sewn straight into the tunic.
        art.path("M46 9 L46 26", stroke=FOLD, width=1.5)
        art.path("M26 16 L37 27 L30 23 Z", FOLD, None)
        art.path("M65 16 L54 26 L62 22 Z", FOLD, None)


def torso(view, hood):
    art = Ink(94, 116)
    # Raise the hem by nine pixels without moving the neck or sleeve joints.
    art.path("M19 25 L30 7 L62 7 L75 24 Q69 43 82 65 L86 85 L82 88 L82 98 "
             "Q49 109 11 98 L12 89 L7 83 Q19 54 19 25 Z", CREAM, width=4.3)
    art.path("M22 28 L37 40 L30 43 L18 72 L25 69 L12 86 L9 82 Q23 49 22 28 Z", SHADE, None)
    art.path("M66 27 L59 40 L68 37 L74 62 L78 68 L70 62 L77 82 L68 89 L84 85 Q70 44 72 28 Z",
             "#e4b395", None)
    art.path("M11 87 Q48 100 83 87 L82 98 Q48 108 12 98 Z", "#e9be95", width=2.1)
    for x in range(16, 81, 6):
        dy = 5 - ((x - 47) / 15) ** 2
        art.path(f"M{x} {89+dy} L{x-0.6} {97+dy}", stroke="#895448", width=1.2)
    if view == 0:
        art.path("M26 66 Q44 70 67 66 Q69 72 77 78 L74 85 Q49 91 19 85 L17 78 Q24 73 26 66 Z",
                 "#ffe0ae", width=2.1)
        art.path("M21 78 L28 71", stroke=SHADE, width=2.3)
        art.path("M67 71 L73 78", stroke=SHADE, width=2.3)
        art.hatch(54, 71, 4, 3, -8, 10, "#a57459")
    elif view == 1:
        art.path("M71 65 L80 65 L86 84 L63 86 L62 79 Q71 73 71 65 Z", "#ffe0ae", width=2.1)
        art.hatch(35, 53, 4, 4, -8, 12, SHADE)
    else:
        art.path("M46 25 Q42 61 48 91", stroke=SHADE, width=1.5)
        art.hatch(29, 61, 4, 3, -8, 11, "#865246")
        art.path("M65 70 L79 86 L69 82 Z", SHADE, None)
    # Keep the patch on her left as the body turns.
    x = (67, 58, 25)[view]
    art.path(f"M{x-11} 80 L{x+6} 74 L{x+11} 89 L{x-6} 94 Z", RED, width=2.4)
    for offset in (-8, -1, 6):
        art.path(f"M{x+offset-2} {75-offset/3} L{x+offset} {80-offset/3}", width=1.6)
        art.path(f"M{x+offset+1} {90-offset/3} L{x+offset+3} {95-offset/3}", width=1.6)
    if hood:
        hood_neck(art, view)
    elif view == 2:
        art.path("M14 16 Q42 23 79 16 Q85 35 66 43 L48 54 L30 44 Q12 38 14 16 Z",
                 CREAM, width=3.6)
        art.path("M16 22 Q39 40 77 23 L46 44 Z", FOLD, None)
        art.path("M18 28 L46 45 L76 28", width=1.9)
        art.hatch(52, 33, 4, 4, -5, 9, SEAM)
    elif view == 1:
        art.path("M8 39 Q6 10 32 11 L63 11 L56 23 Q29 20 25 43 Q14 46 8 39 Z", CREAM, width=3.8)
        art.path("M12 36 Q16 14 37 19 Q27 20 23 35 Z", FOLD, None)
        art.path("M37 12 Q59 13 74 15 L76 25 L37 21 Z", RED, width=2.8)
        bell(art, 74, 28)
    else:
        art.path("M14 32 C5 18 16 8 42 13 L47 32 L54 13 Q88 3 81 34 L71 28 L48 42 L24 27 Z", CREAM, width=3.6)
        art.path("M17 22 L43 26 L47 39 L30 26 Z", FOLD, None)
        art.path("M53 37 L59 23 L77 21 Z", FOLD, None)
        art.path("M25 12 Q46 17 69 12 L69 23 Q48 31 25 23 Z", RED, width=3.3)
        bell(art, 47, 29)
    result = paper(art.finish())
    if view == 1:
        result = result.resize((73, 116), Image.Resampling.LANCZOS)
    return result


def sleeve(symbol, frame, size, pivot):
    """Anchor the two sleeve segments at shoulder and elbow in their local axes."""
    art = Ink(46, 82)
    upper = symbol == "arm_upper"
    horizontal = not upper and frame in (2, 6)
    length = 35 if upper else (45 if frame in (1, 4) else 30)
    if horizontal:
        # Eating and cheering place the wrist left and *below* the elbow.
        bend = Ink(*size)
        bend.path("M66 11 Q74 20 57 31 L28 48 L12 27 Q35 13 50 7 Q59 4 66 11 Z",
                  CREAM, width=3.5)
        bend.path("M65 20 Q63 30 27 44 L23 38 L39 35 L34 32 Z", SHADE, None)
        bend.hatch(39, 17, 4, 3, -4, 9, "#97554a")
        return paper(bend.finish())
    if upper and frame == 4:
        length = 18
    end = 16 + length
    art.path(f"M9 15 Q12 -7 34 8 Q40 18 35 {end} Q27 {end+16} 10 {end} L10 30 L7 29 Z",
             CREAM, None)
    art.path(f"M12 9 L16 12 L13 23 L18 19 L13 {end-4} L11 {end} Z", "#e2b392", None)
    art.path(f"M10 {end+2} Q8 35 10 23 L7 25 Q9 7 17 4", width=3.5)
    art.path(f"M31 8 Q40 13 35 {end+2}", width=3.5)
    if upper:
        art.path("M11 11 Q21 -3 34 10", width=3.2)
        art.path(f"M10 {end} Q13 {end+7} 21 {end+7} L12 {end-3} Z", SHADE, None)
    else:
        art.path("M12 9 L17 6 L14 12 Z", SHADE, None)
    if not upper:
        art.path(f"M10 {end+2} Q22 {end+6} 35 {end+2}", stroke=SEAM, width=2.7)
        art.hatch(17, end-19, 3, 3, -4, 6, "#9c6653")
    else:
        art.path("M32 16 L28 26 L36 20 Z", SHADE, None)
    sprite = paper(art.finish())
    px, py = 23, 16
    canvas = Image.new("RGBA", size)
    canvas.alpha_composite(sprite, (round(pivot[0]-px), round(pivot[1]-py)))
    return canvas


def sleeve_cuff():
    """A separate wrist symbol so gloves and shirts can replace the cuff."""
    art = Ink(46, 32)
    art.path("M7 8 Q22 12 39 8 L38 20 Q22 24 8 20 Z", DEEP, width=3)
    art.path("M11 14 Q22 17 35 14", stroke=RED, width=3.5)
    art.path("M13 10 L14 20", stroke=HAIR, width=2)
    return paper(art.finish()), 23, 16


def bare_arm(symbol, frame, size, pivot):
    """Match the sleeve joints when a cosmetic body has exposed skin."""
    upper = symbol == "arm_upper"
    art = Ink(*size)
    x, y = pivot
    if not upper and frame in (2, 6):
        art.path(f"M{x-3} {y-9} Q{x+11} {y-8} {x+3} {y+9} "
                 f"Q{x-6} {y+15} {x-31} {y+28} L{x-39} {y+19} "
                 f"Q{x-19} {y+2} {x-3} {y-9}", SKIN, width=2.7)
        art.path(f"M{x-33} {y+24} L{x-7} {y+8} L{x-32} {y+27} Z", "#d78e6a", None)
    else:
        length = (18 if frame == 4 else 35) if upper else (46 if frame in (1, 4) else 33)
        end = y + length
        art.path(f"M{x-6} {end} Q{x-10} {y+12} {x-9} {y-3} "
                 f"Q{x} {y-14} {x+9} {y-5} Q{x+12} {y+5} {x+6} {end}", SKIN, width=2.7)
        art.path(f"M{x-7} {y} Q{x-5} {y+14} {x-3} {end} L{x-5} {end} Z", "#d78e6a", None)
    return paper(art.finish())


def tail():
    """One swept silhouette with two ink rings and a dipped tip."""
    art = Ink(340, 340)
    art.path("M179 173 Q150 170 141 146 C131 120 163 101 148 78 C140 61 115 65 118 87 L126 97 L113 96 L116 101 Q84 91 97 59 C115 23 170 36 178 71 Q183 90 168 113 L178 108 L164 129 Q151 150 181 161 Z",
             HAIR, width=4.7)
    art.path("M99 88 Q91 51 132 46 Q158 43 171 66 Q138 40 116 63 L113 56 Q102 66 99 88 Z",
             WARM, None)
    art.path("M161 54 Q179 69 166 101 L172 97 L155 124 Q150 146 164 158 Q137 145 151 113 Q171 81 161 54 Z",
             DEEP, None)
    art.path("M95 68 Q100 45 122 41 L118 52 L130 48 L124 61 L138 61 Q114 62 118 87 L126 97 L112 96 L115 100 Q92 91 95 68 Z",
             CREAM, width=3)
    art.hatch(105, 63, 4, 3, -4, 11, SHADE)
    art.path("M152 88 Q171 78 177 88 L172 99 Q157 93 150 100 Z", INK, None)
    art.path("M144 112 Q153 106 168 114 L161 124 Q149 116 142 124 Z", INK, None)
    art.hatch(148, 133, 3, 3, 1, 10)
    return paper(art.finish()).rotate(8, resample=Image.Resampling.BICUBIC)
