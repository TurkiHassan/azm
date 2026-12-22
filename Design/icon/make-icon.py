#!/usr/bin/env python3
"""Azm's mark, from the owner's picture to every file that uses it.

  python3 Design/icon/make-icon.py <picture.png>      (needs: pip install potracer pillow numpy)

Writes Design/icon/azm-mark.svg, the template image in Shared/Mark.xcassets, and the app icon set.
"""
import json, pathlib, sys
import numpy as np, potrace
from PIL import Image, ImageDraw, ImageFilter

root = pathlib.Path(__file__).resolve().parents[2]
src = Image.open(sys.argv[1]).convert("L")
W = src.width
# A light blur first: the picture's edges wobble by a pixel, and the trace should keep the shape and drop the wobble.
up = 1
small = src.filter(ImageFilter.GaussianBlur(2)).resize((int(W * up),) * 2, Image.LANCZOS)
curves = potrace.Bitmap(np.array(small) <= 127).trace(turdsize=200, alphamax=1.34, opttolerance=0.35)

xy = lambda p: (p.x / up, p.y / up)
paths = []
for c in curves:
    segs, at = [], xy(c.start_point)
    start = at
    for s in c.segments:
        if s.is_corner:
            segs += [("L", xy(s.c)), ("L", xy(s.end_point))]
        else:
            segs.append(("C", xy(s.c1), xy(s.c2), xy(s.end_point)))
    paths.append((start, segs))

def flat(path, n=40):
    at, segs = path; pts = [at]
    for s in segs:
        if s[0] == "L": pts.append(s[1])
        else:
            for i in range(1, n + 1):
                t = i / n; u = 1 - t
                pts.append(tuple(u**3 * at[k] + 3*u*u*t * s[1][k] + 3*u*t*t * s[2][k] + t**3 * s[3][k] for k in (0, 1)))
        at = s[-1]
    return pts

pts = [p for path in paths for p in flat(path)]
x0, x1 = min(p[0] for p in pts), max(p[0] for p in pts)
y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)

# The mark alone, on a square, with a hair of air: it sits beside text like a symbol.
side = max(x1 - x0, y1 - y0) * 1.04
ox, oy = (x0 + x1 - side) / 2, (y0 + y1 - side) / 2
k = 100 / side
f = lambda p: f"{(p[0]-ox)*k:.2f} {(p[1]-oy)*k:.2f}"
d = " ".join("M" + f(s) + " " + " ".join(q[0] + " ".join(f(p) for p in q[1:]) for q in segs) + "Z" for s, segs in paths)
svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 100 100"><path fill="#000" d="{d}"/></svg>\n'
(root / "Design/icon/azm-mark.svg").write_text(svg)
cat = root / "Shared/Mark.xcassets"; one = cat / "AzmMark.imageset"; one.mkdir(parents=True, exist_ok=True)
info = {"author": "xcode", "version": 1}
(cat / "Contents.json").write_text(json.dumps({"info": info}, indent=2))
(one / "azm-mark.svg").write_text(svg)
(one / "Contents.json").write_text(json.dumps({"images": [{"filename": "azm-mark.svg", "idiom": "universal"}], "info": info,
    "properties": {"preserves-vector-representation": True, "template-rendering-intent": "template"}}, indent=2))

# The icon keeps the picture's own placing: white on black, in all three appearances.
S = 1024 * 4
im = Image.new("L", (S, S), 0); dr = ImageDraw.Draw(im)
for p in paths: dr.polygon([(x * S / W, y * S / W) for x, y in flat(p)], fill=255)
icon = im.resize((1024, 1024), Image.LANCZOS)
for name in ("AppIcon", "AppIcon-dark", "AppIcon-tinted"):
    icon.convert("RGB").save(root / f"Icon.xcassets/AppIcon.appiconset/{name}.png")
err = np.abs(np.array(im.resize((W, W), Image.LANCZOS)).astype(int) - np.array(src)).astype(float)
print("shapes", len(paths), "curves", sum(len(s) for _, s in paths), "mean diff", err.mean().round(3), "pixels off by half", int((err > 128).sum()))
