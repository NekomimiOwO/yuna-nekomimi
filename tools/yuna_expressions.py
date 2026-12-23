"""Yuna's mouth and expression layers, keyed to the native Wilson animation bank."""

from yuna_ink import INK, Ink


SIDE = {4, 5, 6, 7, 40, 41, 44, 45}

# Extra translation of the native face anchor, in head-local pixels (Y down).
# Some frames serve several actions. Frame 10 splits the difference between
# speaking and eating. The XL snarl (25) sits much higher in the original rig.
_DRIFT = {
    1: (0, 2),
    3: (0, 2),
    8: (-3, 1),
    9: (0, 6),
    10: (-2, 10),
    17: (0, 2),
    20: (0, 5),
    23: (-7, 4),
    24: (0, -2),
    25: (1, -34),
    26: (1, -9),
    27: (0, 5),
    30: (0, 6),
}

# The hand-inked silhouettes taper at the lip corners. The teeth, tongue
# and tear highlights are separate fills so they stay legible at game size.
MOUTH = "#702937"
TONGUE = "#ec7e7a"
ROSE = "#ffadaa"
IVORY = "#fff3d4"
TEAR = "#8cdcec"
TEAR_INK = "#355369"

_ART = {
    # Rest and the three beats of the blink / paw strike.
    0: (
        (INK, "M 33 40 C 35 41 34 47 39 47 Q 43 47 44 42 Q 45 40 46 42 "
              "Q 48 47 51 47 C 55 47 56 43 57 40 C 60 48 52 55 45 47 "
              "C 39 54 31 49 33 40 Z"),
    ),
    1: (
        (INK, "M 33 41 C 35 46 40 48 44 43 Q 45 41 47 43 C 50 47 54 45 57 41 "
              "Q 57 46 55 47 L 52 52 L 49 48 Q 47 48 45 46 C 40 51 32 48 33 41 Z"),
        (IVORY, "M 51 47 L 52 49 L 53 47 Z"),
    ),
    2: (
        (INK, "M 32 49 Q 31 44 37 42 L 43 40 L 48 42 Q 58 38 58 49 "
              "Q 54 53 46 49 L 41 48 Q 36 51 32 49 Z"),
        (IVORY, "M 35 47 L 38 44 L 43 43 L 45 45 L 48 44 Q 54 42 55 47 "
                "L 51 47 L 50 45 L 49 47 L 41 45 Z"),
    ),
    3: (
        (INK, "M 32 40 Q 38 47 44 41 Q 46 40 47 42 Q 51 46 56 40 "
              "Q 56 46 50 47 C 47 56 40 52 39 47 Q 33 47 32 40 Z"),
        (TONGUE, "M 41 46 L 45 44 L 48 46 Q 45 53 41 46 Z"),
    ),
    # The spriter profile looks right. DST mirrors the pose for the other side.
    4: (
        (INK, "M 37 41 C 40 46 44 49 49 42 Q 51 46 53 43 Q 53 49 49 46 "
              "C 44 52 37 48 37 41 Z"),
    ),
    5: (
        (INK, "M 38 43 Q 42 47 48 42 L 52 42 L 50 49 L 47 46 Q 39 50 38 43 Z"),
        (IVORY, "M 48 45 L 50 44 L 50 47 Z"),
    ),
    6: (
        (INK, "M 37 48 Q 39 41 48 41 L 52 44 Q 54 50 47 48 L 43 46 Z"),
        (IVORY, "M 41 45 Q 46 41 50 45 L 48 46 L 46 45 L 45 46 Z"),
    ),
    7: (
        (INK, "M 37 41 Q 44 46 49 41 L 53 44 L 50 45 Q 48 53 42 48 Z"),
        (TONGUE, "M 42 45 Q 45 44 48 45 Q 46 50 42 45 Z"),
    ),
    # A full mouth, talking and the open vowel used for hunger and attacks.
    8: (
        (INK, "M 35 40 Q 31 48 40 47 L 44 45 L 49 46 Q 56 47 55 40 "
              "C 62 46 54 52 45 48 Q 34 53 32 46 Q 31 42 35 40 Z"),
        (INK, "M 39 42 Q 42 38 47 41 Q 49 43 52 41 Q 50 45 45 43 Z"),
    ),
    9: (
        (INK, "M 36 41 Q 40 44 45 39 Q 49 42 54 40 Q 53 51 46 52 Q 39 52 36 41 Z"),
        (MOUTH, "M 40 44 L 45 42 L 50 44 Q 45 56 40 44 Z"),
        (TONGUE, "M 41 48 Q 45 44 49 47 Q 46 52 41 48 Z"),
        (IVORY, "M 47 43 L 51 43 L 49 46 Z"),
    ),
    10: (
        (INK, "M 32 40 Q 39 43 45 36 Q 51 42 58 39 C 55 45 54 54 46 54 "
              "Q 36 55 32 40 Z"),
        (MOUTH, "M 36 43 Q 42 43 45 40 Q 50 43 54 42 Q 46 61 36 43 Z"),
        (TONGUE, "M 39 48 Q 44 44 52 47 Q 46 55 39 48 Z"),
        (ROSE, "M 40 48 Q 44 45 47 47 L 43 49 Z"),
        (IVORY, "M 36 43 L 40 43 L 39 46 Z"),
        (IVORY, "M 49 42 L 54 42 L 51 46 Z"),
    ),
    # Meditation, surprise, out-of-body stillness and a jolt of electricity.
    11: (
        (INK, "M 33 41 C 39 47 49 49 57 40 C 54 51 39 54 33 41 Z"),
    ),
    12: (
        (INK, "M 37 45 C 36 34 51 32 53 44 C 55 57 37 59 37 45 Z"),
        (MOUTH, "M 40 44 C 39 37 50 36 50 44 C 51 54 40 55 40 44 Z"),
        (TONGUE, "M 41 49 Q 44 46 49 48 Q 46 55 41 49 Z"),
        (TEAR_INK, "M 65 30 Q 75 42 66 43 Q 58 43 65 30 Z"),
        (TEAR, "M 65 34 Q 71 41 66 41 Q 62 41 65 34 Z"),
    ),
    13: (
        (INK, "M 34 48 Q 39 41 43 43 Q 47 46 52 43 L 56 43 Q 51 49 44 47 "
              "Q 39 45 34 48 Z"),
    ),
    14: (
        (INK, "M 31 38 L 40 42 L 45 36 L 50 42 L 59 38 L 55 51 L 49 49 "
              "L 45 54 L 41 49 L 35 51 Z"),
        (IVORY, "M 35 43 L 41 45 L 45 41 L 49 45 L 55 43 L 53 47 L 49 46 "
                "L 45 50 L 41 46 L 37 47 Z"),
    ),
    # Joy, a trembling pout, a sleepy purr and a blown kiss.
    15: (
        (INK, "M 29 36 Q 38 41 45 35 C 50 41 56 38 61 35 "
              "C 58 49 52 55 44 55 Q 33 54 29 36 Z"),
        (MOUTH, "M 34 41 L 40 41 L 45 39 L 50 41 L 56 41 Q 46 63 34 41 Z"),
        (IVORY, "M 34 40 L 40 41 L 37 45 Z"),
        (IVORY, "M 50 41 L 56 40 L 53 45 Z"),
        (TONGUE, "M 37 47 Q 42 42 46 45 Q 51 43 53 47 Q 45 56 37 47 Z"),
        (ROSE, "M 38 47 Q 41 44 45 46 Q 43 48 38 47 Z"),
    ),
    16: (
        (INK, "M 32 50 Q 34 37 45 42 Q 56 38 58 50 C 55 46 51 44 45 46 "
              "Q 38 43 32 50 Z"),
        (TEAR_INK, "M 23 32 Q 31 44 23 45 Q 15 44 23 32 Z"),
        (TEAR, "M 23 36 Q 28 43 23 43 Q 19 42 23 36 Z"),
        (IVORY, "M 21 41 L 23 38 L 23 41 Z"),
    ),
    17: (
        (INK, "M 36 43 Q 39 46 43 43 Q 45 40 47 43 Q 50 46 54 42 "
              "Q 53 50 45 46 Q 38 51 36 43 Z"),
        (INK, "M 42 48 L 48 48 Q 45 51 42 48 Z"),
    ),
    18: (
        (INK, "M 38 40 Q 52 36 48 44 Q 54 51 38 51 L 45 47 L 41 45 L 46 42 Z"),
        (MOUTH, "M 54 41 C 49 35 56 32 58 35 C 61 28 68 32 64 39 L 58 45 Z"),
        (TONGUE, "M 54 38 Q 54 35 58 38 Q 63 31 63 36 L 58 42 Z"),
    ),
    19: (
        (INK, "M 32 44 Q 42 48 47 42 L 49 40 Q 50 45 57 40 Q 56 46 51 47 "
              "L 49 51 L 46 47 Q 36 52 32 44 Z"),
        (IVORY, "M 47 46 L 50 46 L 49 49 Z"),
    ),
    # Drowsiness, anger, sadness, yawning, tears and the special angry emote.
    20: (
        (INK, "M 34 42 Q 39 46 44 42 Q 46 39 48 42 Q 52 45 55 42 Q 53 48 49 47 "
              "C 49 55 41 52 40 47 Q 36 47 34 42 Z"),
        (TONGUE, "M 42 46 Q 45 43 47 45 C 47 51 43 51 42 46 Z"),
        (TEAR_INK, "M 40 49 Q 44 57 39 56 Q 35 56 40 49 Z"),
        (TEAR, "M 40 52 L 41 55 L 38 55 Z"),
    ),
    21: (
        (INK, "M 30 48 Q 32 39 39 41 Q 43 42 45 38 Q 50 42 53 41 Q 59 41 60 48 "
              "L 56 46 L 52 53 L 48 46 L 45 44 L 41 46 L 37 52 L 34 46 Z"),
        (IVORY, "M 35 44 L 40 44 L 37 48 Z"),
        (IVORY, "M 50 44 L 55 44 L 52 49 Z"),
    ),
    22: (
        (INK, "M 32 50 Q 33 42 37 43 Q 42 45 43 41 Q 47 37 51 43 Q 56 43 58 50 "
              "L 51 46 Q 46 48 44 45 Q 40 48 38 46 Z"),
        (TEAR_INK, "M 63 37 C 60 41 59 47 63 47 Q 71 47 63 37 Z"),
        (TEAR, "M 63 40 Q 67 46 63 45 Q 61 45 63 40 Z"),
    ),
    23: (
        (INK, "M 35 43 C 35 35 41 38 45 35 C 49 37 55 35 55 43 C 56 59 35 59 35 43 Z"),
        (MOUTH, "M 38 43 Q 45 35 52 42 Q 51 54 45 52 Q 38 51 38 43 Z"),
        (TONGUE, "M 39 48 Q 44 44 51 48 Q 45 57 39 48 Z"),
        (IVORY, "M 38 42 L 42 40 L 41 45 Z"),
    ),
    24: (
        (INK, "M 31 52 Q 33 37 44 38 C 53 35 59 45 59 52 Q 53 48 46 51 "
              "Q 39 48 31 52 Z"),
        (MOUTH, "M 35 48 Q 41 34 53 44 L 55 48 Z"),
        (TONGUE, "M 37 47 Q 40 43 45 45 Q 50 43 53 47 L 45 48 Z"),
        (TEAR_INK, "M 24 31 C 31 42 28 51 22 49 Q 15 47 24 31 Z"),
        (TEAR, "M 24 35 C 29 47 23 50 21 46 Z"),
        (IVORY, "M 22 45 L 24 40 L 24 45 Z"),
        (TEAR_INK, "M 65 34 Q 77 48 67 50 Q 60 50 65 34 Z"),
        (TEAR, "M 66 38 Q 73 47 67 48 Q 63 47 66 38 Z"),
    ),
    25: (
        (INK, "M 29 39 L 34 40 L 42 35 L 49 40 L 60 37 Q 58 55 47 55 Q 34 54 29 39 Z"),
        (MOUTH, "M 34 43 L 42 40 L 48 44 L 56 41 Q 49 62 34 43 Z"),
        (IVORY, "M 34 42 L 41 39 L 38 48 Z"),
        (IVORY, "M 48 43 L 56 40 L 52 48 Z"),
        (TONGUE, "M 40 49 Q 46 45 51 50 Q 45 54 40 49 Z"),
    ),
    # Spitting, panting, curiosity, a sniffle and a skeptical grimace.
    26: (
        (INK, "M 32 48 Q 39 38 47 41 Q 53 36 57 39 L 54 45 C 64 53 51 55 46 47 "
              "Q 41 44 32 48 Z"),
        (TONGUE, "M 47 44 L 52 43 C 60 50 55 54 47 44 Z"),
        (ROSE, "M 51 44 L 55 48 L 51 46 Z"),
    ),
    27: (
        (INK, "M 31 38 Q 39 42 45 36 Q 54 42 59 38 Q 58 45 53 47 "
              "Q 51 56 44 55 Q 37 55 37 46 Q 33 45 31 38 Z"),
        (MOUTH, "M 36 42 L 45 39 L 54 42 Q 44 50 36 42 Z"),
        (TONGUE, "M 39 45 Q 45 42 51 45 C 51 54 40 56 39 45 Z"),
        (MOUTH, "M 44 44 L 46 44 L 45 49 Z"),
        (ROSE, "M 41 49 L 44 51 Q 41 52 41 49 Z"),
    ),
    28: (
        (INK, "M 36 41 Q 42 45 45 41 Q 48 44 53 40 Q 53 46 49 46 Q 44 54 41 47 Z"),
        (TONGUE, "M 43 46 L 47 45 Q 45 50 43 46 Z"),
    ),
    29: (
        (INK, "M 33 49 L 38 43 L 43 44 Q 48 37 54 44 L 57 49 Q 49 44 46 47 "
              "L 44 48 L 39 46 Z"),
        (INK, "M 38 50 Q 41 48 43 50 L 47 52 Z"),
        (TEAR_INK, "M 27 43 C 36 54 31 58 27 57 Q 21 56 27 43 Z"),
        (TEAR, "M 27 47 Q 33 55 28 55 Q 24 55 27 47 Z"),
    ),
    30: (
        (INK, "M 32 48 C 38 42 46 47 51 42 Q 54 38 56 40 C 55 51 42 46 32 48 Z"),
        (INK, "M 46 50 L 52 48 Q 53 51 46 50 Z"),
    ),
    31: (
        (INK, "M 39 45 C 41 39 49 39 51 45 Q 49 49 45 49 Q 40 49 39 45 Z"),
        (TONGUE, "M 42 46 Q 45 43 48 46 Q 45 48 42 46 Z"),
    ),
    32: (
        (INK, "M 33 41 Q 38 44 41 39 Q 46 34 51 40 L 57 41 L 53 46 "
              "C 51 56 37 54 37 47 Z"),
        (MOUTH, "M 39 44 Q 44 37 51 43 Q 45 56 39 44 Z"),
        (IVORY, "M 40 43 L 44 41 L 42 46 Z"),
        (TONGUE, "M 42 48 Q 46 44 49 47 Q 45 52 42 48 Z"),
    ),
    # Extra profile syllables used by drinks and short spoken lines.
    40: (
        (INK, "M 38 41 Q 44 44 49 40 L 52 41 Q 52 48 48 50 Q 43 51 38 41 Z"),
        (TONGUE, "M 43 45 L 50 44 Q 48 51 43 45 Z"),
    ),
    41: (
        (INK, "M 37 41 L 45 41 L 49 38 L 53 40 Q 51 46 52 49 Q 46 57 37 41 Z"),
        (MOUTH, "M 41 44 L 50 42 Q 51 53 41 44 Z"),
        (IVORY, "M 46 43 L 50 41 L 49 45 Z"),
        (TONGUE, "M 44 47 Q 48 45 50 47 Q 49 51 44 47 Z"),
    ),
}

# Preserve the original windup and snarl for the custom claw gesture.
_CLAW = {42: 1, 43: 2, 44: 5, 45: 6}
FACE_OFFSETS = {index: _DRIFT.get(index, (0, 0)) for index in _ART}
FACE_OFFSETS.update({index: _DRIFT.get(source, (0, 0)) for index, source in _CLAW.items()})


def expression(index):
    """Render a mouth, returning the image and its top-left-based pixel pivot."""
    face = Ink(90, 90)
    # The native idle uses one- and two-frame blinks. Keep the mouth closed
    # across those frames, including the equivalent side-facing blink.
    pose = {1: 0, 2: 0, 3: 0, 5: 4, 6: 4}.get(index, index)
    for color, contour in _ART[_CLAW.get(pose, pose)]:
        face.path(contour, fill=color, stroke=None)

    # The native anchor is (5.45, -63.2) from the front and (43.85, -63.2)
    # from the side. The mouth belongs at (2, -25) and (53, -26), respectively.
    dx, dy = FACE_OFFSETS[pose]
    if index in SIDE:
        return face.finish(), 45 + 43.85 - 53 + dx, 45 - 63.2 + 26 + dy
    return face.finish(), 45 + 5.45 - 2 + dx, 45 - 63.2 + 25 + dy
