"""Muscles as bundles of strands laid on the skin of the resting body (left side; the right is its mirror).

A point is written in the way that is easiest to read off a figure:
  F(x, z) / B(x, z)   on the front / back of the trunk, metres from the middle line and from the hips' height
  A / W / L / C       on the upper arm, forearm, thigh and calf: (share of the way down, degrees round the limb),
                      0 front, 90 outer side, 180 back, 270 inner side
"""
import numpy as np
from mathutils import Vector

F, B, A, W, L, C = (lambda *p, k=k: (k, *p) for k in "FBAWLC")

# name: (strands, half-width of a strand, height of the belly)
MUSCLES = {
    "upper chest": ([[F(.03, .578), F(.11, .572), F(.205, .535)]], .024, .005),
    "chest": ([[F(.02, .545), F(.11, .543), F(.215, .515)], [F(.016, .51), F(.11, .505), F(.215, .505)],
               [F(.02, .47), F(.10, .462), F(.205, .495)]], .025, .007),
    "front delts": ([[F(.165, .592), F(.232, .565), A(.42, 32)]], .030, .006),
    "side delts": ([[A(-.10, 90), A(.12, 88), A(.44, 66)]], .031, .007),
    "rear delts": ([[B(.165, .590), B(.235, .56), A(.42, 118)]], .030, .006),
    "biceps": ([[A(.36, 4), A(.62, 2), A(.93, 0)]], .032, .008),
    "brachialis": ([[A(.52, 62), A(.93, 52)]], .017, .004),
    "triceps long": ([[A(.20, 200), A(.5, 194), A(.86, 180)]], .030, .008),
    "triceps side": ([[A(.32, 126), A(.52, 134), A(.84, 150)]], .026, .007),
    "forearm outer": ([[A(.88, 48), W(.18, 48), W(.66, 20)]], .021, .005),
    "forearm inner": ([[W(.04, 330), W(.36, 335), W(.80, 350)]], .023, .005),
    "forearm back": ([[W(.02, 122), W(.38, 132), W(.80, 150)]], .022, .005),
    "forearm under": ([[W(.03, 220), W(.38, 225), W(.78, 215)]], .021, .004),
    "abs 1": ([[F(.022, .432), F(.022, .384)], [F(.046, .428), F(.046, .386)]], .023, .006),
    "abs 2": ([[F(.022, .366), F(.022, .320)], [F(.048, .366), F(.048, .320)]], .023, .006),
    "abs 3": ([[F(.022, .302), F(.022, .258)], [F(.046, .302), F(.046, .258)]], .023, .006),
    "abs 4": ([[F(.026, .235), F(.030, .15), F(.018, .075)]], .032, .004),
    "obliques": ([[F(.092, .372), F(.112, .29), F(.078, .15)], [F(.122, .345), F(.130, .25), F(.115, .16)]], .026, .004),
    "serratus 1": ([[F(.118, .435), F(.158, .458)]], .014, .004),
    "serratus 2": ([[F(.108, .405), F(.156, .425)]], .014, .004),
    "serratus 3": ([[F(.102, .374), F(.148, .392)]], .014, .004),
    "traps": ([[B(.012, .70), B(.065, .642), B(.165, .612)], [B(.012, .60), B(.085, .588), B(.160, .592)],
               [B(.012, .43), B(.045, .50), B(.110, .556)]], .028, .005),
    "upper back": ([[B(.075, .478), B(.135, .497), B(.205, .525)], [B(.090, .52), B(.140, .53), B(.205, .54)]], .023, .005),
    "lats": ([[B(.052, .440), B(.125, .440), B(.192, .470)], [B(.040, .335), B(.112, .378), B(.188, .455)],
              [B(.046, .235), B(.105, .305), B(.178, .430)]], .033, .006),
    "lower back": ([[B(.024, .43), B(.028, .28), B(.030, .15)]], .025, .007),
    "side glutes": ([[L(-.14, 100), L(.06, 98)]], .040, .004),
    "glutes": ([[B(.022, .155), B(.085, .105), B(.140, .020)], [B(.024, .100), B(.075, .050), B(.120, -.030)]], .046, .009),
    "quads front": ([[L(.10, 10), L(.46, 8), L(.86, 0)]], .034, .008),
    "quads outer": ([[L(.14, 68), L(.52, 62), L(.93, 44)]], .037, .007),
    "quads inner": ([[L(.52, 326), L(.76, 316), L(.96, 318)]], .031, .009),
    "sartorius": ([[L(.12, 20), L(.38, 328), L(.70, 292), L(.99, 270)]], .012, .003),
    "adductors": ([[L(.07, 300), L(.30, 285), L(.56, 275)], [L(.08, 250), L(.42, 250), L(.75, 252)]], .032, .004),
    "hamstrings outer": ([[L(.25, 162), L(.60, 152), L(.98, 134)]], .035, .008),
    "hamstrings inner": ([[L(.25, 198), L(.62, 206), L(.99, 228)]], .034, .008),
    "calves outer": ([[C(.03, 152), C(.22, 148), C(.43, 162)]], .031, .008),
    "calves inner": ([[C(.03, 208), C(.25, 212), C(.49, 198)]], .032, .009),
    "soleus": ([[C(.36, 116), C(.66, 146)], [C(.40, 246), C(.68, 214)]], .018, .004),
    "shins": ([[C(.08, 24), C(.36, 26), C(.80, 6)]], .017, .004),
    "peroneals": ([[C(.10, 84), C(.40, 88), C(.72, 104)]], .014, .003),
    "neck": ([[F(.020, .612), F(.040, .655), F(.046, .69)]], .013, .004),
}
# Broad muscles are one sheet: the gaps between their strands are filled in.
SHEETS = {"chest", "lats", "traps", "upper back", "glutes", "obliques", "adductors", "abs 1", "abs 2", "abs 3"}
# These lie on top of their neighbours, so the neighbour's edge ends at theirs.
ON_TOP = {"lower back": .78, "traps": .9, "sartorius": .85}


def names(muscle):
    """`quads` stands for all its heads, `abs` for all its blocks."""
    found = [m for m in MUSCLES if m == muscle or m.startswith(f"{muscle} ") and muscle not in MUSCLES]
    if muscle == "hip flexors":
        found = ["quads front"]
    if muscle == "forearms":
        found = [m for m in MUSCLES if m.startswith("forearm ")]
    if not found:
        raise KeyError(muscle)
    return found


class Skin:
    """Finds strand points on the surface."""

    def __init__(self, tree, joints):
        self.tree = tree
        j = {k: Vector(joints[k]) for k in ("upperarm01", "lowerarm01", "wrist", "upperleg01", "lowerleg01", "foot")}
        self.limbs = {"A": (j["upperarm01"], j["lowerarm01"]), "W": (j["lowerarm01"], j["wrist"]),
                      "L": (j["upperleg01"], j["lowerleg01"]), "C": (j["lowerleg01"], j["foot"])}

    def point(self, spec):
        kind, a, b = spec
        if kind in "FB":
            s = -1 if kind == "F" else 1
            hit = self.tree.ray_cast(Vector((a, s * 2, b)), Vector((0, -s, 0)))[0]
        else:
            start, end = self.limbs[kind]
            axis = (end - start).normalized()
            front = Vector((0, -1, 0)) - axis * axis.dot(Vector((0, -1, 0)))
            front.normalize()
            outer = front.cross(axis)
            if outer.x < 0:
                outer = -outer
            angle = np.radians(b)
            way = front * np.cos(angle) + outer * np.sin(angle)
            centre = start + (end - start) * a
            hit = self.tree.ray_cast(centre, way, .3)[0]
        if hit is None:
            raise ValueError(f"{spec} misses the body")
        return np.array(hit)

    def strands(self, muscle):
        """Each strand resampled as a smooth curve of short segments that hugs the skin."""
        lines = []
        for strand in MUSCLES[muscle][0]:
            p = np.array([self.point(s) for s in strand])
            if len(p) == 2:
                p = np.array([p[0], (p[0] + p[1]) / 2, p[1]])
            t = np.linspace(0, len(p) - 1, 13)
            i = np.clip(t.astype(int), 0, len(p) - 2)
            f = (t - i)[:, None]
            tangent = np.gradient(p, axis=0)
            h = f * f * (3 - 2 * f)
            curve = p[i] * (1 - h) + p[i + 1] * h + tangent[i] * (f * (1 - f) ** 2) - tangent[i + 1] * (f * f * (1 - f))
            lines.append(np.array([np.array(self.tree.find_nearest(Vector(c))[0]) for c in curve]))
        if muscle in SHEETS:
            lines = [a * (1 - f) + b * f for a, b in zip(lines, lines[1:]) for f in np.arange(7) / 7] + lines[-1:]
        return lines


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def measure(points, skin):
    """For the left half: which muscle each point belongs to and where on it the point sits."""
    order = list(MUSCLES)
    q = np.full((len(order), len(points)), 9.)
    along, across = np.zeros_like(q), np.zeros_like(q)
    for m, muscle in enumerate(order):
        lines, width = skin.strands(muscle), MUSCLES[muscle][1]
        best = np.full((len(lines), len(points)), 9.)
        place, side = np.zeros_like(best), np.zeros_like(best)
        for k, line in enumerate(lines):
            near = np.full(len(points), 9.)
            toward = lines[k + 1] - line if k + 1 < len(lines) else line - lines[k - 1] if k else np.cross(np.gradient(line, axis=0), (0, 1, .3))
            for s in range(len(line) - 1):
                a, d = line[s], line[s + 1] - line[s]
                t = np.clip((points - a) @ d / max(d @ d, 1e-9), 0, 1)
                offset = points - a - t[:, None] * d
                length = np.linalg.norm(offset, axis=1)
                closer = length < near
                near[closer] = length[closer]
                place[k, closer] = (s + t[closer]) / (len(line) - 1)
                w = toward[s] - d * (toward[s] @ d) / max(d @ d, 1e-9)
                side[k, closer] = offset[closer] @ (w / max(np.linalg.norm(w), 1e-9))
            # A strand is widest in its belly and gathers into tendon at both ends.
            taper = .62 + .38 * np.sqrt(np.clip(1 - (2 * place[k] - 1) ** 2, 0, 1))
            best[k] = near / (width * taper)
        share = np.exp(-3 * np.clip(best, 0, 8))
        share /= share.sum(0) + 1e-12
        q[m] = best.min(0) * ON_TOP.get(muscle, 1)
        along[m] = (share * place).sum(0)
        across[m] = (share * (side + np.array([np.linalg.norm(lines[k] - lines[0], axis=1).mean() for k in range(len(lines))])[:, None])).sum(0)
    return order, q, along, across
