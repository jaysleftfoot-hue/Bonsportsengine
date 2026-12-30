"""Makes the hairstyles that are longer than stubble. Everyone's head has the same shape above the hairline (see heads.py),
so each style fits all of them.

A style is made of locks: ribbons with strands painted on them, laid over the scalp by a comb, which is a function that says
which way hair goes at a point. Short and tightly curled hair is not in the model at all: the game stacks
see-through copies of the skin, and fuzz.gdshader decides where a hair passes through each of them.

Points are in the space the figures are modelled in, see body.py: x to the player's left, y to his back, z up.
"""
import math
import os

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from shapes import smoothstep, vec

CROWN = vec(0.012, 0.055, 1.866)
# Different locks in the picture, side by side. The last one is thin, for loose hairs and the edge of the hairline.
LOCKS = 4


def hairline(p):
    """How far above the hairline each point is, in metres. Below 0 is bare skin."""
    around = np.degrees(np.arctan2(np.abs(p[:, 0]), -(p[:, 1] + 0.008)))
    # Forehead, round the corners to the temples, sideburns in front of the ears, over the ears and down to the nape.
    edge = np.interp(around, [0, 14, 28, 38, 46, 54, 62, 70, 76, 81, 87, 100, 110, 122, 145, 180],
                     [1.8310, 1.8320, 1.8330, 1.8280, 1.8180, 1.8040, 1.7870, 1.7640, 1.7480, 1.7560, 1.7860, 1.7880, 1.7600, 1.7300, 1.6960, 1.6880])
    return p[:, 2] - edge


class Scalp:
    """The skin of the head to grow hair on: points and four-sided faces."""

    def __init__(self, points, faces):
        self.points, self.faces = points, faces
        # Hair passes over the ears, not along every fold of them.
        self.tree = BVHTree.FromPolygons([tuple(p) for p in points], [f for f in faces if not _is_ear(points[list(f)])])
        self.above = hairline(points)

    def nearest(self, point):
        spot, normal, _, _ = self.tree.find_nearest(Vector(point))
        return np.array(spot), np.array(normal)

    def roots(self, count, rng):
        """Points spread evenly over the scalp, from just below the hairline: of eight tries, the one furthest from the others."""
        spots = self._spots(count * 8, rng).reshape(count, 8, 3)
        chosen = np.empty((count, 3))
        chosen[0] = spots[0, 0]
        for i in range(1, count):
            away = ((spots[i][:, None] - chosen[None, :i]) ** 2).sum(axis=2).min(axis=1)
            chosen[i] = spots[i, np.argmax(away)]
        return chosen

    def _spots(self, count, rng):
        corners = [(f[0], f[i], f[i + 1]) for f in self.faces for i in range(1, len(f) - 1) if self.above[list(f)].min() > -0.004 and not _is_ear(self.points[list(f)])]
        a, b, c = [self.points[[t[i] for t in corners]] for i in range(3)]
        area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
        # Thicker along the front, where gaps would show.
        area *= 1 + 0.9 * smoothstep(0.03, 0.0, hairline((a + b + c) / 3))
        pick = rng.choice(len(corners), count, p=area / area.sum())
        u, v = np.sqrt(rng.random(count)), rng.random(count)
        return a[pick] * (1 - u)[:, None] + b[pick] * (u * (1 - v))[:, None] + c[pick] * (u * v)[:, None]


def _is_ear(p):
    middle = p.mean(axis=0)
    return 0.0755 < abs(middle[0]) and -0.018 < middle[1] < 0.032 and 1.71 < middle[2] < 1.797


def on_top(p):
    """1 on top of the head and 0 on the sides and back."""
    return float(smoothstep(1.800, 1.846, p[2]) * smoothstep(0.110, 0.065, p[1] + 0.4 * max(1.84 - p[2], 0)))


def at_front(p):
    return float(smoothstep(-0.035, -0.085, p[1]))


def from_crown(p):
    away = p - CROWN
    away[2] *= 0.6
    return away / max(np.linalg.norm(away), 1e-6)


def behind_ears(p, way):
    """Turns hair at the temples back, over and behind the ear."""
    share = float(smoothstep(0.020, -0.020, p[1]) * smoothstep(1.845, 1.800, p[2]))
    return way * (1 - share) + vec(0.12 * min(max(p[0] / 0.045, -1), 1), 1.0, -0.12) * share


# Each style gives, for a spot on the head: which way the hair goes, how long it is, and how far it stands off the head.

def comb_short(p, rng):
    top, front = on_top(p), at_front(p)
    way = from_crown(p) + vec(0.70, 0.15, 0.55) * front * top + vec(0, 0.15, -0.75) * (1 - top)
    return way, 0.018 + 0.016 * top, 0.0024 + 0.0100 * top


def comb_messy(p, rng):
    top, front = on_top(p), at_front(p)
    swirl = vec(math.sin(p[1] * 70 + p[0] * 40), math.cos(p[0] * 65), 0.2 * math.sin(p[0] * 90 + p[1] * 50))
    way = from_crown(p) + swirl * 0.75 + vec(0.35, -0.35, 0.10) * front * top + vec(0, 0.20, -0.85) * (1 - top)
    return way, 0.022 + 0.030 * top, 0.0035 + 0.0145 * top


def comb_spiky(p, rng):
    top, front = on_top(p), at_front(p)
    way = from_crown(p) * 0.35 + vec(0.15 * np.sign(p[0]), -0.25 + 0.55 * front, 0.4) * top + vec(0, 0.15, -0.8) * (1 - top)
    return way, 0.017 + 0.009 * top, 0.0024 + 0.0215 * top


def comb_side(p, rng):
    # Parted above the left eye.
    top, part = on_top(p), 0.036
    if p[0] > part or top < 0.25:
        way = vec(0.45 * np.sign(p[0]), 0.60, -0.9)
        return way, 0.029 + 0.006 * top, 0.0030 + 0.004 * top
    return vec(-1.0, 0.50, 0.10), 0.062, 0.0050 + 0.0130 * float(smoothstep(part, part - 0.034, p[0]))


def comb_back(p, rng):
    top = on_top(p)
    way = behind_ears(p, vec(0.12 * p[0] / 0.07 + 0.14 * math.sin(p[0] * 120 + p[1] * 30), 1.0, 0.25 * top - 0.45 * (1 - top)))
    return way, 0.032 + 0.045 * top, 0.0035 + 0.0140 * top * float(smoothstep(0.08, -0.05, p[1]))


def comb_slick(p, rng):
    top = on_top(p)
    way = behind_ears(p, vec(0.18 * p[0] / 0.07, 1.0, -0.40 * (1 - top)))
    return way, 0.050 + 0.040 * top, 0.0032 + 0.0050 * top


def comb_curly(p, rng):
    top = on_top(p)
    way = from_crown(p) + rng.normal(0, 0.5, 3) + vec(0, 0, -0.35) * (1 - top)
    return way, 0.018 + 0.024 * top, 0.0045 + 0.0125 * top


def comb_curly_top(p, rng):
    """Loose curls piled up on top and falling over the forehead, over sides that the game cuts short."""
    top, front = on_top(p), at_front(p)
    way = from_crown(p) * 0.8 + rng.normal(0, 0.45, 3) + vec(0, -0.55, 0.20) * front * top + vec(0, 0, -0.30) * (1 - top)
    return way, 0.022 + 0.036 * top, 0.0050 + 0.0230 * top


def comb_middle(p, rng):
    """Parted in the middle: curtains to both sides of the forehead."""
    top, front = on_top(p), at_front(p)
    side = min(max((p[0] - 0.003) / 0.010, -1), 1)
    if top < 0.25:
        return behind_ears(p, vec(0.40 * side, 0.55, -0.9)), 0.036, 0.0040
    return vec(1.0 * side, 0.55 - 0.75 * front, 0.05), 0.066, 0.0045 + 0.0125 * float(smoothstep(0.0, 0.030, abs(p[0] - 0.003)))


def comb_mullet(p, rng):
    """Short and messy in front, long at the back."""
    back = float(smoothstep(0.030, 0.070, p[1]))
    way, length, lift = comb_messy(p, rng)
    down, long, away = comb_flow(p, rng)
    return way * (1 - back) + down * back, length * (1 - back) + (long + 0.020) * back, lift * (1 - back) + away * back


# Where a bun or a tail is tied, on the back of the crown.
TIE = vec(0.0, 0.092, 1.848)


def comb_bun(p, rng):
    away = TIE - p
    far = float(np.linalg.norm(away))
    return away / max(far, 1e-6) + vec(0.05 * math.sin(p[0] * 130 + p[2] * 50), 0, 0), min(0.075, far * 0.95), 0.0036 + 0.0030 * on_top(p)


def comb_flow(p, rng):
    """Swept back over the ears and flicking out at the nape: what curls out from under a helmet."""
    top = on_top(p)
    # It turns to the sides little by little, or it would split into two halves on top.
    side = min(max((p[0] - 0.008) / 0.045, -1), 1)
    low = float(smoothstep(1.760, 1.715, p[2]))
    back = vec(0.42 * side, 1.0, 0.05)
    down = behind_ears(p, vec(0.25 * side * low, 0.65, -1.0))
    return back * (0.25 + top) + down * (1 - top), 0.072 + 0.055 * float(smoothstep(-0.09, 0.05, p[1])), 0.0055 + 0.0105 * top + 0.0110 * low


def comb_long(p, rng):
    top = on_top(p)
    side = min(max((p[0] - 0.010) / 0.040, -1), 1)
    back = vec(0.55 * side, 0.85, -0.15)
    down = behind_ears(p, vec(0.02 * side, 0.30, -1.0))
    return back * (0.30 + top) + down * (1 - top), 0.115 + 0.090 * float(smoothstep(-0.09, 0.05, p[1])), 0.0075 + 0.0085 * top


RIBBONS = {
    # comb, number of locks, pieces in each, width, how far locks sway, size of curls
    "short": (comb_short, 4600, 3, 0.0044, 0.22, 0.0),
    "messy": (comb_messy, 2700, 5, 0.0054, 0.30, 0.0),
    "spiky": (comb_spiky, 3300, 3, 0.0043, 0.17, 0.0),
    "side_part": (comb_side, 2700, 4, 0.0056, 0.11, 0.0),
    "swept_back": (comb_back, 2700, 5, 0.0056, 0.11, 0.0),
    "slicked_back": (comb_slick, 2300, 5, 0.0060, 0.05, 0.0),
    "curly": (comb_curly, 1700, 7, 0.0055, 0.30, 0.0044),
    "flow": (comb_flow, 2400, 7, 0.0062, 0.12, 0.0),
    "long": (comb_long, 2200, 9, 0.0066, 0.09, 0.0),
    "curly_top": (comb_curly_top, 2300, 10, 0.0058, 0.26, 0.0058),
    "middle_part": (comb_middle, 2700, 6, 0.0058, 0.10, 0.0),
    "mullet": (comb_mullet, 2700, 7, 0.0058, 0.20, 0.0),
    "man_bun": (comb_bun, 2500, 5, 0.0058, 0.04, 0.0),
}
# Locks that curl a little towards the end: how much, and how long one wave is.
WAVES = {"messy": (0.0030, 0.055), "flow": (0.0034, 0.075), "long": (0.0042, 0.095), "swept_back": (0.0014, 0.070), "middle_part": (0.0020, 0.080), "mullet": (0.0034, 0.070)}


def ribbon(scalp, style, seed):
    """Returns points, faces, picture spots, (shade, luck, place above the hairline), roots and the way each point faces."""
    comb, count, pieces, width, sway, curl = RIBBONS[style]
    wave, wave_length = WAVES.get(style, (0.0, 1.0))
    rng = np.random.default_rng(seed)
    points, faces, spots, tones, origins, facing, highs = [], [], [], [], [], [], []
    for number, root in enumerate(scalp.roots(count, rng)):
        above = float(hairline(root[None])[0])
        spot, normal = scalp.nearest(root)
        way, length, lift = comb(root, rng)
        if style not in ("long", "flow", "mullet", "man_bun"):
            # Cut short at the back of the neck.
            length *= 0.35 + 0.65 * float(smoothstep(1.700, 1.745, root[2]))
        # Shorter and flatter towards the hairline, so that it fades out instead of ending in an edge.
        edge = float(smoothstep(0.0, 0.022, above))
        # One in twelve is a loose lock that lies on the outside.
        loose = number % 12 == 0
        length *= rng.uniform(0.70, 1.12) * (0.55 + 0.45 * edge)
        lift *= (rng.uniform(1.05, 1.25) if loose else rng.uniform(0.25, 1.05)) * (0.30 + 0.70 * edge)
        lean = rng.normal(0, sway * (1.7 if loose else 1.0), 3)
        thin = loose or above < (0.010 if style in ("short", "messy", "spiky") else 0.006)
        luck, lock, turn, spin = rng.random(), LOCKS - 1 if thin else rng.integers(LOCKS - 1), rng.random() * math.tau, rng.choice([-1, 1])
        mirrored = rng.random() < 0.5
        start = len(points)
        previous = None
        for k in range(pieces + 1):
            t = k / pieces
            if k:
                now, _, _ = comb(spot, rng) if style not in ("curly", "curly_top") else (way, 0, 0)
                way = 0.45 * way + 0.55 * now
            # Long hair leaves the head behind the ears and hangs from there.
            hanging = k > 0 and style in ("long", "flow", "mullet") and spot[2] < 1.752 and spot[1] > -0.030
            if hanging:
                out = vec(spot[0], spot[1] - 0.012, 0)
                out /= max(np.linalg.norm(out), 1e-6)
                # It spreads out over the collar and shoulders, and flow turns up at the ends.
                way = vec(0, 0.05, -1) + out * ((0.10 if style == "long" else 0.45 * t) + 0.5 * float(smoothstep(1.665, 1.630, spot[2]))) + lean * 0.5
                spot = spot + way / max(np.linalg.norm(way), 0.35) * length / pieces * (0.08 + 0.92 * float(smoothstep(1.618, 1.645, spot[2])))
                normal = out
            flat = way + lean - normal * np.dot(way + lean, normal)
            flat /= max(np.linalg.norm(flat), 1e-6)
            if k and not hanging:
                spot, normal = scalp.nearest(spot + flat * length / pieces)
            rise = math.sin(min(t / 0.45, 1.0) * math.pi / 2) - (0.05 if style == "spiky" else 0.45) * max(t - 0.45, 0)
            # Never quite down on the skin, or it shows through between the locks.
            height = lift * rise - 0.0010 * (1 - t) + 0.0016 * min(t * 3, 1.0)
            if style == "spiky":
                height = lift * t - 0.0010 * (1 - t)
            p = spot + normal * height
            side = np.cross(flat, normal)
            if curl:
                angle = turn + spin * t * length / 0.0042 * 0.55
                p = p + (side * math.cos(angle) + normal * (0.6 + math.sin(angle))) * curl * min(t * 3, 1.0)
            if wave:
                angle = turn + t * length / wave_length * math.tau
                p = p + (side * math.cos(angle) + normal * 0.5 * (1 + math.sin(angle))) * wave * smoothstep(0.1, 0.6, t)
            if hanging and p[2] < 1.668:
                # Outside the collar.
                reach = math.hypot(p[0], p[1] - 0.012)
                p[:2] = vec(0, 0.012, 0)[:2] + (p[:2] - vec(0, 0.012, 0)[:2]) * max((0.086 + 0.5 * max(1.640 - p[2], 0)) / max(reach, 1e-6), 1.0)
            if previous is not None and np.linalg.norm(p - previous) < 1e-5:
                p = p + flat * 1e-4
            previous = p
            half = 0.5 * width * (0.62 + 0.45 * math.sin(math.pi * min(t + 0.25, 1.0)))
            for s in (-1, 1):
                points.append(p + side * s * half - normal * half * 0.18)
                spots.append(((lock + 0.5 + 0.5 * (-s if mirrored else s)) / LOCKS, 1 - t))
                # Hair is darker deep down, where less light gets.
                tones.append((0.36 + 0.64 * min(max(height, 0) / 0.010, 1.0) * (0.55 + 0.45 * t) + (0.20 if thin else 0.0), luck, above))
                origins.append(root)
                # Light falls on the hair as a whole, with each lock a little rounded.
                facing.append(normal + side * s * 0.22 + flat * 0.22 * t)
        # Nothing grows through the ears.
        lock_points = np.array(points[start:])
        if (((np.abs(lock_points[:, 0]) > 0.0735) & (lock_points[:, 1] > -0.011) & (lock_points[:, 1] < 0.028) & (lock_points[:, 2] > 1.712) & (lock_points[:, 2] < 1.773)).any() or ((lock_points[:, 1] < -0.030) & (lock_points[:, 2] < 1.720)).any()):
            for values in (points, spots, tones, origins, facing):
                del values[start:]
            continue
        highs.append(lift)
        for k in range(pieces):
            a = start + 2 * k
            faces.append((a, a + 1, a + 3, a + 2))
    outward_from = np.repeat([vec(0, 0.010, 1.790)], len(faces), axis=0)
    if style == "man_bun":
        _bun(rng, width, points, faces, spots, tones, origins, facing, highs, pieces)
        outward_from = np.vstack([outward_from, np.repeat([TIE + BUN_OFF], len(faces) - len(outward_from), axis=0)])
    points = np.array(points)
    # The outside of every ribbon faces out.
    a, b, c = [points[[f[i] for f in faces]] for i in range(3)]
    outward = np.einsum("ij,ij->i", np.cross(b - a, c - a), a - outward_from) > 0
    faces = [f if out else f[::-1] for f, out in zip(faces, outward)]
    # The lowest locks first, because the game draws them in this order.
    heights = np.array(highs)
    faces = [faces[i] for i in np.argsort(np.repeat(heights, pieces), kind="stable")]
    facing = np.array(facing)
    facing /= np.maximum(np.linalg.norm(facing, axis=1, keepdims=True), 1e-6)
    return points, faces, np.array(spots), np.clip(np.array(tones), [0, 0, -1], [1, 1, 1]), np.array(origins), facing


# From where hair is tied to the middle of the bun.
BUN_OFF = vec(0, 0.011, 0.009)


def _bun(rng, width, points, faces, spots, tones, origins, facing, highs, pieces):
    """Hair wound into a ball where it's tied."""
    axis = BUN_OFF / np.linalg.norm(BUN_OFF)
    one = vec(1, 0, 0)
    two = np.cross(axis, one)
    for number in range(420):
        height, turn, layer = rng.uniform(-0.85, 0.97), rng.random() * math.tau, rng.uniform(0.80, 1.06)
        slope, start, luck, lock = rng.normal(0.10, 0.12), len(points), rng.random(), rng.integers(LOCKS - 1)
        for k in range(pieces + 1):
            t = k / pieces
            z = min(max(height + slope * t, -0.95), 0.985)
            a, round_ = turn + 1.3 * t, math.sqrt(1 - z * z)
            out = (one * math.cos(a) + two * math.sin(a)) * round_ + axis * z
            side = np.cross(-one * math.sin(a) + two * math.cos(a), out)
            p = TIE + BUN_OFF + ((one * math.cos(a) + two * math.sin(a)) * round_ * 0.031 + axis * z * 0.023) * (layer - 0.10 * abs(2 * t - 1) ** 3)
            for s in (-1, 1):
                points.append(p + side * s * width * 0.55)
                spots.append(((lock + 0.5 + 0.5 * s) / LOCKS, 1 - 0.75 * t))
                tones.append((0.40 + 0.60 * float(smoothstep(0.82, 1.02, layer)), luck, 0.04))
                origins.append(vec(0, 0.05, 1.88))
                facing.append(out + side * s * 0.25)
        # On top of everything else.
        highs.append(0.05 + layer * 0.01)
        for k in range(pieces):
            a = start + 2 * k
            faces.append((a, a + 1, a + 3, a + 2))


# --- Ropes: locs, twists and braids ---

# How many, how thick and how long, in metres, and how much they hang down instead of standing out.
ROPES = {
    "locs": (135, 0.0047, 0.150, 1.0), "long_locs": (135, 0.0047, 0.245, 1.0), "twists": (210, 0.0040, 0.052, 0.30), "braids": (0, 0.0067, 0.0, 1.0),
    "sponge_twists": (330, 0.0036, 0.024, 0.0), "short_locs": (190, 0.0043, 0.085, 0.62), "zigzag_braids": (0, 0.0064, 0.0, 1.0), "box_braids": (150, 0.0046, 0.140, 1.0),
    "long_box_braids": (150, 0.0046, 0.270, 1.0), "tied_locs": (120, 0.0046, 0.150, 1.0), "loc_bun": (105, 0.0050, 0.150, 1.0),
}
# Pulled up to where they are tied.
TIED = ("tied_locs", "loc_bun")


def ropes(scalp, style, seed):
    """Returns points, faces, places (round, along in metres), (shade, luck, above the hairline) and roots."""
    count, thick, length, heavy = ROPES[style]
    rng = np.random.default_rng(seed + 300)
    if style.endswith("braids") and "box" not in style:
        lines = _rows(scalp, 5.0 if style == "zigzag_braids" else 0.0)
    else:
        roots = [root for root in scalp.roots(count, rng) if hairline(root[None])[0] > 0.001]
        if style in TIED:
            lines = [_tied(scalp, root, length * rng.uniform(0.75, 1.10), rng, thick, style == "loc_bun") for root in roots]
        else:
            lines = [_hang(scalp, root, length * rng.uniform(0.82, 1.12), heavy, rng, thick) for root in roots]
    points, faces, spots, tones, origins = [], [], [], [], []
    sides = 7
    for line in lines:
        line, luck, start = np.array(line), rng.random(), len(points)
        along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
        up = np.array(scalp.nearest(line[0])[1])
        for k, p in enumerate(line):
            way = line[min(k + 1, len(line) - 1)] - line[max(k - 1, 0)]
            way /= max(np.linalg.norm(way), 1e-6)
            side = np.cross(way, up)
            side /= max(np.linalg.norm(side), 1e-6)
            up = np.cross(side, way)
            t = k / (len(line) - 1)
            size = thick * (1.0 - 0.75 * max(t - 0.86, 0) / 0.14) * (0.88 + 0.24 * luck)
            for s in range(sides + 1):
                a = s / sides * math.tau
                points.append(p + (side * math.cos(a) + up * math.sin(a)) * size)
                spots.append((s / sides, along[k]))
                # Darker close to the head and underneath.
                off = np.linalg.norm(p - scalp.nearest(p)[0])
                # The third is how far along the rope it is, for dyed tips.
                tones.append((0.72 + 0.28 * math.sin(a) if count == 0 else 0.45 + 0.55 * min(off / 0.022, 1.0), luck, t))
                origins.append(line[0])
        ring = sides + 1
        for k in range(len(line) - 1):
            for s in range(sides):
                a = start + k * ring + s
                faces.append((a, a + ring, a + ring + 1, a + 1))
        end = start + (len(line) - 1) * ring
        faces.append(tuple(end + s for s in range(sides)))
    points = np.array(points)
    # The outside faces out.
    a, b, c = points[list(faces[0][:3])]
    if np.cross(b - a, c - a) @ (a - np.array(lines[0][0])) < 0:
        faces = [f[::-1] for f in faces]
    return points, faces, np.array(spots), np.array(tones), np.array(origins)


def _hang(scalp, root, length, heavy, rng, thick):
    """One rope: out of the scalp, and then down over whatever is under it."""
    _, normal = scalp.nearest(root)
    front, side = at_front(root), np.sign(root[0] + rng.normal(0, 0.012)) or 1
    way = normal * (1.0 if heavy > 0.5 else 1.4) + rng.normal(0, 0.16, 3)
    if heavy > 0.5:
        # Parted in the middle and pushed back from the face.
        way = way + vec(0.75 * side, 0.55, 0.1) * front + vec(0.35 * side, 0.2, 0) * on_top(root)
    pieces = 9 if heavy > 0.5 else 5
    step, p = length / pieces, root - normal * 0.002
    # Every rope lies on those under it.
    layer = thick * rng.uniform(0.9, 3.4) * (0.55 + 0.45 * on_top(root))
    line = [p.copy()]
    for k in range(pieces):
        way = way / np.linalg.norm(way)
        way = way * 0.72 + vec(0, 0.02, -0.62 * heavy) + rng.normal(0, 0.05, 3)
        way /= np.linalg.norm(way)
        p = p + way * step
        for _ in range(2):
            spot, out = scalp.nearest(p)
            off = (p - spot) @ out
            if off < layer:
                p = p + out * (layer - off)
            # Not in front of the eyes, and outside the ears and the shoulders.
            if p[1] < -0.028 and p[2] < 1.812 and abs(p[0]) < 0.083:
                p[0] = side * 0.083
                p[1] += 0.012
            if 1.70 < p[2] < 1.80 and -0.03 < p[1] < 0.035 and abs(p[0]) < 0.099:
                p[0] = 0.099 * (np.sign(p[0]) or 1)
            if p[2] < 1.625:
                reach = math.hypot(p[0], p[1] - 0.012)
                far = 0.080 + 0.9 * (1.625 - p[2])
                if reach < far:
                    p[:2] = vec(0, 0.012, 0)[:2] + (p[:2] - vec(0, 0.012, 0)[:2]) * far / max(reach, 1e-6)
        line.append(p.copy())
    return _finer(line)


def _tied(scalp, root, length, rng, thick, bun):
    """One rope combed over the head to the tie, and from there falling down as a tail or wound up into a bun."""
    layer = thick * rng.uniform(0.8, 2.2)
    line, p = [root - scalp.nearest(root)[1] * 0.002], root
    steps = max(int(np.linalg.norm(TIE - root) / 0.014), 2)
    for k in range(1, steps + 1):
        spot, out = scalp.nearest(root + (TIE - root) * k / steps)
        # They are gathered little by little, and lie on each other close to the tie.
        near = k / steps
        p = spot + out * (layer + 0.010 * near ** 4 * rng.uniform(0.3, 1.0))
        line.append(p.copy())
    middle = TIE + vec(rng.normal(0, 0.006), 0.006 + rng.normal(0, 0.004), 0.007 + rng.normal(0, 0.004))
    line.append(middle)
    if bun:
        axis = BUN_OFF / np.linalg.norm(BUN_OFF)
        one = vec(1, 0, 0)
        two, turn, size, high = np.cross(axis, one), rng.random() * math.tau, rng.uniform(0.018, 0.033), rng.uniform(-0.6, 0.9)
        for k in range(12):
            a = turn + k * 0.42
            line.append(TIE + BUN_OFF * 1.15 + (one * math.cos(a) + two * math.sin(a)) * size * math.sqrt(1 - high * high * 0.8) + axis * (high * 0.024 + 0.002 * math.sin(a * 2)))
        return _finer(line)
    # A fountain: up and out of the tie, and then down behind the head.
    way = vec(rng.normal(0, 0.55), 0.70 + rng.normal(0, 0.25), 0.75 + rng.normal(0, 0.15))
    p, pieces = middle, 9
    for k in range(pieces):
        way = way / np.linalg.norm(way) * 0.70 + vec(0, 0.02, -0.52) + rng.normal(0, 0.03, 3)
        p = p + way / np.linalg.norm(way) * length / pieces
        for _ in range(2):
            spot, out = scalp.nearest(p)
            off = (p - spot) @ out
            if off < layer + 0.004:
                p = p + out * (layer + 0.004 - off)
        if p[2] < 1.625:
            p[1] = max(p[1], 0.095 + 0.6 * (1.625 - p[2]))
        line.append(p.copy())
    return _finer(line)


def _finer(line):
    """Twice as many points along a soft curve."""
    line = np.array(line)
    made = [line[0]]
    for a, b in zip(line, line[1:]):
        made += [a * 0.5 + b * 0.5, b]
    made = np.array(made)
    for _ in range(2):
        made[1:-1] = made[1:-1] * 0.5 + (made[:-2] + made[2:]) * 0.25
    return made


def _rows(scalp, zigzag):
    """Cornrows: from the hairline over the head to the nape, and a little further. zigzag is how far they swing, in degrees."""
    middle, lines = vec(0, 0.012, 1.790), []
    for turn in np.linspace(-84, 84, 13):
        line = []
        for angle in np.arange(10, 178, 4.0):
            a = math.radians(angle)
            swing = math.radians(turn + zigzag * (4 * abs((angle / 32.0) % 1 - 0.5) - 1))
            side = vec(math.sin(swing), 0, math.cos(swing))
            way = vec(0, -math.cos(a), 0) + side * math.sin(a)
            # Towards the back all rows come together.
            way[0] *= 1 - 0.45 * float(smoothstep(110, 175, angle))
            hit = scalp.tree.ray_cast(Vector(middle), Vector(way).normalized())
            if hit[0] is None:
                continue
            p = np.array(hit[0])
            if hairline(p[None])[0] > 0.0015 and not _is_ear(p[None]):
                line.append(p + np.array(hit[1] if Vector(way).dot(hit[1]) > 0 else -hit[1]) * 0.0014)
        if len(line) < 5:
            continue
        end, way = line[-1].copy(), line[-1] - line[-2]
        for k in range(5):
            way = way / np.linalg.norm(way) * 0.6 + vec(0, 0.10, -0.6)
            end = end + way / np.linalg.norm(way) * 0.011
            reach = math.hypot(end[0], end[1] - 0.012)
            if reach < 0.074:
                end[:2] = vec(0, 0.012, 0)[:2] + (end[:2] - vec(0, 0.012, 0)[:2]) * 0.074 / max(reach, 1e-6)
            line.append(end.copy())
        lines.append(line)
    return lines


def strands(folder):
    """Draws the locks of hair used on the ribbons: strand by strand, running together towards the tips."""
    import bpy
    rng = np.random.default_rng(4)
    height, wide = 512, 256
    down = np.linspace(0, 1, height)[:, None]
    across = np.arange(wide)[None, :] + 0.5
    picture = np.zeros((height, wide * LOCKS, 4), dtype=np.float32)
    for lock in range(LOCKS):
        thin = lock == LOCKS - 1
        color, alpha = np.full((height, wide), 0.5), np.zeros((height, wide))
        # Strands run together into a few tips.
        tips = np.linspace(0.18, 0.82, 4) + rng.uniform(-0.05, 0.05, 4)
        ends = rng.uniform(0.78, 1.0, 4)
        for _ in range(14 if thin else 60):
            start = rng.uniform(0.06, 0.94)
            tip = int(np.argmin(np.abs(tips - start - rng.normal(0, 0.10))))
            pull = rng.uniform(0.35, 0.85)
            # They start at different heights, or the roots would show as a row.
            begin = rng.uniform(0.0, 0.22)
            bend = rng.uniform(0.0, 0.020) * np.sin(down * rng.uniform(3, 8) + rng.uniform(0, 6))
            middle = (start + (tips[tip] - start) * pull * down ** 1.6 + bend * down) * wide
            end = ends[tip] * rng.uniform(0.72, 1.0)
            half = rng.uniform(1.0, 2.6) * np.clip((end - down) / 0.45, 0, 1) ** 0.7
            cover = np.clip(half - np.abs(across - middle) + 0.5, 0, 1) * np.clip((down - begin) / 0.03, 0, 1)
            # The light catches the middle of a strand.
            tone = rng.uniform(0.30, 0.68) + 0.10 * np.clip(1 - np.abs(across - middle) / np.maximum(half, 0.5), 0, 1)
            color = color * (1 - cover) + tone * cover
            alpha = np.maximum(alpha, cover)
        picture[:, lock * wide:(lock + 1) * wide, :3] = color[..., None]
        picture[:, lock * wide:(lock + 1) * wide, 3] = alpha
    image = bpy.data.images.new("strands", wide * LOCKS, height, alpha=True)
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels.foreach_set(np.ascontiguousarray(picture[::-1]).ravel())
    image.file_format = "PNG"
    path = os.path.join(folder, "strands.png")
    image.filepath_raw = path
    image.save()
    if not os.path.exists(path + ".import"):
        with open(path + ".import", "w", newline="\n") as file:
            file.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\n')