"""
Klei / Don't Starve Together Asset Compiler & Animation Builder
Compiles:
  - PNG -> KTEX (.tex) with full mipmap chain, premultiplied alpha, DXT5 compression, and Atlas (.xml)
  - Spriter (.scml) + PNG symbol folders -> build.bin (BILD v6) + atlas-0.tex
  - Custom animations (e.g. Yuna's quadruped run & idle) -> anim.bin (ANIM v4)
  - Packages anim/*.zip archives for Don't Starve Together
"""

import os
import math
import struct
import zipfile
import xml.etree.ElementTree as ET
import numpy as np
from PIL import Image


def klei_hash(s: str) -> int:
    h = 0
    for c in s.lower().encode("ascii"):
        h = (c + (h << 6) + (h << 16) - h) & 0xFFFFFFFF
    return h


def next_pow2(n: int) -> int:
    p = 1
    while p < n:
        p <<= 1
    return p


def premultiply_alpha(arr: np.ndarray) -> np.ndarray:
    """Premultiplies RGB channels by Alpha channel (uint8 RGBA array)."""
    out = arr.copy().astype(np.uint16)
    a = out[:, :, 3:4]
    out[:, :, :3] = (out[:, :, :3] * a + 127) // 255
    return out.astype(np.uint8)


def encode_dxt5_mipmap(rgba_bottom_up: np.ndarray) -> bytes:
    """
    Fast vectorized DXT5 encoder for a bottom-up RGBA uint8 image.
    Pad dimensions to multiples of 4 if width or height < 4.
    """
    h, w, _ = rgba_bottom_up.shape
    pad_w = max(4, (w + 3) & ~3)
    pad_h = max(4, (h + 3) & ~3)
    if pad_w != w or pad_h != h:
        padded = np.zeros((pad_h, pad_w, 4), dtype=np.uint8)
        padded[:h, :w] = rgba_bottom_up
        # replicate edge pixels if smaller than 4x4
        if h < pad_h:
            padded[h:, :w] = rgba_bottom_up[h - 1 : h, :w]
        if w < pad_w:
            padded[:, w:] = padded[:, w - 1 : w]
        rgba_bottom_up = padded

    bh, bw = pad_h // 4, pad_w // 4
    # Reshape into (N_blocks, 16, 4)
    blocks = rgba_bottom_up.reshape(bh, 4, bw, 4, 4).transpose(0, 2, 1, 3, 4).reshape(-1, 16, 4)
    n_blocks = blocks.shape[0]
    out = np.zeros((n_blocks, 16), dtype=np.uint8)

    # --- ALPHA BLOCK (8 bytes) ---
    alphas = blocks[:, :, 3].astype(np.int32)
    a_max = alphas.max(axis=1)
    a_min = alphas.min(axis=1)

    # Use 8-alpha interpolation mode: a0 > a1
    # If a_max == a_min, handle constant alpha cleanly (index 0 everywhere)
    same_a = a_max == a_min
    a0 = a_max.copy()
    a1 = a_min.copy()
    # Ensure a0 > a1 when not equal; when equal, if a0 > 0 set a1 = a0 - 1 else set a0 = 1, a1 = 0
    a1 = np.where(same_a & (a0 > 0), a0 - 1, a1)
    a0 = np.where(same_a & (a0 == 0), 1, a0)

    out[:, 0] = a0.astype(np.uint8)
    out[:, 1] = a1.astype(np.uint8)

    # Palette of 8 alphas: [a0, a1, (6a0+1a1)/7, (5a0+2a1)/7, (4a0+3a1)/7, (3a0+4a1)/7, (2a0+5a1)/7, (1a0+6a1)/7]
    pal_a = np.zeros((n_blocks, 8), dtype=np.int32)
    pal_a[:, 0] = a0
    pal_a[:, 1] = a1
    for j in range(1, 7):
        pal_a[:, j + 1] = ((7 - j) * a0 + j * a1 + 3) // 7

    # Closest alpha index for each of the 16 pixels: shape (n_blocks, 16)
    diff_a = np.abs(alphas[:, :, None] - pal_a[:, None, :])
    idx_a = diff_a.argmin(axis=2).astype(np.uint64)

    # Pack 16 3-bit indices into 48 bits (6 bytes)
    bits_a = np.zeros(n_blocks, dtype=np.uint64)
    for p in range(16):
        bits_a |= idx_a[:, p] << np.uint64(3 * p)
    for b_idx in range(6):
        out[:, 2 + b_idx] = ((bits_a >> np.uint64(8 * b_idx)) & np.uint64(0xFF)).astype(np.uint8)

    # --- COLOR BLOCK (8 bytes) ---
    rgb = blocks[:, :, :3].astype(np.int32)
    # Find min and max bounding colors per block
    lum = rgb[:, :, 0] * 2 + rgb[:, :, 1] * 4 + rgb[:, :, 2]
    max_idx = lum.argmax(axis=1)
    min_idx = lum.argmin(axis=1)
    b_arange = np.arange(n_blocks)
    c_max = rgb[b_arange, max_idx]  # (n_blocks, 3)
    c_min = rgb[b_arange, min_idx]  # (n_blocks, 3)

    # Convert to RGB565
    r0 = (c_max[:, 0] * 31 + 127) // 255
    g0 = (c_max[:, 1] * 63 + 127) // 255
    b0 = (c_max[:, 2] * 31 + 127) // 255
    c0_565 = (r0 << 11) | (g0 << 5) | b0

    r1 = (c_min[:, 0] * 31 + 127) // 255
    g1 = (c_min[:, 1] * 63 + 127) // 255
    b1 = (c_min[:, 2] * 31 + 127) // 255
    c1_565 = (r1 << 11) | (g1 << 5) | b1

    # Ensure c0_565 > c1_565 for 4-color mode
    swap = c0_565 < c1_565
    c0_final = np.where(swap, c1_565, c0_565)
    c1_final = np.where(swap, c0_565, c1_565)

    out[:, 8] = (c0_final & 0xFF).astype(np.uint8)
    out[:, 9] = ((c0_final >> 8) & 0xFF).astype(np.uint8)
    out[:, 10] = (c1_final & 0xFF).astype(np.uint8)
    out[:, 11] = ((c1_final >> 8) & 0xFF).astype(np.uint8)

    # Expand 565 back to 888 for index matching
    e0_r = ((c0_final >> 11) & 31) * 255 // 31
    e0_g = ((c0_final >> 5) & 63) * 255 // 63
    e0_b = (c0_final & 31) * 255 // 31
    e0 = np.stack([e0_r, e0_g, e0_b], axis=1)

    e1_r = ((c1_final >> 11) & 31) * 255 // 31
    e1_g = ((c1_final >> 5) & 63) * 255 // 63
    e1_b = (c1_final & 31) * 255 // 31
    e1 = np.stack([e1_r, e1_g, e1_b], axis=1)

    pal_c = np.zeros((n_blocks, 4, 3), dtype=np.int32)
    pal_c[:, 0] = e0
    pal_c[:, 1] = e1
    pal_c[:, 2] = (2 * e0 + e1 + 1) // 3
    pal_c[:, 3] = (e0 + 2 * e1 + 1) // 3

    diff_c = ((rgb[:, :, None, :] - pal_c[:, None, :, :]) ** 2).sum(axis=3)
    idx_c = diff_c.argmin(axis=2).astype(np.uint32)
    same_c = c0_final == c1_final
    idx_c = np.where(same_c[:, None], 0, idx_c)

    # Pack 16 2-bit indices into 4 bytes
    bits_c = np.zeros(n_blocks, dtype=np.uint32)
    for p in range(16):
        bits_c |= idx_c[:, p] << np.uint32(2 * p)
    for b_idx in range(4):
        out[:, 12 + b_idx] = ((bits_c >> np.uint32(8 * b_idx)) & np.uint32(0xFF)).astype(np.uint8)

    return out.tobytes()


def build_ktex_bytes(img: Image.Image, premultiply: bool = True) -> tuple[bytes, int, int, int, int]:
    """
    Converts a PIL Image into a power-of-two KTEX binary (with full mipmap chain).
    Places non-power-of-two images at the top-left of the power-of-two canvas, matching ktech.
    Returns (ktex_bytes, orig_w, orig_h, pow2_w, pow2_h).
    """
    rgba = img.convert("RGBA")
    orig_w, orig_h = rgba.size
    pow2_w = next_pow2(orig_w)
    pow2_h = next_pow2(orig_h)

    if (pow2_w, pow2_h) != (orig_w, orig_h):
        canvas = Image.new("RGBA", (pow2_w, pow2_h), (0, 0, 0, 0))
        canvas.paste(rgba, (0, 0))
        rgba = canvas

    # Generate mipmaps from pow2_w x pow2_h down to 1x1
    mip_images = [rgba]
    mw, mh = pow2_w, pow2_h
    while mw > 1 or mh > 1:
        mw = max(1, mw // 2)
        mh = max(1, mh // 2)
        mip_images.append(rgba.resize((mw, mh), Image.Resampling.LANCZOS))

    num_mips = len(mip_images)
    # KTEX header flags:
    # platform=0 (4 bits), compression=2 (DXT5, 5 bits), texture_type=1 (2D, 4 bits),
    # mipmap_count=num_mips (5 bits), flags=3 (2 bits), fill=4095 (12 bits)
    flags = (
        0
        | (2 << 4)
        | (1 << 9)
        | ((num_mips & 0x1F) << 13)
        | (0x3 << 18)
        | (0xFFF << 20)
    )
    header = bytearray(struct.pack("<4sI", b"KTEX", flags))
    mip_headers = bytearray()
    mip_payloads = bytearray()

    for mip_im in mip_images:
        mw, mh = mip_im.size
        arr = np.array(mip_im, dtype=np.uint8)
        if premultiply:
            arr = premultiply_alpha(arr)
        # Flip vertically for KTEX bottom-up convention
        arr_bu = arr[::-1, :, :]
        dxt_data = encode_dxt5_mipmap(arr_bu)
        pitch = max(1, (mw + 3) // 4) * 16
        datasz = len(dxt_data)
        mip_headers.extend(struct.pack("<HHHI", mw, mh, pitch, datasz))
        mip_payloads.extend(dxt_data)

    return bytes(header + mip_headers + mip_payloads), orig_w, orig_h, pow2_w, pow2_h


def compile_png_to_tex_xml(
    png_path: str,
    tex_path: str = None,
    xml_path: str = None,
    element_name: str = None,
    save_png_copy: bool = False,
):
    """Compiles a PNG file into a .tex and .xml atlas pair."""
    if tex_path is None:
        tex_path = os.path.splitext(png_path)[0] + ".tex"
    if xml_path is None:
        xml_path = os.path.splitext(tex_path)[0] + ".xml"
    tex_filename = os.path.basename(tex_path)
    if element_name is None:
        element_name = tex_filename

    img = Image.open(png_path).convert("RGBA")
    ktex_bytes, orig_w, orig_h, pow2_w, pow2_h = build_ktex_bytes(img, premultiply=True)

    os.makedirs(os.path.dirname(os.path.abspath(tex_path)), exist_ok=True)
    with open(tex_path, "wb") as f:
        f.write(ktex_bytes)

    # Calculate exact ktech UV coordinates (0.5px inset, top-left placement)
    u1 = 0.5 / pow2_w
    u2 = (orig_w - 0.5) / pow2_w
    v2 = 1.0 - (0.5 / pow2_h)
    v1 = 1.0 - ((orig_h - 0.5) / pow2_h)

    xml_content = (
        f'<Atlas><Texture filename="{tex_filename}" />'
        f'<Elements><Element name="{element_name}" '
        f'u1="{u1}" u2="{u2}" v1="{v1}" v2="{v2}" /></Elements></Atlas>\n'
    )
    with open(xml_path, "w", encoding="utf-8") as f:
        f.write(xml_content)


def pack_sprites_into_atlases(frames_info: list[dict], max_size: int = 2048, pad: int = 4):
    """
    Shelf bin-packer that packs symbol frames into one or more power-of-two RGBA atlases.
    Each item in frames_info has:
      {'symbol': str, 'framenum': int, 'image': PIL.Image, 'w': int, 'h': int, 'x': float, 'y': float, 'duration': int}
    Mutates items with 'atlas_idx', 'u0', 'v0', 'u1', 'v1', 'empty'.
    Returns list of PIL.Image atlases.
    """
    # Identify non-empty frames and sort by height descending for tight shelf packing
    to_pack = []
    for idx, item in enumerate(frames_info):
        arr = np.array(item["image"])
        if arr[:, :, 3].max() == 0:
            item["empty"] = True
        else:
            item["empty"] = False
            to_pack.append(item)

    to_pack.sort(key=lambda d: (d["h"], d["w"]), reverse=True)

    atlases = []
    cur_canvas = Image.new("RGBA", (max_size, max_size), (0, 0, 0, 0))
    cur_x, cur_y, shelf_h = pad, pad, 0
    cur_atlas_idx = 0

    for item in to_pack:
        iw, ih = item["w"], item["h"]
        if cur_x + iw + pad > max_size:
            cur_x = pad
            cur_y += shelf_h + pad
            shelf_h = 0
        if cur_y + ih + pad > max_size:
            atlases.append(cur_canvas)
            cur_canvas = Image.new("RGBA", (max_size, max_size), (0, 0, 0, 0))
            cur_atlas_idx += 1
            cur_x, cur_y, shelf_h = pad, pad, 0

        cur_canvas.paste(item["image"], (cur_x, cur_y))
        item["atlas_idx"] = cur_atlas_idx
        item["px"] = cur_x
        item["py"] = cur_y
        shelf_h = max(shelf_h, ih)
        cur_x += iw + pad

    atlases.append(cur_canvas)

    # Calculate UVs (bottom-up v coordinate!)
    for item in to_pack:
        aw, ah = atlases[item["atlas_idx"]].size
        px, py, iw, ih = item["px"], item["py"], item["w"], item["h"]
        item["u0"] = px / aw
        item["u1"] = (px + iw) / aw
        item["v0"] = 1.0 - (py + ih) / ah  # bottom of sprite
        item["v1"] = 1.0 - py / ah         # top of sprite

    return atlases


def serialize_build_bin(build_name: str, symbols_dict: dict[str, list[dict]], num_atlases: int) -> bytes:
    """
    Serializes BILD v6 binary format (`build.bin`).
    symbols_dict maps symbol_name -> list of frame dicts sorted by framenum.
    """
    out = bytearray()
    num_symbols = len(symbols_dict)
    total_frames = sum(len(flist) for flist in symbols_dict.values())

    name_bytes = build_name.encode("ascii")
    out.extend(struct.pack("<4sIIII", b"BILD", 6, num_symbols, total_frames, len(name_bytes)))
    out.extend(name_bytes)

    out.extend(struct.pack("<I", num_atlases))
    for i in range(num_atlases):
        aname = f"atlas-{i}.tex".encode("ascii")
        out.extend(struct.pack("<I", len(aname)))
        out.extend(aname)

    # Sort symbols by hash ascending (matching std::map<hash_t, Symbol> in ktools!)
    sorted_symbols = sorted(symbols_dict.items(), key=lambda kv: klei_hash(kv[0]))

    vertices = bytearray()
    vb_offset = 0
    hash_table = {}

    for sym_name, flist in sorted_symbols:
        shash = klei_hash(sym_name)
        hash_table[shash] = sym_name
        out.extend(struct.pack("<II", shash, len(flist)))

        for f in flist:
            fnum = f["framenum"]
            dur = f.get("duration", 1)
            x, y, w, h = f["x"], f["y"], float(f["w"]), float(f["h"])

            if f.get("empty", False):
                out.extend(struct.pack("<IIffffII", fnum, dur, x, y, w, h, vb_offset, 0))
            else:
                out.extend(struct.pack("<IIffffII", fnum, dur, x, y, w, h, vb_offset, 6))
                vb_offset += 6

                x0, x1 = x - w / 2.0, x + w / 2.0
                y0, y1 = y - h / 2.0, y + h / 2.0
                u0, u1 = f["u0"], f["u1"]
                # Note: y0 is TOP of sprite (v1 in bottom-up OpenGL UV), y1 is BOTTOM of sprite (v0 in bottom-up UV)
                vt, vb = f["v1"], f["v0"]
                aw = float(f["atlas_idx"])

                # 2 triangles (6 vertices) matching Klei BILD vertex layout:
                tris = [
                    (x0, y0, 0.0, u0, vt, aw),
                    (x1, y0, 0.0, u1, vt, aw),
                    (x0, y1, 0.0, u0, vb, aw),
                    (x1, y0, 0.0, u1, vt, aw),
                    (x1, y1, 0.0, u1, vb, aw),
                    (x0, y1, 0.0, u0, vb, aw),
                ]
                for vtx in tris:
                    vertices.extend(struct.pack("<ffffff", *vtx))

    out.extend(struct.pack("<I", vb_offset))
    out.extend(vertices)

    out.extend(struct.pack("<I", len(hash_table)))
    for h, sname in hash_table.items():
        sbytes = sname.encode("ascii")
        out.extend(struct.pack("<II", h, len(sbytes)))
        out.extend(sbytes)

    return bytes(out)


def serialize_anim_bin(anims_list: list[dict]) -> bytes:
    """
    Serializes ANIM v4 binary format (`anim.bin`).
    Each item in anims_list has:
      {
        'name': str,
        'facing': int (uint8),
        'bank': str,
        'fps': float,
        'frames': [
          {
            'bbox': (x, y, w, h),
            'events': [str, ...],
            'elements': [
              {
                'symbol': str,
                'frame': int,
                'layer': str,
                'matrix': (m_a, m_b, m_c, m_d, m_tx, m_ty),
                'z': float
              }, ...
            ]
          }, ...
        ]
      }
    """
    hash_table = {}

    def reg_hash(s: str) -> int:
        h = klei_hash(s)
        hash_table[h] = s
        return h

    total_elements = 0
    total_frames = 0
    total_events = 0

    body = bytearray()
    for anim in anims_list:
        aname_bytes = anim["name"].encode("ascii")
        facing = int(anim.get("facing", 255)) & 0xFF
        bhash = reg_hash(anim["bank"])
        fps = float(anim.get("fps", 30.0))
        frames = anim["frames"]
        total_frames += len(frames)

        body.extend(struct.pack("<I", len(aname_bytes)))
        body.extend(aname_bytes)
        body.extend(struct.pack("<BIfI", facing, bhash, fps, len(frames)))

        for fr in frames:
            bx, by, bw, bh = fr.get("bbox", (-100.0, -200.0, 200.0, 220.0))
            events = fr.get("events", [])
            total_events += len(events)
            body.extend(struct.pack("<ffffI", bx, by, bw, bh, len(events)))
            for ev in events:
                body.extend(struct.pack("<I", reg_hash(ev)))

            # Sort elements by z ascending so sort order progression is strictly monotone
            elems = sorted(fr["elements"], key=lambda e: e["z"])
            total_elements += len(elems)
            body.extend(struct.pack("<I", len(elems)))
            for idx, el in enumerate(elems):
                sh = reg_hash(el["symbol"])
                fn = int(el["frame"])
                lh = reg_hash(el.get("layer", el["symbol"]))
                ma, mb, mc, md, mtx, mty = el["matrix"]
                z = float(el["z"])
                body.extend(struct.pack("<IIIfffffff", sh, fn, lh, ma, mb, mc, md, mtx, mty, z))

    header = struct.pack(
        "<4sIIIII",
        b"ANIM",
        4,
        total_elements,
        total_frames,
        total_events,
        len(anims_list),
    )

    ht_bytes = bytearray(struct.pack("<I", len(hash_table)))
    for h, s in hash_table.items():
        sb = s.encode("ascii")
        ht_bytes.extend(struct.pack("<II", h, len(sb)))
        ht_bytes.extend(sb)

    return bytes(header + body + ht_bytes)


def make_element(
    symbol: str,
    frame: int,
    tx: float,
    ty: float,
    angle_deg: float = 0.0,
    sx: float = 1.0,
    sy: float = 1.0,
    z: float = 0.0,
    layer: str = None,
) -> dict:
    """
    Helper to construct an ANIM v4 element with clockwise screen rotation (in degrees) and scale.
    Klei's ANIM v4 stores (m_a, m_b, m_c, m_d) in OpenGL column-major order:
      wx = m_a * lx + m_c * ly + tx
      wy = m_b * lx + m_d * ly + ty
    where -ty is UP, +ty is DOWN, +tx is RIGHT (when facing right).
    Applying scale (sx, sy) before clockwise rotation angle_deg gives:
      m_a = sx * cos(r), m_b = sx * sin(r), m_c = -sy * sin(r), m_d = sy * cos(r).
    """
    rad = math.radians(angle_deg)
    c = math.cos(rad)
    s = math.sin(rad)
    ma = sx * c
    mb = sx * s
    mc = -sy * s
    md = sy * c
    return {
        "symbol": symbol,
        "frame": frame,
        "layer": layer or symbol,
        "matrix": (ma, mb, mc, md, float(tx), float(ty)),
        "z": float(z),
    }


def read_scml_frames(scml_path, exported_dir):
    """Collect the same frames and pivots for the preview and both compilers."""
    tree = ET.parse(scml_path)
    root = tree.getroot()

    all_frames = []
    symbols_dict = {}

    for folder in root.findall("folder"):
        sym_name = folder.attrib["name"]
        symbols_dict[sym_name] = []
        for fnode in folder.findall("file"):
            attr = fnode.attrib
            fnum = int(attr["id"])
            rel_path = attr["name"]
            full_path = os.path.join(exported_dir, rel_path)
            im = Image.open(full_path).convert("RGBA")
            w, h = im.size
            pivot_x = float(attr.get("pivot_x", 0.5))
            pivot_y = float(attr.get("pivot_y", 0.5))
            # Convert Spriter pivot (0..1, bottom-up y) to Klei BILD center offset (x, y)
            bx = w * (0.5 - pivot_x)
            by = h * (pivot_y - 0.5)
            fdict = {
                "symbol": sym_name,
                "framenum": fnum,
                "image": im,
                "w": w,
                "h": h,
                "x": bx,
                "y": by,
                "pivot_x": pivot_x,
                "pivot_y": pivot_y,
                "duration": int(attr.get("klei_duration", 1)),
            }
            symbols_dict[sym_name].append(fdict)
            all_frames.append(fdict)

    return symbols_dict, all_frames


def compile_scml_build_dir(
    scml_path: str,
    exported_dir: str,
    build_name: str,
    out_zip_path: str,
    extra_anims: list[dict] = None,
    base_anim_bin: bytes = None,
):
    """Compile an animation package locally when the Klei toolchain is unavailable."""
    symbols_dict, all_frames = read_scml_frames(scml_path, exported_dir)
    atlases = pack_sprites_into_atlases(all_frames, max_size=2048, pad=4)
    build_bin_bytes = serialize_build_bin(build_name, symbols_dict, len(atlases))

    if extra_anims is not None:
        anim_bin_bytes = serialize_anim_bin(extra_anims)
    elif base_anim_bin is not None:
        anim_bin_bytes = base_anim_bin
    else:
        anim_bin_bytes = serialize_anim_bin([])

    os.makedirs(os.path.dirname(os.path.abspath(out_zip_path)), exist_ok=True)
    with zipfile.ZipFile(out_zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("build.bin", build_bin_bytes)
        zf.writestr("anim.bin", anim_bin_bytes)
        for i, atlas_im in enumerate(atlases):
            ktex_bytes, _, _, _, _ = build_ktex_bytes(atlas_im, premultiply=True)
            zf.writestr(f"atlas-{i}.tex", ktex_bytes)

    return symbols_dict, atlases


def extract_template_reference_poses(
    esctemplate_zip_path: str,
    hood_up: bool = False,
) -> dict[str, dict]:
    """
    Parses frame 0 of `BUILD_PLAYER` inside `esctemplate.zip`'s `anim.bin` and extracts
    Klei's exact official standing poses ('down', 'side', 'up'), filtering out the extra
    showcase held-item mannequin arm and hidden hat layers so preview renders match in-game DST.
    """
    with zipfile.ZipFile(esctemplate_zip_path, "r") as zf:
        data = zf.read("anim.bin")

    pos = 24
    nlen = struct.unpack("<I", data[pos : pos + 4])[0]
    pos += 4 + nlen + 13
    f0_pos = pos
    for _ in range(40):
        pos += 20 + struct.unpack("<I", data[pos + 16 : pos + 20])[0] * 4
        pos += 4 + struct.unpack("<I", data[pos : pos + 4])[0] * 40

    num_hashes = struct.unpack("<I", data[pos : pos + 4])[0]
    pos += 4
    hashes = {}
    for _ in range(num_hashes):
        h, slen = struct.unpack("<II", data[pos : pos + 8])
        pos += 8
        hashes[h] = data[pos : pos + slen].decode("ascii")
        pos += slen

    pos = f0_pos + 20
    nel = struct.unpack("<I", data[pos : pos + 4])[0]
    pos += 4

    poses = {"down": [], "side": [], "up": []}
    seen_headbase = {"down": False, "side": False, "up": False}
    for i in range(nel):
        sh, fn, lh, ma, mb, mc, md, tx, ty, tz = struct.unpack(
            "<IIIfffffff", data[pos + i * 40 : pos + (i + 1) * 40]
        )
        sym = hashes[sh]
        lay = hashes[lh]

        if tx < -180.0:
            view, x_off = "down", -324.5625
        elif tx > 180.0:
            view, x_off = "side", 363.0
        else:
            view, x_off = "up", -2.949

        # Skip hidden hat-variant layers and the extra mannequin showcase arm (f=1 / f=4)
        if sym in ("headbase_hat", "hair_hat", "hairfront"):
            continue
        if (sym == "arm_upper" and fn == 1) or (sym == "arm_lower" and fn == 1) or (sym == "hand" and fn in (1, 4)):
            continue
        if sym == "arm_upper_skin":
            continue
        if sym == "headbase":
            if seen_headbase[view]:
                continue
            seen_headbase[view] = True

        if hood_up:
            if sym == "headbase":
                sym = "yuna_hood_headbase"
            elif sym == "hair":
                sym = "yuna_hood_hair"
            elif sym == "torso":
                sym = "yuna_hood_torso"
            elif sym == "hairpigtails":
                continue

        poses[view].append(
            {
                "symbol": sym,
                "frame": int(fn),
                "layer": lay,
                "matrix": (ma, mb, mc, md, float(tx - x_off), float(ty)),
                "z": float(tz),
            }
        )

    return {k: {"elements": v} for k, v in poses.items()}


def render_anim_frame_preview(
    anim_frame: dict,
    symbols_dict: dict[str, list[dict]],
    canvas_size: tuple[int, int] = (400, 400),
    origin: tuple[float, float] = (200.0, 280.0),
) -> Image.Image:
    """
    Renders a single frame of an ANIM v4 animation to a PIL RGBA image using exact Klei
    column-major affine transforms, for visual inspection and verification!
    Note: in anim.bin, smaller z is drawn IN FRONT, so we draw from largest z (back) to smallest z (front).
    """
    cw, ch = canvas_size
    ox, oy = origin
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))

    # Draw from back (largest z) to front (smallest z)
    elems_back_to_front = sorted(anim_frame["elements"], key=lambda e: e["z"], reverse=True)

    for el in elems_back_to_front:
        sym = el["symbol"]
        fnum = el["frame"]
        if sym not in symbols_dict:
            continue
        flist = symbols_dict[sym]
        fdict = next((f for f in flist if f["framenum"] == fnum), flist[0] if flist else None)
        if fdict is None or fdict.get("empty", False):
            continue

        im = fdict["image"]
        w, h = fdict["w"], fdict["h"]
        bx, by = fdict["x"], fdict["y"]
        # Local sprite top-left relative to pivot:
        x0 = bx - w / 2.0
        y0 = by - h / 2.0

        ma, mb, mc, md, mtx, mty = el["matrix"]
        # Klei column-major forward mapping from local (lx, ly) = (x0 + u, y0 + v) to canvas (wx, wy):
        #   wx = ma * lx + mc * ly + mtx + ox
        #   wy = mb * lx + md * ly + mty + oy
        tx_total = ma * x0 + mc * y0 + mtx + ox
        ty_total = mb * x0 + md * y0 + mty + oy

        # Invert 2x2 matrix [[ma, mc], [mb, md]] for PIL Image.transform(AFFINE)
        det = ma * md - mc * mb
        if abs(det) < 1e-6:
            continue
        inv_a = md / det
        inv_b = -mc / det
        inv_d = -mb / det
        inv_e = ma / det
        inv_c = -(inv_a * tx_total + inv_b * ty_total)
        inv_f = -(inv_d * tx_total + inv_e * ty_total)

        layer_im = im.transform(
            (cw, ch),
            Image.Transform.AFFINE,
            (inv_a, inv_b, inv_c, inv_d, inv_e, inv_f),
            resample=Image.Resampling.BICUBIC,
        )
        canvas.alpha_composite(layer_im)

    return canvas
