"""Build Yuna's flight animation tracks. DST supplies the equipped bird's sprites."""
import math
from pathlib import Path
import zipfile

from dst_compiler import make_element, serialize_anim_bin

OUTPUT = Path(__file__).resolve().parents[1] / "yuna_nekomimi" / "anim" / "yuna_bird_flight.zip"

# Wing drawing, angle, vertical stretch. A fast downstroke and a folded recovery.
STROKE = [
    (4, 49, 1.10), (4, 38, 1.03), (4, 15, .90),
    (1, 3, .91), (5, -12, .96), (2, 12, .92),
    (2, 5, .98), (3, 8, .95), (3, 23, .83),
    (5, 5, .78), (1, 8, .82), (4, 31, 1.00),
]


def flight_frame(index, scale, hover):
    phase = math.tau * index / len(STROKE)
    pitch = (-19 if hover else -7) + 2 * math.sin(phase)
    angle = math.radians(pitch)
    cosine, sine = math.cos(angle), math.sin(angle)
    lift = -143 + 5 * math.sin(phase - .8)
    parts = []

    def place(symbol, frame, x, y, rotation, depth, sx=1, sy=1):
        # Rotate the whole skeleton around its centre, keeping the eye and beak
        # anchored to the skull through the wingbeat.
        tx = (x * cosine - y * sine) * scale
        ty = (lift + x * sine + y * cosine) * scale
        parts.append(make_element(symbol, frame, tx, ty, rotation + pitch,
                                  sx * scale, sy * scale, depth))

    wing, rotation, stretch = STROKE[index]
    place("crow_eye", 0, 59, -5, 0, -5)
    place("crow_wing", wing, 11, -7, rotation, -4, 1, stretch)
    place("crow_body", 2, -61, -4, 90, -3)
    place("crow_beak", 0, 68, 1, 1, -2)
    fan = 4 * math.sin(phase + .6)
    for feather, spread in enumerate((-9, 0, 8)):
        place("tail_feather", feather, -50, -7, spread + fan, -1 + feather * .5)
    for depth, x in enumerate((-32, -22)):
        place("crow_leg", 0, x, 14, 53, 1 + depth)
        place("crow_leg", 3, x - 15, 25, -4, 1.5 + depth)
    place("crow_wing", wing, -3, -11, rotation + 14, 4, .9, stretch * .9)
    return {"bbox": (0, -143 * scale, 360 * scale, 420 * scale), "elements": parts}


def build():
    clips = []
    for bank, scale in (("crow", 1), ("puffin", 1.32)):
        for mode, fps in (("cruise", 30), ("hover", 26)):
            clips.append({
                "name": "yuna_flight_" + mode,
                "bank": bank,
                "fps": fps,
                "frames": [flight_frame(i, scale, mode == "hover") for i in range(len(STROKE))],
            })
    with zipfile.ZipFile(OUTPUT, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("anim.bin", serialize_anim_bin(clips))


if __name__ == "__main__":
    build()
