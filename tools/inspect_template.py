import xml.etree.ElementTree as ET
from PIL import Image
import os
from pathlib import Path
import numpy as np

base_dir = Path(__file__).resolve().parents[2] / "dummy_template" / "exported" / "esctemplate"
scml_path = base_dir / "esctemplate.scml"

tree = ET.parse(scml_path)
root = tree.getroot()

for folder in root.findall("folder"):
    fname = folder.attrib["name"]
    files = folder.findall("file")
    print(f"=== Symbol: {fname} ({len(files)} frames) ===")
    for f in files:
        attr = f.attrib
        rel_path = attr["name"]
        full_path = os.path.join(base_dir, rel_path)
        im = Image.open(full_path).convert("RGBA")
        arr = np.array(im)
        alpha = arr[:, :, 3]
        ys, xs = np.where(alpha > 10)
        bbox = (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())) if len(xs) > 0 else None
        px = float(attr["pivot_x"]) * int(attr["width"])
        py = (1.0 - float(attr["pivot_y"])) * int(attr["height"])
        print(f"  [{attr['id']}] {rel_path}: size={attr['width']}x{attr['height']}, pivot_px=({px:.1f}, {py:.1f}), content_bbox={bbox}")
