#!/usr/bin/env python3
"""Resize Design/art-src/*.png into Resources/Images/*.jpg (app-sized), and the app icon."""
import os, glob
from PIL import Image
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src, dst = os.path.join(root, "Design/art-src"), os.path.join(root, "Resources/Images")
os.makedirs(dst, exist_ok=True)
size = {"card": 1100, "detail": 1300, "hero": 1000, "ex": 560, "meal": 420, "avatar": 300}
for f in sorted(glob.glob(os.path.join(src, "*.png"))):
    name = os.path.splitext(os.path.basename(f))[0]
    im = Image.open(f).convert("RGB")
    if name == "app-icon":
        continue  # the app icon lives in Design/icon (ring-b.png and its variants)
    m = size.get(name.split("-")[0], 900)
    im.thumbnail((m, m), Image.LANCZOS)
    im.save(os.path.join(dst, name + ".jpg"), quality=86, optimize=True, progressive=True)
    print(name, im.size)
