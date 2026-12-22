"""Builds the resting athlete once: head, relief, muscle map and skin weights. Saved as a .npz the renderer loads."""
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import body
import muscles

VOXEL = .0036
HEAD = Vector((0, -.045, .80))


def harmonics(d):
    x, y, z = d.T
    terms = [x ** a * y ** b * z ** c for a in range(4) for b in range(4 - a) for c in range(4 - a - b) if a % 2 == 0]
    return np.stack(terms, 1)


def mannequin_head(tree):
    """A smooth head: the real one's outline with the face, ears and nose averaged away."""
    n = 1500
    k = np.arange(n) + .5
    z = 1 - 2 * k / n
    a = np.pi * (1 + 5 ** .5) * k
    d = np.stack((np.cos(a) * np.sqrt(1 - z * z), np.sin(a) * np.sqrt(1 - z * z), z), 1)
    keep, r = [], []
    for way in d:
        hit = tree.ray_cast(HEAD + Vector(way) * .5, -Vector(way), .5)[0]
        ear = abs(way[0]) > .80 and -.6 < way[2] < .3
        nose = way[1] < -.80 and -.75 < way[2] < .12
        if hit is not None and way[2] > -.62 and not ear and not nose:
            keep.append(way)
            r.append((hit - HEAD).length)
    keep, r = np.array(keep), np.array(r)
    # Below the jaw the head runs into the neck: keep that side round.
    under = d[d[:, 2] < -.75]
    rows = np.vstack((harmonics(keep), harmonics(under) * .3))
    fit = np.linalg.lstsq(rows, np.concatenate((r, np.full(len(under), .078 * .3))), rcond=None)[0]
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=6, radius=1)
    pts = np.array([v.co for v in bm.verts])
    pts /= np.linalg.norm(pts, axis=1)[:, None]
    pts = np.array(HEAD) + pts * (harmonics(pts) @ fit)[:, None] * 1.03
    faces = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return pts, faces


def remeshed(points, faces, tree):
    keep = [f for f in faces if points[f][:, 2].mean() < min(.785, .772 + 1.2 * (points[f][:, 1].mean() + .03))]
    used = sorted({i for f in keep for i in f})
    index = {i: k for k, i in enumerate(used)}
    trunk = body.mesh_object("athlete", points[used], [[index[i] for i in f] for f in keep])
    bpy.context.view_layer.objects.active = trunk
    trunk.modifiers.new("smooth", "SUBSURF").levels = 2
    bpy.ops.object.modifier_apply(modifier="smooth")
    bm = bmesh.new()
    bm.from_mesh(trunk.data)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    head_points, head_faces = mannequin_head(tree)
    verts = [bm.verts.new(p) for p in head_points]
    for f in head_faces:
        bm.faces.new([verts[i] for i in f])
    bm.to_mesh(trunk.data)
    bm.free()
    trunk.data.remesh_voxel_size = VOXEL
    trunk.data.remesh_voxel_adaptivity = 0
    trunk.select_set(True)
    bpy.ops.object.voxel_remesh()
    return trunk


def neighbours(mesh):
    e = np.empty(len(mesh.edges) * 2, np.int64)
    mesh.edges.foreach_get("vertices", e)
    a, b = e.reshape(-1, 2).T
    count = len(mesh.vertices)
    degree = np.bincount(np.concatenate((a, b)), minlength=count)

    def average(values):
        total = np.zeros_like(values)
        np.add.at(total, a, values[b])
        np.add.at(total, b, values[a])
        return total / (degree if values.ndim == 1 else degree[:, None])

    return average


def read(mesh, what):
    out = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get(what, out)
    return out.reshape(-1, 3)


def main(cache, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body.fetch(cache)
    points, faces = body.load(cache)
    rig, weights = body.rig_data(cache)
    joints = {name: points[ids].mean(0) for name, ids in rig["joints"].items()}
    heads = {name: joints[b["head"]] for name, b in rig["bones"].items()}
    source = BVHTree.FromPolygons([tuple(p) for p in points], faces)

    obj = remeshed(points, faces, source)
    mesh = obj.data
    average = neighbours(mesh)
    p = read(mesh, "co")
    seam = np.exp(-((p[:, 2] - .735 - .9 * (p[:, 1] + .03)) / .04) ** 2) * (np.abs(p[:, 0]) < .1)
    head = (p[:, 2] > .72) & (np.abs(p[:, 0]) < .12)
    for step in range(60):
        pull = np.clip(.12 * (step < 6) + .5 * seam + .2 * head * (step < 20), 0, .6)
        p += (average(p) - p) * pull[:, None]
    mesh.vertices.foreach_set("co", p.ravel())
    mesh.update()

    # Muscles: measured on the left, read for both sides.
    skin = muscles.Skin(BVHTree.FromObject(obj, bpy.context.evaluated_depsgraph_get()), {k[:-2]: v for k, v in heads.items() if k.endswith(".L")})
    half = np.stack((np.abs(p[:, 0]), p[:, 1], p[:, 2]), 1)
    order, q, along, across = muscles.measure(half, skin)
    rank = np.argsort(q, axis=0)
    at = np.arange(len(p))
    first, second = rank[0], rank[1]
    q1, q2 = q[first, at], q[second, at]
    height = np.array([muscles.MUSCLES[m][2] for m in order])[first]
    inside = muscles.smooth((1.55 - q1) / .55)
    groove = (1 - muscles.smooth((q2 - q1) / .34)) * muscles.smooth((1.9 - q1) / .5)
    t = along[first, at]
    relief = height * np.sqrt(np.clip(1 - (q1 / 1.5) ** 2, 0, 1)) * (.35 + .65 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1))) - .0042 * groove
    for _ in range(3):
        relief += (average(relief) - relief) * .5
    normal = read(mesh, "normal")
    p += normal * relief[:, None]
    mesh.vertices.foreach_set("co", p.ravel())
    mesh.update()

    # Skin weights come from the nearest spot on MakeHuman's own surface.
    bones = list(rig["bones"])
    table = np.zeros((len(points), len(bones)), np.float32)
    for name, rows in weights.items():
        if name in rig["bones"] and rows:
            r = np.array(rows)
            table[r[:, 0].astype(int), bones.index(name)] = r[:, 1]
    triangles = [t for f in faces for t in ([f[0], f[1], f[2]], [f[0], f[2], f[3]])[: len(f) - 2]]
    tree = BVHTree.FromPolygons([tuple(c) for c in points], triangles)
    tri, where = np.empty(len(p), np.int64), np.empty((len(p), 3))
    for i, c in enumerate(p):
        spot, _, tri[i], _ = tree.find_nearest(Vector(c))
        where[i] = spot
    corners = np.array(triangles)[tri]
    a, b, c = (points[corners[:, k]] for k in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) + 1e-12
    share = np.stack((np.linalg.norm(np.cross(b - where, c - where), axis=1), np.linalg.norm(np.cross(c - where, a - where), axis=1),
                      np.linalg.norm(np.cross(a - where, b - where), axis=1)), 1) / area[:, None]
    w = (table[corners] * share[:, :, None]).sum(1)
    for _ in range(14):
        w += (average(w) - w) * .5
    keep = np.argsort(-w, axis=1)[:, :6]
    top = np.take_along_axis(w, keep, 1)
    top /= top.sum(1, keepdims=True)

    count = np.empty(len(mesh.polygons), np.int32)
    mesh.polygons.foreach_get("loop_total", count)
    loops = np.empty(count.sum(), np.int32)
    mesh.loops.foreach_get("vertex_index", loops)
    np.savez_compressed(
        out, points=p.astype(np.float32), loops=loops, count=count, bone=keep.astype(np.int16), weight=top.astype(np.float32),
        muscle=first.astype(np.int16), second=second.astype(np.int16), q=q1.astype(np.float32), q2=q2.astype(np.float32),
        inside=inside.astype(np.float32), groove=groove.astype(np.float32), along=t.astype(np.float32),
        across=across[first, at].astype(np.float32), order=np.array(order), bones=np.array(bones),
        parents=np.array([rig["bones"][n]["parent"] or "" for n in bones]),
        heads=np.array([joints[rig["bones"][n]["head"]] for n in bones]), tails=np.array([joints[rig["bones"][n]["tail"]] for n in bones]))
    print("athlete:", len(p), "points,", len(order), "muscles")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    main(Path(args[0]), Path(args[1]))
