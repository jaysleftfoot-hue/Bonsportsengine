"""A skater's gloves. They are modelled closed round the shaft, so the grip is exact, and their fingers have bones, so the game can
open a hand that lets go. Every padded roll is a closed cushion of its own, as on a real glove, so the valleys between them stay crisp:
padding on the back of a dark lining, leather on the side that holds the stick, and a flared cuff with bound edges.

In hand space, in metres: x towards the thumb, y out from the wrist, z the back of the hand. The shaft runs along x at GRIP."""
import math

import numpy as np

from shapes import blob, capsule, fuse, loft, merge, ring, tube, unit, vec

# The middle of the shaft. rig.GRIP is the same distance.
GRIP = 0.100
# The taped shaft is 32 mm across at its widest, and it may lie any way round in the fist.
HOLLOW = 0.0170
# Half the thickness of a padded finger, and where the middles of the fingers are across the hand.
FINGER = 0.0135
ACROSS = (0.0375, 0.0125, -0.0125, -0.0370)
AROUND = HOLLOW + FINGER
# The joints of the closed fingers, in degrees round the shaft from the back of the hand: knuckle, two joints and the tip.
CLOSED = (28, 100, 172, 236)


def round_shaft(degrees, away=AROUND, x=0.0):
    a = math.radians(degrees)
    return vec(x, GRIP + math.sin(a) * away, math.cos(a) * away)


FINGERS = [round_shaft(a) for a in CLOSED]
# The thumb goes over the first two fingers and holds them shut.
THUMB = [vec(0.041, 0.022, 0.000), vec(0.049, 0.061, -0.026), vec(0.034, 0.086, -0.0535), vec(0.006, 0.096, -0.0585)]
# Each bone as (name, parent, from, to).
BONES = [("fingers_1", "hand", FINGERS[0], FINGERS[1]), ("fingers_2", "fingers_1", FINGERS[1], FINGERS[2]), ("fingers_3", "fingers_2", FINGERS[2], FINGERS[3]),
         ("thumb_1", "hand", THUMB[0], THUMB[1]), ("thumb_2", "thumb_1", THUMB[1], THUMB[2])]


# What a piece is made of. build_players.py paints it into the points, and gear.gdshader gives each its colour.
PADDING, PALM, TRIM, LINING = "", "palm", "trim", "lining"


def cushion(path, outs, wide, thick, power=2.5, ends=5.0, segments=12):
    """A stuffed roll along a path. outs is which way is out of the hand at each point, and wide and thick are half its size across
    the path and outwards. It closes fast at both ends, like leather pulled into a seam."""
    path, outs = np.array(path, dtype=float), np.array(outs, dtype=float)
    given = np.linspace(0, 1, len(path))
    rings = []
    for t in (0.0, 0.025, 0.085, 0.20, 0.35, 0.5, 0.65, 0.80, 0.915, 0.975, 1.0):
        at = lambda values, where: np.array([np.interp(where, given, values[:, k]) for k in range(3)])
        along = unit(at(path, min(t + 0.03, 1)) - at(path, max(t - 0.03, 0)))
        out = at(outs, t)
        out = unit(out - along * (out @ along))
        size = max(1 - abs(1 - 2 * t) ** ends, 0) ** (1 / 2.2)
        rings.append(ring(at(path, t), max(wide * (0.55 + 0.45 * size) * (size > 0), 1e-4), max(thick * size, 1e-4), power, np.cross(out, along), out))
    return loft(rings, segments, 1)


def finger_padding(row, x, size, start, stop):
    """One padded roll on the outside of a finger, between two parts (0 to 1) of the bone it lies on. It is bent round the shaft:
    a straight one would cut the corner through it."""
    first, last = CLOSED[row], CLOSED[row + 1]
    turns = np.linspace(first + (last - first) * start, first + (last - first) * stop, 7)
    return cushion([round_shaft(a, AROUND + 0.0042, x) for a in turns], [round_shaft(a, 1.0) - vec(0, GRIP, 0) for a in turns], 0.0128 * size, 0.0116 * size, 2.9, segments=10)


def finger_core(row, x, size, lift, thick):
    """What is under the padding of a finger: leather against the shaft, or the dark lining between the rolls."""
    step = (CLOSED[row + 1] - CLOSED[row]) / 4
    places = [(-0.42, 0.30), (-0.34, 0.66), (-0.20, 0.90)] + [(k, 1.0) for k in range(5)] + [(4.20, 0.90), (4.34, 0.66), (4.42, 0.30)]
    half = FINGER * thick * size
    rings = [ring(round_shaft(CLOSED[row] + step * k, AROUND + lift, x), half * part, half * part, 2.0, (1, 0, 0), round_shaft(CLOSED[row] + step * k, 1.0) - vec(0, GRIP, 0)) for k, part in places]
    return loft(rings, 8, 1)


# How far to the little finger's side of the fist the wrist is. A stick lies slanted across a hand, from the first joint of the
# pointing finger to the heel, by some 27 degrees. TrueArms.LEANS is the same distance, and brings the arm there. A goalie's hand
# is brought to his stick another way and stays straighter.
LEANS, GOALIE_LEANS = 0.050, 0.017


def slanted(part, leans):
    """The shaft lies slanted across a hand: towards the wrist the palm runs off to the little finger's side, to meet the arm."""
    verts, faces = part
    lean = np.clip((0.082 - verts[:, 1]) / 0.082, 0, 1.2) ** 1.15 * leans
    return verts - np.outer(lean, (1, 0, 0)), faces


def back_roll(y, half, high):
    """A roll right across the back of the hand, which curves down to both edges of it."""
    sides = np.linspace(-half, half, 9)
    return cushion([vec(x, y, high - 5.4 * x * x) for x in sides], [vec(11.0 * x, 0, 1) for x in sides], 0.0137, 0.0125, 2.5, 7.0, 14)


# The cuff from the arm to the hand: how far down the arm, and half its width and depth. Short and close to the arm, so that it
# stays off the other arm, the pants and the shaft.
CUFF = [(-0.088, 0.0580, 0.0550), (-0.075, 0.0575, 0.0545), (-0.045, 0.0530, 0.0495), (-0.012, 0.0478, 0.0450), (0.004, 0.0455, 0.0430), (0.008, 0.0410, 0.0390)]


def round_cuff(degrees, y, lift=0.0):
    """A point on the cuff this far round from the middle of the back of the hand."""
    down, wide, deep = np.array(CUFF).T
    a = math.radians(degrees)
    return vec(math.sin(a) * (np.interp(y, down, wide) + lift), y, 0.003 + math.cos(a) * (np.interp(y, down, deep) + lift))


def cuff_roll(y, reach, half):
    turns = np.linspace(-reach, reach, 11)
    return cushion([round_cuff(a, y, 0.0005) for a in turns], [(math.sin(math.radians(a)), 0.12, math.cos(math.radians(a))) for a in turns], half, 0.0085, 2.5, 9.0, 12)


def pieces(leans=LEANS):
    """Returns [(part, bone, what it is made of)] in hand space. The cuff is worn on the arm and the hand turns in it on a round
    wrist, like a ball in a cup, so however the wrist bends nothing is squeezed flat."""
    made = []

    def add(bone, kind, parts, slant=False):
        part = merge(parts)
        made.append((slanted(part, leans) if slant else part, bone, kind))

    # The back of the hand: four rolls with the lining showing in the valleys, and a pad down the little finger's edge.
    add("hand", LINING, [blob((0, 0.060, HOLLOW + 0.0165), (0.0505, 0.052, 0.0160), 3.0, segments=20, rows=12)], True)
    add("hand", PADDING, [back_roll(y, half, high) for y, half, high in ((0.0965, 0.0535, 0.0480), (0.0690, 0.0535, 0.0505), (0.0415, 0.0510, 0.0500), (0.0140, 0.0475, 0.0465))], True)
    add("hand", PADDING, [cushion([(-0.0505, y, 0.020) for y in (0.018, 0.050, 0.082)], [(-1, 0, 0.35)] * 3, 0.0135, 0.0080)], True)
    for row in range(3):
        shells = []
        for i, x in enumerate(ACROSS):
            size = (1.0, 1.04, 1.0, 0.90)[i]
            for start, stop in (((0.03, 0.52), (0.53, 1.02)), ((0.02, 0.98),), ((0.03, 1.10 - 0.10 * (i == 3)),))[row]:
                shells.append(finger_padding(row, x, size, start, stop))
        add(BONES[row][0], PADDING, shells)
        for kind, lift, thick in ((PALM, -0.0006, 0.93), (LINING, 0.0034, 0.86)):
            add(BONES[row][0], kind, [finger_core(row, x, (1.0, 1.04, 1.0, 0.90)[i], lift, thick) for i, x in enumerate(ACROSS)])
    # The thumb: a stiff pad on its outside over each bone, and leather inside.
    add("thumb_1", PALM, [capsule(THUMB[0], THUMB[1], 0.0190, 0.0170)])
    out = vec(0.88, -0.42, 0.20)
    add("thumb_1", PADDING, [cushion([THUMB[0] * (1 - t) + THUMB[1] * t + out * 0.0085 for t in (-0.10, 0.5, 1.02)], [out] * 3, 0.0190, 0.0140, 2.9)])
    add("thumb_2", PALM, [capsule(THUMB[1], THUMB[2], 0.0165, 0.0145), capsule(THUMB[2], THUMB[3], 0.0145, 0.0125)])
    over = [vec(0.62, -0.30, -0.72), vec(0.30, -0.25, -0.92), vec(0.10, 0.10, -1.0)]
    add("thumb_2", PADDING, [cushion([THUMB[1] + over[0] * 0.006, (THUMB[1] + THUMB[2]) / 2 + over[0] * 0.0065, THUMB[2] + over[1] * 0.0055], [over[0], over[0], over[1]], 0.0168, 0.0125, 2.9),
                                 cushion([THUMB[2] + over[1] * 0.0050, (THUMB[2] + THUMB[3]) / 2 + over[1] * 0.0050, THUMB[3] + vec(-0.006, 0.002, 0) + over[2] * 0.0035], [over[1], over[1], over[2]], 0.0150, 0.0112, 2.9)])
    # The palm: the heel of the hand, the ball of the thumb, and the hollow between them that the shaft is pressed into.
    add("hand", PALM, [fuse([
        capsule((-0.026, 0.058, -0.002), (-0.016, 0.014, -0.004), 0.0190, 0.0230), capsule((0.004, 0.060, 0.004), (0.004, 0.014, 0.000), 0.0180, 0.0260),
        capsule((0.036, 0.046, -0.012), (0.016, 0.012, -0.004), 0.0205, 0.0240), blob((0, 0.072, HOLLOW + 0.009), (0.047, 0.040, 0.0062), 3.0),
    ], 0.0040, 4, 0.22)], True)
    add("hand", LINING, [blob((0, 0.0, 0.002), (0.0405, 0.0400, 0.0385), 2.0, segments=20, rows=12)], True)
    # And what joins the thumb to it, however far the palm leans.
    add("hand", PALM, [capsule((0.039, 0.024, -0.002), (0.016 - leans, 0.014, -0.003), 0.0185, 0.0235)])
    # The cuff: a lining that is open towards the arm, with two rolls round the back of it, leather below and a bound edge.
    rim = [(-0.050, 0.0490, 0.0460), (-0.084, 0.0530, 0.0500), (-0.0895, 0.0555, 0.0525)]
    add("forearm", PADDING, [loft([ring((0, y, 0.003), wide, deep, 2.3, (1, 0, 0), (0, 0, -1)) for y, wide, deep in rim + CUFF], 28, 2)])
    add("forearm", TRIM, [cuff_roll(-0.0660, 96, 0.0155)])
    add("forearm", PADDING, [cuff_roll(-0.0345, 88, 0.0150), cuff_roll(-0.0085, 62, 0.0100)])
    add("forearm", TRIM, [tube([round_cuff(a, -0.0885, 0.0010) for a in range(0, 361, 15)], [0.0030] * 25, 8, 1, hint=(0, 1, 0))])
    for (verts, _), bone, kind in made:
        near = verts[np.abs(verts[:, 0]) < 0.045]
        print("  glove %s %s: %.1f mm from the middle of the shaft" % (bone, kind or "padding", 1000 * np.hypot(near[:, 1] - GRIP, near[:, 2]).min(initial=1.0)))
    return made
