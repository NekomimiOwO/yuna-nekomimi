"""Yuna's four-point stance. Coordinates are in her Spriter rig, at 30 Hz."""

from math import atan2, cos, hypot, pi, sin, sqrt, tau

from yuna_hood import FACING, key
from yuna_feral_outfit import cloth_frame


# One bound at 30 Hz. The shoulders catch the landing on frames 4 and 5,
# the hips swing underneath, then the feet take the weight on 10 and 11.
# Each row is hip X/Y, neck X/Y and head pitch, in rig pixels and radians.
BOUND = (
    (-22, -49, 51, -99, -.075),
    (-37, -55, 46, -94, -.025),
    (-47, -59, 41, -80,  .055),
    (-49, -64, 41, -64,  .135),
    (-43, -68, 44, -53,  .190),
    (-31, -69, 50, -49,  .200),
    (-17, -64, 55, -56,  .135),
    ( -3, -53, 54, -70,  .040),
    (  7, -42, 49, -86, -.045),
    (  9, -36, 43, -100, -.095),
    (  5, -37, 39, -106, -.125),
    ( -6, -42, 45, -106, -.115),
)

# The wrists sweep back past the chest during contact. The ankle X values
# are relative to the moving pelvis so the trailing leg can fold underneath.
WRIST = (
    (85, -64, -1.29), (100, -50, -1.39), (101, -38, -1.40), (91, -25, -1.18),
    (67, -14, -.92), (41, -16, -.64), (17, -18, -.32), (-1, -23, -.08),
    (2, -37, .15), (18, -54, .04), (39, -68, -.45), (63, -71, -.97),
)
ANKLE = (
    (-27, -18, .18), (-33, -31, .48), (-38, -46, .81), (-38, -56, 1.10),
    (-32, -58, 1.22), (-22, -48, 1.04), (-10, -35, .70), (4, -25, .32),
    (19, -23, .02), (29, -21, -.18), (23, -14, -.10), (8, -14, 0),
)


# End-on views need different ground lines for the two pairs of limbs.
# Follow the six-facing run's transfer of weight, timed to the same contacts
# as the side view. Each row is pelvis x/y, neck x/y and roll of the head.
TOWARD = (
    ( -9, -55,  3, -104,  .065), (-12, -61,  0, -96,  .035),
    (-10, -67, -4,  -80, -.010), ( -5, -70, -7, -61, -.045),
    (  2, -68, -9,  -43, -.075), (  9, -61, -7, -35, -.060),
    ( 13, -50, -4,  -39, -.025), ( 12, -40,  0, -50,  .020),
    (  8, -34,  5,  -65,  .045), (  2, -33,  8, -81,  .075),
    ( -3, -38,  8,  -95,  .085), ( -6, -46,  6, -103,  .080),
)
AWAY = (
    (  7, -26, -5,  -85, -.055), (  1, -23, -6, -76, -.040),
    ( -6, -28, -5,  -68,  .000), (-12, -38, -3, -65,  .035),
    (-14, -48,  0,  -69,  .060), (-11, -55,  4, -76,  .065),
    ( -4, -59,  7,  -87,  .035), (  4, -57,  8, -99, -.005),
    ( 10, -49,  7, -106, -.035), ( 13, -41,  4, -104, -.070),
    ( 14, -35,  1,  -98, -.085), ( 11, -30, -2, -92, -.075),
)

# Lateral distance, projected height and rotation for one hand or foot.
# On the ground the hand sweeps straight back under the shoulder, then
# folds in for recovery. The heel lifts well clear of the ground on push-off.
PALM_TOWARD = (
    (31,-64, .45), (27,-48, .33), (26,-27, .11), (28, -8,-.06),
    (30,  3,-.15), (30, -5,-.15), (30,-13,-.15), (33,-23,-.20),
    (40,-37,-.20), (47,-50, .06), (45,-61, .34), (38,-68, .54),
)
PALM_AWAY = (
    (37,-67, .44), (34,-79, .35), (32,-80, .18), (34,-69, .05),
    (39,-59,-.06), (39,-51,-.09), (39,-43,-.11), (40,-35,-.17),
    (45,-30,-.22), (51,-31,-.17), (52,-40, .06), (46,-53, .32),
)
HEEL_TOWARD = (
    (16,-26, .13), (16,-42, .22), (18,-55, .28), (20,-62, .31),
    (23,-65, .30), (25,-64, .26), (29,-55, .14), (32,-45, .05),
    (31,-38,-.15), (23,-23,-.17), (16,-10,-.04), (16,-18, .03),
)
HEEL_AWAY = (
    (18,  8,-.07), (19, 12, .04), (27, -8,-.17), (35,-29,-.34),
    (39,-46,-.38), (36,-55,-.29), (29,-56,-.18), (22,-54,-.12),
    (19,-45,-.04), (18,-29,-.15), (18, -8,-.16), (18,  0,-.13),
)


def mix(a, b, weight):
    return a + (b - a) * weight


def pose(view, action, tick):
    side, back = view == 1, view == 2
    run = action == "run"
    front_run = run and not side and not back
    phase = tau * tick / len(BOUND)
    # Push off the palms before the hips follow. The tail settles last.
    stand = arms = flick = dip = breath = 0
    transition = action == "rise"
    if transition:
        t = tick
        stand = key(t, [(0, 0), (2, -.055), (7, .92), (9, 1.03), (11, 1)])
        arms = key(t, [(0, 0), (3, 0), (7, .95), (9, 1.08), (11, 1)])
        flick = key(t, [(0, 0), (3, .18), (7, .43), (10, -.06), (11, 0)])
    elif action == "land":
        dip = key(tick, [(0, -4), (2, 7), (5, 0)])
        flick = key(tick, [(0, .08), (3, -.13), (5, 0)])
    elif run:
        # The tail trails behind the pelvis and curls up as the back rounds.
        flick = -.34 - .43*cos(phase - .6) + .09*sin(2*phase)
    else:
        cycle = tau * tick / 54
        breath = sin(cycle)
        dip = 4.5 * breath
        flick = .22 * sin(cycle - .35) + .07 * sin(2*cycle + .4)

    parts = []

    def put(symbol, frame, x, y, depth, angle=0, sx=1, sy=1, layer=None):
        c, s = cos(angle), sin(angle)
        parts.append(dict(symbol=symbol, layer=layer or symbol, frame=frame, z=depth,
                          matrix=(c*sx, s*sx, -s*sy, c*sy, x, y)))

    # The hip and neck move on different arcs. Keep the face and hats rigid
    # in head space even while the hoodie rolls forward over the shoulders.
    sway = 3 * breath
    if run:
        if side:
            hx, hy, nx, ny, pitch = BOUND[tick]
            lean = atan2(nx-hx, hy-ny)
        else:
            hx, hy, nx, ny, pitch = (AWAY if back else TOWARD)[tick]
            lean = (.108 if back else .125) * sin(phase - .9)
            flick = .25 * sin(phase - 1.9)
    elif side:
        hx = mix(-36, 2, stand) - sway
        hy = -45 + .4 * dip
        lean = 1.2 * (1 - stand) + .045 * breath
        nx = mix(48, 13, stand) + sway
        ny = mix(-71, -121, stand) + dip
        pitch = .095 * (1 - stand) + dip * .011
    else:
        hx = -.5 * sway
        hy = mix(-37 if back else -49, -45, stand) + .45 * dip
        lean = .013 * sway
        nx = (-2 if back else 2) + sway
        ny = mix(-82 if back else -65, -121, stand) + dip
        pitch = -.013 * sway
    # Depth is tied to the stance, not stride speed. Ease the size difference
    # out as Yuna stands. Positive perspective brings the forelimbs forward.
    perspective = 0 if side else (stand - 1 if back else 1 - stand)
    head_scale = 1 + .032 * perspective
    arm_scale = 1 + .065 * perspective
    leg_scale = 1 - .06 * perspective
    body_width = 1 - .035 * perspective
    body_scale = 1 if side else mix(.80 if back else .77, 1, stand)
    if back and run:
        # Keep the collar under the hair as the head crests the bound.
        body_scale += .10 * max(0, (hy - ny - 35) / 27)
    # Costumes only have the native frame indices. Keep their layer on the
    # same hip joint as the bent hoodie, and let the wardrobe select one.
    if not side and stand < .95:
        put("yuna_feral_torso", cloth_frame(back, hy-ny), hx, hy, .8, lean, body_width, body_scale)
        put("torso", 3*view, hx, hy, .81, lean, body_width, body_scale, "yuna_feral_shirt")
    else:
        put("torso", 3*view, hx, hy, .8, lean, body_width, body_scale)
    for symbol, depth in (("torso_pelvis", .83),
                          ("SWAP_BODY", .42), ("SWAP_BODY_TALL", .4)):
        put(symbol, 3*view, hx, hy, depth, lean, body_width, body_scale)
    put("skirt", int(back), hx, hy, .62, lean, body_width, body_scale)
    if not back:
        put("SWAP_BODY", 9+view, hx, hy, 3.6, lean, body_width, body_scale)
        put("SWAP_BODY_TALL", 9+view, hx, hy, 3.7, lean, body_width, body_scale)
    # Carry the curl high and let it lag the stride, with its root at the hem.
    curl = mix(-.09 if side else -.52, -.59, stand) + flick
    put("tail", 0, hx + (2 if back else -8) - (0 if side or back else 9*(1-stand)),
        hy - 9*(1-stand),
        -.4 if back else 4, -curl if back else curl, -body_width if back else body_width, body_width)

    if back and stand < .95:
        put("yuna_tail_seam", 0, hx, hy, -.5, lean, body_width, body_scale, "yuna_feral_torso")

    # The back hair is baked into headbase. Let its tips fall over the
    # collar, below the tail and equipment, until the normal pose takes over.
    head_x, head_y, head_pitch = nx, ny, pitch
    if front_run:
        # Keep the bounce but soften its extremes where the collar opens.
        # The neck track still drives the shoulders, arms and hoodie.
        head_x = .40 * nx
        head_y = mix(-74, ny, .82) + 12
        head_pitch = .32 * (pitch - .005)
    head_depth = -2
    if back:
        head_depth = .56 if stand < .95 else 2
    for symbol, layer, z in (("headbase", "head", head_depth),
                             ("headbase_hat", "HEAD_HAT", head_depth-.1),
                             ("swap_hat", "HAT", -2.8)):
        put(symbol, view, head_x, head_y, z, head_pitch,
            -head_scale if back else head_scale, head_scale, layer)
    if not back:
        fx, fy = (44 if side else 5.5) * head_scale, -63 * head_scale
        put("face", 4 if side else 0, head_x + fx*cos(head_pitch) - fy*sin(head_pitch),
            head_y + fx*sin(head_pitch) + fy*cos(head_pitch), -2.4, head_pitch,
            head_scale, head_scale, "yuna_mouth")

    for sign in (-1, 1):
        # Leading and trailing feet land one frame apart, half a stride after
        # the hands. Swing the heel behind the knee during the airborne phase.
        step = (tick - int(sign > 0)) % len(BOUND)
        foot = (1 if sign < 0 else 2) if side else (3 if back else 0)
        flip = 1 if side else -sign
        if side:
            hip = hx + 4*sign
            ankle = hip - 9*(1-stand)
            floor = -14 - 2*sign
            if transition:
                # Gather each foot under the rising body before it takes weight.
                gather = key(t, [(0, 0), (2+sign, 0), (6+sign, 1)])
                ankle = mix(-45 + 4*sign, 3*sign, gather)
                floor -= 8*sin(pi*gather)
            kick = 0
            if run:
                offset, height, kick = ANKLE[step]
                ankle = hip + offset
                floor = height - 2*sign
        else:
            hip = hx + sign * mix(14, 6, stand)
            ankle = hip + sign * (1-stand) * 5
            floor = mix(-13 if back else -20, -11, stand)
            kick = 0
            if run:
                # Lead with the opposite hind foot to clear the tucked arm.
                rear = (tick - int(sign < 0)) % len(BOUND)
                spread, floor, kick = (HEEL_AWAY if back else HEEL_TOWARD)[rear]
                ankle = sign * spread
                kick *= sign
                if back and 2 <= rear <= 8:
                    # Tuck the heel into the bent leg before the next step.
                    ankle = mix(ankle, hip, .12)
                    floor = mix(floor, hy, .12)
        if action == "idle":
            # Shift weight through the shoulders and hips over planted feet.
            ankle = -45 + 4*sign if side else 19*sign
        length = hypot(ankle-hip, floor-hy)
        if length > 42:
            floor = hy + (floor-hy) * 42/length
            ankle = hip + (ankle-hip) * 42/length
            length = 42
        angle = atan2(hip-ankle, floor-hy)
        put("leg", foot, hip, hy, 2.54+.22*sign, angle, flip*leg_scale, length/39)
        put("foot", foot, ankle, floor, 2.45+.22*sign, kick, flip*leg_scale, leg_scale)

        # The upper arm and forearm meet at a bent elbow. Each elbow follows
        # the wrist without shearing the hand or extending it into the floor.
        if side:
            shoulder = mix(24 + 10*sign, 11*sign, stand) + sway
            sy = mix(-72 - 4*sign, -116, stand) + dip
            wx = mix(52 + 10*sign, -29 if sign < 0 else 21, arms)
            wy = mix(-16 - 3*sign, -53, arms)
            turn = mix(-.94, 0 if sign < 0 else -.35, arms)
            if run:
                shoulder = mix(hx, nx, .74) + 8*sign
                sy = mix(hy, ny, .82) - 4*sign
                wx, wy, turn = WRIST[step]
                wx += 6*sign
                wy -= 3*sign
            depth = -.8 if sign < 0 else 3.1
            hand = 2 if sign < 0 else 3
        else:
            shoulder = sign * 21 + sway
            sy = mix(-83 if back else -78, -110, stand) + dip
            wx = sign * mix(44 if back else 40, 41, arms)
            wy = mix(-37 if back else -20, -53, arms)
            turn = -sign * mix(.16, .03, arms)
            if run:
                seam = sign * 20 * body_width
                # The chest passes in front of the hips on landing. Keep
                # the shoulder on that arc so neither wrist is pulled off
                # the ground by the reach limit.
                height = 24 + .35*(hy-ny) if back else max(-10, 4 + .75*(hy-ny))
                shoulder = hx + seam*cos(lean) + height*sin(lean)
                sy = hy + seam*sin(lean) - height*cos(lean)
                spread, wy, turn = (PALM_AWAY if back else PALM_TOWARD)[step]
                wx = sign * spread
                turn *= sign
            depth = 3.2 if back else -.8
            hand = 5 if back else 0
        if transition:
            wy -= (4 + 3*sign) * sin(pi*min(1, arms))
        dx, dy = wx-shoulder, wy-sy
        reach = hypot(dx, dy)
        # Limit reach at the wrist before solving the elbow. The hand itself
        # keeps its original shape throughout the extension.
        if run and reach > 66:
            dx, dy = dx * 66/reach, dy * 66/reach
            wx, wy = shoulder+dx, sy+dy
            reach = 66
        bend = min(24, sqrt(max(0, 32**2 - (reach/2)**2)))
        bend *= (1 if side else -sign) * (1 - .68*stand)
        ex = shoulder + .52*dx - bend*dy/reach
        ey = sy + .52*dy + bend*dx/reach
        upper_angle = atan2(shoulder-ex, ey-sy)
        lower_angle = atan2(ex-wx, wy-ey)
        upper_len = hypot(ex-shoulder, ey-sy)
        lower_len = hypot(wx-ex, wy-ey)
        for symbol, offset in (("arm_upper", 0), ("arm_upper_skin", .04)):
            put(symbol, 2 if side else 0, shoulder, sy, depth+offset,
                upper_angle, -sign*arm_scale, upper_len/34)
        put("arm_lower", 0, ex, ey, depth-.12, lower_angle, -sign*arm_scale, lower_len/31)
        put("arm_lower_cuff", 0, mix(wx, ex, .08), mix(wy, ey, .08),
            depth-.24, lower_angle, -.85*sign*arm_scale, .85*arm_scale)
        put("hand", hand, wx, wy, depth-.32, turn, flip*arm_scale, arm_scale)

    return dict(bbox=(0, -142, 438, 372), elements=parts)


def motions():
    clips = []
    for action, frames in (("idle", 54), ("run", len(BOUND)), ("land", 6), ("rise", 12)):
        facings = (192, 5, 48) if action == "run" else FACING
        for view, facing in enumerate(facings):
            clips.append(dict(name="yuna_feral_" + action, bank="wilson", facing=facing,
                              fps=30, frames=[pose(view, action, t) for t in range(frames)]))
    return clips
