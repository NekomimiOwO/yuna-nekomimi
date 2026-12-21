import os
import zipfile
import struct
import xml.etree.ElementTree as ET
from pathlib import Path
from dst_compiler import klei_hash

ROOT = Path(__file__).resolve().parents[1]
MOD_DIR = ROOT / "yuna_nekomimi"


def verify_yuna_build(bdata: bytes):
    """Check symbols drawn by the native player run and its recovery."""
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
        "face": (*range(33), 40, 41),
        "torso": (0, 2, 3, 6), "yuna_hood_torso": (0, 2, 3, 6),
        "yuna_hood_pull": range(27),
        "yuna_claw": range(2), "yuna_sweep": range(24),
        "hand": (0, 2, 3, 4, 5, 22, 23), "yuna_run_hand": (4, 5, 22, 23),
        "leg": (0, 1, 2, 3, 4, 6, 7), "foot": (0, 1, 2, 3, 8, 9, 10, 11),
        "arm_upper": (0, 2), "arm_lower": (0,), "tail": (0,),
    }
    for symbol, indices in required_frames.items():
        for frame in indices:
            assert (klei_hash(symbol), frame) in visible, f"Missing {symbol}/{frame} in compiled Yuna"
    print("[OK] Yuna build includes 35 faces, head variants and all run and recovery frames")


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
        "scripts/widgets/yuna_animal_health_badge.lua",
        "scripts/prefabs/yuna_spirit.lua",
        "scripts/prefabs/yuna_meditate_fx.lua",
        "scripts/prefabs/yuna_ambush_fx.lua",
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
                    for view, facing in enumerate((8, 5, 2)):
                        frames = clips["yuna_claw_swipe", facing]
                        assert len(frames) == 31 and frames[0]["fps"] == 30
                        trails = [(i, el["frame"]) for i, fr in enumerate(frames)
                                  for el in fr["elements"] if el["symbol"] == "yuna_sweep"]
                        assert trails == [(7+i, 8*view+i) for i in range(8)]
                        assert any(el["symbol"] == "yuna_claw" and el["frame"] == 1
                                   for el in frames[8]["elements"])
                    for name in ("yuna_hood_on", "yuna_hood_off"):
                        for face in (8, 5, 2):
                            poses = clips[name, face]
                            assert len(poses) == 25 and poses[0]["fps"] == 30
                            assert all(any(e["symbol"] == "yuna_hood_pull" for e in pose["elements"])
                                       for pose in poses), f"Incomplete hood sequence {name}/{face}"
                else:
                    assert zf.read("anim.bin")[:4] == b"ANIM", f"Invalid ghost animation: {rel}"
                print(f"[OK] ZIP  {rel:45s} -> entries={names}")
        else:
            print(f"[OK] FILE {rel:45s} -> {p.stat().st_size} bytes")

    print("\nALL MOD FILES AND BINARY HEADERS VERIFIED SUCCESSFULLY!")


if __name__ == "__main__":
    verify_mod()

