"""A skater's gloves. They are modelled closed round the shaft, so the grip is exact, and their fingers have bones, so the game can
open a hand that lets go. Every padded roll of a finger is a piece of its own that turns whole, as on a real glove.

In hand space, in metres: x towards the thumb, y out from the wrist, z the back of the hand. The shaft runs along x at GRIP."""
import math

import numpy as np

from shapes import blob, capsule, fuse, loft, ring, unit, vec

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


def rolls(first, last, shorter=0.0):
    """One row of padded rolls across the four fingers, between two joints. They are bent round the shaft: straight ones would
    cut the corner through it."""
    along = unit(last - first)
    out = np.cross(vec(1, 0, 0), along)
    middle = (first + last) / 2
    # Padded on the outside, away from the shaft.
    out = out if np.dot(out, middle - vec(0, GRIP, 0)) > 0 else -out
    half = np.linalg.norm(last - first) / 2
    made = []
    for i, x in enumerate(ACROSS):
        small = (1.0, 1.04, 1.0, 0.90)[i]
        bent = [vec(0, GRIP, 0) + unit(first * (1 - t) + last * t - vec(0, GRIP, 0)) * (AROUND + 0.0006) + vec(x, 0, 0) for t in (0, 0.33, 0.67, 1)]
        made += [capsule(a, b, FINGER * 0.95 * small) for a, b in zip(bent, bent[1:])]
        made.append(blob(middle + vec(x, 0, 0) + out * 0.0095, (0.0128, half * (0.98 - shorter), 0.0125 * small), 3.0, [(1, 0, 0), along, out]))
    return fuse(made, 0.0036, 1, 0.55)


def slanted(part):
    """The shaft lies slanted across a hand: towards the wrist the palm runs off to the little finger's side, to meet the arm."""
    verts, faces = part
    lean = np.clip((0.075 - verts[:, 1]) / 0.075, 0, 1.2) ** 1.4 * 0.017
    return verts - np.outer(lean, (1, 0, 0)), faces


def pieces():
    """Returns ([(part, bone)] of padding, the leather of the palm with the wrist, the cuff), in hand space. The cuff is worn on
    the arm and the hand turns in it on a round wrist, like a ball in a cup, so however the wrist bends nothing is squeezed flat."""
    # The back of the hand and the knuckles, with a break between each two rolls of padding.
    back = [blob((0, 0.066, HOLLOW + 0.0165), (0.052, 0.054, 0.0160), 3.0)]
    back += [blob((0, y, 0.050 - 0.003 * i), (0.0535 - 0.003 * i, 0.0125, 0.0135), 3.4) for i, y in enumerate((0.094, 0.067, 0.040, 0.014))]
    back += [blob((0, 0.026, 0.014), (0.046, 0.036, 0.028), 2.4)]
    padding = [(slanted(fuse(back, 0.0050, 1, 0.55)), "hand")]
    for i in range(3):
        padding.append((rolls(FINGERS[i], FINGERS[i + 1], 0.10 * (i == 2)), BONES[i][0]))
    padding.append((fuse([capsule(THUMB[0], THUMB[1], 0.0205, 0.0185), blob((THUMB[0] + THUMB[1]) / 2 + vec(0.006, 0, 0.002), (0.0135, 0.024, 0.0165), 3.0, [(0.88, -0.42, 0.2), THUMB[1] - THUMB[0], np.cross((0.88, -0.42, 0.2), THUMB[1] - THUMB[0])])], 0.0042, 1, 0.55), "thumb_1"))
    padding.append((fuse([capsule(THUMB[1], THUMB[2], 0.0180, 0.0155), capsule(THUMB[2], THUMB[3], 0.0155, 0.0130)], 0.0040, 1, 0.55), "thumb_2"))
    # The palm: the heel of the hand, the ball of the thumb, and the hollow between them that the shaft is pressed into.
    leather = fuse([
        capsule((-0.026, 0.058, -0.002), (-0.016, 0.014, -0.004), 0.0190, 0.0230), capsule((0.004, 0.060, 0.004), (0.004, 0.014, 0.000), 0.0180, 0.0260),
        capsule((0.036, 0.046, -0.012), (0.016, 0.012, -0.004), 0.0205, 0.0240), blob((0, 0.072, HOLLOW + 0.009), (0.047, 0.040, 0.0062), 3.0),
        blob((0, 0.0, 0.002), (0.0405, 0.0400, 0.0385), 2.0),
    ], 0.0040, 4, 0.45)
    # Short and close to the arm, so that it stays off the other arm, the pants and the shaft.
    cuff = loft([
        ring((0, -0.086, 0.003), 0.0580, 0.0550, 2.4, (1, 0, 0), (0, 0, -1)), ring((0, -0.081, 0.003), 0.0598, 0.0568, 2.4, (1, 0, 0), (0, 0, -1)),
        ring((0, -0.045, 0.003), 0.0550, 0.0515, 2.4, (1, 0, 0), (0, 0, -1)), ring((0, -0.012, 0.002), 0.0490, 0.0465, 2.2, (1, 0, 0), (0, 0, -1)),
        ring((0, 0.004, 0.002), 0.0470, 0.0445, 2.1, (1, 0, 0), (0, 0, -1)), ring((0, 0.008, 0.002), 0.0420, 0.0400, 2.1, (1, 0, 0), (0, 0, -1)),
    ], 28, 4)
    panel = blob((0, -0.046, 0.0530), (0.041, 0.028, 0.0095), 3.6, [(1, 0, 0), (0, 0.99, -0.13), (0, 0.13, 0.99)])
    leather = slanted(leather)
    for name, (verts, _) in [(bone, part) for part, bone in padding] + [("palm", leather)]:
        near = verts[np.abs(verts[:, 0]) < 0.045]
        print("  glove %s: %.1f mm from the middle of the shaft" % (name, 1000 * np.hypot(near[:, 1] - GRIP, near[:, 2]).min()))
    return padding, leather, fuse([cuff, panel], 0.0058, 2, 0.6)
