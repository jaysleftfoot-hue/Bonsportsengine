"""An athlete's build on the body of the base model: muscles, and limbs as thick as measured men have them.

No joint moves and the head stays as it was made. Everything here only moves skin in and out between the joints.
"""
import numpy as np

import heads
from shapes import smoothstep

FINGERS = ("thumb", "index", "middle", "ring", "pinky")
# How much further than the head's settings the body goes towards the most muscular man of the base model.
DEFINED = 2.0
# Girths in centimetres of a man of 6 ft 4 and 195 lb who plays ball for a living, by how far down the limb: 0 at the shoulder or
# hip, 0.5 at the elbow or knee, 1 at the wrist or ankle. Between the men of the ANSUR II survey and measured college players.
ARM = [(0.20, 35.0), (0.25, 34.0), (0.31, 33.4), (0.37, 31.5), (0.43, 29.3), (0.50, 28.4), (0.56, 29.6), (0.61, 29.2), (0.68, 26.6), (0.76, 23.0), (0.84, 19.6), (0.91, 17.5), (0.97, 16.8)]
LEG = [(0.13, 58.5), (0.20, 56.5), (0.28, 53.0), (0.36, 48.5), (0.43, 43.0), (0.50, 39.0), (0.555, 36.6), (0.62, 38.2), (0.67, 38.4), (0.74, 35.2), (0.82, 29.4), (0.89, 24.8), (0.94, 23.4)]
# Bumps in metres: how far down the limb, half its length there, the way round it in degrees (0 ahead, 90 outside, 180 behind,
# -90 inside), half its width, and how high.
LEG_MUSCLES = [
    (0.22, 0.110, 0, 34, 0.0050), (0.30, 0.090, 62, 30, 0.0060), (0.405, 0.042, -48, 27, 0.0060), (0.375, 0.050, 42, 22, 0.0040),
    (0.400, 0.050, 0, 13, -0.0030), (0.455, 0.020, 0, 26, -0.0035), (0.28, 0.120, 100, 14, -0.0025), (0.27, 0.110, 205, 26, 0.0050),
    (0.27, 0.110, 155, 26, 0.0050), (0.500, 0.024, 0, 24, 0.0070), (0.500, 0.026, 52, 17, -0.0018), (0.500, 0.026, -52, 17, -0.0018),
    (0.550, 0.014, 0, 16, 0.0035), (0.505, 0.030, 180, 30, -0.0050), (0.655, 0.056, -142, 30, 0.0100), (0.632, 0.050, 145, 28, 0.0080),
    (0.660, 0.060, 180, 10, -0.0030), (0.745, 0.050, 112, 22, 0.0030), (0.745, 0.050, -112, 22, 0.0030), (0.640, 0.080, 32, 20, 0.0035),
    (0.680, 0.120, -28, 20, -0.0020), (0.900, 0.060, 180, 17, 0.0040), (0.900, 0.050, 138, 18, -0.0030), (0.900, 0.050, -138, 18, -0.0030),
]


def girth(points, edges, held, at, way):
    """How long a tape is round a limb, across way at a spot, in centimetres."""
    a, b = points[edges[:, 0]], points[edges[:, 1]]
    x, y = (a - at) @ way, (b - at) @ way
    cut = (x * y < 0) & held[edges].all(axis=1)
    if cut.sum() < 6:
        return 0.0
    share = (x / (x - y))[cut][:, None]
    q = a[cut] * (1 - share) + b[cut] * share - at
    side = np.cross(way, (0.0, 1.0, 0.0))
    side /= np.linalg.norm(side)
    flat = np.column_stack([q @ side, q @ np.cross(way, side)])
    flat = flat[np.lexsort((flat[:, 1], flat[:, 0]))]

    def half(spots):
        out = []
        for s in spots:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (s[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (s[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(s)
        return out

    line = np.array(half(flat)[:-1] + half(flat[::-1])[:-1])
    return 100 * np.linalg.norm(line - np.roll(line, 1, axis=0), axis=1).sum()


def upper_arm(down, x, depth):
    """The cap of the shoulder with the groove below it, biceps in front and triceps behind. As limb.gdshader draws them."""
    bell = lambda v: np.exp(-v * v)
    ahead = np.clip((0.030 - depth) / 0.05, -1.2, 1.2)
    out = np.clip((np.abs(x) - (0.193 + (0.388 - 0.193) * down * 2)) / 0.037, -1.2, 1.2)
    high = 0.0065 * bell((down - 0.09) / 0.105) * smoothstep(-0.4, 0.7, out)
    high -= 0.0042 * bell((down - 0.265 + 0.075 * np.abs(ahead)) / 0.036) * smoothstep(-0.1, 0.7, out)
    high += 0.0080 * bell((down - 0.325) / 0.080) * smoothstep(0.0, 0.9, ahead)
    high += 0.0075 * bell((down - 0.280) / 0.095) * smoothstep(0.0, 0.9, -ahead)
    return high - 0.0035 * bell(ahead / 0.26) * smoothstep(0.20, 0.28, down) * smoothstep(0.46, 0.36, down)


def forearm(down, depth):
    """Its two long muscles with the groove between them."""
    round_it = np.clip((depth + (down - 0.5) * 0.36) / 0.040, -1.2, 1.2)
    full = np.exp(-((down - 0.62) / 0.13) ** 2)
    groove = round_it - 0.15 + (down - 0.6) * 1.2
    return 0.0045 * full * smoothstep(0.1, 0.9, np.abs(groove)) - 0.0030 * full * np.exp(-groove * groove / 0.05)


def down_limb(points, a, b, c):
    first = (points - a) @ (b - a) / ((b - a) @ (b - a))
    second = (points - b) @ (c - b) / ((c - b) @ (c - b))
    joint = smoothstep(0.90, 1.10, first)
    return np.where(first < 1, first * 0.5 * (1 - joint) + (0.5 + second * 0.5) * joint, 0.5 + np.maximum(second, 0) * 0.5)


def extra_muscle(figure):
    """How each point of the body moves from the head's share of muscle to the most muscular man. No joint moves."""
    move = np.zeros_like(figure.base[0])
    for era, part in (("young", 1 - heads.MIDDLE["age"]), ("old", heads.MIDDLE["age"])):
        for kind, much in (("max", 0.3), ("average", -0.3)):
            index, way = heads.target("macrodetails/universal-male-%s-%smuscle-averageweight" % (era, kind))
            move[index] += way * part * much
    return np.column_stack([move[:, 0], -move[:, 2], move[:, 1]])[figure.used] * heads.SCALE * 1.04


def athletic(figure, normals_of, edges_of, say=print):
    """Moves figure.points. Has to run once, after the body has its final proportions."""
    p, names = figure.points.copy(), figure.names
    edges = edges_of(figure.polygons)
    share = lambda *kinds: figure.w[:, [i for i, n in enumerate(names) if (n[:-2] if n[-2:] in ("_L", "_R") else n) in kinds or n.split("_")[0] in kinds and n.split("_")[0] in FINGERS]].sum(axis=1)
    hands, feet, head = share("hand", *FINGERS), share("foot", "toe"), share("head")
    free = (1 - head) * smoothstep(0.45, 0.02, hands) * smoothstep(0.5, 0.0, feet)
    # Nothing at the line where the head is joined on.
    free *= smoothstep(1.668, 1.640, p[:, 2])
    p += (figure.way if hasattr(figure, "way") else extra_muscle(figure)) * (DEFINED * free)[:, None]
    normals = normals_of(p, figure.polygons)
    was = figure.points
    high = np.zeros(len(p))
    limbs = []
    for side, sign in (("_L", 1), ("_R", -1)):
        mine = p[:, 0] * sign > 0
        for kind, (upper, lower, end), more in (("arm", ("upper_arm", "forearm", "hand"), ("twist",)), ("leg", ("thigh", "shin", "foot"), ("toe",))):
            a, b, c = (figure.bones[n + side][1] for n in (upper, lower, end))
            down = down_limb(was, a, b, c)
            held = figure.w[:, [names.index(n + side) for n in (upper, lower, end) + more]].sum(axis=1)
            on = mine * smoothstep(0.25, 0.75, held)
            limbs.append((kind, a, b, c, down, on, mine & (held > 0.30)))
            if kind == "arm":
                high += on * (upper_arm(down, was[:, 0], was[:, 1]) * (down < 0.55) + forearm(down, was[:, 1]))
                back = smoothstep(0.1, 0.8, normals[:, 1])
                high += on * 0.0040 * back * np.exp(-(np.linalg.norm(was - b, axis=1) / 0.045) ** 4)
            else:
                line = np.where((down < 0.5)[:, None], a + (b - a) * (down * 2)[:, None], b + (c - b) * (down * 2 - 1)[:, None])
                off = was - line
                turn = np.degrees(np.arctan2(off[:, 0] * sign, -off[:, 1]))
                for at, long, way, wide, much in LEG_MUSCLES:
                    away = (turn - way + 180) % 360 - 180
                    high += on * much * np.exp(-((down - at) / long) ** 2 - (away / wide) ** 2)
    p += normals * (high * free)[:, None]
    # The tape: each limb gets thicker or thinner round its bone until it measures as it should.
    for kind, a, b, c, down, on, held in limbs:
        table = ARM if kind == "arm" else LEG
        t = np.array([row[0] for row in table])
        for _ in range(4):
            found = []
            for at, wanted in table:
                first = at < 0.5
                way = (b - a) if first else (c - b)
                spot = a + way * at * 2 if first else b + way * (at * 2 - 1)
                if at == 0.5:
                    way = (b - a) / np.linalg.norm(b - a) + (c - b) / np.linalg.norm(c - b)
                found.append(girth(p, edges, held, spot, way / np.linalg.norm(way)))
            factor = np.array([w / f if f else 1.0 for (_, w), f in zip(table, found)])
            # It fades out towards the trunk and the hand or foot.
            reach = np.concatenate([[t[0] - 0.13], t, [t[-1] + (0.15 if kind == "arm" else 0.06)]])
            k = np.interp(down, reach, np.concatenate([[1.0], factor, [1.0]]))
            line = np.where((down < 0.5)[:, None], a + (b - a) * np.clip(down * 2, 0, 1)[:, None], b + (c - b) * np.clip(down * 2 - 1, 0, 1.4 if kind == "arm" else 1)[:, None])
            # The heel of the hand gets as thick as the wrist, or a step shows there.
            p += (p - line) * ((k - 1) * on * ((1 - head) if kind == "arm" else free))[:, None]
            if _ == 0:
                before = found
        say("  %s girths %s -> %s" % (kind, " ".join("%.1f" % f for f in before), " ".join("%.1f" % f for f in found)))
    figure.points = p
    return figure


def finer(points, polygons, where, *extras):
    """The mesh twice as fine where `where` is true for both ends of an edge, on the smooth surface through it. extras are values for
    every point. Returns points, polygons, which polygon each came from, and the extras."""
    n = len(points)
    middle = np.array([points[list(f)].mean(axis=0) for f in polygons])
    beside, around, along = {}, [[] for _ in range(n)], [set() for _ in range(n)]
    for k, f in enumerate(polygons):
        for i, a in enumerate(f):
            b = f[(i + 1) % len(f)]
            beside.setdefault((min(a, b), max(a, b)), []).append(k)
            around[a].append(k)
            along[a].add(b)
            along[b].add(a)
    made, rows = [points.copy()], [[np.asarray(e, dtype=float).copy()] for e in extras]
    for i in np.nonzero(where)[0]:
        near = list(along[i])
        if len(near) != len(around[i]) or not where[near].all():
            continue
        m = len(near)
        made[0][i] = (middle[around[i]].mean(axis=0) + (points[i] + points[near].mean(axis=0)) + (m - 3) * points[i]) / m
    halves, new, count = {}, [], n
    for (a, b), faces in beside.items():
        if where[a] and where[b]:
            halves[(a, b)] = count
            count += 1
            new.append((points[a] + points[b] + middle[faces[0]] + middle[faces[1]]) / 4 if len(faces) == 2 else (points[a] + points[b]) / 2)
            for r in rows:
                r.append(((r[0][a] + r[0][b]) / 2)[None])
    out, came = [], []
    for k, f in enumerate(polygons):
        half = [halves.get((min(a, f[(i + 1) % len(f)]), max(a, f[(i + 1) % len(f)]))) for i, a in enumerate(f)]
        if all(h is not None for h in half):
            new.append(middle[k])
            for r in rows:
                r.append(r[0][list(f)].mean(axis=0)[None])
            for i, a in enumerate(f):
                out.append((a, half[i], count, half[i - 1]))
                came.append(k)
            count += 1
        elif any(h is not None for h in half):
            loop = []
            for a, h in zip(f, half):
                loop += [a] if h is None else [a, h]
            # From a new point, so that no piece is flat.
            start = next(i for i, v in enumerate(loop) if v >= n)
            loop = loop[start:] + loop[:start]
            for i in range(1, len(loop) - 1):
                out.append((loop[0], loop[i], loop[i + 1]))
                came.append(k)
        else:
            out.append(tuple(f))
            came.append(k)
    return np.vstack([made[0], np.array(new)]), out, np.array(came), [np.concatenate(r) for r in rows]


class Fine:
    """The skin to look at: the same body with a finer mesh on arms and legs, for the builders of the skin. Clothes are sewn on the
    coarse one."""

    def __init__(self, figure, where, normals_of, edges_of):
        self.names, self.bones, self._palm = figure.names, figure.bones, figure.palm
        way = extra_muscle(figure)
        self.points, self.polygons, self.came, rows = finer(figure.plain, figure.polygons, where, figure.w, figure.seam(False)[:, None], way, figure.points - figure.sculpted)
        self.w, self._sunk, self.way, later = rows[0], rows[1][:, 0], rows[2], rows[3]
        self._head = np.array([figure.head_face(i) for i in range(len(figure.polygons))])[self.came]
        athletic(self, normals_of, edges_of)
        self.points += later
        self.normals = normals_of(self.points, self.polygons)

    def seam(self, _head):
        return self._sunk

    def head_face(self, i):
        return self._head[i]

    def palm(self, side):
        return self._palm(side)
