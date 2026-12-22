"""Poses the athlete from where his hands, feet and hips are. World metres: Z up, floor at 0, he faces -Y."""
from math import acos, atan2, cos, degrees, radians, sin, sqrt

import bpy
from mathutils import Matrix, Quaternion, Vector

UP, FRONT, RIGHT = Vector((0, 0, 1)), Vector((0, -1, 0)), Vector((1, 0, 0))
SIDES = (("L", 1), ("R", -1))


def v(x, y, z):
    return Vector((x, y, z))


def about(pivot, axis, angle):
    return Matrix.Translation(pivot) @ Matrix.Rotation(radians(angle), 4, axis) @ Matrix.Translation(-pivot)


def basis(way, up):
    way = way.normalized()
    up = (up - way * way.dot(up)).normalized()
    return Matrix((way, up, way.cross(up))).transposed()


def carry(start, way, up, to, to_way, to_up):
    """The move that takes a limb lying along `way` (its hint `up`) to a new start and direction."""
    turn = basis(to_way, to_up) @ basis(way, up).transposed()
    return Matrix.Translation(to) @ turn.to_4x4() @ Matrix.Translation(-start)


def bend(start, end, upper, lower, pole):
    line = end - start
    length = min(max(line.length, abs(upper - lower) + .004), (upper + lower) * .9985)
    way = line.normalized()
    reach = (upper ** 2 - lower ** 2 + length ** 2) / (2 * length)
    out = pole - start
    out = (out - way * way.dot(out)).normalized()
    return start + way * reach + out * sqrt(max(0, upper ** 2 - reach ** 2)), start + way * length, way.cross(out)


def between(a, b, t):
    """Blends two poses, or anything inside them."""
    if isinstance(a, dict):
        return {k: between(a[k], b.get(k, a[k]), t) for k in a}
    if isinstance(a, (tuple, list)):
        return type(a)(between(x, y, t) for x, y in zip(a, b))
    if isinstance(a, (int, float, Vector)) and not isinstance(a, bool):
        return a + (b - a) * t
    return a


def grip(point, thumb, bend=0, radius=.014, close=1.):
    """A hand closed round a handle whose middle is `point`; the thumb's side of the fist faces `thumb`.
    `bend` cocks the wrist back in degrees."""
    return {"kind": "grip", "point": Vector(point), "thumb": Vector(thumb), "bend": bend, "radius": radius, "close": close}


def palm(point, fingers, normal=(0, 0, -1), close=.0):
    """An open hand pressed on a surface at `point`."""
    return {"kind": "palm", "point": Vector(point), "fingers": Vector(fingers), "normal": Vector(normal), "close": close}


def sole(x, y, heel=0, out=8, z=0., tilt=0):
    """A foot on the floor: (x, y) is under the ball of the foot, `heel` lifts the heel in degrees."""
    return {"kind": "sole", "x": x, "y": y, "z": z, "heel": heel, "out": out, "tilt": tilt}


def ankle(point, flex=0, out=0):
    """A foot in the air. `flex` pulls the toes toward the shin from a right angle, negative points them."""
    return {"kind": "ankle", "point": Vector(point), "flex": flex, "out": out}


class Body:
    def __init__(self, figure):
        self.f = figure
        self.rest = {**{b: figure.heads[b] for b in figure.bones}}
        r = self.rest
        self.hip = (r["upperleg01.L"] + r["upperleg01.R"]) / 2
        self.sole = float(figure.points[:, 2].min())
        self.hand, self.miss, self.twist, self.roll = {}, {}, {}, {}
        for s, sign in SIDES:
            wrist = r[f"wrist.{s}"]
            knuckles = sum((r[f"finger{i}-1.{s}"] for i in range(2, 6)), Vector()) / 4
            thumbward = (r[f"finger2-1.{s}"] - r[f"finger5-1.{s}"]).normalized()
            way = knuckles - wrist
            way = (way - thumbward * thumbward.dot(way)).normalized()
            normal = way.cross(thumbward).normalized()
            # At rest the palms face the thighs.
            if normal.x * sign > 0:
                normal = -normal
            self.hand[s] = {"wrist": wrist, "knuckles": knuckles, "thumb": thumbward, "way": way, "normal": normal}
        w = self.hand["L"]
        self.reach = (r["lowerarm01.L"] - r["upperarm01.L"]).length + (w["wrist"] - r["lowerarm01.L"]).length \
            + (w["knuckles"] - w["wrist"]).length - .016
        self.children = {}
        for i, p in enumerate(figure.parents):
            self.children.setdefault(p, []).append(i)

    def trunk(self, pose):
        """Hips, spine, neck and head: everything the limbs hang from."""
        r, moves = self.rest, {}
        hips = v(0, *pose["hips"]) if len(pose["hips"]) == 2 else Vector(pose["hips"])
        turn = Matrix.Rotation(radians(pose.get("yaw", 0)), 4, "Z") @ Matrix.Rotation(radians(pose.get("roll", 0)), 4, "Y") \
            @ Matrix.Rotation(radians(pose.get("lean", 0)), 4, "X")
        at = moves["root"] = Matrix.Translation(hips) @ turn @ Matrix.Translation(-self.hip)
        flex, twist, side = (pose.get(k, 0) for k in ("spine", "twist", "side"))
        for name, share in zip(("spine05", "spine04", "spine03", "spine02", "spine01"), (.14, .24, .26, .22, .14)):
            at = at @ about(r[name], RIGHT, flex * share) @ about(r[name], UP, twist * share) @ about(r[name], FRONT, side * share)
            moves[name] = at
        for name, share in (("neck01", .3), ("neck02", .25), ("neck03", .2), ("head", .25)):
            at = at @ about(r[name], RIGHT, pose.get("neck", 0) * share) @ about(r[name], UP, pose.get("look", 0) * share)
            moves[name] = at
        return moves

    def on(self, pose, bone, x, y, z):
        """Where a spot of the resting body (metres, hips at 0 height) is once the trunk is posed."""
        return self.trunk(pose)[bone] @ v(x, y, z)

    def shoulder(self, pose, s):
        moves = self.trunk(pose)
        self.arm(moves, pose, moves["spine01"], s, dict(SIDES)[s])
        return moves[f"upperarm02.{s}"] @ self.rest[f"upperarm01.{s}"]

    def pin(self, pose, y, z):
        """Moves the hips so the shoulders end up at (y, z)."""
        for _ in range(4):
            a, b = self.shoulder(pose, "L"), self.shoulder(pose, "R")
            hips = Vector(pose["hips"]) if len(pose["hips"]) == 3 else v(0, *pose["hips"])
            pose["hips"] = hips + v(0, y - (a.y + b.y) / 2, z - (a.z + b.z) / 2)
        return pose

    def hang(self, pose, x, y, slack=.012):
        """The height of a handle at (x, y) held by straight arms."""
        z = .8
        for _ in range(6):
            pose["hands"] = both(lambda s: grip((s * x, y, z), (-s, 0, 0)))
            pose.setdefault("elbows", both(lambda s: v(s * .6, .5, 1)))
            a = self.shoulder(pose, "L")
            z = a.z - sqrt(max(.01, (self.reach - slack) ** 2 - (a.x - x) ** 2 - (a.y - y) ** 2))
        return z

    def solve(self, pose):
        moves = self.trunk(pose)
        root, chest = moves["root"], moves["spine01"]
        for s, sign in SIDES:
            self.arm(moves, pose, chest, s, sign)
            self.leg(moves, pose, root, s, sign)
        out, seen = [None] * len(self.f.bones), {}
        for i, name in enumerate(self.f.bones):
            out[i] = moves.get(name)
        def fill(i, above):
            out[i] = out[i] or above
            for c in self.children.get(i, ()):
                fill(c, out[i])
        for i in self.children[-1]:
            fill(i, Matrix.Identity(4))
        return out

    def arm(self, moves, pose, chest, s, sign):
        r, spec, hand = self.rest, pose["hands"][s], self.hand[s]
        shoulder, elbow, wrist = (r[f"{n}.{s}"] for n in ("upperarm01", "lowerarm01", "wrist"))
        clavicle = r[f"clavicle.{s}"]
        pole = Vector(pose["elbows"][s])
        lift, reach = pose.get("shrug", 0), pose.get("reach", 0)
        elev = 0.
        way = None
        for _ in range(6):
            # The shoulder blade follows the arm up, as it does in life.
            up = lift + max(0, elev - 35) * .22
            girdle = chest @ about(clavicle, FRONT, sign * up) @ about(clavicle, UP, -sign * reach)
            start = girdle @ shoulder
            if way is None:
                way = (Vector(spec["point"]) - start).normalized()
            turn, end = self.palm(spec, hand, way)
            mid, end, hinge = bend(start, end, (elbow - shoulder).length, (wrist - elbow).length, pole)
            way = (end - mid).normalized()
            self.miss[s] = (Vector(spec["point"]) - (end + turn @ (self.inside(spec, hand) - wrist))).length * 1000
            down = (chest.to_3x3() @ Vector((0, 0, -1))).normalized()
            elev = degrees(acos(max(-1, min(1, (mid - start).normalized().dot(down)))))
        moves[f"clavicle.{s}"] = girdle
        inner = wrist - elbow
        full = carry(shoulder, elbow - shoulder, inner, start, mid - start, (mid - start).cross(hinge))
        # Only part of the arm's roll reaches the shoulder; the rest unwinds down the upper arm.
        swing = (elbow - shoulder).normalized().rotation_difference((girdle.inverted().to_3x3() @ (mid - start)).normalized())
        plain = girdle.to_quaternion() @ swing
        half = plain.slerp(full.to_quaternion(), .45)
        moves[f"upperarm01.{s}"] = Matrix.Translation(start) @ half.to_matrix().to_4x4() @ Matrix.Translation(-shoulder)
        moves[f"upperarm02.{s}"] = full
        self.twist[s] = degrees(plain.rotation_difference(full.to_quaternion()).angle)
        fore = carry(elbow, wrist - elbow, shoulder - elbow, mid, end - mid, (end - mid).cross(hinge))
        fist = Matrix.Translation(end) @ turn.to_4x4() @ Matrix.Translation(-wrist)
        # The forearm turns over along its length, so the wrist never wrings.
        have = fore.to_quaternion() @ hand["thumb"]
        want = turn @ hand["thumb"]
        axis = (end - mid).normalized()
        have, want = (x - axis * axis.dot(x) for x in (have, want))
        roll = degrees(atan2(axis.dot(have.cross(want)), have.dot(want)))
        self.roll[s] = roll
        moves[f"lowerarm01.{s}"] = about(mid, axis, roll * .12) @ fore
        moves[f"lowerarm02.{s}"] = about(mid, axis, roll * .62) @ fore
        moves[f"wrist.{s}"] = fist
        close = spec["close"]
        for finger in range(2, 6):
            above = fist
            for joint, angle in ((1, 62), (2, 84), (3, 58)):
                name = f"finger{finger}-{joint}.{s}"
                # Rest fingers are a little bent and fanned; curl them round the line of the knuckles.
                sense = 1 if hand["thumb"].cross(hand["way"]).dot(hand["normal"]) > 0 else -1
                above = above @ about(r[name], hand["thumb"], angle * close * sense)
                moves[name] = above
        # The thumb leaves the palm on the near side of the handle, then closes over it toward the fingers.
        above = fist
        for joint, angle, axis, frm, to in ((1, 52, "way", "thumb", "normal"), (2, 38, "thumb", "normal", "way"), (3, 48, "thumb", "normal", "way")):
            name = f"finger1-{joint}.{s}"
            sense = 1 if hand[axis].cross(hand[frm]).dot(hand[to]) > 0 else -1
            above = above @ about(r[name], hand[axis], angle * close * sense)
            moves[name] = above

    def inside(self, spec, hand):
        """The spot of the resting hand that touches what it holds."""
        if spec["kind"] == "grip":
            return hand["knuckles"] - hand["way"] * .016 + hand["normal"] * (.016 + spec["radius"])
        return hand["wrist"].lerp(hand["knuckles"], .55) + hand["normal"] * .021

    def palm(self, spec, hand, forearm):
        """Turns the hand and says where that puts the wrist."""
        rest = Matrix((hand["way"], hand["thumb"], hand["normal"])).transposed()
        if spec["kind"] == "grip":
            thumb = spec["thumb"].normalized()
            way = (forearm - thumb * thumb.dot(forearm)).normalized()
            # Cocking the wrist back tips the knuckles away from the palm.
            sense = -1 if hand["way"].cross(hand["thumb"]).dot(hand["normal"]) > 0 else 1
            if spec["bend"]:
                way = Matrix.Rotation(radians(spec["bend"] * sense), 3, thumb) @ way
            normal = way.cross(thumb) * -sense
        else:
            normal = spec["normal"].normalized()
            way = spec["fingers"]
            way = (way - normal * normal.dot(way)).normalized()
            sense = 1 if hand["way"].cross(hand["thumb"]).dot(hand["normal"]) > 0 else -1
            thumb = normal.cross(way) * sense
        inside = self.inside(spec, hand)
        turn = Matrix((way, thumb, normal)).transposed() @ rest.transposed()
        return turn, spec["point"] - turn @ (inside - hand["wrist"])

    def leg(self, moves, pose, root, s, sign):
        r, spec = self.rest, pose["feet"][s]
        hip, knee, foot = (r[f"{n}.{s}"] for n in ("upperleg01", "lowerleg01", "foot"))
        start = root @ hip
        toes = [b for b in self.f.bones if b.startswith("toe") and b.endswith(f"-1.{s}")]
        ball = sum((r[t] for t in toes), Vector()) / len(toes)
        under = Vector((ball.x, ball.y, self.sole))
        if spec["kind"] == "sole":
            place = Matrix.Translation((spec["x"] * sign if spec["x"] >= 0 else spec["x"], spec["y"], spec["z"])) \
                @ Matrix.Rotation(radians(sign * spec["out"]), 4, "Z") @ Matrix.Rotation(radians(spec["heel"] + spec["tilt"]), 4, "X") @ Matrix.Translation(-under)
            end = place @ foot
        else:
            place, end = None, Vector(spec["point"])
        want = end
        mid, end, hinge = bend(start, end, (knee - hip).length, (foot - knee).length, Vector(pose["knees"][s]))
        self.miss["foot " + s] = (want - end).length * 1000
        full = carry(hip, knee - hip, FRONT, start, mid - start, hinge.cross(mid - start))
        plain = root.to_quaternion() @ (knee - hip).normalized().rotation_difference((root.inverted().to_3x3() @ (mid - start)).normalized())
        half = plain.slerp(full.to_quaternion(), .5)
        moves[f"upperleg01.{s}"] = Matrix.Translation(start) @ half.to_matrix().to_4x4() @ Matrix.Translation(-hip)
        moves[f"upperleg02.{s}"] = full
        shin = carry(knee, foot - knee, FRONT, mid, end - mid, hinge.cross(end - mid))
        moves[f"lowerleg01.{s}"] = shin
        if place is None:
            place = shin @ about(foot, UP, sign * spec["out"]) @ about(foot, RIGHT, -spec["flex"])
        else:
            place = Matrix.Translation(end - place @ foot) @ place
            for t in toes:
                moves[t] = place @ about(ball, RIGHT, -spec["heel"] * .9)
        moves[f"foot.{s}"] = place


def smoothstep(x):
    x = min(max(x, 0), 1)
    return x * x * x * (x * (6 * x - 15) + 10)


def both(make):
    """The same for each side: `make(sign)` with +1 for his left (world +X)."""
    return {s: make(sign) for s, sign in SIDES}
