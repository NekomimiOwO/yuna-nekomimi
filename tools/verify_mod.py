import math
import os
import zipfile
import struct
import xml.etree.ElementTree as ET
from pathlib import Path
from dst_compiler import klei_hash

ROOT = Path(__file__).resolve().parents[1]
MOD_DIR = ROOT / "yuna_nekomimi"


def build_symbols(bdata: bytes):
    """Read the visible frame ranges from a compiled BILD, including held items."""
    magic, ver, num_syms, _, nlen = struct.unpack("<4sIIII", bdata[:20])
    assert magic == b"BILD" and ver == 6
    pos = 20 + nlen
    num_atlases = struct.unpack("<I", bdata[pos : pos + 4])[0]
    pos += 4
    for _ in range(num_atlases):
        alen = struct.unpack("<I", bdata[pos : pos + 4])[0]
        pos += 4 + alen

    symbol_counts = {}
    visible = set()
    for _ in range(num_syms):
        shash, nframes = struct.unpack("<II", bdata[pos : pos + 8])
        symbol_counts[shash] = nframes
        pos += 8
        for _ in range(nframes):
            frame, duration, _, _, _, _, _, vertices = struct.unpack_from("<IIffffII", bdata, pos)
            if vertices:
                visible.update((shash, i) for i in range(frame, frame + duration))
            pos += 32

    return symbol_counts, visible


def verify_yuna_build(bdata: bytes):
    """Check symbols drawn by the native player run and its recovery."""
    symbol_counts, visible = build_symbols(bdata)
    required_syms = [
        "headbase", "hair", "torso", "torso_pelvis", "skirt", "tail",
        "arm_upper", "arm_lower", "hand", "leg", "foot",
        "yuna_hood_headbase", "yuna_hood_hair", "yuna_hood_pigtails", "yuna_hood_torso",
    ]
    for sym in required_syms:
        h = klei_hash(sym)
        assert h in symbol_counts and symbol_counts[h] > 0, f"Missing symbol '{sym}' in build.bin"

    required_frames = {
        "headbase": range(4), "yuna_hood_headbase": range(4), "headbase_hat": range(4),
        "face": (*range(33), *range(40, 46)),
        "torso": (0, 2, 3, 6), "yuna_hood_torso": (0, 2, 3, 6),
        "yuna_feral_torso": range(22), "yuna_hood_feral_torso": range(22),
        "yuna_tail_seam": (0,),
        "yuna_hood_pull": range(27),
        "yuna_claw": range(2), "yuna_sweep": range(24),
        "hand": (0, 2, 3, 4, 5, 22, 23), "yuna_run_hand": (4, 5, 22, 23),
        "leg": (0, 1, 2, 3, 4, 6, 7), "foot": (0, 1, 2, 3, 8, 9, 10, 11),
        "arm_upper": (0, 2), "arm_lower": (0,), "arm_lower_cuff": (0,), "tail": (0,),
        "yuna_bare_arm_upper": range(7), "yuna_bare_arm_lower": range(7),
        "yuna_bare_arm_upper_skin": range(3),
    }
    for symbol, indices in required_frames.items():
        for frame in indices:
            assert (klei_hash(symbol), frame) in visible, f"Missing {symbol}/{frame} in compiled Yuna"
    print("[OK] Yuna build includes 35 faces, head variants and all run and recovery frames")


def verify_bound(frames, facing):
    # During support a planted palm or foot travels straight back relative
    # to the body. In the rear view this motion projects towards the camera.
    direction = 1 if facing == 48 else -1
    def joint(frame, symbol, side=0):
        points = [e["matrix"][4:] for e in frames[frame % len(frames)]["elements"]
                  if e["symbol"] == symbol]
        return sorted(points)[side]

    for limb, contacts in (("hand", (4, 5)), ("foot", (11, 10))):
        for side, start in enumerate(contacts):
            support = [joint(start+i, limb, side) for i in range(3)]
            for (x, y), (nx, ny) in zip(support, support[1:]):
                assert abs(nx-x) < 1 and 6 <= direction*(ny-y) <= 10, (facing, limb, start, support)
    # Separate the contact planes and show the weight transfer on screen.
    close = "hand" if facing == 192 else "foot"
    far = "foot" if facing == 192 else "hand"
    def height(i, symbol):
        return sum(joint(i, symbol, side)[1] for side in (0, 1)) / 2
    contact = 5 if facing == 192 else 0
    assert height(contact, close) - height(contact, far) > 45
    for symbol in ("headbase", "torso"):
        ys = [joint(i, symbol)[1] for i in range(len(frames))]
        assert max(ys) - min(ys) >= 32, (facing, symbol, "stiff gallop")


def verify_feral(clips):
    assert not any(name == "yuna_feral_drop" for name, _ in clips)
    for action, length in (("idle", 54), ("run", 12), ("land", 6), ("rise", 12)):
        for facing in ((192, 5, 48) if action == "run" else (8, 5, 2)):
            frames = clips["yuna_feral_" + action, facing]
            assert len(frames) == length and frames[0]["fps"] == 30
            bends = set()
            for pose in frames:
                parts = pose["elements"]
                costume = next(e for e in parts if e["symbol"] == "torso")
                hoodie = [e for e in parts if e["symbol"] == "yuna_feral_torso"]
                seam = [e for e in parts if e["symbol"] == "yuna_tail_seam"]
                if facing == 5 or (action == "rise" and not hoodie):
                    assert not hoodie and not seam and costume["layer"] == "torso"
                    continue
                assert len(hoodie) == 1 and costume["layer"] == "yuna_feral_shirt"
                assert hoodie[0]["layer"] == "yuna_feral_torso"
                assert hoodie[0]["matrix"] == costume["matrix"]
                back = facing in (2, 48)
                assert costume["frame"] == (6 if back else 0)
                assert hoodie[0]["frame"] // 11 == int(back)
                assert len(seam) == int(back)
                if back:
                    assert seam[0]["matrix"] == costume["matrix"]
                    assert seam[0]["layer"] == hoodie[0]["layer"]
                    depths = {e["symbol"]: e["z"] for e in parts}
                    assert depths["tail"] < depths["headbase"] < depths["yuna_feral_torso"]
                    assert depths["headbase"] < depths["torso"]
                bends.add(hoodie[0]["frame"])
            if action == "run":
                if facing != 5:
                    assert len(bends) >= 5, (facing, "rigid hoodie")
                    verify_bound(frames, facing)
                hips = [next(e["matrix"] for e in f["elements"] if e["symbol"] == "torso")
                        for f in frames]
                angles = [math.atan2(m[1], m[0]) for m in hips]
                swing = math.degrees(max(angles) - min(angles))
                if facing == 5:
                    assert swing > 45, (facing, "stiff side stride", swing)
                else:
                    assert 10 < swing < 16, (facing, "torso sway", swing)
                    for frame, hip in zip(frames, hips):
                        by_name = {e["symbol"]: e["matrix"] for e in frame["elements"]}
                        assert by_name["skirt"] == by_name["torso_pelvis"] == hip
                        head = by_name["headbase"]
                        assert math.dist(head[4:], hip[4:]) < 66, (facing, "collar gap")
                        for el in frame["elements"]:
                            if el["symbol"] == "arm_upper":
                                # Measure across the rotated shirt, relative to its pivot.
                                dx, dy = el["matrix"][4] - hip[4], el["matrix"][5] - hip[5]
                                assert abs(dx*hip[0] + dy*hip[1]) < 25, (facing, "sleeve gap")
            if action == "idle":
                supports = {tuple(e["matrix"][4:] for e in f["elements"]
                                  if e["symbol"] in ("hand", "foot")) for f in frames}
                assert len(supports) == 1, (facing, "sliding hands or feet")
            for pose in frames:
                parts = pose["elements"]
                for sym in ("arm_upper", "arm_lower", "arm_lower_cuff", "hand", "leg", "foot"):
                    assert sum(e["symbol"] == sym for e in parts) == 2, (action, facing, sym)
                for el in parts:
                    a, b, c, d, x, y = el["matrix"]
                    if el["symbol"] in ("headbase", "hand", "foot"):
                        scale = math.hypot(a, b)
                        assert .93 <= scale <= 1.07 and abs(math.hypot(c, d)-scale) < .001
                        assert abs(a*c + b*d) < .001, (action, facing, "shear")
                        if action == "run" and el["symbol"] in ("hand", "foot"):
                            if facing == 5:
                                assert abs(scale - 1) < .001
                            else:
                                closer = (el["symbol"] == "hand") == (facing == 192)
                                assert (scale > 1 if closer else scale < 1), (facing, "depth")
                    if el["symbol"] in ("arm_upper", "arm_lower", "leg"):
                        assert math.hypot(c, d) <= 1.1, (action, facing, "stretch")
                    if action == "idle" and el["symbol"] == "hand":
                        assert -40 <= y <= -12, (facing, "hands off the ground")


def verify_tex(tex_path: Path):
    data = tex_path.read_bytes()
    assert data[:4] == b"KTEX", f"Invalid KTEX magic in {tex_path}"
    header = struct.unpack("<I", data[4:8])[0]
    pf = (header >> 4) & 0x1F
    mips = (header >> 13) & 0x1F
    w, h, pitch, dsize = struct.unpack("<HHHI", data[8:18])
    assert w > 0 and h > 0 and mips >= 1, f"Invalid mip0 dims in {tex_path}"
    return w, h, mips, pf


def verify_mod():
    required_files = [
        "modinfo.lua",
        "modmain.lua",
        "modservercreationmain.lua",
        "modworldgenmain.lua",
        "anim/yuna_burrow_floor.zip",
        "anim/yuna_catcoon_floor.zip",
        "anim/yuna_burrow_floor_b.zip",
        "anim/yuna_burrow_floor_c.zip",
        "modicon.tex",
        "modicon.xml",
        "scripts/prefabs/yuna.lua",
        "scripts/yuna_feral.lua",
        "scripts/yuna_projection.lua",
        "scripts/yuna_spirit_controls.lua",
        "scripts/yuna_skills.lua",
        "scripts/yuna_fetch.lua",
        "scripts/yuna_catcoon_bond.lua",
        "scripts/yuna_catcoon_routine.lua",
        "scripts/yuna_catcoon_progress.lua",
        "scripts/yuna_catcoon_home.lua",
        "scripts/prefabs/yuna_catcoon_kit.lua",
        "images/inventoryimages/yuna_catcoon_kit.tex",
        "images/inventoryimages/yuna_catcoon_kit.xml",
        "scripts/prefabs/yuna_strawball.lua",
        "scripts/yuna_catcoon_companion.lua",
        "scripts/yuna_catcoon_follow_route.lua",
        "scripts/yuna_catcoon_protection.lua",
        "scripts/widgets/yuna_catcoon_panel.lua",
        "scripts/widgets/yuna_catcoon_orders.lua",
        "scripts/widgets/yuna_hud_drag.lua",
        "scripts/widgets/yuna_catcoon_health_badge.lua",
        "scripts/widgets/yuna_catcoon_guide_screen.lua",
        "scripts/prefabs/yuna_catcoon_guide.lua",
        "anim/yuna_catcoon_guide.zip",
        "images/inventoryimages/yuna_catcoon_guide.tex",
        "images/inventoryimages/yuna_catcoon_guide.xml",
        "scripts/prefabs/yuna_catcoon_collar.lua",
        "scripts/prefabs/yuna_catcoon_soul.lua",
        "scripts/yuna_catcoon_fragment.lua",
        "anim/yuna_catcoon_soul.zip",
        "images/inventoryimages/yuna_catcoon_fragment.tex",
        "images/inventoryimages/yuna_catcoon_fragment.xml",
        "anim/yuna_catcoon_collar.zip",
        "images/inventoryimages/yuna_catcoon_collar.tex",
        "images/inventoryimages/yuna_catcoon_collar.xml",
        "anim/yuna_strawball.zip",
        "images/inventoryimages/yuna_strawball.tex",
        "images/inventoryimages/yuna_strawball.xml",
        "scripts/yuna_blink.lua",
        "scripts/yuna_burrow.lua",
        "scripts/yuna_mole_burrow.lua",
        "scripts/yuna_catcoon_burrow.lua",
        "scripts/yuna_burrow_environment.lua",
        "scripts/yuna_burrow_layout.lua",
        "scripts/components/yuna_passage.lua",
        "scripts/prefabs/yuna_burrow_exit.lua",
        "scripts/yuna_bell.lua",
        "scripts/prefabs/yuna_spirit_bell.lua",
        "scripts/widgets/yuna_action_bar.lua",
        "images/yuna_actions.tex",
        "images/yuna_actions.xml",
        "scripts/widgets/yuna_mana_badge.lua",
        "scripts/widgets/yuna_stamina_badge.lua",
        "images/yuna_stamina_icon.tex",
        "images/yuna_stamina_icon.xml",
        "scripts/widgets/yuna_animal_health_badge.lua",
        "scripts/prefabs/yuna_spirit.lua",
        "scripts/prefabs/yuna_meditate_fx.lua",
        "scripts/prefabs/yuna_blink_fx.lua",
        "scripts/prefabs/yuna_none.lua",
        "scripts/speech_yuna.lua",
        "scripts/yuna_strings.lua",
        "anim/yuna.zip",
        "anim/yuna_bird_flight.zip",
        "anim/ghost_yuna_build.zip",
        "anim/yuna_spirit_bell.zip",
        "images/yuna_bell_slot.tex",
        "images/yuna_bell_slot.xml",
        "images/inventoryimages/yuna_spirit_bell.tex",
        "images/inventoryimages/yuna_spirit_bell.xml",
        "bigportraits/yuna.tex",
        "bigportraits/yuna.xml",
        "bigportraits/yuna_none.tex",
        "bigportraits/yuna_none.xml",
        "images/saveslot_portraits/yuna.tex",
        "images/saveslot_portraits/yuna.xml",
        "images/selectscreen_portraits/yuna.tex",
        "images/selectscreen_portraits/yuna.xml",
        "images/selectscreen_portraits/yuna_silho.tex",
        "images/selectscreen_portraits/yuna_silho.xml",
        "images/map_icons/yuna.tex",
        "images/map_icons/yuna.xml",
        "images/avatars/avatar_yuna.tex",
        "images/avatars/avatar_yuna.xml",
        "images/avatars/avatar_ghost_yuna.tex",
        "images/avatars/avatar_ghost_yuna.xml",
        "images/avatars/self_inspect_yuna.tex",
        "images/avatars/self_inspect_yuna.xml",
        "images/names_yuna.tex",
        "images/names_yuna.xml",
        "images/names_gold_yuna.tex",
        "images/names_gold_yuna.xml",
    ]

    for rel in required_files:
        p = MOD_DIR / rel
        assert p.exists(), f"Missing required file: {rel}"
        if p.suffix == ".tex":
            w, h, mips, pf = verify_tex(p)
            if p.stem == "yuna_catcoon_kit":
                assert (w, h) == (64, 64)
                atlas = ET.parse(p.with_suffix(".xml"))
                assert atlas.find("Texture").get("filename") == p.name
                assert atlas.find("Elements/Element").get("name") == p.name
            print(f"[OK] TEX  {rel:45s} -> {w}x{h} (mips={mips}, pf={pf})")
        elif p.suffix == ".xml":
            tree = ET.parse(p)
            root = tree.getroot()
            tex_elem = root.find("Texture")
            elems = root.find("Elements").findall("Element")
            elem_names = [e.attrib["name"] for e in elems]
            print(f"[OK] XML  {rel:45s} -> Texture={tex_elem.attrib['filename']}, Elements={elem_names}")
        elif p.suffix == ".zip":
            with zipfile.ZipFile(p, "r") as zf:
                assert zf.testzip() is None, f"Damaged archive: {rel}"
                names = zf.namelist()
                if rel == "anim/yuna_bird_flight.zip":
                    from build_quad_anims import read_run_poses
                    assert names == ["anim.bin"]
                    for bank in ("crow", "puffin"):
                        poses = read_run_poses(p, bank)
                        for mode in ("hover", "cruise"):
                            frames = poses["yuna_flight_" + mode, 255]
                            assert len(frames) == 12
                            for frame in frames:
                                parts = frame["elements"]
                                assert sum(part["symbol"] == "crow_wing" for part in parts) == 2
                                if mode == "cruise":
                                    beak = next(e for e in parts if e["symbol"] == "crow_beak")
                                    assert abs(beak["matrix"][1]) < .23
                    print(f"[OK] Flight clips: {rel}")
                    continue
                assert "build.bin" in names, f"build.bin missing in {rel}"
                assert "atlas-0.tex" in names, f"Missing texture atlas: {rel}"
                bdata = zf.read("build.bin")
                assert bdata[:4] == b"BILD", f"Invalid BILD header in {rel}"
                if rel.startswith("anim/yuna_burrow_floor"):
                    from build_quad_anims import read_run_poses
                    from draw_yuna_burrow import NAME, bank_for, footprints, transforms, SCALE
                    assert set(names) == {"anim.bin", "build.bin", "atlas-0.tex"}
                    assert struct.unpack_from("<I", bdata, 20 + len(p.stem))[0] == 1
                    clips = read_run_poses(p, p.stem)
                    plans = {n: cells for n, cells in footprints() if bank_for(n) == p.stem}
                    expected = {(name, 255) for name in plans}
                    if p.stem == NAME:
                        expected.add(("dark", 255))
                        assert clips["dark", 255][0]["elements"][0]["frame"] == 0
                    assert set(clips) == expected
                    shapes = {}
                    for name, cells in plans.items():
                        frames = clips[name, 255]
                        assert len(frames)==1 and len(frames[0]["elements"])==1
                        element = frames[0]["elements"][0]
                        canonical = min(shape for shape,_ in transforms(cells))
                        assert shapes.setdefault(element["frame"], canonical)==canonical
                        a,b,c,d,x0,y0 = element["matrix"]
                        assert x0==y0==0
                        restored = {(round((a*x+c*y)*SCALE/150), round((b*x+d*y)*SCALE/150))
                                    for x,y in canonical}
                        assert restored==set(cells), f"Floor geometry mismatch for {name}"
                    assert len(shapes) == (9 if p.stem == NAME + "_c" else 6)
                    if p.stem == NAME:
                        assert 0 not in shapes
                elif rel == "anim/yuna_strawball.zip":
                    from build_quad_anims import read_run_poses
                    _, visible = build_symbols(bdata)
                    assert all((klei_hash("swap_object"), i) in visible for i in range(3))
                    clips = read_run_poses(p, p.stem)
                    for clip, count in (("idle", 1), ("spin", 12)):
                        frames = clips[clip, 255]
                        assert len(frames) == count
                        for frame in frames:
                            part, = frame["elements"]
                            assert part["symbol"] == "ball" and (klei_hash("ball"), part["frame"]) in visible
                            a, b, c, d, x, y = part["matrix"]
                            assert x == 0 and y == -33
                            assert all(math.isclose(s, 1.5, abs_tol=1e-6)
                                       for s in (math.hypot(a, b), math.hypot(c, d)))
                elif rel == "anim/yuna_catcoon_collar.zip":
                    from build_quad_anims import read_run_poses
                    clips = read_run_poses(p, p.stem)
                    assert set(clips) == {("idle", 255)}
                    assert clips["idle", 255][0]["elements"][0]["symbol"] == "collar"
                elif rel == "anim/yuna_catcoon_guide.zip":
                    from build_quad_anims import read_run_poses
                    clips = read_run_poses(p, p.stem)
                    assert set(clips) == {("idle", 255)}
                    assert clips["idle", 255][0]["elements"][0]["symbol"] == "guide"
                elif rel == "anim/yuna_catcoon_soul.zip":
                    from build_quad_anims import read_run_poses
                    clips = read_run_poses(p, "yuna_catcoon_soul")
                    assert set(clips) == {("spirit_float", 255), ("spirit_rest", 255), ("fragment_idle", 255)}
                    rest_frames = clips["spirit_rest", 255]
                    assert len(rest_frames) == 120
                    rest_matrices = [f["elements"][0]["matrix"] for f in rest_frames
                                     if len(f["elements"]) == 1 and f["elements"][0]["symbol"] == "spirit"]
                    assert len(rest_matrices) == len(rest_frames)
                    assert all(m[:5] == rest_matrices[0][:5] for m in rest_matrices)
                    assert len({m[5] for m in rest_matrices}) > 8
                    float_frames = clips["spirit_float", 255]
                    assert len(float_frames) == 40
                    assert all(len(f["elements"]) == 1 and f["elements"][0]["symbol"] == "spirit"
                               for f in float_frames)
                    assert len({f["elements"][0]["matrix"][5] for f in float_frames}) > 8
                    fragment_frames = clips["fragment_idle", 255]
                    assert len(fragment_frames) == 1 and fragment_frames[0]["elements"][0]["symbol"] == "fragment"
                elif rel == "anim/yuna_catcoon_floor.zip":
                    from build_quad_anims import read_run_poses
                    from draw_catcoon_den import BANK, CELLS, SCALE
                    assert set(names) == {"anim.bin", "build.bin", "atlas-0.tex"}
                    clips = read_run_poses(p, BANK)
                    assert set(clips) == {(f"stump_{i}", 255) for i in range(1, 5)}
                    cells = set(CELLS)
                    for i in range(1, 5):
                        frames = clips[f"stump_{i}", 255]
                        assert len(frames)==1 and len(frames[0]["elements"])==1
                        a,b,c,d,x0,y0 = frames[0]["elements"][0]["matrix"]
                        assert x0==y0==0
                        assert {(round((a*x+c*z)*SCALE/150), round((b*x+d*z)*SCALE/150))
                                for x,z in CELLS} == cells
                        cells = {(-z,x) for x,z in cells}
                elif rel == "anim/yuna.zip":
                    verify_yuna_build(bdata)
                    from build_quad_anims import read_run_poses
                    clips = read_run_poses(p)
                    verify_feral(clips)
                    for view, facing in enumerate((8, 5, 2)):
                        frames = clips["yuna_claw_swipe", facing]
                        assert len(frames) == 31 and frames[0]["fps"] == 30
                        trails = [(i, el["frame"]) for i, fr in enumerate(frames)
                                  for el in fr["elements"] if el["symbol"] == "yuna_sweep"]
                        assert trails == [(7+i, 8*view+i) for i in range(8)]
                        assert any(el["symbol"] == "yuna_claw" and el["frame"] == 1
                                   for el in frames[8]["elements"])
                    for (name, facing), poses in clips.items():
                        if name.startswith("yuna_hood_") or name == "yuna_claw_swipe":
                            assert all(sum(e["symbol"] == "arm_lower_cuff" for e in pose["elements"]) == 2
                                       for pose in poses), f"Missing wrist layers in {name}/{facing}"
                    for name in ("yuna_hood_on", "yuna_hood_off"):
                        for face in (8, 5, 2):
                            poses = clips[name, face]
                            assert len(poses) == 25 and poses[0]["fps"] == 30
                            # Each view owns nine cutouts, bare through fully hooded.
                            # Removing the hood must visit the same folds in reverse.
                            start = {8: 0, 5: 9, 2: 18}[face]
                            steps = [e["frame"] - start for pose in poses for e in pose["elements"]
                                     if e["symbol"] == "yuna_hood_pull"]
                            expected = [min(8, max(0, i-8)) for i in range(len(poses))]
                            if name == "yuna_hood_off":
                                expected.reverse()
                            assert steps == expected, f"Incorrect hood sequence {name}/{face}"
                else:
                    assert zf.read("anim.bin")[:4] == b"ANIM", f"Invalid ghost animation: {rel}"
                print(f"[OK] ZIP  {rel:45s} -> entries={names}")
        else:
            print(f"[OK] FILE {rel:45s} -> {p.stat().st_size} bytes")

    print("\nALL MOD FILES AND BINARY HEADERS VERIFIED SUCCESSFULLY!")


if __name__ == "__main__":
    verify_mod()

