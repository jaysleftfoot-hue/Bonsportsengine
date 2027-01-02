"""Builds assets/hockey/pro/players/official.glb: the model and animations that referees and linesmen share.

    blender --background --factory-startup --python tools/players/build_official.py -- [preview folder]

The skates, helmet and legwork are the players'. The striped shirt, long trousers, bare hands, whistle and signals are made
here. The look follows photos of NHL linesmen: a shirt tucked into loose black trousers that fall over the boots, no gloves,
and a finger whistle on the left hand.
"""
import math
import os
import sys
import traceback

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import body
import build_players as players
import heads
import rig as rigging
import rig_data
import skate
from body import ARM, SHOULDER, mirror
from shapes import blob, capsule, fuse, loft, merge, ring, smoothstep, tube, unit, vec

players.PREVIEW_COLORS.update({"hand": (0.72, 0.50, 0.39), "jersey": (0.8, 0.8, 0.8), "pants": (0.02, 0.02, 0.022), "helmet": (0.02, 0.02, 0.02)})
LEGS = ["pelvis", "thigh_L", "thigh_R", "shin_L", "shin_R"]


# --- Shape ---

def trousers():
    """Long and loose, down over the tops of the skates."""
    hips = loft([
        ring((0, 0.004, 1.045), 0.170, 0.128, 2.3), ring((0, 0.008, 0.98), 0.184, 0.138, 2.4),
        ring((0, 0.010, 0.89), 0.194, 0.146, 2.5), ring((0, 0.008, 0.82), 0.184, 0.140, 2.4),
    ], 40, 5)
    leg = loft([
        ring((0.098, 0.006, 0.93), 0.092, 0.122, 2.4), ring((0.112, 0.000, 0.80), 0.098, 0.124, 2.4),
        ring((0.117, -0.004, 0.67), 0.091, 0.112, 2.3), ring((0.118, -0.006, 0.54), 0.083, 0.102, 2.2),
        ring((0.121, 0.006, 0.40), 0.080, 0.106, 2.2), ring((0.124, 0.014, 0.28), 0.080, 0.118, 2.2),
        ring((0.125, 0.010, 0.19), 0.081, 0.124, 2.2), ring((0.125, 0.004, 0.135), 0.081, 0.126, 2.2),
    ], 32, 6)
    verts, faces = fuse([hips, leg, mirror(leg)], 0.0095, 4, 0.5)
    return body.add_folds(verts, faces, 0.008)


def shirt():
    """Returns the draped shirt and where each point was before draping, where its stripes belong."""
    u, v = vec(0, 1, 0), unit(vec(1, 0, 1))
    at = lambda t: SHOULDER + ARM * 0.57 * t

    def shape(torso_size, sleeve_size):
        t, a = torso_size, sleeve_size
        torso = loft([
            ring((0, 0.004, 0.93), 0.150, 0.110, 2.3), ring((0, 0.004, 1.00), 0.157, 0.116, 2.3),
            ring((0, 0.002, 1.065), 0.186 * t, 0.142 * t, 2.4), ring((0, 0.0, 1.20), 0.206 * t, 0.148 * t, 2.5),
            ring((0, -0.003, 1.36), 0.226 * t, 0.150 * t, 2.5), ring((0, 0.0, 1.46), 0.224 * t, 0.142 * t, 2.4),
            ring((0, 0.005, 1.535), 0.186 * t, 0.122 * t, 2.2), ring((0, 0.01, 1.585), 0.122 * t, 0.100 * t, 2.1),
            ring((0, 0.010, 1.622), 0.083 * t, 0.086 * t, 2.0),
        ], 48, 6)
        sleeve = loft([
            ring(at(-0.18), 0.062 * a, 0.056 * a, 2, u, v), ring(at(0.02), 0.090 * a, 0.080 * a, 2.1, u, v),
            ring(at(0.16), 0.085 * a, 0.078 * a, 2, u, v), ring(at(0.38), 0.071 * a, 0.069 * a, 2, u, v),
            ring(at(0.53), 0.067 * a, 0.065 * a, 2, u, v), ring(at(0.72), 0.058 * a, 0.057 * a, 2, u, v),
            ring(at(0.92), 0.046, 0.043, 2, u, v), ring(at(0.985), 0.039, 0.035, 2, u, v),
        ], 32, 6)
        cap = blob(SHOULDER + vec(0.0, 0, -0.008), (0.090 * a, 0.098 * a, 0.066 * a), 2.3)
        slope = tube([(0.045, 0.012, 1.560), (0.115, 0.012, 1.538), (0.195, 0.012, 1.505)], [0.054 * a] * 3, 20, 4)
        return [torso, sleeve, mirror(sleeve), cap, mirror(cap), slope, mirror(slope)]

    verts, faces = fuse(shape(1.0, 1.0), 0.0080, 10, 0.55)
    verts, faces, neck = body.without_caps(verts, faces, verts[:, 2].min() + 0.012)
    under = fuse(shape(0.86, 0.78), 0.012, 4, 0.5)
    waist = smoothstep(1.055, 1.025, verts[:, 2]) * (np.abs(verts[:, 0]) < 0.24)
    pinned = np.maximum(np.maximum(smoothstep(1.35, 1.12, body.neck_reach(verts)), waist), smoothstep(0.86, 0.92, body.along_sleeve(verts)) * (np.abs(verts[:, 0]) > 0.3))
    return body.drape(verts, faces, under, pinned, 0.03), faces, verts, neck


# Every finger has three bones, from the knuckle to the tip, and so does the thumb. These are its joints in hand space.
def joints_of(i):
    across, length = 0.0320 - 0.0212 * i, (0.040, 0.045, 0.041, 0.032)[i]
    out = across * 0.20
    a = vec(across, 0.082, 0.001)
    b = a + vec(out, length, -0.010)
    c = b + vec(out * 0.6, 0.022, -0.017)
    return [a, b, c, c + vec(out * 0.3, 0.010, -0.018)]


NAMES = ("thumb", "index", "middle", "ring", "little")
FINGERS = {name: joints_of(i) for i, name in enumerate(NAMES[1:])}
FINGERS["thumb"] = [vec(0.018, 0.004, -0.003), vec(0.034, 0.029, -0.007), vec(0.052, 0.054, -0.016), vec(0.055, 0.082, -0.026)]
# How far each bone of a finger is turned down from flat, in degrees: held straight, and in a fist.
STRAIGHT, FIST = (3, 7, 10), (76, 168, 226)
# Which way the thumb's bones point when it lies across the fingers of a fist, and when it is laid beside the open hand.
THUMB_ACROSS = (vec(0.52, 0.66, -0.54), vec(-0.10, 0.66, -0.74), vec(-0.78, 0.52, -0.34))
THUMB_BESIDE = (vec(0.60, 0.78, -0.18), vec(0.42, 0.90, -0.12), vec(0.22, 0.97, -0.10))
# A hand's fingers from the thumb to the little one: 0 is straight and 1 is in a fist.
RELAXED, OPEN, CLENCHED = (0.12, 0.24, 0.28, 0.32, 0.36), (0.0, 0.03, 0.02, 0.03, 0.05), (1, 1, 1, 1, 1)
POINTING, CLASPING = (0.75, 0.02, 0.92, 0.96, 1.0), (0.55, 0.50, 0.50, 0.52, 0.54)


def out_of_hand(points):
    return body.WRIST + np.asarray(points) @ body.HAND_AXES


def add_finger_bones():
    """Puts the bones of the fingers on the skeleton. Only officials have them: everybody else wears gloves."""
    for side, flip in (("_L", np.ones(3)), ("_R", rigging.FLIP)):
        for name, places in FINGERS.items():
            for i in range(3):
                bone = (("hand" if i == 0 else "%s_%d" % (name, i)) + side, out_of_hand(places[i]) * flip, out_of_hand(places[i + 1]) * flip)
                rigging.MODEL_BONES["%s_%d%s" % (name, i + 1, side)] = bone
                rigging.BONES["%s_%d%s" % (name, i + 1, side)] = (bone[0], body.proportioned(bone[1]), body.proportioned(bone[2]))


def finger_weights(verts, faces, side):
    """Every point of a hand follows the bones of one finger only, so that no finger pulls on the next one."""
    flat = (verts * (1 if side == "_L" else -1, 1, 1) - body.WRIST) @ body.HAND_AXES.T
    def away(a, b):
        line = b - a
        t = np.clip((flat - a) @ line / (line @ line), 0, 1)
        return np.linalg.norm(flat - a - t[:, None] * line, axis=1)
    chains = np.array([[away(places[i], places[i + 1]) for i in range(3)] for places in FINGERS.values()])
    nearest_one = chains.min(axis=1).argmin(axis=0)
    names, columns = ["hand" + side], [np.zeros(len(verts))]
    for f, (name, places) in enumerate(FINGERS.items()):
        mine = nearest_one == f
        # From one bone to the next over the width of the finger, square to it.
        shares = np.zeros((3, len(verts)))
        on = np.ones(len(verts))
        for i in range(3):
            way = unit(places[i + 1] - places[i])
            if i:
                way = unit(way + unit(places[i] - places[i - 1]))
            past = smoothstep(-0.008, 0.008, (flat - places[i]) @ way)
            if i == 0 and name == "thumb":
                past = past * smoothstep(0.034, 0.016, chains[f, 0])
            on = on * past
            shares[i] = on
        for i in range(3):
            names.append("%s_%d%s" % (name, i + 1, side))
            columns.append(mine * (shares[i] - (shares[i + 1] if i < 2 else 0)))
    weights = np.column_stack(columns)
    weights[:, 0] = np.maximum(1 - weights[:, 1:].sum(axis=1), 0)
    return names, players.four_bones(evened(weights, faces, 2, np.ones(len(verts), dtype=bool)))


def curled(out, side, curl):
    """Puts the bones of the fingers of one hand where the pose wants them."""
    sign = 1 if side == "_L" else -1
    to_world = Matrix([[float(c) for c in row] for row in (body.HAND_AXES * (sign, 1, 1)).T])
    for f, name in enumerate(NAMES):
        parent, before = out["hand" + side], Matrix.Identity(3)
        for i in range(3):
            places = FINGERS[name]
            rest = Vector(unit(places[i + 1] - places[i]))
            if name == "thumb":
                open_way = Vector(THUMB_BESIDE[i]).normalized()
                turned = open_way.rotation_difference(Vector(THUMB_ACROSS[i]).normalized())
                turn = Matrix.Identity(3).to_quaternion().slerp(turned, curl[f]).to_matrix() @ rest.rotation_difference(open_way).to_matrix()
            else:
                down = STRAIGHT[i] + (FIST[i] - STRAIGHT[i]) * curl[f]
                # Modelled a little apart, they lie side by side unless they're spread.
                together = Matrix.Rotation(math.atan2(rest.x, math.hypot(rest.y, rest.z)) * (0.6 + 0.55 * curl[f]), 3, "Z")
                turn = Matrix.Rotation(-math.radians(down), 3, "X") @ together @ Matrix.Rotation(-math.atan2(rest.z, rest.y), 3, "X")
            own = to_world @ (before.inverted() @ turn) @ to_world.inverted()
            before = turn
            bone = "%s_%d%s" % (name, i + 1, side)
            start = rigging.v(rigging.BONES[bone][1])
            parent = parent @ Matrix.Translation(start) @ own.to_4x4() @ Matrix.Translation(-start)
            out[bone] = parent


def hand():
    """A bare hand, half open. Made in hand space like the gloves: x towards the thumb, y out from the wrist, z the back of the hand."""
    x, z = (1, 0, 0), (0, 0, -1)
    parts = [loft([ring((0, -0.034, 0.0), 0.022, 0.017, 2.2, x, z), ring((0, -0.01, 0.0), 0.028, 0.021, 2.2, x, z), ring((0, 0.02, 0.0), 0.034, 0.019, 2.3, x, z)], 24, 4),
             blob((0, 0.050, 0.0), (0.0425, 0.046, 0.0165), 2.7), blob((0.024, 0.032, -0.008), (0.018, 0.028, 0.016), 2.2)]
    for i, name in enumerate(NAMES[1:]):
        a, b, c, d = FINGERS[name]
        r = (0.0099, 0.0102, 0.0098, 0.0088)[i]
        parts += [capsule(a, b, r, r * 0.95), capsule(b, c, r * 0.95, r * 0.9), capsule(c, d, r * 0.9, r * 0.8)]
    parts += [capsule((0.030, 0.022, -0.005), (0.052, 0.054, -0.016), 0.0135, 0.0112), capsule((0.052, 0.054, -0.016), (0.055, 0.082, -0.026), 0.0110, 0.0090)]
    return body.from_hand(fuse(parts, 0.0028, 2, 0.55))


def whistle():
    """A finger whistle, worn on the first two fingers."""
    grip = [tube([(x + 0.0125 * math.cos(a), 0.106, -0.003 + 0.0125 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 17)], [0.0028] * 17, 8, 1) for x in (0.032, 0.011)]
    return body.from_hand(merge(grip + [blob((0.022, 0.110, 0.018), (0.021, 0.013, 0.009), 4.0), blob((0.022, 0.128, 0.019), (0.010, 0.010, 0.0045), 4.0)]))


def build_parts():
    """A list of (material, vertices, faces, bones, where the points were before draping)."""
    parts = []

    def add(material, part, bones, flat=None):
        parts.append((material, part[0], part[1], bones, part[0] if flat is None else flat))

    def add_pair(material, part, bones):
        add(material, part, [b + "_L" for b in bones])
        add(material, mirror(part), [b + "_R" for b in bones])

    legs = trousers()
    draped, faces, flat, edge = shirt()
    add("pants", legs, LEGS)
    add("jersey", (draped, faces), body.TORSO + body.ARMS, flat)
    around = np.linspace(0, 2 * math.pi, 41)
    add("collar", tube([(body.NECK[0] * math.sin(a), 0.010 - body.NECK[1] * math.cos(a), edge + 0.003) for a in around], [0.0105] * 41, 10, 2, hint=(0, 0, 1)), ["chest"])
    shell, trim, flaps, holder, steel, laces = skate.skate(False)
    for material, part in (("boot", shell), ("toe", trim), ("holder", holder), ("steel", steel), ("lace", laces)):
        add_pair(material, part, ["foot"])
    add_pair("toe", flaps, ["foot", "shin"])
    add("base", body.collar(), ["neck", "chest"])
    dome, fittings, visor = body.helmet()
    add("helmet", dome, ["head"])
    add("fitting", fittings, ["head"])
    add("visor", visor, ["head"])
    add_pair("hand", hand(), ["hand"])
    add("fitting", whistle(), ["index_1_L"])
    return parts


def nearest(points, others):
    tree = KDTree(len(others))
    for i, p in enumerate(others):
        tree.insert(p, i)
    tree.balance()
    return np.array([tree.find(p)[1] for p in points])


def evened(weights, faces, times, where):
    """Spreads weights over neighbouring points, so cloth stretches instead of splitting."""
    edges = np.array([(f[i], f[(i + 1) % len(f)]) for f in faces for i in range(len(f))])
    for _ in range(times):
        total, count = np.zeros_like(weights), np.zeros(len(weights))
        for a, b in ((0, 1), (1, 0)):
            np.add.at(total, edges[:, a], weights[edges[:, b]])
            np.add.at(count, edges[:, a], 1)
        weights[where] = (0.5 * weights + 0.5 * total / np.maximum(count, 1)[:, None])[where]
    return weights


def weigh(material, verts, faces, bones, legs):
    """Which bones move each point. legs is (points, weights) of the trousers, which the tucked end of the shirt follows."""
    if material == "pants":
        weights = players.bone_weights(verts, bones, 5)
        # One leg never pulls on the other below the seat.
        for i, bone in enumerate(bones):
            if bone[-2:] in ("_L", "_R"):
                own = verts[:, 0] * (1 if bone.endswith("_L") else -1)
                weights[:, i] *= np.maximum(smoothstep(0.78, 0.88, verts[:, 2]), smoothstep(-0.004, 0.004, own))
        weights /= weights.sum(axis=1, keepdims=True)
        return bones, players.four_bones(evened(weights, faces, 8, verts[:, 2] > 0.3))
    if material == "jersey":
        weights = players.bone_weights(verts, bones, 4.5)
        hold = np.where(np.abs(verts[:, 0]) < 0.27, smoothstep(1.08, 1.32, verts[:, 2]), 1.0)
        weights *= np.column_stack([hold if "arm" in bone else np.ones(len(verts)) for bone in bones])
        weights /= weights.sum(axis=1, keepdims=True)
        follow = (smoothstep(1.13, 1.04, verts[:, 2]) * (np.abs(verts[:, 0]) < 0.27))[:, None]
        names = bones + ["thigh_L", "thigh_R"]
        copied = np.zeros((len(verts), len(names)))
        copied[:, [names.index(b) for b in LEGS[:3]]] = legs[1][nearest(verts, legs[0])][:, :3]
        copied /= np.maximum(copied.sum(axis=1, keepdims=True), 1e-6)
        combined = np.column_stack([weights, np.zeros((len(verts), 2))]) * (1 - follow) + copied * follow
        return names, players.four_bones(evened(combined, faces, 10, np.ones(len(verts), dtype=bool)))
    if material == "hand":
        return finger_weights(verts, faces, bones[0][-2:])
    if bones[0].startswith("foot") and len(bones) == 2:
        follow = skate.flex(verts)
        return bones, np.column_stack([1 - follow, follow])
    return bones, players.bone_weights(verts, bones)


# --- Movement ---

def side_of(hand_pose, sign):
    """The same pose for the other hand."""
    return {k: x if k == "curl" else (x[0] * sign, *x[1:]) for k, x in hand_pose.items()}


def solved(p):
    """Turns "left" and "right" hands into what rig.pose() knows. It places the right one by the stick, which nobody sees here."""
    p = dict(p)
    left, right = p.pop("left"), p.pop("right")
    thumb = Vector(right["thumb"]).normalized()
    heel = Vector(right["at"]) + thumb * (rigging.STICK_LENGTH - 0.05)
    blade = thumb.cross(Vector((0.3, 0.5, 0.8))).normalized()
    return rigging.adjust(p, shaft=tuple(thumb), heel=tuple(heel), blade=tuple(blade), top_hand=0.05, fingers_R=right["fingers"], elbow_R=right["elbow"],
                          free_hand={k: left[k] for k in ("at", "thumb", "fingers")}, elbow_L=left["elbow"], fingers_L=None, curl_L=left["curl"], curl_R=right["curl"])


body_pose = rigging.pose


def pose_with_fingers(p):
    out = body_pose(p)
    for side in ("_L", "_R"):
        curled(out, side, p["curl" + side])
    return out


rigging.pose = pose_with_fingers


def with_hands(p, left, right=None):
    """right is given as if it were a left hand, like left."""
    return rigging.adjust(p, left=left, right=side_of(right if right else left, -1))


def spot(at, thumb, fingers, elbow=(0.8, 0.7, -0.3), curl=RELAXED):
    return {"at": at, "thumb": thumb, "fingers": fingers, "elbow": elbow, "curl": curl}


HANGING = spot((0.33, -0.10, 0.92), (-0.35, -0.9, 0.1), (0.05, -0.20, -1), (0.7, 0.8, -0.2))
CLOSE = spot((0.34, -0.28, 1.00), (-0.5, -0.3, 0.75), (-0.15, -0.8, -0.55), (0.8, 0.7, -0.4))
SWUNG_BACK = spot((0.42, 0.20, 0.98), (-0.5, -0.5, 0.5), (0.20, 0.30, -0.90), (0.6, 1.0, 0.1))
SWUNG_AHEAD = spot((0.24, -0.62, 1.12), (-0.3, 0.1, 0.9), (-0.15, -0.95, 0.15), (0.8, 0.6, -0.5))
# Upright, one skate a little ahead of the other.
STANCE = {
    "pelvis": (0, 0.06, 0.925), "lean": 9, "bend": 9, "twist": 0, "look_down": 4,
    "feet": {"_L": {"at": (0.17, -0.10, 0), "toe_out": 9, "edge": -2}, "_R": {"at": (-0.17, 0.09, 0), "toe_out": 11, "edge": -2}},
}


def swinging(p, t, strength):
    swing = 0.5 - 0.5 * math.cos(2 * math.pi * (t - 0.06)) * strength
    return with_hands(rigging.adjust(p, twist=-13 * (2 * swing - 1), lean=p["lean"] - 3), rigging.mix(SWUNG_BACK, SWUNG_AHEAD, swing), rigging.mix(SWUNG_AHEAD, SWUNG_BACK, swing))


def moved_hand(place, by):
    return {**place, "at": tuple(np.array(place["at"]) + by)}


def ready(t):
    breath = rigging.wave(t)
    return with_hands(rigging.adjust(STANCE, pelvis=(0.012 * rigging.wave(t), 0.06, 0.923), bend=9 - breath), moved_hand(HANGING, (0, 0, 0.006 * breath)))


def eased(move, place=HANGING, lean=0):
    """Another clip's legs with the hands free and low, and the shoulders square."""
    def at(t):
        p = move(t)
        return with_hands(rigging.adjust(p, twist=p.get("twist", 0) + 8, lean=p["lean"] + lean), moved_hand(place, (0, 0.02 * rigging.wave(t), 0)))
    return at


def strolling(t):
    p = rigging.stroll(t)
    swing = 0.5 - 0.5 * math.cos(2 * math.pi * (t - 0.06))
    ahead, back = moved_hand(HANGING, (-0.03, -0.20, 0.06)), moved_hand(HANGING, (0.03, 0.14, 0.03))
    return with_hands(p, rigging.mix(back, ahead, swing), rigging.mix(ahead, back, swing))


def mouth_of(p):
    """Where a whistle has to be held for the head of this pose."""
    head = rigging.pose(solved(with_hands(p, HANGING)))["head"]
    return head @ rigging.v(body.proportioned(np.array((0.0, -0.118, 1.700))))


def signal(right=HANGING, left=HANGING, **changes):
    return with_hands(rigging.adjust(STANCE, **changes), left, right)


UP = spot((0.27, -0.07, 2.21), (-0.9, -0.3, 0.0), (0.02, -0.05, 1), (0.9, 0.5, 0.1), OPEN)
AHEAD = spot((0.17, -0.72, 1.50), (-1, 0, 0.15), (-0.04, -1, 0.03), (0.9, 0.2, -0.6), POINTING)
FIST_AHEAD = spot((0.15, -0.48, 1.26), (-0.2, 0.0, 1), (-0.75, -0.6, 0), (0.9, 0.3, -0.5))
HIP = spot((0.235, -0.085, 1.10), (-0.1, 0.5, 0.75), (-0.8, -0.45, -0.35), (1.0, 0.35, 0.0))


def arm_up(t):
    return signal(moved_hand(UP, (0.008 * rigging.wave(t), 0, 0)), bend=5, look_down=0)


def point(t):
    return signal(moved_hand(AHEAD, (0, -0.012 * rigging.wave(t, 2), 0)), bend=8, twist=8)


def point_net(t):
    """The puck is in: one arm out towards the net, low, and leaning after it."""
    return signal(spot((0.14, -0.68, 1.16 - 0.03 * rigging.wave(t, 2)), (-1, 0.1, 0.1), (-0.05, -0.93, -0.36), (0.9, 0.3, -0.5), POINTING), bend=17, twist=12, look_down=10)


def blow(t, right=HANGING):
    p = rigging.adjust(STANCE, bend=6 + rigging.wave(t), look_down=2)
    lips = mouth_of(p)
    # The whistle sits on the back of the fingers, so the hand is held just below it.
    return with_hands(p, spot((lips.x + 0.030, lips.y - 0.045, lips.z - 0.045), (-0.35, 0.45, 0.8), (-0.90, 0.10, 0.42), (0.9, -0.2, -0.6)), right)


def call(t):
    """Play is dead and somebody is going to the box: the whistle and the other arm straight up."""
    return blow(t, UP)


def on_hips(t):
    return with_hands(rigging.adjust(STANCE, bend=5 - rigging.wave(t), look_turn=14 * rigging.wave(t)), HIP)


# The signals for penalties, after the rule books' own photos and words. Each is made twice in a clip that goes round, short
# and sharp, with a moment to see it. 
OPEN_ACROSS = dict(thumb=(0.0, 0.1, 1), fingers=(-1, -0.12, 0), elbow=(1.0, 0.1, -0.25), curl=OPEN)


def beat(t, hold=0.30):
    """0 with the hand drawn back, 1 once it has struck."""
    t = (t * 2) % 1.0
    return float(smoothstep(0.26, 0.46, t) - smoothstep(0.46 + hold, 1.0, t))


def boarding(t):
    """A fist struck into the open palm of the other hand, in front of the chest."""
    hit = beat(t)
    palm = spot((0.075, -0.40, 1.36), (0.0, 1, 0.15), (0.05, -0.12, 1), (0.95, 0.0, -0.45), OPEN)
    return signal(spot((0.27 - 0.265 * hit, -0.38, 1.36), (0, 0.1, 1), (-1, -0.15, 0), (1.0, 0.25, -0.15), CLENCHED), palm, bend=6 + 2 * hit, twist=-7 + 7 * hit, look_down=0)


def hooking(t):
    """Both fists tug something towards the stomach."""
    pull = beat(t, 0.2)
    hand_at = spot((0.15, -0.60 + 0.31 * pull, 1.17 - 0.03 * pull), (-0.1, 0.0, 1), (-0.05, -1, 0.08), (0.75, 0.7, -0.5), CLENCHED)
    return signal(hand_at, hand_at, bend=12 - 9 * pull, look_down=0)


def tripping(t):
    """Bent over to the side, he strikes his leg below the knee. Both skates stay on the ice."""
    hit = beat(t)
    hand_at = rigging.mix(spot((0.44, -0.52, 0.66), (-0.3, -0.8, 0.5), (0.0, -0.5, -0.9), (0.9, 0.5, 0.1), OPEN), spot((0.285, -0.24, 0.45), (-0.1, -0.9, 0.3), (-0.15, -0.3, -1), (0.9, 0.5, 0.1), OPEN), hit)
    resting = spot((0.27, -0.36, 0.78), (-0.7, -0.1, 0.5), (-0.1, -0.75, -0.65), (0.9, 0.6, 0.1))
    feet = {"_L": {"at": (0.25, -0.02, 0), "toe_out": 14, "edge": -4}, "_R": {"at": (-0.23, -0.06, 0), "toe_out": 14, "edge": -4}}
    return signal(hand_at, resting, pelvis=(0, 0.24, 0.80), lean=40, bend=34 + 3 * hit, twist=10, look_down=2, feet=feet)


def slashing(t):
    """The edge of one open hand chops across the other forearm, which is held straight out."""
    hit = beat(t)
    held = spot((0.10, -0.62, 1.22), (-0.15, 0.1, 1), (-0.12, -1, 0.0), (0.8, 0.5, -0.6), CLENCHED)
    return signal(spot((-0.09, -0.42, 1.60 - 0.285 * hit), (0.0, 0.1, 1), (-1, -0.15, 0.45 - 0.45 * hit), (1.0, 0.0, 0.1), OPEN), held, bend=7 + 3 * hit, look_down=2)


def crossed(t):
    """Interference: the forearms crossed in front of the chest, and held there."""
    still = 0.004 * rigging.wave(t)
    return signal(spot((-0.13, -0.37, 1.50 + still), (0.8, 0.1, 0.6), (-0.6, 0.0, 0.8), (0.9, -0.15, -0.9), OPEN), spot((-0.13, -0.45, 1.50 + still), (0.8, 0.1, 0.6), (-0.6, 0.0, 0.8), (0.9, -0.25, -0.9), OPEN), bend=5, look_down=0)


def roughing(t):
    """A fist thrown straight out to the side."""
    hit = beat(t)
    return signal(spot((0.36 + 0.42 * hit, -0.24 + 0.10 * hit, 1.36 + 0.11 * hit), (0, -1, 0.1), (1, -0.1 - 0.4 * (1 - hit), 0), (0.7, 0.8, -0.4), CLENCHED), bend=5, look_down=0)


def high_sticking(t):
    """Both fists as if round a stick beside the head, one just above the other."""
    lift = 0.05 * beat(t)
    round_it = dict(thumb=(0, 0.1, 1), fingers=(-0.75, -0.65, 0), elbow=(0.95, 0.1, -0.55), curl=CLENCHED)
    return signal(spot((-0.23, -0.34, 1.61 + lift), **round_it), spot((0.25, -0.32, 1.77 + lift), **round_it), bend=3, look_down=-2)


def cross_checking(t):
    """Both fists go straight out from the chest and back."""
    push = beat(t, 0.16)
    hand_at = spot((0.17, -0.31 - 0.33 * push, 1.36 + 0.02 * push), (-1, 0, 0), (0, -1, 0), (0.9, 0.5, -0.35), CLENCHED)
    return signal(hand_at, hand_at, bend=4 + 6 * push, look_down=0)


def holding(t):
    """One hand clasps the other wrist well in front of the chest."""
    tug = 0.05 * beat(t)
    return signal(spot((-0.12, -0.40 - tug * 0.4, 1.33 - tug), **{**OPEN_ACROSS, "curl": CLENCHED}), spot((-0.005, -0.415 - tug * 0.4, 1.365 - tug), (-0.14, 0.7, 0.7), (-1, -0.1, -0.2), (1.0, 0.0, -0.2), CLASPING), bend=6, look_down=0)


def delay(t):
    """Delay of game: an open hand laid across the chest, then stretched straight out in front."""
    out = beat(t)
    return signal(rigging.mix(spot((-0.09, -0.27, 1.38), **OPEN_ACROSS), spot((0.17, -0.67, 1.42), (-0.2, 0.0, 1), (0, -1, 0.05), (0.9, 0.5, -0.4), OPEN), out), bend=5 + 3 * out, look_down=0)


def charging(t):
    """Both fists roll round each other in front of the chest."""
    a = 4 * math.pi * t
    def at(way):
        return spot((0.0, -0.38 + 0.075 * way * math.cos(a), 1.35 + 0.085 * way * math.sin(a)), (0.0, 0.1, 1), (-1, -0.12, 0), (1.0, 0.1, -0.1), CLENCHED)
    return signal(at(1), at(-1), bend=6, look_down=0)


def wash_out(t):
    """No icing, no goal, play on: both arms swept out to the sides at the height of the shoulders."""
    out = beat(t)
    hand_at = rigging.mix(spot((0.02, -0.52, 1.30), (-0.9, 0.35, 0.1), (-0.35, -1, 0), (0.95, 0.3, -0.2), OPEN), spot((0.80, -0.13, 1.45), (0, -1, 0), (1, -0.12, 0), (0.5, 0.9, -0.3), OPEN), out)
    return signal(hand_at, hand_at, bend=8 - 4 * out, look_down=0)


# Over the dot: bent at the waist, weight back on wide skates, the puck held out flat in front.
OVER_DOT = rigging.adjust(STANCE, pelvis=(0, 0.26, 0.86), lean=34, bend=24, look_down=26,
                          feet={"_L": {"at": (0.27, 0.04, 0), "toe_out": 16, "edge": -5}, "_R": {"at": (-0.27, 0.10, 0), "toe_out": 16, "edge": -5}})
HOLDS_PUCK = spot((0.04, -0.66, 0.90), (-1, 0.05, 0.1), (0.0, -0.96, -0.22), (0.8, 0.6, 0.1))
ON_THIGH = spot((0.27, -0.36, 0.86), (-0.7, -0.1, 0.5), (-0.1, -0.75, -0.65), (0.9, 0.6, 0.1))


def over_dot(t):
    return with_hands(rigging.adjust(OVER_DOT, bend=24 - rigging.wave(t)), ON_THIGH, HOLDS_PUCK)


def let_go(t):
    """The hand snaps open and away as he straightens and gets out of there."""
    up = float(smoothstep(0.0, 0.22, t))
    rise = float(smoothstep(0.12, 1.0, t))
    away = rigging.mix(HOLDS_PUCK, spot((0.34, -0.52, 1.22), (-0.6, 0.1, 0.7), (0.1, -0.75, 0.6), (0.9, 0.6, -0.2)), up)
    return with_hands(rigging.mix(OVER_DOT, STANCE, rise), rigging.mix(ON_THIGH, HANGING, rise), rigging.mix(away, HANGING, rise))


def animate(rig):
    r = rigging
    r.is_goalie = False
    clips = [
        # The first of these are the ones SkaterFigure mixes for skating, in step with each other.
        ("ready", 2.0, ready), ("glide", 1.6, eased(r.glide, CLOSE, -8)), ("lean_left", 1.6, eased(r.lean(1), CLOSE, -6)), ("lean_right", 1.6, eased(r.lean(-1), CLOSE, -6)),
        ("skate", 1.1, lambda t: swinging(r.stride(t), t, 0.75)), ("sprint", 1.1, lambda t: swinging(r.stride(t), t, 1.0)),
        ("cross_left", 1.1, eased(r.crossover(1), CLOSE, -5)), ("cross_right", 1.1, eased(r.crossover(-1), CLOSE, -5)),
        ("backward", 1.1, eased(r.backward, CLOSE, -8)), ("stop", 0.5, eased(r.stop, CLOSE)),
        ("cruise", 2.2, eased(r.cruise(0), HANGING, -2)), ("cruise_left", 2.2, eased(r.cruise(1), HANGING, -2)), ("cruise_right", 2.2, eased(r.cruise(-1), HANGING, -2)),
        ("stroll", 1.4, strolling),
        ("arm_up", 2.0, arm_up), ("point", 2.0, point), ("point_net", 1.4, point_net), ("blow", 1.0, blow), ("call", 1.0, call), ("hips", 4.0, on_hips),
        ("hooking", 1.8, hooking), ("tripping", 2.0, tripping), ("slashing", 1.9, slashing), ("interference", 2.0, crossed), ("roughing", 2.0, roughing),
        ("high_sticking", 2.0, high_sticking), ("cross_checking", 1.8, cross_checking), ("holding", 2.0, holding), ("boarding", 1.9, boarding),
        ("delay", 2.4, delay), ("charging", 1.6, charging), ("wash_out", 2.0, wash_out),
        ("over_dot", 2.0, over_dot), ("let_go", 0.9, let_go),
    ]
    for name, seconds, function in clips:
        r.record(rig, name, seconds, lambda t, function=function: solved(function(t)), loops=name != "let_go")
    # skater_figure.gd reads where the puck has to be let go from match/official_figure.gd, so say where it is.
    pose = r.pose(solved(over_dot(0.0)))
    print("puck held at", [round(c, 3) for c in pose["hand_R"] @ r.v(r.BONES["hand_R"][1]) + (pose["hand_R"].to_3x3() @ (r.v(r.BONES["hand_R"][2]) - r.v(r.BONES["hand_R"][1]))).normalized() * 0.13])


# --- Putting it together ---

def build(preview):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = rigging.FPS
    parts = build_parts()
    base = heads.read_obj(heads.BASE)
    face = heads.make(heads.MIDDLE, base, heads.first(base))["skin"]
    tree = players.shading_tree(parts, [(face[0], [f[0] for f in face[2]])])
    add_finger_bones()
    rig = rigging.make_armature()
    materials, objects, triangles, legs = {}, [], 0, None
    for material_name, verts, faces, bones, flat in parts:
        mesh = bpy.data.meshes.new(material_name)
        mesh.from_pydata([tuple(p) for p in verts], [], faces)
        if material_name not in materials:
            players.PREVIEW_COLORS.setdefault(material_name, (0.02, 0.02, 0.022))
            materials[material_name] = players.make_material(material_name)
        mesh.materials.append(materials[material_name])
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        if material_name in players.HARD:
            mesh.set_sharp_from_angle(angle=math.radians(40))
        mesh.update()
        normals = np.array([n.vector for n in mesh.vertex_normals])
        shading = np.ones(len(verts)) if material_name == "visor" else players.bake_shading(verts, normals, tree)
        color = mesh.color_attributes.new("shade", "BYTE_COLOR", "POINT")
        color.data.foreach_set("color_srgb", np.column_stack([shading, shading, shading, np.ones(len(verts))]).ravel())
        # The same places on the body as in build_players.py, for the shaders.
        side = np.column_stack([np.abs(flat[:, 0]), flat[:, 1:]])
        along = np.clip((side - SHOULDER) @ ARM / 0.57, 0, 1)
        from_arm = np.linalg.norm(side - SHOULDER - np.outer(along * 0.57, ARM), axis=1)
        along[(from_arm > 0.15) | (side[:, 0] < 0.225)] = 0
        corner = np.empty(len(mesh.loops), dtype=int)
        mesh.loops.foreach_get("vertex_index", corner)
        for layer, values in (("place", np.column_stack([flat[:, 0], flat[:, 2]])), ("detail", np.column_stack([along, flat[:, 1]]))):
            mesh.uv_layers.new(name=layer).data.foreach_set("uv", values[corner].ravel())

        obj = bpy.data.objects.new(material_name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        bones, weights = weigh(material_name, verts, faces, bones, legs)
        if material_name == "pants":
            legs = (verts, weights)
        for index, bone in enumerate(bones):
            group = obj.vertex_groups.new(name=bone)
            for i in np.nonzero(weights[:, index])[0]:
                group.add([int(i)], float(weights[i, index]), "REPLACE")
        mesh.vertices.foreach_set("co", body.proportioned(verts).ravel())
        mesh.update()
        objects.append(obj)
        count = sum(len(f) - 2 for f in faces)
        triangles += count
        print("  %-11s %6d triangles" % (material_name, count))

    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    model = bpy.context.view_layer.objects.active
    model.name = "Official"
    model.parent = rig
    model.modifiers.new("Skeleton", "ARMATURE").object = rig
    print("official: %d triangles" % triangles)
    animate(rig)
    rigging.check()
    print("  reach shortfall:", {"%s in %s" % k: round(x, 3) for k, x in rigging.worst_reach.items() if x > 0.02})
    if preview:
        for name, at in (("ready", 0), ("skate", 6), ("over_dot", 0), ("call", 0), ("point_net", 0), *((name, 17) for name in ("boarding", "hooking", "tripping", "slashing", "interference", "roughing", "high_sticking", "cross_checking", "holding", "delay", "charging", "wash_out", "arm_up", "point"))):
            players.render_preview(rig, "official", preview, "%s_%d" % (name, at), bpy.data.actions[name], at)
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    rig_data.write("official", rig, model, players.OUTPUT)
    for obj in list(bpy.data.objects):
        if obj not in (rig, model):
            bpy.data.objects.remove(obj)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(players.OUTPUT, "official.glb"), export_format="GLB", export_animations=True, export_animation_mode="ACTIONS",
        export_force_sampling=True, export_optimize_animation_size=False, export_vertex_color="ACTIVE", export_yup=True, export_def_bones=False)
    print("exported official")


if __name__ == "__main__":
    folders = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if folders:
        # Blender's launcher hides printed text, so keep a log next to the previews.
        sys.stdout = sys.stderr = open(os.path.join(folders[0], "official_log.txt"), "w", buffering=1)
    try:
        build(folders[0] if folders else None)
        print("DONE")
    except Exception:
        traceback.print_exc()
        raise SystemExit(1)
