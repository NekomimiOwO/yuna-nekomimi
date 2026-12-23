"""Human hands, bare feet and bare legs in the local frames of Yuna's player rig."""

import math

from PIL import Image

from yuna_head import SKIN, HAIR, DEEP
from yuna_ink import INK, SCALE, Ink, paper


# Each pose maps the wrist to the same point as its matching sleeve. Positive
# rotation turns the fingers to the right. The last flag opens the palm.
HAND_POSES = (
    (0, 1.00, 1.00, False),   # relaxed
    (7, 1.17, 1.08, False),   # holding an item
    (-7, 0.94, 0.92, False),
    (-4, 1.00, 0.95, False),
    (7, 1.19, 1.18, True),    # contact, down-facing feral stride
    (-8, 1.02, 0.94, False),  # up-facing stride
    (-28, 1.12, 1.38, True),
    (27, 1.09, 1.30, False),
    (32, 1.06, 1.36, False),
    (12, 1.05, 1.02, True),    # hands shown in the wardrobe
    (1, 1.00, 1.04, True),
    (0, 1.00, 1.02, True),
    (7, 1.16, 1.10, True),
    (-2, 1.38, 1.48, True),
    (7, 1.18, 1.17, False),
    (3, 1.78, 2.20, True),
    (32, 1.04, 1.36, True),
    (-2, 1.38, 1.48, False),
    (-18, 1.34, 1.15, True),
    (65, 1.27, 1.19, True),
)


def _place(art, size, joint, origin, angle, sx, sy):
    """Rotate the ink around its joint before antialiasing the finished cutout."""
    a = math.radians(angle)
    c, s = math.cos(a), math.sin(a)
    px, py = joint
    ox, oy = origin
    inverse = (c / sx, -s / sx, SCALE * (ox - (c * px - s * py) / sx),
               s / sy, c / sy, SCALE * (oy - (s * px + c * py) / sy))
    canvas = art.canvas.transform((size[0] * SCALE, size[1] * SCALE),
                                  Image.Transform.AFFINE, inverse, Image.Resampling.BICUBIC)
    return canvas.resize(size, Image.Resampling.LANCZOS)


SHADOW = "#d78e6a"
CREASE = "#995648"


def _relaxed(art):
    # Thumb to the inside, fingertips at four different heights.
    art.path("M34 22 L46 22 Q46 28 50 32 L55 39 Q55 44 51 42 L47 37 "
             "L48 49 Q47 53 44 51 L42 42 L42 54 Q40 57 37 54 L36 42 "
             "L35 51 Q33 55 30 52 L30 40 L28 47 Q26 51 23 47 L26 35 "
             "Q27 32 32 29 Z", SKIN, width=2.65)
    art.path("M33 25 L46 25 L47 30 Q38 27 30 35 L27 41 L28 34 Z", SHADOW, None)
    art.path("M48 34 L46 41 L45 36 Z", CREASE, None)


def _open(art, wardrobe=False):
    # The displayed hands swing independently of the forearm. Leave an open
    # wrist under the forearm cuff so it follows the sleeve across the gesture.
    wrist = 10 if wardrobe else 21
    outline = (f"M46 {wrist} L48 29 Q51 33 57 35 C61 38 57 41 54 40 "
               "L48 37 L52 50 Q51 54 48 52 L43 42 L43 55 Q41 58 38 55 L37 43 "
               "L34 54 Q32 56 29 53 L31 41 L25 48 Q21 49 21 45 L27 35 Q29 31 32 29 "
               f"L34 {wrist}")
    art.path(outline + ("" if wardrobe else " Z"), SKIN, width=2.5)
    art.path("M33 25 L46 25 L48 31 Q43 29 38 30 L35 32 L34 29 L29 36 Z", SHADOW, None)
    art.path("M49 35 Q43 34 42 30", stroke=CREASE, width=1.5)
    art.path("M32 38 Q35 36 40 38", stroke=CREASE, width=1.3)


def _profile(art):
    art.path("M34 21 L46 21 L45 28 Q52 33 52 39 L50 46 Q48 49 46 46 L46 40 "
             "L44 49 L40 54 Q37 55 36 52 Q32 54 31 50 L28 48 Q26 39 31 32 Z",
             SKIN, width=2.6)
    art.path("M34 24 L45 24 L46 30 L38 28 Q32 37 30 47 L29 40 Z", SHADOW, None)
    art.path("M36 52 L39 46 L40 40", stroke=INK, width=1.8)
    art.path("M31 50 L34 44 L35 40", stroke=INK, width=1.7)
    art.path("M46 41 L43 35", stroke=CREASE, width=1.4)


def _grip(art):
    art.path("M33 22 L46 22 L47 29 Q54 30 54 37 L53 44 Q52 49 46 48 "
             "Q42 52 38 49 Q32 50 30 46 Q25 45 26 39 L28 33 Z", SKIN, width=2.8)
    art.path("M34 24 L46 25 L47 30 Q39 28 34 32 L28 38 L29 33 Z", SHADOW, None)
    art.path("M46 29 Q55 30 54 37 Q53 41 48 38 L44 35 L38 38 Q33 37 36 33 L41 30",
             SKIN, width=2.2)
    for x,y in ((31,46),(38,49),(46,48)):
        art.path(f"M{x} {y} L{x+1} {y-7}", stroke=INK, width=1.8)


def _hand(idx, size, pivot):
    angle, sx, sy, palm = HAND_POSES[idx]
    art = Ink(80, 80)
    if idx == 1:
        _grip(art)
    elif idx in (2, 3):
        _profile(art)
    elif palm:
        _open(art, wardrobe=idx in (9, 10))
    else:
        _relaxed(art)
    return _place(art, size, pivot, (40, 22), angle, sx*.96, sy*.92)


# The heel can be behind or in front of the toes, depending on the view.
# Ground contact is relative to the animated ankle, not the middle of the PNG.
FOOT_POSES = (
    (0, 1.00, 1.00),
    (-2, -1.00, 1.04),
    (-3, -1.02, 1.03),
    (0, 1.00, 1.00),
    (26, 1.00, 1.00),
    (26, -1.08, 0.94),
    (0, 1.06, 0.94),
    (32, -1.07, 0.96),
)


def _stride(idx, size):
    """Compact feet for the foreshortened, rotated steps of the wild sprint."""
    art = Ink(*size)
    # The run stretches the local X axis up to 2.5x. Keep the toe turned
    # along Y and wrap the heel around the end of the animated shin.
    outlines = {
        8: "M31 36 Q34 32 38 35 L38 44 Q42 48 42 54 Q41 59 38 56 L33 50 Z",
        9: "M22 32 Q28 30 28 35 L27 41 L22 52 Q18 54 18 49 L21 43 Z",
        10: "M23 39 L30 40 Q34 49 32 55 L30 57 Q26 58 25 52 L21 47 Z",
        11: "M35 39 Q40 37 45 42 L47 51 Q46 55 42 53 L37 50 Q30 51 32 45 Z",
    }
    art.path(outlines[idx], SKIN, width=1.9)
    return art.finish()


def _foot(idx, size, pivot):
    """Keep the open ankle at its joint and simplify the bare foot below it."""
    if idx >= 8:
        return _stride(idx, size)
    art = Ink(80, 68)
    angle, sx, sy = FOOT_POSES[idx]
    if idx in (3, 6):
        # Heel, seen from behind.
        art.path("M49 10 L49 22 Q51 31 43 32 Q31 32 32 26 L36 20 L36 10",
                 SKIN, width=2.8)
        origin = (47, 14)
    elif idx == 0:
        art.path("M47 14 L46 26 Q49 36 42 36 Q29 37 28 33 Q27 30 32 27 "
                 "Q35 25 34 14", SKIN, width=2.8)
        art.path("M40 35 Q39 33 40 31", stroke=INK, width=1.7)
        origin = (46, 18)
    else:
        # One unbroken line for the heel, arch and toes in profile.
        art.path("M49 10 L49 21 Q52 32 45 32 Q39 31 34 32 Q21 36 21 31 "
                 "Q20 28 27 24 Q33 20 37 10", SKIN, width=2.8)
        origin = (60, 13) if idx == 4 else (43, 14) if idx == 2 else (38, 14)
    return _place(art, size, pivot, origin, angle, sx, sy)


def _leg(idx, size, pivot):
    art = Ink(*size)
    if idx in (4, 6, 7):
        # Foreshortened and bent knees in the side-running and crouching poses.
        bends = {
            4: ("M36 13 Q44 11 49 17 Q47 31 40 44 Q32 49 11 45 L12 33 L30 32 Z",
                "M39 15 L44 17 Q39 36 34 39 L30 38 L18 40 L16 35 L32 34 Z"),
            6: ("M41 10 Q47 12 49 21 Q36 26 29 32 Q37 37 46 39 L40 51 "
                "Q22 47 12 36 Q11 25 41 10 Z",
                "M42 14 L44 19 Q29 25 23 33 L36 42 L30 41 Q20 39 17 33 Q22 24 42 14 Z"),
            7: ("M33 10 L44 18 Q34 28 32 33 L39 28 L46 38 Q26 52 16 47 "
                "Q10 41 33 10 Z",
                "M34 15 L39 19 Q26 35 24 40 L37 34 L29 41 L19 43 Q19 36 34 15 Z"),
        }
        outline, shade = bends[idx]
        art.path(outline, SKIN, width=2.8)
        art.path(shade, "#eeb592", None)
        art.hatch(26, 36, 2, 2.6, -2, 4, CREASE)
    else:
        x, y = pivot
        ankle = (27, 28, 29, 30, 0, 29, 0, 0, 26, 27, 30)[idx]
        # A little more overlap beneath the instep at full extension.
        end = 66 if idx == 1 else 64 if idx in (3, 10) else 62
        knee = 42 if idx == 8 else (x + ankle) / 2
        art.path(f"M{x-7} {y-4} Q{knee-8} 36 {ankle-6} {end-2} "
                 f"Q{ankle} {end+1} {ankle+6} {end-2} "
                 f"Q{knee+8} 37 {x+7} {y-4} Z", SKIN, width=2.8)
        # Keep the warm shadow close to the hem and the inside of the knee.
        # The knee is a Bezier control, so the middle of the actual leg is
        # halfway *towards* that control from the hip-to-ankle midpoint.
        mid = (x + 2*knee + ankle) / 4
        art.path(f"M{x-5} {y-2} L{x+5} {y-2} Q{(x+knee)/2+5} {(y+33)/2} {mid+4} 31 "
                 f"Q{mid} 28 {mid-3} 36 Q{(ankle+knee)/2-4} 44 {ankle-1} {end-9} "
                 f"Q{knee-4} 34 {x-5} {y-2} Z", "#eeb592", None)
        art.path(f"M{mid-3} 33 L{mid} 35 L{mid-3} 35 Z", CREASE, None)
    return art.finish()


def limb(symbol, idx, size, pivot):
    """Draw a full-size RGBA sprite retaining the provided Spriter joint."""
    draw = {"hand": _hand, "foot": _foot, "leg": _leg}[symbol]
    return paper(draw(idx, size, pivot))
