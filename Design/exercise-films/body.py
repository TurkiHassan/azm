"""The athlete: MakeHuman's CC0 base mesh shaped into a muscular man with a featureless head."""
import json
from pathlib import Path
from urllib.request import urlretrieve

import bpy
import numpy as np
from mathutils import Vector

REVISION = "a8bc2d54ff0ac92e78ff71431b1023eda42bf482"
SOURCE = f"https://raw.githubusercontent.com/makehumancommunity/makehuman/{REVISION}/makehuman/data"
MACRO = "targets/macrodetails"
# MakeHuman's core mesh, rig, weights and shape targets are CC0.
SHAPE = {
    f"{MACRO}/caucasian-male-young.target": .34,
    f"{MACRO}/asian-male-young.target": .33,
    f"{MACRO}/african-male-young.target": .33,
    f"{MACRO}/universal-male-young-maxmuscle-averageweight.target": 1.0,
    f"{MACRO}/proportions/male-young-maxmuscle-averageweight-idealproportions.target": .8,
    "targets/torso/torso-vshape-incr.target": .35,
    "targets/torso/torso-muscle-pectoral-incr.target": .35,
    "targets/torso/torso-muscle-dorsi-incr.target": .35,
    **{f"targets/armslegs/{side}-{part}-incr.target": amount for side in "lr" for part, amount in (
        ("upperarm-shoulder-muscle", .45), ("upperarm-muscle", .35), ("lowerarm-muscle", .35),
        ("upperleg-muscle", .2), ("lowerleg-muscle", .35))},
}
FILES = ("3dobjs/base.obj", "rigs/default.mhskel", "rigs/default_weights.mhw", *SHAPE)


def fetch(cache):
    for name in FILES:
        path = cache / name
        if not path.is_file():
            path.parent.mkdir(parents=True, exist_ok=True)
            urlretrieve(f"{SOURCE}/{name}", path)


def load(cache):
    """Every MakeHuman vertex in metres (Z up, facing -Y), and the body's faces."""
    points, faces, group = [], [], ""
    for line in (cache / "3dobjs/base.obj").read_text().splitlines():
        if line.startswith("v "):
            points.append([float(n) for n in line.split()[1:4]])
        elif line.startswith("g "):
            group = line.split()[1]
        elif line.startswith("f ") and group == "body":
            faces.append([int(item.split("/")[0]) - 1 for item in line.split()[1:]])
    points = np.array(points)
    for name, amount in SHAPE.items():
        rows = np.array([[float(n) for n in line.split()] for line in (cache / name).read_text().splitlines()
                         if line and not line.startswith("#")])
        points[rows[:, 0].astype(int)] += rows[:, 1:] * amount
    return np.stack((points[:, 0], -points[:, 2], points[:, 1]), 1) / 10, faces


def rig_data(cache):
    rig = json.loads((cache / "rigs/default.mhskel").read_text())
    weights = json.loads((cache / "rigs/default_weights.mhw").read_text())["weights"]
    return rig, weights


def mesh_object(name, points, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in points], [], [tuple(f) for f in faces])
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj
