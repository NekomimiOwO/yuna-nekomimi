"""Small drawing primitives for Yuna's procedural paper cutouts."""
import math
import re

import numpy as np
from PIL import Image, ImageDraw

INK = "#321d21"
SCALE = 4


class Ink:
    """Paint a cutout at high resolution with quadratic and cubic brush strokes."""

    def __init__(self, width, height):
        self.size = width, height
        self.canvas = Image.new("RGBA", (width * SCALE, height * SCALE))
        self.pen = ImageDraw.Draw(self.canvas)

    def oval(self, bounds, fill, stroke=None, width=1):
        self.pen.ellipse(tuple(round(c * SCALE) for c in bounds), fill,
                         outline=stroke, width=max(1, round(width * SCALE)))

    def path(self, d, fill=None, stroke=INK, width=2.8):
        tokens = iter(re.findall(r"[A-Za-z]|-?\d*\.?\d+", d))

        def point():
            return float(next(tokens)) * SCALE, float(next(tokens)) * SCALE

        points = []
        for op in tokens:
            if op == "M" or op == "L":
                points.append(point())
            elif op in ("C", "Q"):
                start = points[-1]
                a = point()
                b = point() if op == "C" else None
                end = point()
                steps = max(8, min(44, int(math.dist(start, end) / 6)))
                for i in range(1, steps + 1):
                    t = i / steps
                    u = 1 - t
                    if b is None:
                        pts = tuple(u*u*start[j] + 2*t*u*a[j] + t*t*end[j] for j in (0, 1))
                    else:
                        pts = tuple(u**3*start[j] + 3*u*u*t*a[j] + 3*u*t*t*b[j] + t**3*end[j]
                                    for j in (0, 1))
                    points.append(pts)
            elif op == "Z":
                points.append(points[0])
            else:
                raise ValueError(f"Unknown path command {op} in {d}")
        if fill is not None:
            self.pen.polygon(points, fill)
        if stroke is not None and width > 0:
            self.pen.line(points, stroke, width=max(1, round(width * SCALE)), joint="curve")

    def hatch(self, x, y, count, step=3, dx=-5, dy=8, color=INK):
        for i in range(count):
            a = x + i * step
            b = y + i % 3
            self.path(f"M{a} {b} L{a+dx} {b+dy} L{a+1.2} {b+1} Z",
                      color, None)

    def finish(self):
        return self.canvas.resize(self.size, Image.Resampling.LANCZOS)


def paper(image):
    """A repeatable ink wash, including tiny pinholes in the darkest masses."""
    rgba = np.array(image, dtype=np.float32)
    h, w = rgba.shape[:2]
    rng = np.random.default_rng(9173 + 13 * h + w)
    fine = rng.normal(0, 4.3, (h, w))
    cloud = rng.normal(0, 3, (1 + h // 5, 1 + w // 5)).astype("float32")
    wash = np.asarray(Image.fromarray(cloud).resize((w, h), Image.Resampling.BICUBIC))
    rgba[:, :, :3] += (fine + wash)[:, :, None]
    return Image.fromarray(np.clip(rgba, 0, 255).astype("uint8"))
