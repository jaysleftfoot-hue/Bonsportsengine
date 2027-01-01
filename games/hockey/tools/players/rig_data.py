"""Writes what the game needs to know about a skeleton into assets/hockey/pro/players/rig.json: named places on it, the size and weight
of every part of the body, how far each joint goes, and the clips. match/rig_data.gd reads it.

Everything is in metres and in the game's own directions (x to the player's left, y up, z out of his back), either in a bone's
own space ("local") or on the model as it was built, standing upright with straight arms ("model"). Players differ in size:
BodyShape in the game stretches the bones, and sizes here are for the model it starts from.
"""
import json
import os

import numpy as np
from mathutils import Matrix, Quaternion, Vector

import rig as rigging
import stick
from body import ANKLE

VERSION = 2
# What each part weighs, as a share of the player in his gear. From the usual tables for the human body (head 8 %, trunk 50 %,
# an arm 5 %, a leg 16 %), with a little more where the gear is heavy: helmet, gloves, skates and a goalie's pads.
MASS = {"head": 0.070, "neck": 0.012, "chest": 0.215, "spine": 0.140, "pelvis": 0.140, "upper_arm": 0.029, "forearm": 0.018, "hand": 0.009, "thigh": 0.103, "shin": 0.048, "foot": 0.022}
GOALIE_MASS = {**MASS, "shin": 0.062, "hand": 0.013, "chest": 0.225}
# The stick is not part of that. In kilograms.
STICK_MASS = {"skater": 0.43, "goalie": 0.78, "official": 0.0}
# How far each joint turns from the model's straight pose, in degrees about the bone's own axes. For every bone Y runs along
# it. A positive turn about X folds a knee or an elbow, bends the back and the neck forwards and lifts a thigh or an upper arm
# to the front. Y twists the bone and Z tips it sideways. Elbows and knees are hinges and only have X.
LIMITS = {
    "spine": {"x": (-15, 40), "y": (-20, 20), "z": (-20, 20)}, "chest": {"x": (-15, 35), "y": (-25, 25), "z": (-20, 20)},
    "neck": {"x": (-25, 30), "y": (-35, 35), "z": (-20, 20)}, "head": {"x": (-20, 25), "y": (-40, 40), "z": (-15, 15)},
    "upper_arm": {"x": (-50, 170), "y": (-80, 80), "z": (-40, 150)}, "forearm": {"x": (0, 150)}, "hand": {"x": (-60, 60), "y": (-80, 80), "z": (-25, 25)},
    "thigh": {"x": (-25, 115), "y": (-35, 35), "z": (-25, 50)}, "shin": {"x": (0, 150)}, "foot": {"x": (-20, 30), "y": (-10, 10), "z": (-10, 10)},
}
# A goalie's lower legs also turn out at the knee, to lay his pads flat on the ice.
GOALIE_LIMITS = {**LIMITS, "shin": {"x": (0, 150), "y": (-60, 60)}}
# How stiffly each joint is held when something knocks it, from 0 (hangs loose) to 1 (hardly gives). BodyImpact uses it.
HELD = {"spine": 0.7, "chest": 0.65, "neck": 0.45, "head": 0.4, "upper_arm": 0.3, "forearm": 0.25, "hand": 0.3, "thigh": 0.8, "shin": 0.8, "foot": 0.9}


def game(point):
    """From Blender's directions to the game's."""
    return [round(float(point[0]), 4), round(float(point[2]), 4), round(float(-point[1]), 4)]


def plain(point):
    return [round(float(c), 4) for c in point]


def marks(kind, rest, verts, owner):
    """Named places as {name: (bone, where on the model)}."""
    found = {name: ("stick", Vector(at)) for name, at in stick.marks(kind == "goalie").items()}
    for side, sign in (("_L", 1), ("_R", -1)):
        # The steel under each skate, from toe to heel: where it leaves the ice at each end, and the flat between.
        for name, (y, z) in zip(("skate_toe", "skate_front", "skate_back", "skate_heel"), rigging.STEEL[1:5]):
            found[name + side] = ("foot" + side, Vector((sign * ANKLE[0], ANKLE[1] + y, z)))
        for name, bone in (("shoulder", "upper_arm"), ("elbow", "forearm"), ("wrist", "hand"), ("hip", "thigh"), ("knee", "shin"), ("ankle", "foot")):
            found[name + side] = (bone + side, rest[bone + side].translation.copy())
        # The middle of the fist, where a hand holds the stick.
        hand = rest["hand" + side]
        found["fist" + side] = ("hand" + side, hand @ Vector((0, rigging.GRIP, 0)))
    head = verts[owner == "head"]
    if len(head):
        top = head[np.argmax(head[:, 2])]
        found["head_top"] = ("head", Vector((0.0, float(rest["head"].translation.y), float(top[2]))))
        # Between the eyes, looking out: the front of the head at two thirds of its height.
        low, high = float(rest["head"].translation.z), float(top[2])
        level = low + (high - low) * 0.5
        front = head[np.abs(head[:, 2] - level) < 0.03]
        if len(front):
            found["face"] = ("head", Vector((0.0, float(front[:, 1].min()), level)))
    found["chest_front"] = ("chest", rest["chest"] @ Vector((0, rest_length("chest") * 0.5, 0.13)))
    found["middle"] = ("pelvis", rest["pelvis"] @ Vector((0, rest_length("pelvis"), 0)))
    return found


def rest_length(bone):
    start, end = (Vector([float(c) for c in rigging.BONES[bone][i]]) for i in (1, 2))
    return (end - start).length


def parts(kind, rest, verts, owner):
    """The points that mostly follow each bone, in the bone's own space: how far along it they run ("from" to "to"), how far from
    it the surface usually is ("radius", for a capsule), a box that holds nearly all of them ("centre" and "half") and its share of
    the weight."""
    masses = GOALIE_MASS if kind == "goalie" else MASS
    total = sum(share * (1 if name in ("head", "neck", "chest", "spine", "pelvis") else 2) for name, share in masses.items())
    found = {}
    for bone, matrix in rest.items():
        if bone in ("stick", rigging.TARGET):
            continue
        mine = verts[owner == bone]
        if len(mine) < 8:
            continue
        local = np.array([matrix.inverted() @ Vector(p) for p in mine])
        low, high = np.percentile(local[:, 1], [2, 98])
        around = np.hypot(local[:, 0], local[:, 2])
        middle = [float(np.percentile(local[:, 0], 50)), float(np.percentile(local[:, 2], 50))]
        if kind == "skater" and bone in ("chest", "spine", "pelvis"):
            # Halfway between front and back. The trunk is hollow, so its median point is on one of the two, whichever has more.
            middle = [float(np.mean(np.percentile(local[:, axis], [2, 98]))) for axis in (0, 2)]
        found[bone] = {
            "bone": bone, "from": round(float(low), 4), "to": round(float(high), 4), "radius": round(float(np.percentile(around, 50)), 4),
            "centre": [round(middle[0], 4), round(float((low + high) / 2), 4), round(middle[1], 4)],
            "half": [round(float(np.percentile(np.abs(local[:, 0] - middle[0]), 97)), 4), round(float((high - low) / 2), 4), round(float(np.percentile(np.abs(local[:, 2] - middle[1]), 97)), 4)],
            "mass": round(masses[bone.rsplit("_", 1)[0] if bone[-2:] in ("_L", "_R") else bone] / total, 4),
        }
    if kind != "official":
        places = stick.marks(kind == "goalie")
        to_stick = rest["stick"].inverted()
        heel, tip = (to_stick @ Vector(places[name]) for name in ("blade_heel", "blade_tip"))
        found["shaft"] = {"bone": "stick", "from": 0.0, "to": round(stick.STICK_LENGTH, 4), "radius": 0.016, "centre": [0.0, round(stick.STICK_LENGTH / 2, 4), 0.0],
                          "half": [0.011, round(stick.STICK_LENGTH / 2, 4), 0.016], "mass_kg": round(STICK_MASS[kind] * 0.7, 3)}
        found["blade"] = {"bone": "stick", "start": plain(heel), "end": plain(tip), "radius": 0.035, "thick": 0.008, "mass_kg": round(STICK_MASS[kind] * 0.3, 3)}
    return found


def joints(rig, kind):
    """Each joint: the bone that turns in it, its parent, how far it goes and how it sits in the ready stance."""
    found = {}
    ready = rigging.turns.get("ready", {})
    for bone in rig.data.bones:
        part = bone.name.rsplit("_", 1)[0] if bone.name[-2:] in ("_L", "_R") else bone.name
        if part not in LIMITS:
            continue
        limits = (GOALIE_LIMITS if kind == "goalie" else LIMITS)[part]
        entry = {"parent": bone.parent.name, "kind": "hinge" if "z" not in limits else "ball", "limits": {axis: list(span) for axis, span in limits.items()}, "held": HELD[part]}
        if bone.name in ready:
            turn = ready[bone.name][0][0]
            entry["ready"] = [round(float(c), 4) for c in (turn.x, turn.y, turn.z, turn.w)]
            if len(limits) == 1:
                # A hinge turns about X alone, so its angle can be given as one number.
                entry["ready_degrees"] = round(float(np.degrees(turn.angle * (1 if turn.axis.x >= 0 else -1))), 1)
        found[bone.name] = entry
    return found


def stance(rig, clip):
    """Where every bone is at the start of a clip, worked out from its keys."""
    rest = {bone.name: bone.matrix_local.copy() for bone in rig.data.bones}
    found = {}
    for bone in rig.data.bones:
        # Clips leave a skater's fingers as they were modelled.
        turn, place = rigging.turns[clip].get(bone.name, [(Quaternion(), Vector())])[0]
        moved = Matrix.Translation(place) @ turn.to_matrix().to_4x4()
        if bone.parent:
            found[bone.name] = found[bone.parent.name] @ rest[bone.parent.name].inverted() @ rest[bone.name] @ moved
        else:
            found[bone.name] = rest[bone.name] @ moved
    return found


def worn(rest, verts, owner):
    """How thick a skater is in his gear, measured on the finished model: what a stick, a hand and another player have to stay
    clear of. "hips" and "ribs" are half his width and depth at the middle of his hips and at the bottom of the chest bone. A limb is [how thick at its upper joint, at its lower joint], from the bone out to where nine tenths of the
    surface is."""
    found = {}
    for name, at, bones in (("hips", rest["pelvis"].translation.z, ("pelvis", "spine", "thigh")), ("ribs", rest["chest"].translation.z, ("spine", "chest"))):
        mine = np.array([o.rsplit("_", 1)[0] if o[-2:] in ("_L", "_R") else o for o in owner])
        # The sides of his chest go with the arms, but the arms themselves are further out.
        body = np.isin(mine, bones) | ((mine == "upper_arm") & (np.abs(verts[:, 0]) < 0.25))
        level = verts[body & (np.abs(verts[:, 2] - at) < 0.03)]
        back, front = np.percentile(level[:, 1], [2, 98])
        found[name] = [round(float(np.percentile(np.abs(level[:, 0]), 95)), 4), round(float(front - back) / 2, 4)]
    for name in ("thigh", "shin", "upper_arm", "forearm"):
        bone = name + "_L"
        inside = rest[bone].inverted()
        local = np.array([inside @ Vector(p) for p in verts[owner == bone]])
        far, along = np.hypot(local[:, 0], local[:, 2]), local[:, 1] / rest_length(bone)
        places, sizes = [], []
        for t in np.arange(0.15, 0.95, 0.1):
            ring = far[np.abs(along - t) < 0.05]
            if len(ring) > 20:
                places.append(t)
                sizes.append(np.percentile(ring, 90))
        slope, start = np.polyfit(places, sizes, 1)
        found[name] = [round(float(start), 4), round(float(start + slope), 4)]
    return found


TRUNK, ARMS, LEGS = ("pelvis", "spine", "chest", "neck", "head"), ("upper_arm", "forearm", "hand"), ("thigh", "shin", "foot")


def body(kind, rig, rest, points, sizes):
    """What body contact needs to know, for the model all players start from: RigData.build() in the game fits it to one
    player. Widths and depths are of the padded body. Heights are given standing straight ("upright") and in the skating stance
    ("ready"). The weight is in three groups, each with its share and the height of its middle: the legs from the ice, and the
    trunk (with the head) and the arms from the hips, so that longer legs or a longer back move them as they should."""
    found = {}
    arm = sizes["upper_arm_L"]["radius"]
    found["shoulder_width"] = round(2 * (abs(points["shoulder_L"][1].x) + arm), 4)
    found["shoulder_depth"] = round(2 * sizes["chest"]["half"][2], 4)
    found["hip_width"] = round(2 * sizes["pelvis"]["half"][0], 4)
    found["hip_depth"] = round(2 * sizes["pelvis"]["half"][2], 4)
    poses = {"upright": rest}
    if "ready" in rigging.turns:
        poses["ready"] = stance(rig, "ready")
    for name, pose in poses.items():
        def at(point):
            bone, where = points[point]
            return pose[bone] @ (rest[bone].inverted() @ where)
        hips = (at("hip_L").z + at("hip_R").z) / 2
        groups = {}
        for group, names in (("trunk", TRUNK), ("arms", ARMS), ("legs", LEGS)):
            share, height, forward = 0.0, 0.0, 0.0
            for part, size in sizes.items():
                if "mass" in size and (part.rsplit("_", 1)[0] if part[-2:] in ("_L", "_R") else part) in names:
                    middle = pose[part] @ Vector(size["centre"])
                    share += size["mass"]
                    height += size["mass"] * (middle.z - (0.0 if group == "legs" else hips))
                    forward += size["mass"] * -middle.y
            groups[group] = {"share": round(share, 4), "height": round(height / share, 4), "forward": round(forward / share, 4)}
        entry = {"shoulders": round((at("shoulder_L").z + at("shoulder_R").z) / 2, 4), "hips": round(hips, 4), "knees": round((at("knee_L").z + at("knee_R").z) / 2, 4),
                 "head_top": round(at("head_top").z, 4) if "head_top" in points else 0.0, "weight": groups}
        entry["centre_of_mass"] = round(sum(g["share"] * (g["height"] + (0.0 if n == "legs" else hips)) for n, g in groups.items()), 4)
        # How far in front of the hips the shoulders are.
        entry["shoulders_forward"] = round(-(at("shoulder_L").y + at("shoulder_R").y) / 2 + (at("hip_L").y + at("hip_R").y) / 2, 4)
        if kind != "official" and name == "ready":
            blade, middle = at("blade_mid"), (at("hip_L") + at("hip_R")) / 2
            entry["blade_reach"] = round(float(np.hypot(blade.x - middle.x, blade.y - middle.y)), 4)
        found[name] = entry
    found["arm"] = round((points["shoulder_L"][1] - points["elbow_L"][1]).length + (points["elbow_L"][1] - points["fist_L"][1]).length, 4)
    if kind != "official":
        found["stick"] = round((points["grip_top"][1] - points["blade_mid"][1]).length, 4)
    # How far he can bend and twist from standing straight, in degrees. The trunk is the lower and upper back together.
    limits = GOALIE_LIMITS if kind == "goalie" else LIMITS
    def both(axis, side):
        return abs(limits["spine"][axis][side]) + abs(limits["chest"][axis][side])
    found["bends"] = {
        "trunk": {"forward": both("x", 1), "back": both("x", 0), "side": both("z", 1), "twist": both("y", 1)},
        "hips": {"forward": limits["thigh"]["x"][1], "back": -limits["thigh"]["x"][0], "out": limits["thigh"]["z"][1], "in": -limits["thigh"]["z"][0], "twist": limits["thigh"]["y"][1]},
        "knees": {"forward": limits["shin"]["x"][1], "back": -limits["shin"]["x"][0], "twist": limits["shin"].get("y", (0, 0))[1]},
    }
    return found


def describe(kind, rig, model):
    rest = {bone.name: bone.matrix_local.copy() for bone in rig.data.bones}
    verts = np.array([v.co for v in model.data.vertices])
    names = {group.index: group.name for group in model.vertex_groups}
    owner = np.array([names[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in model.data.vertices])
    # Fingers count as part of the hand.
    owner = np.array(["hand" + name[-2:] if name.split("_")[0] in ("thumb", "fingers", "index", "middle", "ring", "little") else name for name in owner])
    bones = {}
    for bone in rig.data.bones:
        bones[bone.name] = {"parent": bone.parent.name if bone.parent else "", "start": game(bone.head_local), "end": game(bone.tail_local), "length": round(bone.length, 4)}
    points = {}
    places = marks(kind, rest, verts, owner)
    for name, (bone, at) in places.items():
        points[name] = {"bone": bone, "local": plain(rest[bone].inverted() @ at), "model": game(at)}
    sizes = parts(kind, rest, verts, owner)
    clips = {name: {"seconds": round((len(next(iter(keys.values()))) - 1) / rigging.FPS, 4), "loops": name in rigging.looping} for name, keys in rigging.turns.items()}
    gear = {"worn": worn(rest, verts, owner)} if kind == "skater" else {}
    print("  worn:", gear)
    return {**gear, "bones": bones, "points": points, "parts": sizes, "body": body(kind, rig, rest, places, sizes), "joints": joints(rig, kind), "stick_kg": STICK_MASS[kind], "clips": clips}


def write(kind, rig, model, folder):
    """Adds or replaces one model's part of rig.json."""
    path = os.path.join(folder, "rig.json")
    data = {}
    if os.path.exists(path):
        with open(path) as file:
            data = json.load(file)
    data["version"] = VERSION
    data["about"] = ("Written by tools/players/rig_data.py. Metres; x to the player's left, y up, z out of his back. 'local' is in the bone's own space, "
                     "'model' on the upright model. Every bone has Y along it; a positive turn about X folds elbows and knees and bends the back forwards. "
                     "'mass' is a share of the player in his gear, and the shares of one model add up to 1.")
    data[kind] = describe(kind, rig, model)
    with open(path, "w", newline="\n") as file:
        json.dump(data, file, indent="\t", sort_keys=True)
        file.write("\n")
    print("  described %s: %d points, %d parts, %d joints" % (kind, len(data[kind]["points"]), len(data[kind]["parts"]), len(data[kind]["joints"])))
