"""The films: what stands in the room, how the athlete moves, which muscles light up, where the camera is.

Each entry is a function that sets the room and returns a Film. `pose(t)` runs from 0 (the start of a repetition)
to 1 (its far end) and moves the equipment along with him.
"""
from dataclasses import dataclass
from math import cos, pi, radians, sin

from mathutils import Matrix, Vector

from pose import FRONT, RIGHT, SIDES, UP, about, ankle, both, grip, palm, smoothstep, sole, v

FILMS = {}


@dataclass
class Film:
    heat: dict
    pose: object
    camera: tuple                       # target, azimuth, elevation, width
    out: float = 1.6                    # seconds from 0 to 1
    hold: float = .35
    back: float = 1.3
    rest: float = .45
    strain: tuple = (.82, 1)            # how strongly the muscle glows at 0 and at 1
    keys: list = None                   # (seconds, place) for moves with more than two ends
    turns: bool = False                 # the other side takes the next repetition: pose(t, side)
    effort: object = lambda t: t
    ease: object = smoothstep


def film(number):
    def keep(make):
        FILMS[number] = make
        return make
    return keep


def move(x=0, y=0, z=0, turn=None):
    return Matrix.Translation((x, y, z)) @ (turn or Matrix.Identity(4))


class Bar:
    """An Olympic bar with a 20 and a 10 on each side. `to` is the middle of the shaft."""

    def __init__(self, room, plates=("plate-20", "plate-10")):
        self.parts = [(room.gear("barbell"), Matrix.Translation((0, 0, -.034)))]
        for sign in (1, -1):
            x = .655
            for name in plates:
                half = .027 if name == "plate-20" else .018
                x += half
                # Plates are built standing with their face to the front: turn the face outward.
                self.parts.append((room.gear(name), Matrix.Translation((sign * x, 0, 0)) @ Matrix.Rotation(sign * pi / 2, 4, "Z") @ Matrix.Translation((0, 0, -.225))))
                x += half + .001

    def to(self, y, z, x=0, turn=None):
        for gear, offset in self.parts:
            gear.place(move(x, y, z, turn) @ offset)


@film("0025")
def bench_press(room):
    room.gear("flat-bench")
    bar = Bar(room)
    pad = .4445

    def pose(t):
        y, z = .295 - .115 * t, 1.075 - .360 * t
        bar.to(y, z)
        return {"hips": (-.265, pad + .098), "lean": -90, "spine": -9, "neck": 12, "reach": 4 - 14 * t,
                "hands": both(lambda s: grip((s * .40, y, z), (-s, 0, 0), bend=14)),
                "elbows": both(lambda s: v(s * .9, .0, .0)),
                "feet": both(lambda s: sole(.30, -.74, heel=0, out=14)),
                "knees": both(lambda s: v(s * .42, -1.2, .9))}

    return Film({"chest": 1, "upper chest": 1, "triceps": .5, "front delts": .55}, pose, ((0, -.02, .56), -38, 24, 3.35))


@film("0085")
def romanian_deadlift(room):
    bar = Bar(room)

    def pose(t):
        lean = 4 + 72 * t
        hips = (.03 + .235 * t, .925 - .055 * t)
        y = -.125 - .035 * t
        p = {"hips": hips, "lean": lean, "spine": -6 + 2 * t, "neck": -4 - 24 * t, "elbows": both(lambda s: v(s * .6, .5, 1))}
        z = room.body.hang(p, .285, y)
        bar.to(y, z)
        return {**p, "hands": both(lambda s: grip((s * .285, y, z), (-s, 0, 0))),
                "feet": both(lambda s: sole(.125, -.10, out=8)),
                "knees": both(lambda s: v(s * .20, -1.2, .55))}

    return Film({"hamstrings": 1, "glutes": .9, "lower back": .5}, pose, ((0, .02, .86), 142, 10, 3.5), strain=(.7, 1))


@film("0027")
def bent_over_row(room):
    bar = Bar(room)

    def pose(t):
        lean = 62
        y, z = -.36 + .24 * t, .52 + .27 * t
        bar.to(y, z)
        return {"hips": (.24, .86), "lean": lean, "spine": -8 - 4 * t, "neck": -26, "reach": 8 - 22 * t,
                "hands": both(lambda s: grip((s * .33, y, z), (-s, 0, 0))),
                "elbows": both(lambda s: v(s * (.62 - .1 * t), .45 + .3 * t, 1.0 + .4 * t)),
                "feet": both(lambda s: sole(.16, -.10, out=10)),
                "knees": both(lambda s: v(s * .24, -1.2, .55))}

    return Film({"upper back": 1, "lats": 1, "traps": .8, "rear delts": .6, "biceps": .5, "forearms": .35}, pose,
                ((0, -.04, .66), 148, 22, 3.2), out=1.2, back=1.5, strain=(.75, 1))


@film("0047")
def incline_press(room):
    room.gear("incline-bench")
    bar = Bar(room)

    def pose(t):
        y, z = .10 - .085 * t, 1.425 - .315 * t
        bar.to(y, z)
        return {"hips": (-.22, .56), "lean": -52, "spine": -8, "neck": 10, "reach": 4 - 12 * t,
                "hands": both(lambda s: grip((s * .40, y, z), (-s, 0, 0), bend=12)),
                "elbows": both(lambda s: v(s * .95, .05, .55)),
                "feet": both(lambda s: sole(.30, -.72, out=14)),
                "knees": both(lambda s: v(s * .42, -1.2, .9))}

    return Film({"upper chest": 1, "chest": .7, "front delts": .75, "triceps": .5}, pose, ((0, .0, .74), -38, 18, 3.5))


@film("0334")
def lateral_raise(room):
    bells = {s: room.gear("dumbbell-10") for s in "LR"}

    def pose(t):
        a = radians(8 + 78 * t)
        hands = {}
        for s, sign in (("L", 1), ("R", -1)):
            reach = .60
            p = v(sign * (.215 + reach * sin(a)), -.07 - .05 * sin(a), 1.40 - reach * cos(a))
            # The bell hangs across the palm, thumb side a little lower at the top.
            thumb = v(0, -1, -.12 * t)
            hands[s] = grip(p, thumb, radius=.016)
            axis = thumb.normalized()
            bells[s].place(Matrix.Translation(p) @ RIGHT.rotation_difference(axis).to_matrix().to_4x4() @ Matrix.Translation((0, 0, -.0745)))
        return {"hips": (.0, .925), "lean": 5, "spine": 0, "neck": 0, "shrug": 0, "hands": hands,
                "elbows": both(lambda s: v(s * 1.0, .6, 1.0 + .5 * t)),
                "feet": both(lambda s: sole(.12, -.09, out=9)),
                "knees": both(lambda s: v(s * .2, -1.2, .5))}

    return Film({"side delts": 1, "front delts": .35, "traps": .4}, pose, ((0, 0, .90), 24, 7, 3.5), out=1.2, back=1.5, strain=(.65, 1))


@film("0662")
def push_up(room):
    def pose(t):
        # The body turns about the toes in one straight line.
        toe = v(0, .86, 0)
        a = radians(17.5 - 13.0 * t)
        way = v(0, -cos(a), sin(a))
        hips = toe + way * .885 + v(0, sin(a), cos(a)) * .095
        return {"hips": hips, "lean": 90 - (17.5 - 13.0 * t) - 1, "spine": -2, "neck": -14, "reach": 8 - 18 * t,
                "hands": both(lambda s: palm((s * .285, -.545, 0), (-s * .1, -1, 0))),
                "elbows": both(lambda s: v(s * (.70 + .1 * t), .05, .55)),
                "feet": both(lambda s: sole(.10, .86, heel=74 - 8 * t, out=0)),
                "knees": both(lambda s: v(s * .12, .2, -2))}

    return Film({"chest": 1, "upper chest": .8, "triceps": .7, "front delts": .6, "abs": .3}, pose, ((0, .10, .24), 58, 14, 2.6), out=1.3, back=1.1)


# ---------------------------------------------------------------- barbell

FEET = dict(x=.125, y=-.10, out=9)


def stand(**more):
    f = {**FEET, **more}
    return {"feet": both(lambda s: sole(**f)), "knees": both(lambda s: v(s * f["x"] * 1.5, -1.4, .55))}


@film("0031")
def barbell_curl(room):
    bar = Bar(room, ("plate-10",))

    def pose(t):
        a = radians(10 + 128 * t)
        y, z = -.030 - .345 * sin(a), 1.135 - .345 * cos(a)
        bar.to(y, z)
        return {"hips": (0, .925), "lean": 1 - 2 * t, "spine": -2, "neck": 2, **stand(),
                "hands": both(lambda s: grip((s * .235, y, z), (s, 0, 0), bend=-8 * t)),
                "elbows": both(lambda s: v(s * .27, .6, .55))}

    return Film({"biceps": 1, "brachialis": .8, "forearms": .5}, pose, ((0, -.05, .90), 32, 8, 3.4), out=1.2, back=1.5, strain=(.7, 1))


@film("0032")
def deadlift(room):
    bar = Bar(room)
    knees = both(lambda s: v(s * .34, -1.2, .6))

    def pose(t):
        # From the floor: the knees open first, then the hips drive through.
        u = 1 - t
        p = {"hips": (.015 + .345 * u ** 1.15, .925 - .365 * u ** 1.25), "lean": 2 + 56 * u, "spine": -5, "neck": -4 - 18 * u,
             "elbows": both(lambda s: v(s * .6, .5, 1))}
        y = -.125 - .02 * sin(pi * t)
        z = max(.225, room.body.hang(p, .30, y))
        bar.to(y, z)
        return {**p, **stand(x=.14), "knees": knees, "hands": both(lambda s: grip((s * .30, y, z), (-s, 0, 0)))}

    return Film({"glutes": 1, "hamstrings": .85, "lower back": .8, "quads": .45, "traps": .3}, pose, ((0, .02, .84), 128, 10, 3.5), out=1.3, back=1.5)


@film("0043")
def back_squat(room):
    bar = Bar(room)

    def pose(t):
        p = {"hips": (.01 + .245 * t, .925 - .46 * t), "lean": 8 + 30 * t, "spine": -6, "neck": -4 - 16 * t}
        at = room.body.on(p, "spine01", 0, .098, .612)
        bar.to(at.y, at.z)
        return {**p, "feet": both(lambda s: sole(.19, -.09, out=20)), "knees": both(lambda s: v(s * .75, -1.2, .6)),
                "hands": both(lambda s: grip((s * .39, at.y, at.z), (-s, 0, 0), bend=22)),
                "elbows": both(lambda s: v(s * .52, at.y + .25, at.z - .8))}

    return Film({"quads": 1, "glutes": .9, "hamstrings": .45, "lower back": .3, "calves": .25}, pose, ((0, .04, .86), 38, 8, 3.55), out=1.5, back=1.3)


# ---------------------------------------------------------------- dumbbells

class Bells:
    """A pair of dumbbells that follow the hands. `take` also returns the grips."""

    def __init__(self, room, name="dumbbell-10"):
        self.height = .0745 if name == "dumbbell-10" else .0865
        self.gear = {s: room.gear(name) for s, _ in SIDES}

    def put(self, s, point, way):
        turn = RIGHT.rotation_difference(Vector(way).normalized()).to_matrix().to_4x4()
        self.gear[s].place(Matrix.Translation(point) @ turn @ Matrix.Translation((0, 0, -self.height)))

    def take(self, at, thumb, bend=0):
        """`at(sign)` is where each hand holds, `thumb(sign)` where its thumb points."""
        hands = {}
        for s, sign in SIDES:
            p, w = Vector(at(sign)), Vector(thumb(sign))
            self.put(s, p, w)
            hands[s] = grip(p, w, bend=bend, radius=.016)
        return hands


@film("0293")
def dumbbell_row(room):
    bells = Bells(room)

    def pose(t):
        return {"hips": (.24, .86), "lean": 60, "spine": -8 - 3 * t, "neck": -26, "reach": 6 - 20 * t, **stand(x=.15),
                "hands": bells.take(lambda s: v(s * (.23 + .03 * t), -.30 + .25 * t, .55 + .28 * t), lambda s: v(-s * .15, -1, -.1)),
                "elbows": both(lambda s: v(s * .45, .8, 1.6))}

    return Film({"upper back": 1, "lats": 1, "traps": .6, "rear delts": .6, "biceps": .5, "forearms": .35}, pose, ((0, -.02, .72), 148, 20, 3.1), out=1.2, back=1.5, strain=(.75, 1))


def curl(room, hammer):
    bells = Bells(room)

    def pose(t):
        a = radians(8 + 128 * t)
        y, z = -.015 - .335 * sin(a), 1.13 - .335 * cos(a)
        turn = 0 if hammer else min(1, t * 1.6)
        way = lambda s: v(s * sin(turn * pi / 2), -cos(turn * pi / 2) * cos(a), -cos(turn * pi / 2) * sin(a) if t < .01 else cos(turn * pi / 2) * -sin(a) * -1)
        return {"hips": (0, .925), "lean": 1, "spine": -2, "neck": 2, **stand(),
                "hands": bells.take(lambda s: v(s * (.275 - .02 * t), y, z), way), "elbows": both(lambda s: v(s * .27, .6, .55))}

    return pose


@film("0294")
def dumbbell_curl(room):
    return Film({"biceps": 1, "brachialis": .7, "forearms": .45}, curl(room, False), ((0, -.05, .90), 30, 8, 3.4), out=1.2, back=1.5, strain=(.7, 1))


@film("0313")
def hammer_curl(room):
    return Film({"brachialis": 1, "biceps": .8, "forearms": .8}, curl(room, True), ((0, -.05, .90), 40, 8, 3.4), out=1.2, back=1.5, strain=(.7, 1))


@film("0426")
def overhead_press(room):
    bells = Bells(room)

    def pose(t):
        return {"hips": (0, .925), "lean": 1, "spine": -5, "neck": 0, **stand(x=.14),
                "hands": bells.take(lambda s: v(s * (.335 - .10 * t), -.045 + .02 * t, 1.42 + .63 * t), lambda s: v(-s, -.12, 0), bend=6),
                "elbows": both(lambda s: v(s * (.75 + .3 * t), -.12, .7 + .5 * t))}

    return Film({"front delts": 1, "side delts": .8, "triceps": .6, "traps": .35}, pose, ((0, 0, 1.05), 24, 7, 4.05), out=1.2, back=1.4, strain=(.75, 1))


@film("1459")
def dumbbell_deadlift(room):
    bells = Bells(room)

    def pose(t):
        p = {"hips": (.02 + .235 * t, .925 - .055 * t), "lean": 4 + 72 * t, "spine": -6 + 2 * t, "neck": -4 - 24 * t, "elbows": both(lambda s: v(s * .6, .5, 1))}
        y = -.13 - .03 * t
        z = room.body.hang(p, .20, y)
        return {**p, **stand(), "hands": bells.take(lambda s: v(s * .20, y, z), lambda s: v(-s, -.25, 0))}

    return Film({"hamstrings": 1, "glutes": .9, "lower back": .5}, pose, ((0, .02, .86), 142, 10, 3.4), strain=(.7, 1))


@film("1760")
def goblet_squat(room):
    bell = room.gear("dumbbell-20")

    def pose(t):
        p = {"hips": (.0 + .20 * t, .925 - .47 * t), "lean": 3 + 20 * t, "spine": -4, "neck": -2 - 10 * t}
        at = room.body.on(p, "spine01", 0, -.27, .47)
        # The bell stands upright; both palms hold its upper head from below.
        bell.place(Matrix.Translation(at) @ Matrix.Rotation(pi / 2, 4, "Y") @ Matrix.Translation((0, 0, -.0865)))
        return {**p, "feet": both(lambda s: sole(.20, -.09, out=22)), "knees": both(lambda s: v(s * .85, -1.2, .6)),
                "hands": both(lambda s: palm((s * .066, at.y + .01, at.z + .045), (-s * .15, -.35, 1), normal=(-s, 0, .55), close=.25)),
                "elbows": both(lambda s: v(s * .30, at.y + .25, at.z - .9))}

    return Film({"quads": 1, "glutes": .85, "hamstrings": .35, "adductors": .4}, pose, ((0, 0, .86), 34, 8, 3.4), out=1.5, back=1.3)


@film("2960")
def dumbbell_split_squat(room):
    bells = Bells(room)
    return split_squat_film(room, bells)


def split_squat_film(room, bells=None):
    def pose(t):
        p = {"hips": (.06, .845 - .345 * t), "lean": 6 + 4 * t, "spine": -4, "neck": 0, "elbows": both(lambda s: v(s * .5, .7, .9))}
        z = p["hips"][1] - .925 + .785
        hands = bells.take(lambda s: v(s * .29, .02 - .02 * t, z), lambda s: v(0, -1, 0)) if bells else \
            both(lambda s: grip((s * .16, -.02, z + .24), (-s * .3, -.4, 1), radius=.012, close=.5))
        return {**p, "hands": hands, "feet": {"L": sole(.10, -.44, out=4), "R": {**sole(.10, .44, heel=42 + 12 * t, out=2)}},
                "knees": {"L": v(.13, -1.6, .5), "R": v(-.11, -.9, -.6)},
                **({} if bells else {"elbows": both(lambda s: v(s * .9, .35, z + .3))})}

    return Film({"quads": 1, "glutes": .85, "hamstrings": .4, "adductors": .35}, pose, ((0, 0, .82), 62, 8, 3.4), out=1.4, back=1.2)


@film("0781")
def split_squat(room):
    return split_squat_film(room)


@film("2982")
def floor_press(room):
    bells = Bells(room)

    def pose(t, side):
        up = {"L": t if side > 0 else 0, "R": t if side < 0 else 0}
        hands = {}
        for s, sign in SIDES:
            u = up[s]
            p, w = v(sign * (.40 - .16 * u), .17 + .09 * u, .345 + .335 * u), v(-sign, -.25, 0)
            bells.put(s, p, w)
            hands[s] = grip(p, w, bend=8, radius=.016)
        return {"hips": (-.22, .100), "lean": -90, "spine": -2, "neck": 6, "hands": hands, "elbows": both(lambda s: v(s * 1.0, .0, -.5)),
                "feet": both(lambda s: sole(.13, -.72, out=6)), "knees": both(lambda s: v(s * .16, -.7, 1.4))}

    return Film({"chest": 1, "upper chest": .6, "triceps": .7, "front delts": .5}, pose, ((0, -.12, .30), -42, 26, 2.7), out=.9, hold=.2, back=.9, rest=.1, turns=True)


@film("4742")
def hip_thrust(room):
    bench = room.gear("bench")
    bench.place(move(0, .62, 0, Matrix.Rotation(pi / 2, 4, "Z")))
    bell = room.gear("dumbbell-20")

    def pose(t):
        # He turns about his shoulder blades, which rest on the pad.
        a = radians(-34 + 34 * t)
        back = v(0, .50, .455 + .09)
        hips = back + v(0, -cos(a) * .47, sin(a) * .47)
        p = {"hips": hips, "lean": -90 - (-34 + 34 * t), "spine": 4 - 4 * t, "neck": 30 - 14 * t}
        at = room.body.on(p, "root", 0, -.215, .10)
        bell.place(Matrix.Translation(at) @ Matrix.Translation((0, 0, -.0865)))
        return {**p, "hands": both(lambda s: palm((s * .13, at.y + .02, at.z + .07), (-s * .5, -1, .1), normal=(-s * .35, 0, -1), close=.35)),
                "elbows": both(lambda s: v(s * .9, .4, .5)), "feet": both(lambda s: sole(.15, -.50, out=10)), "knees": both(lambda s: v(s * .24, -.6, 1.8))}

    return Film({"glutes": 1, "hamstrings": .55, "quads": .35, "adductors": .3}, pose, ((0, .08, .42), 62, 14, 2.75), out=1.0, back=1.2, strain=(.65, 1))


@film("0549")
def kettlebell_swing(room):
    bell = room.gear("kettlebell")

    def pose(t):
        u = 1 - t
        p = {"hips": (.0 + .22 * u, .925 - .10 * u), "lean": 2 + 60 * u, "spine": -5, "neck": -2 - 20 * u, "elbows": both(lambda s: v(s * .6, .2, .9))}
        a = radians(-22 + 102 * t)
        sh = room.body.on(p, "spine01", 0, -.018, .563)
        way = v(0, -sin(a), -cos(a))
        at = sh + way * .555
        bell.place(Matrix.Translation(at) @ Matrix.Rotation(-a, 4, "X") @ Matrix.Translation((0, 0, -.262)))
        return {**p, "feet": both(lambda s: sole(.21, -.09, out=14)), "knees": both(lambda s: v(s * .34, -1.4, .55)),
                "hands": both(lambda s: grip(at + v(s * .028, 0, 0), (-s, 0, 0), radius=.017))}

    return Film({"glutes": 1, "hamstrings": .85, "lower back": .5, "abs": .35}, pose, ((0, -.12, .84), 118, 8, 3.4), out=.62, hold=.1, back=.70, rest=.06, strain=(.8, 1),
                effort=lambda t: 1 - abs(2 * t - .8))


# ---------------------------------------------------------------- machines and cable

def handle(gear, part, t, sign):
    """The middle and direction of the half of a moving handle on one side, wherever the gear stands."""
    import numpy as np
    points = gear.points(part, t)
    points = points[points[:, 0] * sign > 0]
    middle = (points.max(0) + points.min(0)) / 2
    way = np.linalg.svd(points - points.mean(0), full_matrices=False)[2][0]
    turn = gear.root.matrix_world
    return turn @ Vector(middle), (turn.to_3x3() @ Vector(way)).normalized()


@film("2330")
def lat_pulldown(room):
    gear = room.gear("lat-pulldown", skip=("label", "digit"))
    half = Matrix.Rotation(pi, 4, "Z")
    gear.place(half)

    def pose(t):
        pull = .15 + .72 * t
        gear.sweep(pull)
        hands = {}
        for s, sign in SIDES:
            at, way = handle(gear, "lat bar (grip)", pull, -sign)
            hands[s] = grip(at, way if way.z > 0 else -way, radius=.016)
        return {"hips": (.47, .640), "lean": -4 - 12 * t, "spine": 2 - 8 * t, "neck": -8, "reach": 2 - 10 * t, "hands": hands,
                "elbows": both(lambda s: v(s * .9, .35, .2)), "feet": both(lambda s: sole(.17, -.05, heel=14, out=6)),
                "knees": both(lambda s: v(s * .2, -.6, .9))}

    return Film({"lats": 1, "upper back": .6, "rear delts": .5, "biceps": .5, "traps": .35}, pose, ((0, .10, 1.08), 142, 8, 4.3), out=1.2, back=1.5, strain=(.7, 1))


def end_of(gear, t):
    p = gear.points("carabiner (zinc)", t)
    return gear.root.matrix_world @ Vector((p.max(0) + p.min(0)) / 2)


@film("0241")
def pushdown(room):
    gear = room.gear("cable-high", skip=("label", "d-handle", "carabiner (cover)"))
    gear.place(move(0, -.98, 0, Matrix.Rotation(pi, 4, "Z")))
    bar = [room.rod("V bar", (0, 0, 0), (sign * .115, 0, -.075), .0135, "steel") for sign in (1, -1)] + [room.rod("Link", (0, 0, 0), (0, 0, .07), .008, "steel")]
    rest = [b.matrix_world.copy() for b in bar]
    first = [end_of(gear, 0), end_of(gear, .5)]

    def pose(t):
        a = radians(82 - 66 * t)
        y, z = -.055 - .335 * sin(a), 1.125 - .335 * cos(a)
        # How far the cable is drawn out follows from the height of the handle.
        pull = .5 * (z + .06 - first[0].z) / (first[1].z - first[0].z)
        gear.sweep(pull)
        at = end_of(gear, max(0, pull)) - v(0, 0, .07)
        for b, r in zip(bar, rest):
            b.matrix_world = Matrix.Translation(at) @ r
        return {"hips": (.10, .915), "lean": 12, "spine": 2, "neck": -6, **stand(),
                "hands": both(lambda s: grip(at + v(s * .066, 0, -.043), (-s, 0, .65))), "elbows": both(lambda s: v(s * .24, .9, .75))}

    return Film({"triceps": 1, "forearms": .3}, pose, ((0, -.25, 1.10), 118, 7, 4.5), out=1.1, back=1.4, strain=(.7, 1))


@film("1323")
def seated_row(room):
    gear = room.gear("cable-low", skip=("label", "d-handle", "carabiner (cover)"))
    gear.place(move(0, -1.55, 0, Matrix.Rotation(pi, 4, "Z")))
    room.box("Seat", (0, .22, .30), (.34, .62, .08), "pad", .025)
    room.box("Post", (0, .22, .15), (.09, .44, .24), "frame", .01)
    room.box("Foot", (0, .22, .025), (.44, .60, .05), "frame", .01)
    room.box("Rail", (0, -.30, .045), (.08, .70, .06), "frame", .01)
    room.box("Foot plate", (0, -.62, .19), (.52, .03, .28), "dark", .008).rotation_euler.x = radians(-14)
    first = [end_of(gear, 0), end_of(gear, .5)]
    ropes = [room.rod("Rope", (0, 0, 0), (0, 0, 1), .0135, "dark") for _ in "LR"]
    knots = [room.rod("Knot", (0, -.022, 0), (0, .022, 0), .024, "dark") for _ in "LR"]

    def pose(t):
        z = first[0].z
        y = -.40 + .36 * t
        pull = .5 * (y - .10 - first[0].y) / (first[1].y - first[0].y)
        gear.sweep(pull)
        at = end_of(gear, max(0, pull))
        hands = {}
        for (s, sign), rope, knot in zip(SIDES, ropes, knots):
            tip = v(sign * (.10 + .09 * t), at.y + .20, z - .01)
            way = tip - at
            rope.matrix_world = Matrix.Translation(at) @ way.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Diagonal((1, 1, way.length, 1))
            knot.matrix_world = Matrix.Translation(tip) @ way.to_track_quat("Y", "Z").to_matrix().to_4x4()
            hands[s] = grip(at + way * .82, -way + v(0, 0, .12), radius=.0135)
        return {"hips": (.26, .435), "lean": 6 - 12 * t, "spine": 2 - 8 * t, "neck": -2, "reach": 8 - 22 * t, "hands": hands,
                "elbows": both(lambda s: v(s * .42, 1.2, .35)), "feet": both(lambda s: sole(.13, -.545, tilt=-68, z=.235, out=4)),
                "knees": both(lambda s: v(s * .17, -.4, 1.5))}

    return Film({"upper back": 1, "lats": .8, "traps": .7, "rear delts": .6, "biceps": .5, "forearms": .3}, pose, ((0, -.45, .82), 128, 14, 4.4), out=1.1, back=1.4, strain=(.7, 1))


@film("0585")
def leg_extension(room):
    gear = room.gear("leg-extension", skip=("label", "digit"))
    gear.place(move(-.255, 0, 0))

    def pose(t):
        gear.sweep(t)
        p = gear.points("shin roller (vinyl)", t)
        roller = v(0, (p[:, 1].max() + p[:, 1].min()) / 2, (p[:, 2].max() + p[:, 2].min()) / 2)
        knee = v(0, -.345, .775)
        way = roller - knee
        # The roller presses on the front of the shin just above the foot.
        a = math_asin(.102 / way.length)
        shin = (Matrix.Rotation(a, 3, "X") @ way).normalized()
        foot = knee + shin * .425
        return {"hips": (.075, .775), "lean": -14, "spine": 4, "neck": 8,
                "hands": both(lambda s: grip((s * .262, .10, .70), (0, -1, 0), radius=.016)), "elbows": both(lambda s: v(s * .6, .9, .8)),
                "feet": both(lambda s: ankle(foot + v(s * .115, 0, 0), flex=6)), "knees": both(lambda s: knee + v(s * .115, -1.2, .8))}

    return Film({"quads": 1}, pose, ((0, -.10, .78), 48, 12, 3.6), out=1.1, back=1.4, strain=(.65, 1))


def math_asin(x):
    from math import asin
    return asin(min(1, max(-1, x)))


@film("0586")
def lying_leg_curl(room):
    gear = room.gear("lying-leg-curl", skip=("label", "digit"))
    gear.place(move(.215, 0, 0, Matrix.Rotation(pi, 4, "Z")))

    def pose(t):
        gear.sweep(t)
        p = gear.points("ankle roller (vinyl)", t)
        roller = v(0, -(p[:, 1].max() + p[:, 1].min()) / 2, (p[:, 2].max() + p[:, 2].min()) / 2)
        knee = v(0, .335, .665)
        way = roller - knee
        a = -math_asin(.10 / way.length)
        shin = (Matrix.Rotation(a, 3, "X") @ way).normalized()
        foot = knee + shin * .425
        return {"hips": (-.08, .735), "lean": 88, "spine": -4, "neck": -18,
                "hands": both(lambda s: grip((s * .16, -.72, .36), (0, -.3, 1), radius=.016)), "elbows": both(lambda s: v(s * 1.0, -.45, .2)),
                "feet": both(lambda s: ankle(foot + v(s * .105, 0, 0), flex=10)), "knees": both(lambda s: knee + v(s * .105, .9, -1.6))}

    return Film({"hamstrings": 1, "calves": .45}, pose, ((0, .05, .72), -118, 20, 3.5), out=1.1, back=1.4, strain=(.65, 1))


@film("0739")
def leg_press(room):
    gear = room.gear("leg-press")
    gear.place(Matrix.Rotation(pi, 4, "Z"))

    def pose(t):
        u = .03 + .72 * t
        gear.sweep(u)
        plate = v(0, -.105, 1.135) + v(0, .355, -.355) * u
        return {"hips": (.50, .565), "lean": -57, "spine": 6, "neck": 8,
                "hands": both(lambda s: grip((s * .27, .42, .47), (0, -1, .3), radius=.016)), "elbows": both(lambda s: v(s * .8, 1.2, .2)),
                "feet": both(lambda s: sole(.15, plate.y + .03, z=plate.z + .03, tilt=-135, out=8)), "knees": both(lambda s: v(s * .42, .2, 2.2))}

    return Film({"quads": 1, "glutes": .8, "hamstrings": .4, "calves": .25}, pose, ((0, .05, .72), 62, 12, 4.0), out=1.4, back=1.2)


@film("0605")
def calf_raise(room):
    room.box("Step", (0, -.16, .07), (.62, .30, .14), "dark", .012)
    room.box("Base", (0, -.12, .02), (.80, 1.00, .04), "frame", .01)
    for sign in (1, -1):
        room.box("Upright", (sign * .36, -.52, .95), (.06, .06, 1.84), "frame", .008)
    room.box("Head", (0, -.52, 1.88), (.78, .06, .06), "frame", .008)
    yoke = [room.box("Arm", (0, -.40, 0), (.66, .05, .05), "frame", .008)]
    for sign in (1, -1):
        yoke += [room.box("Shoulder pad", (sign * .165, .02, .0), (.12, .34, .075), "pad", .028), room.box("Slide", (sign * .33, -.46, 0), (.05, .12, .05), "steel", .006),
                 room.rod("Handle", (sign * .165, -.13, -.01), (sign * .165, -.39, -.01), .014, "dark")]
    rest = [y.matrix_world.copy() for y in yoke]

    def pose(t):
        heel = -16 + 56 * t
        lift = .135 * sin(radians(heel))
        z = .14 + .912 + lift
        top = z + .52
        for y, r in zip(yoke, rest):
            y.matrix_world = Matrix.Translation((0, 0, top)) @ r
        return {"hips": (.02 - .03 * t, z), "lean": 2, "spine": -3, "neck": 0,
                "hands": both(lambda s: grip((s * .165, -.20, top - .01), (-s * .2, 1, 0))), "elbows": both(lambda s: v(s * .6, -.3, .6)),
                "feet": both(lambda s: sole(.105, -.09, z=.14, heel=heel, out=5)), "knees": both(lambda s: v(s * .14, -1.4, .6))}

    return Film({"calves": 1, "soleus": .8, "peroneals": .3}, pose, ((0, .08, .98), 146, 8, 4.2), out=.9, hold=.4, back=1.2, strain=(.6, 1))


# ---------------------------------------------------------------- the body's own weight

def ears(room, p, wide=1.3):
    """Fingertips at the sides of the head, elbows open."""
    head, chest = room.body.trunk(p)["head"], room.body.trunk(p)["spine01"]
    turn = head.to_3x3()
    return {"hands": both(lambda s: palm(head @ v(s * .115, .02, .775), turn @ v(-s * .25, .75, .55), normal=turn @ v(-s, -.05, .1), close=.2)),
            "elbows": both(lambda s: chest @ v(s * wide, -.05, .72))}


def lying(hip_y=-.10, z=.100, **more):
    return {"hips": (hip_y, z), "lean": -90, "spine": 0, "neck": 4, **more}


@film("0274")
def crunch(room):
    def pose(t):
        p = lying(spine=2 + 44 * t, neck=8 + 12 * t)
        return {**p, **ears(room, p), "feet": both(lambda s: sole(.13, -.62, out=6)), "knees": both(lambda s: v(s * .16, -.5, 1.6))}

    return Film({"abs": 1, "obliques": .35}, pose, ((0, .06, .26), 62, 16, 2.55), out=.9, hold=.25, back=1.1, strain=(.55, 1))


@film("0276")
def dead_bug(room):
    def pose(t, side):
        hands, feet = {}, {}
        sh = room.body.on(lying(neck=8), "spine01", 0, -.018, .563)
        for s, sign in SIDES:
            a = t if sign == side else 0          # this arm reaches back …
            b = t if sign != side else 0          # … with the other side's leg
            r = radians(90 * a * .88)
            hands[s] = palm(v(sign * .20, sh.y + .57 * sin(r), sh.z + .57 * cos(r)), (0, sin(r), cos(r)), normal=(-sign, 0, 0), close=.12)
            feet[s] = ankle(v(sign * .11, -.545 - .37 * b, .53 - .36 * b), flex=4 - 20 * b)
        return {**lying(neck=8), "hands": hands, "elbows": both(lambda s: v(s * 1.4, .1, .35)), "feet": feet, "knees": both(lambda s: v(s * .12, .1, 2))}

    return Film({"abs": 1, "obliques": .5, "hip flexors": .5}, pose, ((0, -.02, .32), 62, 15, 2.75), out=1.2, hold=.25, back=1.1, rest=.15, turns=True, strain=(.65, 1))


def straight(toe_y, angle, up=.095, reach=.885):
    """Hips and lean of a body held in one line from the toes, face down, head toward -Y."""
    a = radians(angle)
    return {"hips": v(0, toe_y, 0) + v(0, -cos(a), sin(a)) * reach + v(0, sin(a), cos(a)) * up, "lean": 89 - angle}


@film("0463")
def plank(room):
    def pose(t):
        p = {**straight(.86, 8.6 + .5 * t), "spine": 1, "neck": -12, "reach": 4}
        y = room.body.on(p, "spine01", 0, -.018, .563).y
        return {**p, "hands": both(lambda s: grip((s * .15, y - .315, .052), (0, -.1, 1), radius=.004)), "elbows": both(lambda s: v(s * .26, y + .05, -2)),
                "feet": both(lambda s: sole(.09, .86, heel=74, out=0)), "knees": both(lambda s: v(s * .1, .2, -2))}

    return Film({"abs": 1, "obliques": .6, "front delts": .35, "glutes": .35}, pose, ((0, .08, .22), 62, 13, 2.45), out=1.7, hold=.1, back=1.7, rest=.1, strain=(.72, 1))


def gallows(room, z, wide=.60, depth=0):
    room.rod("Bar", (-wide, depth, z), (wide, depth, z), .0145, "steel")
    for sign in (1, -1):
        room.box("Post", (sign * (wide + .03), depth, z / 2 + .03), (.06, .06, z + .06), "frame", .008)
        room.box("Foot", (sign * (wide + .03), depth, .03), (.08, .95, .06), "frame", .01)


@film("0472")
def leg_raise(room):
    gallows(room, 2.22)

    def pose(t):
        a = radians(-3 + 92 * t)
        p = {"hips": (.05, 1.2), "lean": 2 - 14 * t, "spine": 2 + 20 * t, "neck": 2 + 8 * t, "shrug": 0,
             "hands": both(lambda s: grip((s * .27, 0, 2.22), (-s, 0, 0))), "elbows": both(lambda s: v(s * 1.2, .3, 1.6))}
        room.body.pin(p, .02 + .05 * t, 1.675)
        hip = room.body.trunk(p)["root"]
        return {**p, "feet": both(lambda s: ankle(hip @ room.body.rest["upperleg01.L" if s > 0 else "upperleg01.R"] + v(-s * .045, -sin(a) * .835, -cos(a) * .835), flex=-18)),
                "knees": both(lambda s: v(s * .1, -2 * cos(a) - .4, 1.2 + 2.5 * sin(a)))}

    return Film({"abs": 1, "hip flexors": .7, "obliques": .5}, pose, ((0, -.10, 1.12), 52, 4, 5.0), out=1.2, hold=.3, back=1.5, strain=(.55, 1))


def curve(keys):
    """A smooth closed curve through (time, value) pairs whose last value repeats the first."""
    times, values = zip(*keys)
    n = len(keys) - 1

    def slope(i):
        a, b = (i - 1) % n, (i + 1) % n
        before = times[i % n] - times[a] if i % n else times[n] - times[n - 1]
        after = times[i % n + 1] - times[i % n]
        l, r = (values[i % n] - values[a]) / before, (values[i % n + 1] - values[i % n]) / after
        return 0 if l * r <= 0 else 2 * l * r / (l + r)

    def at(t):
        t = min(max(t, times[0]), times[-1] - 1e-9)
        i = next(k for k in range(n) if times[k + 1] > t)
        h = times[i + 1] - times[i]
        x = (t - times[i]) / h
        return (values[i] * (1 + 2 * x) * (1 - x) ** 2 + slope(i) * h * x * (1 - x) ** 2
                + values[i + 1] * x * x * (3 - 2 * x) - slope(i + 1) * h * x * x * (1 - x))

    return at


def swing_arms(room, p, angle, wide=.23):
    """Straight-ish arms swung forward by `angle` from hanging."""
    a = radians(angle)
    sh = room.body.on(p, "spine01", 0, -.018, .563)
    way = v(0, -sin(a), -cos(a))
    return {"hands": both(lambda s: palm(sh + v(s * wide, 0, 0) + way * (.515 + .06 * smoothstep(min(1, max(0, (angle - 60) / 80)))), way, normal=(-s, 0, 0), close=.3)),
            "elbows": both(lambda s: sh + v(s * .5, 1.0 * cos(a) + .3, -1.2 * sin(a) - .3))}


@film("0514")
def jump_squat(room):
    long = 2.2
    z = curve([(0, .90), (.55, .50), (.72, .54), (.92, .99), (1.12, 1.17), (1.32, .99), (1.62, .56), (1.85, .74), (long, .90)])
    y = curve([(0, .02), (.55, .23), (.92, -.02), (1.12, -.02), (1.32, .0), (1.62, .19), (long, .02)])
    lean = curve([(0, 5), (.55, 38), (.92, 3), (1.12, 0), (1.32, 6), (1.62, 32), (long, 5)])
    air = curve([(0, 0), (.90, 0), (.92, .005), (1.12, .19), (1.32, .005), (1.34, 0), (long, 0)])
    heel = curve([(0, 0), (.68, 0), (.92, 46), (1.12, 52), (1.32, 40), (1.46, 0), (long, 0)])
    arms = curve([(0, 20), (.55, 78), (.92, -28), (1.12, -34), (1.32, -10), (1.62, 70), (long, 20)])

    def pose(t):
        t *= long
        p = {"hips": (y(t), z(t)), "lean": lean(t), "spine": -4, "neck": -lean(t) * .4}
        return {**p, **swing_arms(room, p, arms(t)), "feet": both(lambda s: sole(.16, -.09, heel=heel(t), out=14, z=max(0, air(t)))),
                "knees": both(lambda s: v(s * .45, -1.4, .6))}

    return Film({"quads": 1, "glutes": .9, "hamstrings": .4, "calves": .5}, pose, ((0, 0, .98), 40, 7, 4.0), keys=[(0, 0), (long, 1)], ease=lambda x: x, effort=lambda t: 1)


@film("0630")
def mountain_climber(room):
    def pose(t, side):
        p = {**straight(.86, 17), "spine": 4 + 6 * t, "neck": -14, "reach": 6}
        # The hips rise as the knee passes under them; the shoulders stay over the hands.
        flat = {**p, "hands": both(lambda s: palm((s * .235, -.50, 0), (0, -1, 0))), "elbows": both(lambda s: v(s * .8, .5, .5))}
        a, b = room.body.shoulder(flat, "L"), room.body.shoulder(flat, "R")
        p = {**flat, "lean": flat["lean"] + 16 * sin(pi * t) + 6 * t, "neck": -14 - 8 * sin(pi * t)}
        room.body.pin(p, (a.y + b.y) / 2, (a.z + b.z) / 2)
        feet, knees = {}, {}
        for s, sign in SIDES:
            if sign == side:
                feet[s] = ankle(v(sign * .10, .815 - .90 * t, .145 + .02 * sin(pi * t)), flex=-30 * sin(pi * t) - 4) if t > .001 else sole(.10, .86, heel=72, out=0)
                k = min(1, 2.2 * t)
                knees[s] = v(sign * (.12 + .1 * t), -.3 - 1.1 * k, -1.2 + 1.5 * k)
            else:
                feet[s] = sole(.10, .86, heel=72, out=0)
                knees[s] = v(sign * .12, .2, -2)
        return {**p, "hands": both(lambda s: palm((s * .235, -.50, 0), (0, -1, 0))), "elbows": both(lambda s: v(s * .8, .5, .5)), "feet": feet, "knees": knees}

    return Film({"abs": 1, "hip flexors": .7, "obliques": .5, "front delts": .5, "triceps": .3}, pose, ((0, .10, .30), 62, 13, 2.6), out=.34, hold=.02, back=.32, rest=.02, turns=True, strain=(.8, 1))


@film("0687")
def russian_twist(room):
    def pose(t, side):
        p = {"hips": (.05, .115), "lean": -36, "spine": 16, "neck": 6, "twist": 46 * t * side, "look": -14 * t * side}
        chest = room.body.trunk(p)["spine01"]
        at = chest @ v(0, -.36 + .05 * t, .34 - .10 * t)
        return {**p, "hands": both(lambda s: palm(at + chest.to_3x3() @ v(s * .012, 0, 0), chest.to_3x3() @ v(-s * .25, -1, -.1), normal=chest.to_3x3() @ v(-s, 0, 0), close=.35)),
                "elbows": both(lambda s: chest @ v(s * .7, -.1, -.3)), "feet": both(lambda s: ankle(v(s * .055, -.70, .30), flex=8)),
                "knees": both(lambda s: v(s * .10, -.6, 2))}

    return Film({"obliques": 1, "abs": .7}, pose, ((0, -.14, .42), 30, 14, 2.6), out=.62, hold=.10, back=.62, rest=.0, turns=True, strain=(.7, 1))


@film("0715")
def side_plank(room):
    def pose(t):
        a = radians(17.0 + .8 * t)
        foot = v(.70, 0, .10)
        way = v(-cos(a), 0, sin(a))
        p = {"hips": foot + way * .865, "roll": -(90 - 17.0 - .8 * t), "lean": 0, "spine": 0, "neck": 0}
        chest = room.body.trunk(p)["spine01"]
        low, high = (chest @ v(k * .213, -.018, .563) for k in (-1, 1))
        turn = room.body.trunk(p)["root"]
        return {**p, "hands": {"R": grip((low.x + .01, low.y - .315, .052), (0, -.1, 1), radius=.004), "L": palm(high + v(.02, 0, .575), (0, 0, 1), normal=(0, -1, 0), close=.06)},
                "elbows": {"R": v(low.x, low.y + .05, -2), "L": high + v(.8, 1.0, .3)},
                "feet": both(lambda s: ankle(turn @ v(s * .062, -.012 + (.05 if s < 0 else -.03), -.735), flex=6)), "knees": both(lambda s: turn @ v(s * .08, -1.5, -.3))}

    return Film({"obliques": 1, "abs": .6, "side glutes": .6, "side delts": .4}, pose, ((-.10, 0, .60), 14, 9, 3.3), out=1.7, hold=.1, back=1.7, rest=.1, strain=(.72, 1))


def bridge(room, one_leg):
    def pose(t):
        a = radians(-3 + 33 * t)
        back = v(0, .36, .105)
        hips = back + v(0, -cos(a), sin(a)) * .45
        feet = both(lambda s: sole(.12, -.53, out=6))
        knees = both(lambda s: v(s * .16, -.5, 1.8))
        if one_leg:
            b = a + radians(8 * (1 - t))
            feet["R"] = ankle(hips + v(-.10, -cos(b) * .84, sin(b) * .84), flex=4)
            knees["R"] = v(-.12, -.6, 2)
        return {"hips": hips, "lean": -90 - (-3 + 33 * t), "spine": 6 * t, "neck": 4 + 24 * t, "feet": feet, "knees": knees,
                "hands": both(lambda s: palm((s * .33, -.10, .0), (s * .12, -1, 0))), "elbows": both(lambda s: v(s * 1.1, .5, .2))}

    return pose


@film("2471")
def glute_bridge(room):
    return Film({"glutes": 1, "hamstrings": .7, "lower back": .3, "abs": .2}, bridge(room, False), ((0, -.05, .26), 66, 13, 2.45), out=.95, hold=.45, back=1.1, strain=(.6, 1))


@film("0726")
def single_leg_bridge(room):
    return Film({"glutes": 1, "hamstrings": .75, "abs": .3}, bridge(room, True), ((0, -.12, .32), 66, 13, 2.75), out=.95, hold=.45, back=1.1, strain=(.6, 1))


@film("0815")
def floor_dip(room):
    def pose(t):
        p = {"hips": (.1, .3), "lean": -47 - 10 * t, "spine": 6, "neck": 14 + 8 * t, "hands": both(lambda s: palm((s * .235, .40, 0), (0, -1, 0))), "elbows": both(lambda s: v(s * .32, 2.2, .5))}
        room.body.pin(p, .37 - .02 * t, .55 - .125 * t)
        return {**p, "feet": both(lambda s: sole(.13, -.60, out=6)), "knees": both(lambda s: v(s * .16, -.5, 1.8))}

    return Film({"triceps": 1, "chest": .4, "front delts": .5}, pose, ((0, -.05, .36), 112, 13, 2.6), out=1.0, back=1.0, strain=(.7, 1))


@film("1197")
def squat(room):
    def pose(t):
        p = {"hips": (.01 + .245 * t, .925 - .45 * t), "lean": 3 + 31 * t, "spine": -5, "neck": -2 - 14 * t}
        return {**p, **swing_arms(room, p, 12 + 74 * t, .19), "feet": both(lambda s: sole(.17, -.09, out=16)), "knees": both(lambda s: v(s * .60, -1.3, .6))}

    return Film({"quads": 1, "glutes": .9, "hamstrings": .45, "abs": .25}, pose, ((0, -.02, .88), 44, 8, 3.4), out=1.4, back=1.2)


@film("1241")
def bird_dog(room):
    def pose(t, side):
        p = {"hips": (.27, .480), "lean": 81, "spine": -2, "neck": -10, "reach": 3}
        sh = room.body.on(p, "spine01", 0, -.018, .563)
        hands, feet, knees, elbows = {}, {}, {}, {}
        for s, sign in SIDES:
            a = t if sign == side else 0
            b = t if sign != side else 0
            r = radians(94 * a)
            way = v(0, -sin(r), -cos(r))
            hands[s] = palm((sign * .20, sh.y, 0), (0, -1, 0)) if a < .001 else palm(v(sign * .20, sh.y, sh.z) + way * (.530 + .045 * a), (0, -1, -.3 * (1 - a)), normal=v(-sign * a, 0, -(1 - a) - .001), close=.05)
            elbows[s] = v(sign * .6, sh.y + .8, .3 - .8 * a)
            q = radians(90 * b)
            feet[s] = ankle(v(sign * .10, .27 + .455 + .37 * b, .065 + .43 * b), flex=-62 + 40 * b)
            knees[s] = v(sign * .11, -.1 + .4 * b, -1.6)
        return {**p, "hands": hands, "elbows": elbows, "feet": feet, "knees": knees}

    return Film({"lower back": 1, "glutes": .8, "abs": .5, "front delts": .4, "hamstrings": .35}, pose, ((0, .12, .36), 112, 14, 3.0), out=1.1, hold=.4, back=1.0, rest=.15, turns=True, strain=(.6, 1))


@film("2921")
def pike_push_up(room):
    def pose(t):
        p = {"hips": (.26, .86), "lean": 134 + 4 * t, "spine": -4, "neck": -16 + 10 * t, "reach": 4,
             "hands": both(lambda s: palm((s * .26, -.33, 0), (-s * .12, -1, 0))), "elbows": both(lambda s: v(s * .95, .35, .25))}
        room.body.pin(p, -.115 - .07 * t, .505 - .235 * t)
        return {**p, "feet": both(lambda s: sole(.10, .60 , heel=38 + 6 * t, out=2)), "knees": both(lambda s: v(s * .12, -.6, .1))}

    return Film({"front delts": 1, "side delts": .7, "triceps": .7, "upper chest": .5}, pose, ((0, .12, .44), 62, 12, 2.9), out=1.2, back=1.0, strain=(.7, 1))


@film("3094")
def jumping_jack(room):
    def pose(t):
        up = .045 * sin(pi * t) ** 2 + .0
        p = {"hips": (.01, .915 - .055 * t + up), "lean": 2, "spine": -2, "neck": 0}
        a = radians(14 + 150 * t)
        sh = room.body.on(p, "spine01", 0, -.018, .563)
        reach = .52 + .055 * t
        hands = both(lambda s: palm(sh + v(s * (.20 + reach * sin(a)), -.03, -reach * cos(a) + .05 * t), (s * sin(a), 0, -cos(a)), normal=(-s * cos(a), 0, -sin(a)) if t < .5 else (-s * cos(a), 0, -sin(a)), close=.06))
        return {**p, "hands": hands, "elbows": both(lambda s: sh + v(s * (.9 + .3 * t), .8, -.4 + .9 * t)),
                "feet": both(lambda s: sole(.075 + .27 * t, -.09, heel=10 + 24 * sin(pi * t), out=6 + 8 * t, z=up * .9)), "knees": both(lambda s: v(s * (.12 + .5 * t), -1.4, .6))}

    return Film({"calves": 1, "side delts": .7, "side glutes": .7, "quads": .5}, pose, ((0, 0, 1.02), 14, 6, 4.0), out=.42, hold=.03, back=.42, rest=.03, strain=(.75, 1))


@film("3381")
def table_row(room):
    top = .84
    room.box("Table top", (0, .20, top), (.74, 1.15, .032), "frame", .008)
    for sx in (1, -1):
        for y in (-.32, .72):
            room.box("Leg", (sx * .33, y, top / 2 - .01), (.05, .05, top - .03), "frame", .006)

    def pose(t):
        # Heels stay put; the straight body swings up under the table.
        z = .28 + .21 * t
        heel = v(0, -.98, .05)
        a = math_asin((z - heel.z + .01) / 1.33)
        way = v(0, cos(a), sin(a))
        deg = a * 180 / pi
        return {"hips": heel + way * .87 + v(0, sin(a), -cos(a)) * .0, "lean": -90 + deg, "spine": -2, "neck": 6, "reach": 4 - 16 * t,
                "hands": both(lambda s: grip((s * .355, .30, top), (0, 1, 0), radius=.018)), "elbows": both(lambda s: v(s * 1.0, .35, -.9)),
                "feet": both(lambda s: ankle(heel + v(s * .07, .03, .035), flex=2)), "knees": both(lambda s: v(s * .09, -.3, 2))}

    return Film({"upper back": 1, "lats": .8, "biceps": .6, "rear delts": .6, "abs": .3}, pose, ((0, -.10, .46), 48, 6, 3.1), out=1.1, back=1.3, strain=(.7, 1))


@film("3556")
def high_knees(room):
    def pose(t, side):
        up = .05 * sin(pi * t)
        p = {"hips": (.01, .905 + up), "lean": 5, "spine": 0, "neck": 0, "twist": 8 * t * side}
        chest = room.body.trunk(p)["spine01"]
        hands, elbows, feet = {}, {}, {}
        for s, sign in SIDES:
            fwd = t if sign != side else -t * .6
            shoulder = chest @ v(sign * .213, -.018, .563)
            a = radians(8 + 46 * fwd)
            elbow = shoulder + v(sign * .05, -sin(a) * .25, -cos(a) * .25)
            b = a + radians(82)
            hands[s] = grip(elbow + v(-sign * .06, -sin(b) * .34, -cos(b) * .34), v(-sign * .15, -sin(b - pi / 2) * -1, cos(b - pi / 2)), radius=.004)
            elbows[s] = elbow + v(sign * .1, .9 * cos(a) , -.9 * sin(abs(a)) - .4)
            feet[s] = ankle(v(sign * .10, -.30 * t + .02, .11 + .49 * t + up), flex=-6 - 8 * t) if sign == side else sole(.09, -.08, heel=16 + 18 * sin(pi * t), out=5, z=up * .5)
        return {**p, "hands": hands, "elbows": elbows, "feet": feet, "knees": both(lambda s: v(s * .12, -1.6, .8))}

    return Film({"hip flexors": 1, "quads": .8, "calves": .7, "abs": .5}, pose, ((0, -.02, .92), 52, 7, 3.5), out=.24, hold=.02, back=.24, rest=.0, turns=True, strain=(.8, 1))


@film("6211")
def bicycle_crunch(room):
    def pose(t, side):
        p = lying(spine=34, neck=16, twist=-26 * t * side)
        feet = {}
        for s, sign in SIDES:
            pulled = .5 + .5 * t * (1 if sign == side else -1)
            feet[s] = ankle(v(sign * .10, -.88 + .34 * pulled, .22 + .24 * pulled), flex=-10)
        return {**p, **ears(room, p), "feet": feet, "knees": both(lambda s: v(s * .11, .35, 2))}

    return Film({"abs": 1, "obliques": .9, "hip flexors": .5}, pose, ((0, -.12, .32), 62, 15, 2.65), out=.55, hold=.08, back=.55, rest=.0, turns=True, strain=(.8, 1))


@film("0251")
def chest_dip(room):
    z = 1.12
    for sign in (1, -1):
        room.rod("Bar", (sign * .29, -.42, z), (sign * .29, .50, z), .017, "steel")
        for y in (-.34, .42):
            room.box("Post", (sign * .29, y, z / 2 - .01), (.05, .05, z - .03), "frame", .006)
        room.box("Foot", (sign * .29, .04, .025), (.07, 1.05, .05), "frame", .01)
    room.box("Cross", (0, .42, .14), (.55, .045, .045), "frame", .006)

    def pose(t):
        p = {"hips": (.1, 1.1), "lean": 14 + 20 * t, "spine": 4, "neck": -4 - 6 * t, "hands": both(lambda s: grip((s * .29, -.02, z), (0, -1, 0), radius=.017)),
             "elbows": both(lambda s: v(s * .75, 1.6, 1.3))}
        room.body.pin(p, -.03 - .10 * t, z + .515 - .275 * t)
        hips = Vector(p["hips"])
        return {**p, "feet": both(lambda s: ankle(hips + v(s * .035, .36, -.63 + (.03 if s > 0 else 0)), flex=-24)), "knees": both(lambda s: v(s * .1, -1.5, .2))}

    return Film({"chest": 1, "triceps": .8, "front delts": .55}, pose, ((0, .02, .98), 34, 6, 3.9), out=1.2, back=1.1, strain=(.7, 1))


@film("1160")
def burpee(room):
    long = 3.4
    z = curve([(0, .91), (.45, .40), (.62, .44), (.80, .47), (1.0, .355), (1.25, .355), (1.46, .47), (1.62, .44), (1.82, .42), (2.22, .98), (2.42, 1.14), (2.62, .98), (2.88, .80), (long, .91)])
    y = curve([(0, .02), (.45, .20), (1.0, .30), (1.25, .30), (1.62, .20), (2.22, -.02), (2.42, -.02), (2.62, 0), (2.88, .06), (long, .02)])
    lean = curve([(0, 4), (.45, 72), (1.0, 73), (1.25, 73), (1.62, 74), (2.22, 4), (2.42, 0), (2.62, 4), (2.88, 14), (long, 4)])
    foot = curve([(0, -.09), (.50, -.09), (.56, -.06), (.96, 1.12), (1.25, 1.12), (1.32, 1.08), (1.66, -.08), (1.75, -.09), (long, -.09)])
    heel = curve([(0, 0), (.45, 26), (1.0, 72), (1.25, 72), (1.66, 30), (1.85, 20), (2.22, 46), (2.42, 50), (2.62, 40), (2.80, 0), (long, 0)])
    hop = curve([(0, 0), (.50, 0), (.76, .07), (1.0, 0), (1.25, 0), (1.48, .07), (1.70, 0), (2.20, .0), (2.42, .17), (2.62, .0), (long, 0)])
    down = curve([(0, 0), (.40, 1), (1.80, 1), (2.15, 0), (long, 0)])
    arms = curve([(0, 10), (.40, 62), (1.80, 62), (2.10, 70), (2.42, 172), (2.75, 60), (long, 10)])

    def pose(t):
        t *= long
        p = {"hips": (y(t), z(t)), "lean": lean(t), "spine": 4 * down(t), "neck": -.2 * lean(t)}
        free = swing_arms(room, p, arms(t), .22)
        d = smoothstep((down(t) - .75) / .25)
        hands = {s: palm(free["hands"][s]["point"].lerp(v(sign * .22, -.30, 0), d), free["hands"][s]["fingers"].lerp(v(0, -1, 0), d),
                         normal=free["hands"][s]["normal"].lerp(v(0, 0, -1), d), close=.2 * (1 - d)) for s, sign in SIDES}
        return {**p, "hands": hands, "elbows": {s: free["elbows"][s].lerp(v(sign * .8, .6, .3), d) for s, sign in SIDES},
                "feet": both(lambda s: sole(.12, foot(t), heel=heel(t), out=6, z=max(0, hop(t)))), "knees": both(lambda s: v(s * .30, foot(t) - 1.5, .35))}

    return Film({"quads": .9, "chest": .7, "front delts": .7, "calves": .6, "hamstrings": .5, "abs": .5}, pose, ((0, .18, .98), 58, 8, 4.3), keys=[(0, 0), (long, 1)], ease=lambda x: x, effort=lambda t: 1)
