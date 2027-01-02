"""Skeleton, poses and animations. A pose says where the hips, feet and hands are, and the limbs are solved to reach them, as in
BonHockey. The ball is a bone too: where each clip wants it, in the player's own space.

No clip leaves the floor by itself: "air" in assets/shared/body/rig.json says when a jump would, so that the game can use its own.
"""
import json
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector

FPS = 30
BALL = 0.121
SIDES = (("_L", 1), ("_R", -1))
FINGERS = ("thumb", "index", "middle", "ring", "pinky")
# From the wrist to the middle of the palm, and from the bones out to its skin.
PALM_ALONG, PALM_OUT = 0.088, 0.024
# No joint may turn further than this between two keys, in radians: more is a limb that has rolled over.
MOST_STEP = 1.2
UNSURE, HELPED = 0.08, 0.20

BONES = {}
turns, looping, reach = {}, set(), {}
rest = {}
palms = {}
clip = ""


def v(x):
    return Vector([float(c) for c in x])


def make_armature(figure):
    BONES.clear()
    BONES.update({name: (b[0], v(b[1]), v(b[2])) for name, b in figure.bones.items()})
    BONES["ball"] = (None, Vector((0, 0, 0)), Vector((0, 0, 0.1)))
    for side, _ in SIDES:
        palms[side] = v(figure.palm(side))
    data = bpy.data.armatures.new("Skeleton")
    rig = bpy.data.objects.new("Skeleton", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    folds = {}
    for side, _ in SIDES:
        for upper, lower, end in (("upper_arm", "forearm", "hand"), ("thigh", "shin", "foot")):
            a, b, c = (BONES[n + side][1] for n in (upper, lower, end))
            bend = bend_of(a, b, c)
            rest[upper + side], rest[lower + side] = hinged(a, b, c, bend)
            folds[upper + side] = folds[lower + side] = -bend
        folds["hand" + side] = folds["twist" + side] = palms[side]
        for finger in FINGERS:
            for k in (1, 2, 3):
                folds["%s_%d%s" % (finger, k, side)] = palms[side]
    for name, (parent, start, end) in BONES.items():
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = start, end
        if parent:
            bone.parent = data.edit_bones[parent]
        # A positive turn about its own X folds every joint.
        if name in folds:
            bone.align_roll(folds[name])
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    return rig


def bend_of(a, b, c):
    line = (c - a).normalized()
    off = (b - a) - line * (b - a).dot(line)
    return off.normalized()


def frame(direction, pole):
    y = direction.normalized()
    x = (pole - y * pole.dot(y)).normalized()
    return Matrix((x, y, x.cross(y))).transposed()


def hinged(start, joint, end, bend_way):
    """The turns of the two bones of a limb. Both keep the axis the joint bends round, like a real hinge."""
    axis = (end - start).normalized().cross(bend_way).normalized()
    frames = []
    for a, b in ((start, joint), (joint, end)):
        y = (b - a).normalized()
        x = axis.cross(y).normalized()
        frames.append(Matrix((x, y, x.cross(y))).transposed())
    return frames


def euler(lean=0.0, roll=0.0, turn=0.0):
    """Degrees. lean is forwards, roll drops the left side and turn is towards the player's left."""
    return Matrix.Rotation(math.radians(turn), 3, "Z") @ Matrix.Rotation(math.radians(lean), 3, "X") @ Matrix.Rotation(math.radians(roll), 3, "Y")


def moved(name, position, rotation):
    return Matrix.Translation(position) @ rotation.to_4x4() @ Matrix.Translation(-BONES[name][1])


def solve(root, target, a, b, pole, label, spare):
    line = target - root
    distance = line.length
    reach[label, clip] = max(reach.get((label, clip), 0.0), distance - (a + b))
    distance = min(max(distance, abs(a - b) + 0.01), (a + b) * 0.998)
    direction = line.normalized()
    across = (pole - direction * pole.dot(direction)) / pole.length
    if across.length < HELPED:
        other = (spare - direction * spare.dot(direction)).normalized()
        share = min(max((across.length - UNSURE) / (HELPED - UNSURE), 0.0), 1.0)
        share = share * share * (3 - 2 * share)
        across = across.normalized().lerp(other, 1 - share) if across.length > 1e-6 else other
    bend = across.normalized()
    along = (a * a - b * b + distance * distance) / (2 * distance)
    middle = root + direction * along + bend * math.sqrt(max(a * a - along * along, 0.0))
    return middle, root + direction * distance, bend


def length(a, b):
    return (BONES[b][1] - BONES[a][1]).length


def pose(p):
    """Turns a description of a pose into a movement matrix for every bone.

    hips: how far the hips are to the left, back and down from standing. feet: where the ankles stand, "heel" lifts the heel and
    "lift" the whole foot. hands: "at" is what the middle of the palm touches, "fingers" and "palm" are where those point."""
    out = {}
    pelvis = euler(p.get("lean", 0), p.get("hip_roll", 0), p.get("hip_turn", 0))
    x, y, down = p.get("hips", (0, 0, 0.01))
    # The hips turn round the middle between the legs, so that leaning does not push them back.
    middle = (BONES["thigh_L"][1] + BONES["thigh_R"][1]) / 2
    at = middle + Vector((x, y, -down)) + pelvis @ (BONES["pelvis"][1] - middle)
    out["pelvis"] = moved("pelvis", at, pelvis)
    bend, twist = p.get("bend", 0), p.get("twist", 0)
    spine = pelvis @ euler(bend * 0.5, p.get("side", 0) * 0.5, twist * 0.4)
    out["spine"] = moved("spine", out["pelvis"] @ BONES["spine"][1], spine)
    chest = spine @ euler(bend * 0.5, p.get("side", 0) * 0.5, twist * 0.6)
    out["chest"] = moved("chest", out["spine"] @ BONES["chest"][1], chest)
    look = euler(p.get("look_down", 3), p.get("look_roll", 0), p.get("look_turn", 0))
    out["neck"] = moved("neck", out["chest"] @ BONES["neck"][1], chest.to_quaternion().slerp(look.to_quaternion(), 0.5).to_matrix())
    out["head"] = moved("head", out["neck"] @ BONES["head"][1], look)

    for side, sign in SIDES:
        foot = p["feet"][side]
        ankle0, ball0 = BONES["foot" + side][1], BONES["toe" + side][1]
        heading = Matrix.Rotation(math.radians(sign * foot.get("out", 8)), 3, "Z")
        heel = math.radians(foot.get("heel", 0))
        whole = heading @ Matrix.Rotation(math.radians(foot.get("tip", 0)), 3, "X") @ Matrix.Rotation(math.radians(sign * foot.get("edge", 0)), 3, "Y")
        turned = whole @ Matrix.Rotation(heel, 3, "X")
        fx, fy = foot["at"][0], foot["at"][1]
        ball = Vector((fx, fy, foot.get("lift", 0))) + heading @ Vector((ball0.x - ankle0.x, ball0.y - ankle0.y, 0)) + Vector((0, 0, ball0.z))
        ankle = ball + turned @ (ankle0 - ball0)
        out["toe" + side] = moved("toe" + side, ball, whole)
        hip = out["pelvis"] @ BONES["thigh" + side][1]
        pole = v(foot["knee"]) if "knee" in foot else heading @ Vector((sign * 0.10, -1, 0.1))
        knee, ankle, way = solve(hip, ankle, length("thigh" + side, "shin" + side), length("shin" + side, "foot" + side), pole, "leg" + side, Vector((sign * 0.3, -0.3, 1)))
        for name, start, now in zip(("thigh", "shin"), (hip, knee), hinged(hip, knee, ankle, way)):
            out[name + side] = moved(name + side, start, now @ rest[name + side].transposed())
        out["foot" + side] = moved("foot" + side, ankle, turned)
        out["toe" + side] = moved("toe" + side, out["foot" + side] @ ball0, whole)

    if "ball" in p:
        out["ball"] = Matrix.Translation(v(p["ball"])) @ Matrix.Rotation(math.radians(p.get("ball_spin", 0)), 4, "X")
    else:
        out["ball"] = Matrix.Translation(Vector((0, 0, -1)))
    for side, sign in SIDES:
        hand = p["hands"][side]
        fingers = v(hand["fingers"]).normalized()
        palm = v(hand["palm"])
        palm = (palm - fingers * palm.dot(fingers)).normalized()
        at = v(hand["at"])
        if hand.get("on") == "ball":
            # On the ball: "at" is the way from its middle to the palm.
            at = out["ball"].translation + at.normalized() * (BALL + 0.002)
        wrist = at - fingers * PALM_ALONG - palm * PALM_OUT
        pole = v(hand.get("elbow", (sign * 0.6, 1.0, -0.5)))
        # The shoulder goes up and forward with the arm.
        base = out["chest"] @ BONES["clavicle" + side][1]
        shoulder = out["chest"] @ BONES["upper_arm" + side][1]
        way = (wrist - shoulder)
        local = chest.transposed() @ way.normalized()
        far = min(way.length / 0.58, 1.0)
        up = max(local.z + 0.15, 0) * 26 * far + hand.get("shrug", 0)
        ahead = max(-local.y, 0) * 14 * far - max(local.y, 0) * 8
        clavicle = chest @ Matrix.Rotation(math.radians(-sign * ahead), 3, "Z") @ Matrix.Rotation(math.radians(-sign * up), 3, "Y")
        out["clavicle" + side] = moved("clavicle" + side, base, clavicle)
        shoulder = out["clavicle" + side] @ BONES["upper_arm" + side][1]
        elbow, wrist, bend_way = solve(shoulder, wrist, length("upper_arm" + side, "forearm" + side), length("forearm" + side, "hand" + side), pole, "arm" + side, Vector((sign, 0.2, -0.6)))
        now = hinged(shoulder, elbow, wrist, bend_way)
        for name, start, turned in zip(("upper_arm", "forearm"), (shoulder, elbow), now):
            out[name + side] = moved(name + side, start, turned @ rest[name + side].transposed())
        rest_fingers = BONES["hand" + side][2] - BONES["hand" + side][1]
        hand_turn = frame(fingers, palm) @ frame(rest_fingers, palms[side]).transposed()
        # Half of the hand's roll shows in the forearm.
        arm_turn = now[1] @ rest["forearm" + side].transposed()
        between = arm_turn.transposed() @ hand_turn
        axis = (BONES["hand" + side][1] - BONES["forearm" + side][1]).normalized()
        q = between.to_quaternion()
        angle = 2 * math.atan2(Vector(q[1:]).dot(axis), q[0])
        angle = (angle + math.pi) % math.tau - math.pi
        out["twist" + side] = moved("twist" + side, out["forearm" + side] @ BONES["twist" + side][1], arm_turn @ Matrix.Rotation(angle * 0.6, 3, axis))
        out["hand" + side] = moved("hand" + side, wrist, hand_turn)
        curl, spread = hand.get("curl", 0.25), hand.get("spread", 0.0)
        for n, finger in enumerate(FINGERS):
            turned = hand_turn
            for k in (1, 2, 3):
                name = "%s_%d%s" % (finger, k, side)
                along = (BONES[name][2] - BONES[name][1]).normalized()
                fold = palms[side]
                if finger == "thumb":
                    # The thumb folds in across the palm.
                    fold = (palms[side] * 0.55 + (BONES["pinky_1" + side][1] - BONES["index_1" + side][1]).normalized()).normalized()
                hinge = along.cross(fold).normalized()
                if finger == "thumb":
                    amount = (0.35 if k == 1 else 0.55) * hand.get("thumb", curl)
                else:
                    amount = curl * (1.0, 1.25, 0.85)[k - 1] * (0.9 + 0.08 * n)
                fan = Matrix.Rotation(sign * spread * (n - 2.4) * (0.13 if finger != "thumb" else 0.12), 3, palms[side]) if k == 1 else Matrix.Identity(3)
                turned = turned @ fan @ Matrix.Rotation(amount, 3, hinge)
                parent = out["hand" + side] if k == 1 else out["%s_%d%s" % (finger, k - 1, side)]
                out[name] = moved(name, parent @ BONES[name][1], turned)
    return out


def key(rig, moves, at):
    local_rest = {bone.name: bone.matrix_local for bone in rig.data.bones}
    for bone in rig.pose.bones:
        target = moves[bone.name] @ local_rest[bone.name]
        if bone.parent:
            parent = moves[bone.parent.name] @ local_rest[bone.parent.name]
            local = local_rest[bone.parent.name].inverted() @ local_rest[bone.name]
            basis = local.inverted() @ parent.inverted() @ target
        else:
            basis = local_rest[bone.name].inverted() @ target
        location, rotation, _ = basis.decompose()
        bone.location = location if bone.name in ("pelvis", "ball") else (0, 0, 0)
        if at > 0 and bone.rotation_quaternion.dot(rotation) < 0:
            rotation.negate()
        bone.rotation_quaternion = rotation
        turns.setdefault(clip, {}).setdefault(bone.name, []).append((rotation.copy(), location.copy()))
        bone.keyframe_insert("rotation_quaternion", frame=at)
        if bone.name in ("pelvis", "ball"):
            bone.keyframe_insert("location", frame=at)


def record(rig, name, seconds, function, loops=True):
    global clip
    clip = name
    if loops:
        looping.add(name)
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = action
    frames = max(round(seconds * FPS), 1)
    for i in range(frames + 1):
        key(rig, pose(function(i / frames)), i)


def angle_between(a, b):
    return 2 * math.acos(min(abs(a.dot(b)), 1.0))


def check():
    """Stops the build if a limb rolls over between two keys or a loop does not close."""
    found = []
    for name, bones in turns.items():
        for bone, keys in bones.items():
            for i, (a, b) in enumerate(zip(keys, keys[1:])):
                if angle_between(a[0], b[0]) > MOST_STEP:
                    found.append("%s: %s turns %.2f rad between keys %d and %d" % (name, bone, angle_between(a[0], b[0]), i, i + 1))
            if name in looping and angle_between(keys[0][0], keys[-1][0]) > 0.03 and bone != "ball":
                found.append("%s: %s does not end where it began" % (name, bone))
    print("  out of reach:", {"%s in %s" % k: round(x, 3) for k, x in reach.items() if x > 0.01})
    for line in found:
        print("  FAULT", line)
    return found


# --- Mixing poses ---

def mix(a, b, t):
    if isinstance(a, dict):
        return {k: mix(a[k], b[k], t) if k in a and k in b else a.get(k, b.get(k)) for k in {**a, **b}}
    if isinstance(a, (tuple, list)):
        return tuple(mix(x, y, t) for x, y in zip(a, b))
    if isinstance(a, str) or isinstance(b, str):
        return a if t < 0.5 else b
    return a + (b - a) * t


def off_ball(p):
    """The same pose with the hands at places instead of on the ball."""
    hands = {}
    for side, hand in p["hands"].items():
        hands[side] = dict(hand)
        if hands[side].pop("on", None):
            hands[side]["at"] = tuple(v(p["ball"]) + v(hand["at"]).normalized() * (BALL + 0.002))
    return {**p, "hands": hands}


def ease(t):
    return t * t * (3 - 2 * t)


def keyed(*keys):
    """A function of time through poses: (when, pose), when from 0 to 1."""
    def at(t):
        for (t0, a), (t1, b) in zip(keys, keys[1:]):
            if t <= t1:
                # A hand that lets go of the ball or takes it is somewhere in between, so both have to be places.
                if any(a["hands"][s].get("on") != b["hands"][s].get("on") for s, _ in SIDES):
                    a, b = off_ball(a), off_ball(b)
                return mix(a, b, ease((t - t0) / max(t1 - t0, 1e-6)))
        return keys[-1][1]
    return at


def change(p, **more):
    """A pose with some parts replaced. Dictionaries are merged."""
    def merge(a, b):
        return {k: merge(a[k], b[k]) if k in a and k in b and isinstance(b[k], dict) else b.get(k, a.get(k)) for k in {**a, **b}}
    return merge(p, more)


def flipped(p):
    """The same pose with left and right swapped."""
    swap = lambda q: tuple((-q[0],) + tuple(q[1:]))
    result = {}
    for k, x in p.items():
        if k in ("hip_roll", "hip_turn", "twist", "side", "look_turn", "look_roll"):
            result[k] = -x
        elif k in ("hips", "ball"):
            result[k] = swap(x)
        elif k in ("feet", "hands"):
            result[k] = {other: {n: swap(w) if isinstance(w, tuple) else w for n, w in x[mine].items()} for mine, other in (("_L", "_R"), ("_R", "_L"))}
        else:
            result[k] = x
    return result


# --- Poses ---

def hang(sign, x=0.285, y=-0.03, z=0.905, turn=0.25, curl=0.38):
    return {"at": (sign * x, y, z), "fingers": (sign * -0.05, -0.10, -1), "palm": (-sign, turn, 0), "elbow": (sign * 0.5, 1, 0), "curl": curl}


def feet(wide=0.13, ahead=0.0, out=9, left={}, right={}):
    return {"_L": {"at": (wide, 0.03 - ahead), "out": out, **left}, "_R": {"at": (-wide, 0.03 + ahead), "out": out, **right}}


STAND = {"hips": (0.012, 0.0, 0.012), "bend": 1, "lean": 0, "hip_roll": -1.0, "side": 1.5, "feet": feet(0.125, 0.02), "hands": {"_L": hang(1), "_R": hang(-1)}, "look_down": 2}
# On the balls of the feet, hands ready.
READY = {"hips": (0, 0.055, 0.125), "lean": 24, "bend": 12, "feet": feet(0.24, 0.05, 14, {"heel": 4}, {"heel": 6}), "look_down": 4, "hands": {
    "_L": {"at": (0.33, -0.36, 1.13), "fingers": (0.15, -1, 0.25), "palm": (-0.8, 0.0, 0.35), "elbow": (0.8, 0.8, -0.8), "curl": 0.30, "spread": 0.4},
    "_R": {"at": (-0.33, -0.33, 1.10), "fingers": (-0.15, -1, 0.25), "palm": (0.8, 0.0, 0.35), "elbow": (-0.8, 0.8, -0.8), "curl": 0.30, "spread": 0.4}}}
DEFEND = {"hips": (0, 0.070, 0.140), "lean": 17, "bend": 5, "feet": feet(0.30, 0.05, 14, {"heel": 5}, {"heel": 5}), "look_down": 2, "hands": {
    "_L": {"at": (0.36, -0.42, 1.02), "fingers": (0.15, -0.90, -0.10), "palm": (-0.60, -0.25, 0.5), "elbow": (0.3, 0.8, -1), "curl": 0.30, "spread": 0.3},
    "_R": {"at": (-0.24, -0.38, 1.27), "fingers": (0.10, -0.80, 0.65), "palm": (0.60, -0.55, -0.2), "elbow": (-0.3, 0.6, -1), "curl": 0.25, "spread": 0.3}}}
# Ready to shoot, pass or drive: the ball beside the right hip.
HOLD = {"hips": (0, 0.05, 0.115), "lean": 20, "bend": 12, "twist": -8, "feet": feet(0.19, 0.08, 10, {}, {"heel": 6}), "look_down": 2, "ball": (-0.09, -0.36, 1.10), "hands": {
    "_R": {"on": "ball", "at": (-0.75, 0.55, 0.12), "fingers": (-0.10, -0.75, 0.75), "palm": (0.75, -0.55, -0.12), "elbow": (-0.7, 1, -0.5), "curl": 0.34, "spread": 0.9},
    "_L": {"on": "ball", "at": (0.95, 0.05, 0.20), "fingers": (-0.05, -0.85, 0.50), "palm": (-0.95, -0.05, -0.20), "elbow": (0.8, 0.9, -0.6), "curl": 0.34, "spread": 0.8}}}


def stand_at(t):
    breath = math.sin(t * math.tau)
    return change(STAND, bend=1 + 0.5 * breath, look_turn=3 * math.sin(t * math.tau + 1), hands={"_L": {"shrug": 0.7 * breath}, "_R": {"shrug": 0.7 * breath}})


def ready_at(t):
    wave = math.sin(t * math.tau)
    return change(READY, hips=(0.012 * wave, 0.055, 0.125 + 0.012 * math.cos(2 * t * math.tau)))


def slide_at(t):
    """Sliding to the left in place: the feet spread and close, never crossing."""
    wave = math.cos(t * math.tau)
    step = math.sin(t * math.tau)
    p = change(DEFEND, hips=(0, 0.11, 0.225 + 0.015 * math.cos(2 * t * math.tau)))
    p["feet"] = {"_L": {"at": (0.34 + 0.09 * -wave, -0.02), "out": 18, "heel": 6, "lift": 0.045 * max(step, 0)}, "_R": {"at": (-0.30 + 0.09 * -wave * -1, 0.08), "out": 18, "heel": 6, "lift": 0.045 * max(-step, 0)}}
    return p


def bounce(t):
    """How high a dribbled ball is as a share of the way from the floor to the hand: with the hand from 0.80 to 0.20."""
    t = t % 1.0
    if t < 0.20 or t > 0.80:
        s = ((t + 0.20) % 1.0) / 0.40
        return 1.0 + 0.16 * math.sin(s * math.pi)
    s = (t - 0.20) / 0.30 if t < 0.5 else (0.80 - t) / 0.30
    return 1.0 - s ** 1.25


def dribble_hand(t, x, y, low, high, sign=-1):
    """The hand and ball of a dribble: pushed down, then met again on the way up."""
    share = bounce(t)
    z = BALL + (high - BALL) * share
    hand = max(share, 0.80)
    top = BALL + (high - BALL) * hand + BALL
    down = 0.20 * (1 - (hand - 0.80) / 0.36)
    return (x, y, z), {"at": (x + sign * 0.01, y + 0.015, top), "fingers": (sign * 0.10, -1, -0.10 - down), "palm": (0, -0.10, -1), "elbow": (sign * 0.6, 1, -0.2), "curl": 0.30, "spread": 0.8}


def dribble_at(t):
    ball, hand = dribble_hand(t, -0.36, -0.26, 0, 0.84)
    sway = math.sin(t * math.tau)
    p = change(READY, hips=(0.0, 0.06, 0.15 + 0.010 * sway), twist=-10, look_turn=6, ball=ball, ball_spin=0)
    p["hands"] = {"_R": hand, "_L": {"at": (0.36, -0.36, 1.16), "fingers": (-0.25, -0.8, 0.55), "palm": (-0.5, -0.65, -0.2), "elbow": (1, 0.5, -0.6), "curl": 0.35, "spread": 0.3}}
    p["feet"] = feet(0.23, 0.10, 14, {"heel": 3}, {"heel": 8})
    return p


def stride(t, long, high):
    """One foot of a run: on the floor for the first 0.34 of the step, moving back, then swinging through."""
    t = t % 1.0
    floor = 0.34
    if t < floor:
        s = t / floor
        y = -0.36 * long + 0.86 * long * s
        return y, 0.0, 42 * max(s - 0.35, 0) / 0.65, 0
    s = (t - floor) / (1 - floor)
    e = ease(s)
    y = 0.50 * long - 0.86 * long * e
    lift = high * math.sin(math.pi * min(s * 1.12, 1.0)) ** 0.9
    # The foot folds up behind and comes forward flat.
    return y, lift, 0, 62 * math.sin(math.pi * min(s * 1.35, 1.0)) * (1 - 0.5 * s) + 42 * (1 - s) ** 4 - 9 * ease(max(s - 0.6, 0) / 0.4)


def run_at(t, ball=False, long=1.0):
    p = {"lean": 13, "bend": 7, "look_down": -2 + 3, "feet": {}, "hands": {}}
    p["hips"] = (0, 0.0, 0.075 - 0.030 * math.cos(2 * math.tau * (t - 0.02)))
    swing = math.sin(math.tau * (t + 0.08))
    p["hip_turn"], p["twist"] = 7 * swing, -20 * swing
    p["hip_roll"] = 3 * math.sin(math.tau * (t + 0.17))
    for side, sign, shift in (("_L", 1, 0.0), ("_R", -1, 0.5)):
        y, lift, heel, tip = stride(t + shift, long, 0.33)
        p["feet"][side] = {"at": (sign * 0.085, y + 0.03), "out": 5, "lift": lift, "heel": heel, "tip": tip, "knee": (sign * 0.08, -1, 0.15)}
        # The arm goes the other way from the leg: elbow bent, hand from beside the hip up to the chin.
        s = -math.cos(math.tau * (t + shift + 0.0)) * -1
        ahead = 0.5 + 0.5 * s
        ahead = 1 - ahead
        p["hands"][side] = {"at": (sign * (0.31 - 0.10 * ahead), 0.12 - 0.50 * ahead - 0.13 * math.sin(math.pi * ahead), 1.02 + 0.32 * ahead * ahead), "fingers": (sign * -0.12 * ahead, -0.8, -0.45 + 1.15 * ahead), "palm": (-sign, -0.1, 0), "elbow": (sign * 0.18, 1, -0.60), "curl": 0.75, "thumb": 0.5}
    if ball:
        place, hand = dribble_hand(t + 0.30, -0.40, -0.42, 0, 0.98)
        p["ball"], p["hands"]["_R"], p["lean"] = place, hand, 18
        p["twist"] *= 0.45
    return p


SET = {"hips": (0, 0.03, 0.02), "lean": 3, "bend": 0, "twist": 6, "feet": feet(0.13, -0.03, 6, {"heel": 14}, {"heel": 14}), "look_down": -9, "ball": (-0.115, -0.17, 1.985), "hands": {
    "_R": {"on": "ball", "at": (-0.10, 0.62, -0.72), "fingers": (0.03, 0.55, 0.85), "palm": (0.10, -0.62, 0.72), "elbow": (-0.18, -1, -0.45), "curl": 0.22, "spread": 0.9},
    "_L": {"on": "ball", "at": (0.95, 0.05, -0.10), "fingers": (-0.05, 0.0, 1), "palm": (-0.95, -0.05, 0.10), "elbow": (0.9, -0.7, -0.6), "curl": 0.22, "spread": 0.8}}}
RELEASE = change(SET, lean=1, bend=-2, look_down=-14, ball=(-0.125, -0.36, 2.33), feet=feet(0.12, -0.02, 6, {"heel": 38}, {"heel": 42}))
RELEASE["hips"] = (0, 0.01, 0.0)
RELEASE["hands"] = {"_R": {"at": (-0.135, -0.29, 2.215), "fingers": (0.02, -0.35, 0.95), "palm": (0, -0.95, -0.35), "elbow": (-0.25, -1, -0.45), "curl": 0.16, "spread": 0.7},
    "_L": {"at": (0.05, -0.30, 2.04), "fingers": (-0.03, -0.08, 1), "palm": (-1, -0.12, 0), "elbow": (0.9, -0.7, -0.6), "curl": 0.18, "spread": 0.6}}
FOLLOW = change(RELEASE, ball=(-0.13, -1.60, 3.1))
FOLLOW["hands"]["_R"] = {"at": (-0.135, -0.36, 2.17), "fingers": (0.02, -0.95, -0.38), "palm": (0, 0.38, -0.95), "elbow": (-0.25, -1, -0.45), "curl": 0.25, "spread": 0.55}
LAND = change(STAND, lean=12, bend=5, look_down=-10, hips=(0, 0.04, 0.09), ball=(-0.13, -4.0, 3.6), feet=feet(0.16, -0.03, 8), hands={
    "_R": {"at": (-0.19, -0.44, 1.76), "fingers": (0.02, -0.85, 0.30), "palm": (0, -0.30, -0.95), "elbow": (-0.6, -0.2, -1), "curl": 0.3},
    "_L": {"at": (0.20, -0.44, 1.55), "fingers": (-0.05, -0.6, 0.8), "palm": (-1, -0.1, 0), "elbow": (0.7, -0.2, -1), "curl": 0.3}})
DIP = change(HOLD, hips=(0, 0.075, 0.20), lean=26, ball=(-0.10, -0.34, 0.98), twist=0)
DUNK_UP = {"hips": (0, 0.0, 0.0), "lean": 6, "bend": -9, "twist": -14, "side": 5, "look_down": -16, "ball": (-0.24, -0.02, 2.27), "feet": {
    "_L": {"at": (0.12, 0.20), "out": 6, "lift": 0.10, "tip": 48}, "_R": {"at": (-0.13, -0.22), "out": 4, "lift": 0.42, "tip": 24, "knee": (-0.1, -1, 0.3)}}, "hands": {
    "_R": {"on": "ball", "at": (0, 0.55, -0.62), "fingers": (0, 0.65, 0.75), "palm": (0, -0.55, 0.62), "elbow": (-0.7, -0.8, 0.1), "curl": 0.40, "spread": 0.9},
    "_L": {"at": (0.36, -0.42, 1.52), "fingers": (0.1, -0.8, 0.5), "palm": (-0.6, -0.4, -0.5), "elbow": (1, 0.4, -0.4), "curl": 0.4}}}
DUNK_DOWN = change(DUNK_UP, lean=16, bend=14, twist=12, look_down=-6, ball=(-0.12, -0.56, 2.05), hands={
    "_R": {"on": "ball", "at": (0, 0.60, 0.75), "fingers": (0, -0.62, 0.55), "palm": (0, -0.60, -0.75), "elbow": (-0.6, -0.9, 0.3), "curl": 0.45, "spread": 0.8}})
PASS_BACK = change(HOLD, twist=0, lean=12, bend=6, ball=(0, -0.34, 1.33), hands={
    "_R": {"at": (-0.95, 0.35, -0.05), "fingers": (0.10, -0.80, 0.60), "palm": (0.95, -0.35, 0.05), "elbow": (-1, 0.6, -0.4), "on": "ball"},
    "_L": {"at": (0.95, 0.35, -0.05), "fingers": (-0.10, -0.80, 0.60), "palm": (-0.95, -0.35, 0.05), "elbow": (1, 0.6, -0.4), "on": "ball"}})
PASS_OUT = change(PASS_BACK, lean=20, bend=10, hips=(0, -0.05, 0.10), ball=(0, -0.90, 1.38))
PASS_OUT["feet"] = feet(0.13, 0.26, 6, {}, {"heel": 40})
PASS_OUT["hands"] = {"_L": {"at": (0.15, -0.74, 1.36), "fingers": (0.35, -1, -0.05), "palm": (0.35, -0.05, -1), "elbow": (1, 0.4, -0.5), "curl": 0.15, "spread": 0.7},
    "_R": {"at": (-0.15, -0.74, 1.36), "fingers": (-0.35, -1, -0.05), "palm": (-0.35, -0.05, -1), "elbow": (-1, 0.4, -0.5), "curl": 0.15, "spread": 0.7}}
CHEER = {"hips": (0, 0.03, 0.05), "lean": 2, "bend": -6, "look_down": -12, "feet": feet(0.17, 0.0, 12, {"heel": 8}, {"heel": 12}), "hands": {
    "_L": {"at": (0.38, -0.20, 1.93), "fingers": (0.0, -0.3, 1), "palm": (-0.9, -0.3, 0), "elbow": (1, 0.0, -0.5), "curl": 1.35, "thumb": 1.2},
    "_R": {"at": (-0.40, -0.16, 1.96), "fingers": (0.0, -0.3, 1), "palm": (0.9, -0.3, 0), "elbow": (-1, 0.0, -0.5), "curl": 1.35, "thumb": 1.2}}}
# --- For pictures ---
# A hand on each hip.
HIPS = change(STAND, hands={
    "_L": {"at": (0.180, -0.035, 1.150), "fingers": (-0.45, -0.75, -0.42), "palm": (-0.80, 0.30, 0), "elbow": (1, 0.45, 0), "curl": 0.30, "spread": 0.2},
    "_R": {"at": (-0.180, -0.035, 1.150), "fingers": (0.45, -0.75, -0.42), "palm": (0.80, 0.30, 0), "elbow": (-1, 0.45, 0), "curl": 0.30, "spread": 0.2}})
# The ball under the right arm, against the hip.
CARRY = change(STAND, hips=(0.03, 0, 0.014), hip_roll=-3, side=3, ball=(-0.315, -0.045, 1.215), hands={
    "_R": {"on": "ball", "at": (-0.62, -0.55, -0.42), "fingers": (0.30, -0.70, -0.50), "palm": (0.62, 0.55, 0.42), "elbow": (-0.6, 1, 0), "curl": 0.42, "spread": 0.8}})
# Both hands on the ball in front of the chest.
CHEST = change(STAND, ball=(0, -0.285, 1.33), hands={
    "_R": {"on": "ball", "at": (-0.95, 0.10, -0.22), "fingers": (0.25, -0.80, 0.45), "palm": (0.95, -0.10, 0.22), "elbow": (-0.9, 0.5, -0.7), "curl": 0.42, "spread": 0.8},
    "_L": {"on": "ball", "at": (0.95, 0.10, -0.22), "fingers": (-0.25, -0.80, 0.45), "palm": (-0.95, -0.10, 0.22), "elbow": (0.9, 0.5, -0.7), "curl": 0.42, "spread": 0.8}})
# The ball held out on one palm.
OFFER = change(STAND, twist=-10, hip_turn=-8, look_turn=4, ball=(-0.30, -0.50, 1.36), hands={
    "_R": {"on": "ball", "at": (0, 0.25, -0.97), "fingers": (0.05, -1, -0.15), "palm": (0, -0.25, 0.97), "elbow": (-0.5, 0.7, -1), "curl": 0.22, "spread": 0.9}})
# Arms folded.
FOLDED = change(STAND, lean=-1, bend=-1, hands={
    "_R": {"at": (0.105, -0.205, 1.360), "fingers": (0.93, 0.10, 0.30), "palm": (0.10, 1, 0.05), "elbow": (-1, -0.15, -0.75), "curl": 0.30, "shrug": 2},
    "_L": {"at": (-0.115, -0.250, 1.330), "fingers": (-0.95, 0.15, 0.12), "palm": (-0.10, 1, -0.05), "elbow": (1, -0.15, -0.75), "curl": 0.35, "shrug": 2}})
STILLS = {"photo_hips": HIPS, "photo_carry": CARRY, "photo_chest": CHEST, "photo_offer": OFFER, "photo_folded": FOLDED}

# When a jumper leaves the floor and comes down again, and when the ball leaves the hand, as shares of the clip.
MARKS = {"shoot": {"up": 0.36, "down": 0.80, "release": 0.54}, "dunk": {"up": 0.22, "down": 0.86, "release": 0.62}, "pass": {"release": 0.55}}
PREVIEWS = (("stand", 0), ("ready", 0), ("defend", 0), ("hold", 0), ("dribble", 0), ("dribble", 8), ("run", 0), ("run", 5), ("drive", 10), ("shoot", 14), ("shoot", 20), ("shoot", 24), ("dunk", 14), ("pass", 11), ("cheer", 0),
    ("photo_hips", 0), ("photo_carry", 0), ("photo_chest", 0), ("photo_offer", 0), ("photo_folded", 0))


def animate(rig, figure):
    record(rig, "stand", 3.2, stand_at)
    record(rig, "ready", 1.6, ready_at)
    record(rig, "defend", 1.4, lambda t: change(DEFEND, hips=(0.015 * math.sin(t * math.tau), 0.070, 0.140 + 0.010 * math.cos(2 * t * math.tau))))
    record(rig, "slide", 0.6, slide_at)
    record(rig, "hold", 1.6, lambda t: change(HOLD, twist=-8 + 3 * math.sin(t * math.tau)))
    record(rig, "dribble", 0.6, dribble_at)
    record(rig, "run", 0.62, run_at)
    record(rig, "drive", 0.62, lambda t: run_at(t, True))
    record(rig, "shoot", 1.3, keyed((0, HOLD), (0.20, DIP), (0.42, SET), (0.55, RELEASE), (0.64, FOLLOW), (0.80, FOLLOW), (1.0, LAND)), False)
    record(rig, "dunk", 1.2, keyed((0, DIP), (0.30, change(SET, feet=DUNK_UP["feet"])), (0.48, DUNK_UP), (0.62, DUNK_DOWN), (0.80, change(DUNK_DOWN, ball=(-0.1, -0.6, 1.2))), (1.0, change(LAND, ball=(-0.1, -0.6, 0.3)))), False)
    record(rig, "pass", 0.8, keyed((0, HOLD), (0.35, PASS_BACK), (0.55, PASS_OUT), (0.72, change(PASS_OUT, ball=(0, -3.0, 1.4))), (1.0, change(READY, ball=(0, -6.0, 1.3)))), False)
    record(rig, "cheer", 0.8, lambda t: change(CHEER, hips=(0, 0.03, 0.05 + 0.02 * math.sin(t * math.tau))))
    for name, still in STILLS.items():
        record(rig, name, 2.4, lambda t, still=still: change(still, bend=still.get("bend", 1) + 0.4 * math.sin(t * math.tau)))
    check()


def write_data(figure, path):
    """What the live engine will want to know about the body: where joints are, how long and heavy parts are, and the clips."""
    from body import AROUND
    shares = {"pelvis": 0.142, "spine": 0.139, "chest": 0.216, "head": 0.081, "upper_arm": 0.028, "forearm": 0.016, "hand": 0.006, "thigh": 0.100, "shin": 0.0465, "foot": 0.0145}
    data = {"about": "Written by tools/players/rig.py. Lengths in metres in the game's space (y up, z forward). weight is each part's share of the player's.",
        "ball_radius": BALL, "palm": [PALM_ALONG, PALM_OUT], "bones": {}, "clips": {}}
    for name, (parent, start, end) in BONES.items():
        kind = name[:-2] if name[-2:] in ("_L", "_R") else name
        data["bones"][name] = {"parent": parent, "start": [round(x, 4) for x in (start.x, start.z, -start.y)], "end": [round(x, 4) for x in (end.x, end.z, -end.y)]}
        if kind in shares:
            data["bones"][name]["weight"] = shares[kind]
            column = figure.names.index(name)
            mine = figure.points[figure.w[:, column] > 0.6]
            if len(mine):
                a, b = np.array(start), np.array(end)
                t = np.clip((mine - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
                data["bones"][name]["radius"] = round(float(np.median(np.linalg.norm(mine - a - t[:, None] * (b - a), axis=1))), 4)
    for name, bones in turns.items():
        data["clips"][name] = {"seconds": round((len(next(iter(bones.values()))) - 1) / FPS, 3), "loops": name in looping, **MARKS.get(name, {})}
    with open(path, "w", newline="\n") as file:
        json.dump(data, file, indent=1)
