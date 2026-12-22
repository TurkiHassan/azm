"""Renders one film.

blender -b --factory-startup --python render.py -- <work folder> <number> [--stills 0,.5,1] [--part 0/2] [--size 1280]

The work folder holds athlete.npz (athlete.py) and gear/ (export-gym3d.mjs). Frames go to frames/<number>/.
"""
import argparse
import shutil
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import films
import pose
import studio

FPS = 30


class Room:
    def __init__(self, folder, body):
        self.folder, self.body = folder, body
        self.rod, self.box = studio.rod, studio.box

    def gear(self, name, **options):
        return studio.Gear(self.folder, name, **options)


def timeline(film):
    """(where the repetition is, whose turn it is) on every frame. It ends where it began, so the film loops."""
    # Out and back take the same number of whole frames, so the way back is the way out in reverse and is drawn once.
    way, hold, rest = (round(x * FPS) / FPS for x in ((film.out + film.back) / 2, film.hold, film.rest))
    keys = film.keys or [(0, 0), (way, 1), (way + hold, 1), (2 * way + hold, 0), (2 * way + hold + rest, 0)]
    for side in (1, -1) if film.turns else (1,):
        for i in range(round(keys[-1][0] * FPS)):
            at = i / FPS
            k = next(k for k in range(len(keys) - 1) if keys[k + 1][0] > at + 1e-6)
            (t0, a), (t1, b) = keys[k], keys[k + 1]
            yield a + (b - a) * film.ease((at - t0) / (t1 - t0)), side


def main():
    p = argparse.ArgumentParser()
    p.add_argument("work", type=Path)
    p.add_argument("number")
    p.add_argument("--stills")
    p.add_argument("--near", help="look closely at a bone, e.g. wrist.L")
    p.add_argument("--part", default="0/1")
    p.add_argument("--size", type=int, default=1280)
    p.add_argument("--samples", type=int, default=40)
    a = p.parse_args(sys.argv[sys.argv.index("--") + 1:])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = studio.scene(a.size, a.size * 9 // 16, a.samples)
    figure = studio.Figure(a.work / "athlete.npz")
    body = pose.Body(figure)
    film = films.FILMS[a.number](Room(a.work / "gear", body))
    figure.light(film.heat)
    studio.camera(*film.camera)
    folder = a.work / "frames" / a.number
    folder.mkdir(parents=True, exist_ok=True)
    part, parts = map(int, a.part.split("/"))
    studio.floor(a.work, f"{a.number}-{part}")

    def shoot(t, path, side=1):
        args = (t, side) if film.turns else (t,)
        figure.move(body.solve(film.pose(*args)))
        if a.stills:
            print("arms", a.number, t, "miss mm", {k: round(x) for k, x in body.miss.items() if x > 2}, "forearm turn", {k: round(x) for k, x in body.roll.items()}, "upper arm turn", {k: round(x) for k, x in body.twist.items()})
        figure.effort(film.strain[0] + (film.strain[1] - film.strain[0]) * min(max(film.effort(t), 0), 1))
        if a.near:
            at = body.f.bones.index(a.near)
            spot = body.solve(film.pose(*args))[at] @ body.rest[a.near]
            eye = scene.camera
            eye.location = spot + (eye.location - spot).normalized() * 1.0
            eye.rotation_euler = (spot - eye.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)

    if a.stills:
        for t in a.stills.split(","):
            shoot(float(t), folder / f"still-{t}.png")
        return
    # A held position is drawn once and copied; frames that already exist are kept, so a stopped run can go on.
    first = {}
    for i, (t, side) in enumerate(timeline(film)):
        at = (round(t, 4), side if t > 1e-6 else 0)
        first.setdefault(at, i)
        if first[at] % parts != part:
            continue
        path = folder / f"{i:04d}.png"
        if first[at] != i:
            shutil.copyfile(folder / f"{first[at]:04d}.png", path)
        elif not path.exists():
            shoot(t, path, side)


if __name__ == "__main__":
    main()
