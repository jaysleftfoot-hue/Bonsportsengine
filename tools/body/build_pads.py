"""Football clothes for the shared body: shirts over real shoulder pads, padded trousers, a belt with its buckle, long socks and
cleats. There are four builds, each with a body of its own under the cloth, because a lineman is not a wide corner.

blender-launcher --background --factory-startup --python tools/body/build_pads.py -- <picture folder> [quick]
writes engine/bse/body/clothes/pads.glb and <picture folder>/pads_log.txt. quick leaves the cloth simulation out, to look at shapes, and
only=<build> makes pictures of one build and no file.
<picture folder> shape:<build> only makes the clothes of one build for the shelf, so that several can be made at the same time.
"""
import hashlib
import inspect
import math
import os
import sys
import traceback

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import build_clothes as sewn
import body
import muscle
import build_players as build
import rig as rigging
from build_clothes import arm_place, loosened, piece, say
from shapes import loft, merge, ring, smoothstep, tube, unit, vec

QUICK = False
SHELF = ""

# How far over the hips the belt is. Lower down a thigh that is pulled up comes over it.
WAIST = 0.080

# The collar closes round the base of the neck: how high it goes behind, how much lower it is in front, and the small point there.
# watch/players/skin.gdshader hides the neck below the same line.
COLLAR = dict(behind=1.700, falls=0.80, point=1.628, opens=0.80)
# A football player's neck is this much thicker than the model's, in metres. skin.gdshader does the same to the head.
NECK = 0.011

# What each build has more of than an athlete of 76 inches and 200 pounds, in metres:
#   belly in front, love: the sides over the belt, lats: the back under the arms, chest, waist: narrower there, seat, quad: thigh
#   muscles, inner: the inside of the thighs, and pad: how big his shoulder pads are from 0 to 1.
BUILDS = {
    "strong": dict(belly=0.000, love=0.000, lats=0.012, chest=0.008, waist=0.006, seat=0.004, quad=0.80, inner=0.000, pad=0.72),
    "line": dict(belly=0.027, love=0.012, lats=0.010, chest=0.012, waist=-0.006, seat=0.012, quad=0.45, inner=0.010, pad=1.00),
    "back": dict(belly=0.000, love=0.002, lats=0.009, chest=0.007, waist=0.002, seat=0.015, quad=1.25, inner=0.004, pad=0.75),
    "lean": dict(belly=0.000, love=-0.003, lats=0.006, chest=0.000, waist=0.010, seat=0.000, quad=0.65, inner=-0.004, pad=0.60),
}


# Bones that only the clothes hang on. Each one sits in a joint and turns half as far as the bone it is named after, so that cloth goes
# round a bent knee, hip or shoulder in an arc instead of collapsing. watch/gridiron/gridiron_wearer.gd turns them.
FOLDS = {"knee_fold": "shin", "hip_fold": "thigh", "arm_fold": "upper_arm"}


# Spots on the front of a shirt, each a bone: height and distance from the middle. They hang on the trunk, and where a thigh comes up
# into the shirt the wearer moves them out of its way. Named lap_ with the row from below and the column from his right.
LAPS = [(1.160, (0.067, 0.094)), (1.225, (0.063, 0.098)), (1.300, (0.050, 0.100)), (1.410, (0.088, 0.120))]
ASIDE = (-0.145, -0.055, 0.055, 0.145)


def laps(points):
    """How much of each point of a shirt hangs on each spot: one part for every row and column."""
    x, y, z = points.T
    rows = [1.110] + [row[0] for row in LAPS] + [1.500]
    columns = (-0.215,) + ASIDE + (0.215,)
    tent = lambda v, at, i: np.clip(np.minimum((v - at[i - 1]) / (at[i] - at[i - 1]), (at[i + 1] - v) / (at[i + 1] - at[i])), 0, 1)
    # Low down only the very front: at his sides the shirt stays in the belt.
    low = smoothstep(1.260, 1.170, z)
    edge = lambda above, below: above + (below - above) * low
    ahead = smoothstep(edge(0.030, -0.018), edge(-0.030, -0.056), y) * smoothstep(edge(0.215, 0.180), edge(0.145, 0.120), np.abs(x))
    # The belt holds the end of it, or one could look in over the belt.
    ahead = ahead * smoothstep(1.157, 1.192, z)
    return {"lap_%d%d" % (r, c): ahead * tent(z, rows, r + 1) * tent(x, columns, c + 1) for r in range(len(LAPS)) for c in range(len(ASIDE))}


def with_folds(rig):
    """Adds those bones to the skeleton, lying exactly like the ones they follow. Returns their names."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    made = []
    for name, of in FOLDS.items():
        for side in ("_L", "_R"):
            like, bone = bones[of + side], bones.new(name + side)
            bone.head, bone.tail, bone.roll, bone.parent = like.head, like.tail, like.roll, like.parent
            made.append(name + side)
    for r, (high, ahead) in enumerate(LAPS):
        for c, aside in enumerate(ASIDE):
            bone = bones.new("lap_%d%d" % (r, c))
            bone.head = (aside, -ahead[1 if abs(aside) < 0.1 else 0], high)
            bone.tail = bone.head + Vector((0, 0, 0.05))
            bone.parent = bones["pelvis"]
            made.append(bone.name)
    bpy.ops.object.mode_set(mode="OBJECT")
    return made


def bell(x, middle, wide, power=2):
    return np.exp(-(np.abs((x - middle) / wide) ** power))


def turned(angle, middle, wide):
    """1 on the side of a limb that looks this way. Degrees: 0 in front, 90 outside, 180 behind, -90 inside."""
    off = (np.degrees(angle) - middle + 180) % 360 - 180
    return np.exp(-((off / wide) ** 2))


def limb_place(figure, points, bones):
    """How far down a leg each point is, by bone lengths, the way out from the bone in the plane, and its angle."""
    ends = [figure.bones[bones[0]][1]] + [figure.bones[b][2] for b in bones]
    z = points[:, 2]
    zs = [-e[2] for e in ends]
    x = np.abs(points[:, 0]) - np.interp(-z, zs, [e[0] for e in ends])
    y = points[:, 1] - np.interp(-z, zs, [e[1] for e in ends])
    down = np.interp(-z, zs, range(len(ends)), left=-1, right=9)
    top = z > ends[0][2]
    down = np.where(top, (ends[0][2] - z) / (ends[0][2] - ends[1][2]), down)
    out = np.column_stack([x * np.sign(points[:, 0] + 1e-9), y, np.zeros(len(points))])
    out /= np.maximum(np.linalg.norm(out, axis=1), 1e-6)[:, None]
    return down, out, np.arctan2(x, -y)


def thick_neck(p):
    """How much of the thicker neck there is at each point: all round it, but not under the jaw, and none on the shoulders."""
    ahead = -p[:, 1]
    there = smoothstep(1.735, 1.700, p[:, 2]) * smoothstep(1.575, 1.625, p[:, 2]) * smoothstep(0.135, 0.100, np.hypot(p[:, 0], p[:, 1] - 0.022))
    return there * (1 - 0.8 * smoothstep(0.015, 0.035, ahead) * smoothstep(1.660, 1.680, p[:, 2]))


def collar_line(points):
    """How high the edge of the collar is over each point."""
    ahead = np.clip(0.020 - points[:, 1], 0, 0.065)
    ring_ = COLLAR["behind"] - COLLAR["falls"] * ahead * smoothstep(0, 0.03, ahead)
    point = COLLAR["point"] + COLLAR["opens"] * np.sqrt(points[:, 0] ** 2 + 0.00002) + 1.6 * np.maximum(points[:, 1] + 0.030, 0)
    eases = 0.014
    return np.minimum(ring_, point) - np.maximum(eases - np.abs(ring_ - point), 0) ** 2 / (4 * eases)


def muscles(figure, how):
    """The body of one build. Only shapes: how thick he is in all comes from his weight in the game."""
    p = figure.points
    names = figure.names
    of = lambda *kinds: figure.w[:, [i for i, n in enumerate(names) if n.split("_")[0] in kinds]].sum(axis=1)
    legs, trunk = of("thigh", "shin"), of("pelvis", "spine", "chest", "clavicle")
    down, out, turn = limb_place(figure, p, ["thigh_L", "shin_L"])
    q = how["quad"]
    # Thigh: long outer muscle, the one in front, the drop above the inside of the knee, hamstrings behind; narrow at hip and knee.
    more = q * (0.0025 * bell(down, 0.40, 0.24) * turned(turn, 62, 40) + 0.006 * bell(down, 0.38, 0.22) * turned(turn, 5, 38) + 0.009 * bell(down, 0.79, 0.10) * turned(turn, -48, 34))
    more += q * (0.007 * bell(down, 0.45, 0.20) * turned(turn, 165, 45) + 0.004 * bell(down, 0.72, 0.09) * turned(turn, 58, 28))
    more -= 0.004 * bell(down, 0.02, 0.16) * turned(turn, 90, 50) + 0.005 * bell(down, 0.50, 0.24) * turned(turn, 90, 50)
    more -= 0.004 * bell(down, 0.98, 0.07) * (1 - turned(turn, 0, 45))
    more += how["inner"] * bell(down, 0.32, 0.22) * turned(turn, -90, 60)
    # Calf: two heads high up behind, the inner one lower and bigger, and hardly anything over the ankle.
    more += 0.011 * bell(down, 1.30, 0.13) * turned(turn, -150, 42) + 0.008 * bell(down, 1.25, 0.12) * turned(turn, 145, 40)
    more += 0.003 * bell(down, 1.25, 0.13) * turned(turn, 60, 40) - 0.004 * bell(down, 1.62, 0.16) - 0.003 * bell(down, 1.05, 0.06) * turned(turn, 180, 60)
    push = out * (more * smoothstep(0.35, 0.75, legs))[:, None]
    # The trunk.
    x, y, z = np.abs(p[:, 0]), p[:, 1] - 0.030, p[:, 2]
    round_ = np.arctan2(x / 0.17, -y / 0.115)
    away = np.column_stack([p[:, 0], y * 1.35, np.zeros(len(p))])
    away /= np.maximum(np.linalg.norm(away, axis=1), 1e-6)[:, None]
    high = lambda middle, up, low: np.exp(-(((z - middle) / np.where(z > middle, up, low)) ** 2))
    fat = how["belly"] * high(1.222, 0.110, 0.066) * np.exp(-((round_ / 1.05) ** 4))
    fat += how["love"] * high(1.185, 0.080, 0.065) * np.exp(-(((round_ - 1.75) / 0.9) ** 4))
    fat += 0.25 * how["belly"] * high(1.42, 0.09, 0.12) * np.exp(-((round_ / 1.0) ** 2))
    fat += how["lats"] * high(1.440, 0.075, 0.120) * np.exp(-(((round_ - 1.95) / 0.65) ** 2))
    fat += how["chest"] * high(1.455, 0.07, 0.06) * np.exp(-(((round_ - 0.55) / 0.5) ** 2))
    fat -= how["waist"] * high(1.200, 0.090, 0.070) * np.exp(-(((round_ - 1.45) / 0.8) ** 2))
    fat += how["seat"] * high(1.000, 0.080, 0.090) * np.exp(-(((round_ - 2.45) / 0.55) ** 2))
    # Not on the arms, and all of it on the legs' tops, or there would be a step.
    push += away * (fat * np.clip(trunk + of("thigh") * smoothstep(0.80, 0.98, z), 0, 1))[:, None]
    push[:, 2] -= 0.18 * how["belly"] * high(1.170, 0.05, 0.06) * np.exp(-((round_ / 0.9) ** 4)) * trunk
    # The arms: forearms thick under the elbow and slim at the wrist, with the long muscle on the thumb's side.
    normals = figure.normals
    for s, sign in (("_L", 1), ("_R", -1)):
        a, b = figure.bones["forearm" + s][1], figure.bones["forearm" + s][2]
        mine = of("forearm", "twist") * (p[:, 0] * sign > 0)
        along = (p - a) @ (b - a) / ((b - a) @ (b - a))
        spin = normals @ unit(vec(sign * 0.45, -0.75, 0.45))
        push += normals * ((0.0065 * bell(along, 0.20, 0.17) * np.maximum(spin, 0) + 0.0055 * bell(along, 0.30, 0.18) * np.maximum(-spin, 0) - 0.0015 * bell(along, 0.92, 0.12)) * mine)[:, None]
    push += normals * (NECK * thick_neck(p))[:, None]
    made = body.Figure.__new__(body.Figure)
    made.__dict__.update(figure.__dict__)
    edges = body.edges_of(figure.polygons)
    push = body.eased(push, edges, 2, 0.5)
    made.points = p + push
    made.normals = body.normals_of(made.points, made.polygons)
    made.tree = BVHTree.FromPolygons([tuple(o) for o in made.points], made.polygons)
    return made


def boxed(points, middle, axes, sizes, power, inside=None):
    """Points inside a rounded box go out to its surface. Returns them and how much each one was moved."""
    local = (points - middle) @ np.array(axes).T / np.array(sizes)
    far = (np.abs(local) ** power).sum(axis=1) ** (1 / power)
    grow = np.where(far < 1, 1 / np.maximum(far, 0.12), 1.0)
    if inside is not None:
        grow = 1 + (grow - 1) * inside
    moved = middle + (local * grow[:, None] * np.array(sizes)) @ np.array(axes)
    return moved, np.linalg.norm(moved - points, axis=1)


def with_pads(figure, how):
    """The body with the hard shells on it: what the uniform really lies on. Also how much each point belongs to the shoulder pads."""
    p, normals, names = figure.points, figure.normals, figure.names
    big = how["pad"]
    shoulder = figure.bones["upper_arm_L"][1]
    of = lambda *kinds: figure.w[:, [i for i, n in enumerate(names) if n.split("_")[0] in kinds]].sum(axis=1)
    free = 1 - np.clip(of("forearm", "twist", "hand", *body.FINGERS), 0, 1)
    x, z = np.abs(p[:, 0]), p[:, 2]
    ahead = p[:, 1] < 0.03
    # Plates over chest and back: one flat arch in front and one behind, not the shape of the muscles under them. The cloth over their
    # lower edge runs down to the belly in a slope.
    low = np.where(ahead, 1.400, 1.385) - 0.012 * big + 0.50 * np.maximum(x - 0.09, 0)
    # Round the neck there are none: the collar lies on him.
    off_neck = np.maximum(smoothstep(0.088, 0.128, np.hypot(x, p[:, 1] - 0.022)), smoothstep(1.570, 1.530, z))
    plate = smoothstep(low - 0.050, low + 0.022, z) * smoothstep(0.225, 0.185, x) * off_neck * free
    chest = np.interp(z, [1.38, 1.46, 1.53, 1.58, 1.63], [-0.112, -0.113, -0.098, -0.076, -0.036]) - 0.008 * big + 1.5 * x * x
    back = np.interp(z, [1.36, 1.46, 1.53, 1.58, 1.63], [0.146, 0.155, 0.152, 0.138, 0.105]) + 0.008 * big - 1.3 * x * x
    points = p.copy()
    points[:, 1] = np.where(ahead, np.minimum(p[:, 1] - 0.006, chest), np.maximum(p[:, 1] + 0.006, back)) * plate + p[:, 1] * (1 - plate)
    points[:, 1] = np.where(np.abs(normals[:, 1]) < 0.15, p[:, 1], points[:, 1])
    points[:, 2] += plate * smoothstep(0.3, 0.9, normals[:, 2]) * (0.016 + 0.010 * big)
    hard = plate.copy()
    # The cups over the shoulders: boxes with rounded corners that slope a little and stand off the arm at their lower edge.
    slope = math.radians(21)
    for sign in (1, -1):
        axes = [vec(sign * math.cos(slope), 0, -math.sin(slope)), vec(0, 1, 0), vec(sign * math.sin(slope), 0, math.cos(slope))]
        middle = vec(sign * (shoulder[0] + 0.004 + 0.006 * big), 0.026, shoulder[2] - 0.004)
        sizes = (0.088 + 0.014 * big, 0.077 + 0.014 * big, 0.045 + 0.011 * big)
        inside = (p[:, 0] * sign > 0.06) * free
        moved, much = boxed(points, middle, axes, sizes, 5.0, inside)
        points = moved
        hard = np.maximum(hard, smoothstep(0.001, 0.006, much))
    oval = lambda dx, dz, power: (np.abs(dx) ** power + np.abs(dz) ** power) ** (1 / power)
    # Hip pads and the one behind on the tail bone, only just to be seen.
    more = 0.004 * smoothstep(1.1, 0.8, oval((p[:, 1] - 0.03) / 0.060, (z - 1.075) / 0.050, 2.4)) * smoothstep(0.7, 0.95, np.abs(normals[:, 0]))
    points = points + normals * more[:, None]
    padded = body.Figure.__new__(body.Figure)
    padded.__dict__.update(figure.__dict__)
    points = body.eased(points, body.edges_of(padded.polygons), 1, 0.5)
    padded.points = points
    padded.normals = body.normals_of(points, padded.polygons)
    padded.tree = BVHTree.FromPolygons([tuple(q) for q in points], padded.polygons)
    padded.hard = hard
    return padded


def nearby(figure, points, values):
    """A value of the body at each point of the cloth on it."""
    found = np.empty(len(points))
    for i, q in enumerate(points):
        spot, _, face, _ = figure.tree.find_nearest(Vector(q))
        corners = list(figure.polygons[face])
        share = 1 / np.maximum(np.linalg.norm(figure.points[corners] - np.array(spot), axis=1), 1e-5)
        found[i] = share @ values[corners] / share.sum()
    return found


def drape(under, points, faces, pin, loose, slack, frames, stiff):
    """Lets the garment fall. slack is how much too big it is cut where loose is 0 and where it is 1."""
    if QUICK:
        return points
    scene = bpy.context.scene
    solid = body.make_object("Under", under.points, under.polygons)
    solid.modifiers.new("Solid", "COLLISION")
    solid.collision.thickness_outer = 0.004
    solid.collision.cloth_friction = 14
    obj = body.make_object("Cloth", points, faces)
    for title, values in (("pin", pin), ("loose", loose)):
        group = obj.vertex_groups.new(name=title)
        for i in np.nonzero(values > 0.01)[0]:
            group.add([int(i)], float(min(values[i], 1)), "REPLACE")
    cloth = obj.modifiers.new("Cloth", "CLOTH")
    s = cloth.settings
    s.quality, s.mass, s.air_damping = 8, 0.16, 2.5
    s.tension_stiffness = s.compression_stiffness = 20
    s.shear_stiffness, s.bending_stiffness = 7, stiff
    s.vertex_group_mass, s.pin_stiffness = "pin", 1.0
    s.vertex_group_shrink = "loose"
    s.shrink_min, s.shrink_max = -slack[0], -slack[1]
    cloth.collision_settings.distance_min = 0.003
    cloth.collision_settings.collision_quality = 3
    scene.frame_start, scene.frame_end = 1, frames
    cloth.point_cache.frame_start, cloth.point_cache.frame_end = 1, frames
    for f in range(1, frames + 1):
        scene.frame_set(f)
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    found = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", found)
    found = found.reshape(-1, 3).astype(float)
    bpy.data.objects.remove(obj)
    bpy.data.objects.remove(solid)
    scene.frame_set(1)
    off = np.linalg.norm(found - points, axis=1)
    say("draped %d points, moved %.1f mm on average, %.1f at most" % (len(points), off.mean() * 1000, off.max() * 1000))
    return found


def neat(points, tris, times=12):
    """The same cloth with its cut edges evened out, and the row next to them a little."""
    line = body.border(tris)
    points = points.copy()
    ends = np.unique(line)
    for _ in range(times):
        points[ends] = body.eased(points, line, 1, 0.5)[ends]
    edges = body.edges_of([tuple(int(i) for i in t) for t in tris])
    near = np.zeros(len(points), dtype=bool)
    near[edges[np.isin(edges, ends).any(axis=1)].ravel()] = True
    near[ends] = False
    for _ in range(2):
        points[near] = body.eased(points, edges, 1, 0.5)[near]
    return points


def hung(figure, how, sleeve):
    """The cloth of a shirt over the pads, tucked in, before it is cut to its shape."""
    under = with_pads(figure, how)
    p = figure.points
    shoulder, waist = figure.bones["upper_arm_L"][1], figure.bones["pelvis"][1][2] + WAIST
    column = figure.names.index
    far = arm_place(figure, p)
    fore = figure.w[:, [column(n + s) for n in ("hand", "twist") for s in ("_L", "_R")]].sum(axis=1) > 0.02
    arms = figure.w[:, [column(n + s) for n in ("upper_arm", "forearm") for s in ("_L", "_R")]].sum(axis=1) > 0.02
    keep = (p[:, 2] > waist - 0.17) & (p[:, 2] < 1.728 - np.maximum(0.005 - p[:, 1], 0)) & ~fore
    keep &= (np.abs(p[:, 0]) < 0.215) | (far < sleeve + 0.13) & arms | (p[:, 2] > shoulder[2] - 0.08)
    at, faces = piece(figure, keep, 2)
    points, _ = piece(under, keep, 2)
    hangs = lambda q: smoothstep(1.40, 1.30, q[:, 2]) * (np.abs(q[:, 0]) < 0.23)
    points = loosened(under, points, faces, lambda q: 0.0040 + 0.0075 * hangs(q), 4, 5)
    top = smoothstep(shoulder[2] + 0.035, shoulder[2] + 0.060, at[:, 2]) * (np.abs(at[:, 0]) < 0.12)
    body_part = np.where(np.abs(at[:, 0]) < 0.215, 1, 0)
    tuck = smoothstep(waist + 0.012, waist - 0.012, at[:, 2]) * body_part
    pulled = under.outside(points - body.normals_of(points, faces) * 0.040, 0.003)
    points = points * (1 - tuck)[:, None] + pulled * tuck[:, None]
    along = arm_place(figure, at)
    on_arm = np.abs(at[:, 0]) > 0.215
    hard = nearby(under, points, under.hard)
    # The sleeve is elastic: it holds on to the arm. Over the pads the cloth is stretched.
    cuff = smoothstep(sleeve - 0.035, sleeve - 0.010, along) * on_arm
    pin = np.maximum(np.maximum(top, tuck), np.maximum(0.97 * cuff, 0.55 * hard))
    pit = bell(np.linalg.norm((at - vec(0, 0.03, 1.475)) * vec(0, 1, 1), axis=1), 0, 0.10) * bell(np.abs(at[:, 0]), 0.19, 0.06)
    loose = np.clip(np.maximum(hangs(at), 0.8 * pit) * (1 - hard), 0, 1)
    points = drape(under, points, faces, pin, loose, (0.002, 0.040), 40, 1.6)
    # Only folds as long as a hand are left: small ones would look like noise.
    lines = body.edges_of(faces)
    calm = smoothstep(0.05, 0.25, 1 - pin)
    points = points + (body.eased(points, lines, 6) - points) * calm[:, None]
    points = under.outside(points, 0.0032)
    return points, body.triangles(faces), np.column_stack([at, along, on_arm.astype(float), hard])


def snug(figure, points, gap):
    """Where points lie when they are brought onto the skin, gap above it."""
    found = np.empty_like(points)
    for i, q in enumerate(points):
        spot, normal, _, _ = figure.tree.find_nearest(Vector(q))
        found[i] = np.array(spot) + np.array(normal) * gap
    return found


def jersey(figure, how, title, sleeve=0.245):
    """A tight shirt over the pads, tucked in. Values: round the body, height, depth, along the arm, distance to the neck, to the
    hem of the sleeve, and how much it lies on something hard."""
    points, tris, values = kept(hung, title, figure, how, sleeve)
    at, along, on_arm, hard = values[:, :3], values[:, 3], values[:, 4], values[:, 5]
    under = with_pads(figure, how)
    shoulder, waist = figure.bones["upper_arm_L"][1], figure.bones["pelvis"][1][2] + WAIST
    # Cloth can't crumple where the plates meet beside the neck: it is stretched over them.
    top = smoothstep(shoulder[2] - 0.050, shoulder[2] - 0.010, at[:, 2]) * smoothstep(0.235, 0.205, np.abs(at[:, 0]))
    away = np.hypot(at[:, 0], at[:, 1] - 0.022)
    top *= smoothstep(0.095, 0.130, away)
    lines = body.edges_of([tuple(int(i) for i in t) for t in tris])
    for _ in range(3):
        points = points + (body.eased(points, lines, 12) - points) * top[:, None]
        points = points + (under.outside(points, 0.0036) - points) * top[:, None]
    points = points + (body.eased(points, lines, 2) - points) * top[:, None]
    # At the neck the cloth comes down off the pads onto him, and the collar goes round where neck and shoulders meet. In front it
    # dips to a short point.
    close = smoothstep(0.125, 0.092, away) * smoothstep(1.520, 1.560, at[:, 2])
    points = points + (snug(figure, points, 0.0042) - points) * close[:, None]
    # Between neck and pads it runs down his trapezius: nothing stands up beside the collar.
    away = np.hypot(points[:, 0], points[:, 1] - 0.022)
    beside = smoothstep(0.190, 0.150, away) * smoothstep(1.575, 1.615, points[:, 2])
    roof = 1.692 - 0.010 * smoothstep(0.09, 0.15, away)
    points[:, 2] -= np.maximum(points[:, 2] - roof, 0) * beside * smoothstep(0.070, 0.090, away)
    points = points + (body.eased(points, lines, 6) - points) * (beside * (1 - close))[:, None]
    points = figure.outside(points, 0.0042)
    away = np.hypot(points[:, 0], points[:, 1] - 0.022)
    rim = collar_line(points)
    outward = np.where((points[:, 2] > 1.50) & (away < 0.14), rim + 1.5 * np.maximum(away - 0.088, 0) - points[:, 2], 0.05)
    points, tris, flat, along, on_arm, hard = body.clip(points, tris, outward, at, along, on_arm, hard)
    points, tris, flat, along, on_arm, hard = body.clip(points, tris, np.where(on_arm[:, 0] > 0.5, sleeve - along[:, 0], 0.1), flat, along, on_arm, hard)
    points, tris, flat, along, on_arm, hard = body.clip(points, tris, np.where(on_arm[:, 0] > 0.5, 0.1, points[:, 2] - (waist - 0.036)), flat, along, on_arm, hard)
    points = neat(points, tris)
    far = smoothstep(0.150, 0.200, np.hypot(points[:, 0], points[:, 1] - 0.022))
    far = np.maximum(far, smoothstep(1.590, 1.550, points[:, 2]))[:, None]
    points = figure.outside(points + (under.outside(points, 0.0036) - points) * far, 0.0036)
    line = body.border(tris)
    ends = np.unique(line)
    points[ends] = body.eased(points, line, 2, 0.5)[ends]
    ends = points[ends]
    neck = ends[(np.abs(ends[:, 0]) < 0.13) & (ends[:, 2] > shoulder[2] - 0.02)]
    hem = ends[(np.abs(ends[:, 0]) > 0.215)]
    say("neck edge", len(neck), "sleeve edge", len(hem))
    # Print lies on the cloth as it hangs, so that numbers keep straight edges; round the arms it follows the sleeve.
    still = body.eased(points, body.edges_of([tuple(int(i) for i in t) for t in tris]), 10)
    flat = flat + (still - flat) * smoothstep(0.215, 0.180, np.abs(flat[:, 0]))[:, None]
    sewn_on = body.eased(along * on_arm, body.edges_of([tuple(int(i) for i in t) for t in tris]), 8)
    # The rings round the sleeve run as evenly as they are sewn on.
    along = along * on_arm + (sewn_on - along * on_arm) * smoothstep(0.060, 0.100, sewn_on) * smoothstep(0.002, 0.012, body.nearest_line(points, hem))[:, None]
    values = np.column_stack([body.around(flat), flat[:, 2], flat[:, 1], along[:, 0], body.nearest_line(points, neck), body.nearest_line(points, hem), hard[:, 0]])
    return body.hemmed(points, tris, body.normals_of(points, tris), 0.006, values)


# The pads in the trousers: where their middle is (round the leg from the outer seam, and height), half their width and height, how much
# narrower they are below, and how thick. gridiron_cloth.gdshader sews round the same ovals.
THIGH_PAD = dict(at=(0.140, 0.822), half=(0.064, 0.092), taper=0.16, thick=0.0042)
KNEE_PAD = dict(at=(0.149, 0.612), half=(0.062, 0.068), taper=0.06, thick=0.0045)


def oval(turn, z, pad):
    """0 in the middle of a pad, 1 on its edge."""
    dz = (z - pad["at"][1]) / pad["half"][1]
    dx = (turn - pad["at"][0]) / (pad["half"][0] * (1 + pad["taper"] * np.clip(dz, -1, 1)))
    return (np.abs(dx) ** 2.5 + np.abs(dz) ** 2.5) ** (1 / 2.5)


def leg_turn(figure, points):
    """How far round the leg from the outer seam, in metres: above 0 in front and below 0 behind."""
    axis = [figure.bones["thigh_L"][1], figure.bones["thigh_L"][2], figure.bones["shin_L"][2]]
    down = [-a[2] for a in axis]
    x = np.abs(points[:, 0]) - np.interp(-points[:, 2], down, [a[0] for a in axis])
    y = points[:, 1] - np.interp(-points[:, 2], down, [a[1] for a in axis])
    return np.arctan2(-y, x) * 0.095


def trousers(figure, how, end=0.398):
    """Trousers as tight as tights that end under the knee, with pads in them. Values: round the leg from the outer seam, height, depth,
    x, distance to the hem, distance to the waist. Nothing falls here: stretched cloth has no folds of its own but at the joints, and
    those the shader draws."""
    under = with_pads(figure, how)
    p = figure.points
    hip, ankle = figure.bones["thigh_L"][1], figure.bones["shin_L"][2]
    waist = figure.bones["pelvis"][1][2] + WAIST
    arms = figure.w[:, [i for i, n in enumerate(figure.names) if n.split("_")[0] in ("upper", "forearm", "twist", "hand") + body.FINGERS]].sum(axis=1) > 0.02
    keep = (p[:, 2] < waist + 0.10) & (p[:, 2] > ankle[2] + end - 0.09) & ~arms
    at, faces = piece(figure, keep, 2)
    points, _ = piece(under, keep, 2)
    low = ankle[2] + end
    points = loosened(under, points, faces, lambda q: 0.0036, 4, 6)
    # Over the crotch and between the seat the cloth goes straight across.
    lines = body.edges_of(faces)
    spans = bell(at[:, 0], 0, 0.045) * smoothstep(0.865, 0.905, at[:, 2]) * smoothstep(1.10, 1.02, at[:, 2])
    for _ in range(3):
        points = points + (body.eased(points, lines, 14) - points) * spans[:, None]
        points = under.outside(points, 0.0034)
    normals = body.normals_of(points, faces)
    turn, z = leg_turn(figure, at), at[:, 2]
    rise = np.zeros(len(points))
    for pad in (THIGH_PAD, KNEE_PAD):
        t = oval(turn, z, pad)
        # Foam under stretched cloth: flat, thin towards its edge, and hardly pressed in where it is sewn round.
        rise = np.maximum(rise, pad["thick"] * smoothstep(1.02, 0.70, t)) - 0.0005 * bell(t, 1.08, 0.07)
    # The elastic in the hem lies round the sock.
    rise += 0.0012 * smoothstep(low + 0.050, low + 0.020, z)
    points = points + normals * rise[:, None]
    # Legs don't cross.
    leg = at[:, 2] < hip[2] - 0.170
    sign = np.sign(at[:, 0])
    points[leg, 0] = np.where(points[leg, 0] * sign[leg] < 0.002, 0.002 * sign[leg], points[leg, 0])
    tris = body.triangles(faces)
    points, tris, flat = body.clip(points, tris, waist + 0.005 - points[:, 2], at)
    points, tris, flat = body.clip(points, tris, points[:, 2] - low, flat)
    points = neat(points, tris)
    values = np.column_stack([leg_turn(figure, flat), flat[:, 2], flat[:, 1], points[:, 0], np.maximum(points[:, 2] - low, 0), np.maximum(waist + 0.005 - points[:, 2], 0)])
    return body.hemmed(points, tris, body.normals_of(points, tris), 0.005, values)


def leg_weights(figure, points, names):
    """What trousers and socks hang on, by where a point is. Both ask here, so that one never comes through the other. In front the cloth
    over the kneecap, and with it the pad, turns half as far as the shin; behind, it folds in one place. The same at the hip."""
    found = np.zeros((len(points), len(names)))
    x, y, z = points.T
    hip, knee = figure.bones["thigh_L"][1], figure.bones["shin_L"][1]
    between = lambda ahead, front, side, back: np.where(ahead > 0, side + (front - side) * ahead, side - (back - side) * ahead)
    ahead = np.clip((0.025 - y) / 0.055, -1, 1)
    down = knee[2] - z
    shin = smoothstep(between(ahead, 0.042, 0.010, 0.000), between(ahead, 0.118, 0.100, 0.080), down)
    thigh = smoothstep(between(ahead, 0.075, 0.015, 0.000), between(ahead, 0.140, 0.110, 0.080), -down)
    cap = 1 - shin - thigh
    ahead = np.clip((hip[1] - y) / 0.085, -1, 1)
    down = hip[2] - between(ahead, 0.060, 0.045, 0.050) - z
    wide = between(ahead, 0.118, 0.100, 0.130)
    # In front it starts right under the belt and ends far down the thigh: a raised one comes up in a curve, with no shelf or notch.
    above, below = smoothstep(0, 1, -down / wide), smoothstep(0, 1, down / between(ahead, 0.190, 0.115, 0.130))
    fold = 1 - above - below
    # The seam between the legs stays with the hips.
    middle = 0.85 * bell(x, 0, 0.055) * smoothstep(0.780, 0.915, z)
    above, below, fold = above + middle * (below + fold), below * (1 - middle), fold * (1 - middle)
    left = smoothstep(-1, 1, x / (0.002 + 0.045 * smoothstep(0.905, 0.975, z)))
    for side, share in (("_L", left), ("_R", 1 - left)):
        for name, much in (("hip_fold", fold), ("thigh", below * thigh), ("knee_fold", below * cap), ("shin", below * shin)):
            found[:, names.index(name + side)] = much * share
    found[:, names.index("pelvis")] = above
    return found


def gusset(legs):
    """A small piece of cloth behind the seam where the legs part: when they spread, no daylight comes through there."""
    points, tris, v = legs
    across, up = np.meshgrid(np.linspace(-0.018, 0.018, 5), np.linspace(0.908, 0.952, 6))
    sheet = np.column_stack([across.ravel(), np.full(across.size, 0.008), up.ravel()])
    faces = []
    for i in range(5):
        for k in range(4):
            a = i * 5 + k
            faces += [(a, a + 1, a + 6), (a, a + 6, a + 5)]
    # A front and a back of their own, each lit from its side.
    faces = np.array(faces + [tuple(i + len(sheet) for i in f[::-1]) for f in faces]) + len(points)
    sheet = np.vstack([sheet, sheet + (0, 0.001, 0)])
    near = np.array([np.argmin(np.linalg.norm(points - q, axis=1)) for q in sheet])
    return np.vstack([points, sheet]), np.vstack([tris, faces]), np.vstack([v, v[near]])


def shirt_weights(own, shirt, names):
    """What a shirt hangs on: the trunk, the neck at its collar, and for the pads the shoulder joint and the collar bone."""
    points, tris, v = shirt
    column = names.index
    forearms = [("%s%s" % (a, s), "upper_arm" + s) for s in ("_L", "_R") for a in ("forearm", "twist")]
    others = forearms + [("thigh_L", "pelvis"), ("thigh_R", "pelvis"), ("head", "neck")]
    edges = body.edges_of([tuple(int(i) for i in t) for t in tris])
    tight = own.weights_near(points, others)
    # As the skin of the neck is hung in watch/players/joint_skin.gd.
    neck = own.bones["neck"][1]
    far = np.hypot(points[:, 0] - neck[0], points[:, 1] - neck[1])
    stays = 0.88 * (1 - smoothstep(0.090, 0.170, far)) * (points[:, 2] > neck[2] - 0.14)
    for s in ("_L", "_R"):
        moved = tight[:, column("clavicle" + s)] * stays
        tight[:, column("clavicle" + s)] -= moved
        tight[:, column("chest")] += moved
    loose = body.eased(tight, edges, 10)
    loose[:, column("chest")] += loose[:, column("neck")]
    loose[:, column("neck")] = 0
    close = smoothstep(0.075, 0.020, v[:, 4])[:, None] * (points[:, 2] > 1.50)[:, None]
    # At its edge it goes some of the way with the neck, or it would gape when he looks up.
    with_neck = 0.35 * smoothstep(0.035, 0.005, v[:, 4:5]) * (points[:, 2:3] > 1.50)
    tight = tight * (1 - with_neck)
    tight[:, column("neck")] += with_neck[:, 0]
    weights = np.column_stack([tight * close + loose * (1 - close), np.zeros((len(points), len(names) - len(own.names)))])
    hard = body.eased(v[:, 6:7], edges, 6)[:, 0]
    for s in ("_L", "_R"):
        arm = weights[:, column("upper_arm" + s)].copy()
        # A raised arm tips the cup; where the cloth is soft it goes round the joint in an arc.
        soft = arm * smoothstep(0.25, 0.95, arm)
        weights[:, column("upper_arm" + s)] = soft * (1 - hard)
        weights[:, column("arm_fold" + s)] = (arm - soft) * (1 - hard) + 0.55 * arm * hard
        weights[:, column("clavicle" + s)] += 0.45 * arm * hard
    # The cuff grips the arm and goes wherever that goes.
    for s, way in (("_L", 1), ("_R", -1)):
        grips = smoothstep(0.070, 0.190, v[:, 3]) * (points[:, 0] * way > 0) * (points[:, 2] > 1.25)
        grips = body.eased(grips[:, None], edges, 3)
        weights = weights * (1 - grips)
        weights[:, column("upper_arm" + s)] += grips[:, 0]
    # The end of it is held by the belt, however far he bends.
    held = smoothstep(1.255, 1.185, points[:, 2])[:, None]
    weights = weights * (1 - held)
    weights[:, column("pelvis")] += held[:, 0]
    spots = laps(points)
    weights = weights * (1 - sum(spots.values()))[:, None]
    for name, much in spots.items():
        weights[:, column(name)] = much
    # The picture has four bones for a point. The fifth goes to nothing smoothly, so that no step is seen where it drops out.
    fifth = -np.sort(-weights, axis=1)[:, 4:5]
    weights = np.maximum(weights - fifth, 0)
    return weights / weights.sum(axis=1, keepdims=True), hard


def belt(figure, pants, shirt):
    """A flat strap round the top of the trousers and its buckle. Values: round the body from the buckle, height on it, metal."""
    waist = figure.bones["pelvis"][1][2] + WAIST
    trees = [BVHTree.FromPolygons([tuple(q) for q in part[0]], [tuple(int(i) for i in t) for t in part[1]]) for part in (pants, shirt)]
    around = 72
    middle = vec(0, 0.030, 0)
    high, low = waist + 0.002, waist - 0.030

    def reach(z):
        """How far out the cloth is all round at a height."""
        far = np.zeros(around)
        for i in range(around):
            a = i / around * math.tau
            way = Vector((math.sin(a), -math.cos(a), 0))
            start = Vector(middle) + Vector((0, 0, z)) + way * 0.5
            for k, tree in enumerate(trees):
                hit = tree.ray_cast(start, -way, 0.5)
                if hit[0] is not None:
                    far[i] = max(far[i], 0.5 - hit[3])
        # A strap spans small hollows.
        far = np.maximum(far, (np.roll(far, 1) + np.roll(far, -1)) / 2)
        return (np.roll(far, 1) + far * 2 + np.roll(far, -1)) / 4

    top = np.maximum.reduce([reach(high - q) for q in (0.001, 0.006, 0.011, 0.016)])
    bottom = np.maximum.reduce([reach(low + q) for q in (0.001, 0.006, 0.011, 0.016)])
    made, faces, given = [], [], []
    # Its edge inside at the top, the outside with two thin rounded edges, and the edge inside below.
    outline = [(1.0, -0.006), (1.0, 0.0012), (0.93, 0.0024), (0.07, 0.0024), (0.0, 0.0012), (0.0, -0.006)]
    length = 0.0
    spots = [vec(math.sin(i / around * math.tau), -math.cos(i / around * math.tau), 0) for i in range(around + 1)]
    for i in range(around + 1):
        k = i % around
        if i:
            length += np.linalg.norm(spots[i] * top[k] - spots[i - 1] * top[(i - 1) % around])
        for t, out in outline:
            made.append(middle + spots[i] * (top[k] * t + bottom[k] * (1 - t) + out) + vec(0, 0, low + (high - low) * t))
            given.append([length, t, 0])
        if i:
            n = len(outline)
            faces += [(j, i * n + m, i * n + m + 1, j + 1) for m in range(n - 1) for j in [(i - 1) * n + m]]
    given = np.array(given)
    given[:, 0] = np.where(given[:, 0] > length / 2, given[:, 0] - length, given[:, 0])
    # The buckle: a frame with rounded corners, the end of the strap in it, and its tongue.
    lies = lambda x, z, out: np.array([x, middle[1] - np.sqrt(max((np.interp(z, [low, high], [bottom[0], top[0]]) + out) ** 2 - x * x * 1.0, 0)), z])
    centre = (high + low) / 2
    line = [lies(0.027 * np.sign(math.cos(a)) * abs(math.cos(a)) ** 0.45, centre + 0.0195 * np.sign(math.sin(a)) * abs(math.sin(a)) ** 0.45, 0.0062) for a in np.linspace(0, math.tau, 17)]
    parts = [tube(line, [0.0030] * 17, 6), tube([lies(-0.026, centre, 0.0066), lies(0.0, centre, 0.0080), lies(0.026, centre, 0.0072)], [0.0022] * 3, 5)]
    # The loops of the trousers that hold it: short bands over the strap, marked between cloth and metal.
    loops = []
    for turn in (28, 72, 118, 160, 200, 242, 288, 332):
        i = turn / 360 * around
        way, aside = vec(math.sin(math.radians(turn)), -math.cos(math.radians(turn)), 0), vec(math.cos(math.radians(turn)), math.sin(math.radians(turn)), 0)
        at = lambda t, out: middle + way * (np.interp(i, range(around), top) * t + np.interp(i, range(around), bottom) * (1 - t) + out) + vec(0, 0, low + (high - low) * t)
        loops.append(loft([ring(at(t, out), 0.0052, 0.0013, 4.0, aside, unit(np.cross(aside, unit(at(t2, out2) - at(t, out))))) for t, out, t2, out2 in ((1.16, 0.000, 1.10, 0.0034), (1.07, 0.0036, 0.9, 0.0042), (0.5, 0.0042, 0.4, 0.0042), (-0.07, 0.0036, -0.14, 0.001), (-0.20, 0.000, -0.24, -0.003))], 10, 1))
    metal_points, metal_faces = merge(parts)
    loop_points, loop_faces = merge(loops)
    faces = [tuple(int(i) for i in f) for f in faces] + [tuple(int(i) + len(made) for i in f) for f in metal_faces]
    faces += [tuple(int(i) + len(made) + len(metal_points) for i in f) for f in loop_faces]
    points = np.vstack([np.array(made), metal_points, loop_points])
    values = np.vstack([given, np.column_stack([metal_points[:, 0], np.full(len(metal_points), 0.5), np.ones(len(metal_points))]), np.column_stack([loop_points[:, 0], loop_points[:, 2], np.full(len(loop_points), 0.3)])])
    return points, body.triangles(faces), values


def fewer(points, tris, ratio, values):
    """The same shape with fewer triangles, with its values."""
    obj = body.make_object("many", points, tris)
    less = obj.modifiers.new("Fewer", "DECIMATE")
    less.ratio = ratio
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    mesh.calc_loop_triangles()
    found = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", found)
    found = found.reshape(-1, 3).astype(float)
    corners = np.array([tuple(t.vertices) for t in mesh.loop_triangles], dtype=int)
    bpy.data.objects.remove(obj)
    near = build.KDTree(len(points)) if hasattr(build, "KDTree") else body.KDTree(len(points))
    for i, q in enumerate(points):
        near.insert(q, i)
    near.balance()
    return found, corners, np.array([values[near.find(q)[1]] for q in found])


def cleat(figure):
    """A low cleat on the left foot, one mesh. Values: from the heel (0) to the toe (1), height, across, what it is (0 upper, 1 plate,
    2 studs, 3 laces, 4 tongue and lining) and the distance to the opening."""
    p = figure.points
    ankle = figure.bones["foot_L"][1]
    foot = p[(p[:, 0] > 0) & (p[:, 2] < ankle[2] - 0.01)]
    heel, toe = foot[:, 1].max() + 0.009, foot[:, 1].min() - 0.012
    long = heel - toe
    slab = foot[foot[:, 2] < 0.075]
    stations = np.array([0.0, 0.03, 0.08, 0.16, 0.27, 0.40, 0.53, 0.66, 0.77, 0.86, 0.93, 0.975, 1.0])
    middles, halves = [], []
    for t in stations:
        y = np.clip(heel - t * long, toe + 0.030, heel - 0.022)
        near = slab[np.abs(slab[:, 1] - y) < 0.012]
        middles.append((near[:, 0].max() + near[:, 0].min()) / 2)
        halves.append((near[:, 0].max() - near[:, 0].min()) / 2)
    line = np.array([(i, i + 1) for i in range(12)])
    middles, halves = body.eased(np.array(middles), line, 2), body.eased(np.array(halves), line, 1)
    # The toe is a flat almond, not a dome.
    round_off = np.array([0.45, 0.72, 0.90, 1.0, 0.98, 0.95, 0.98, 1.0, 1.0, 0.94, 0.78, 0.55, 0.22])
    lift = np.interp(stations, [0, 0.06, 0.55, 0.80, 1.0], [0.012, 0.008, 0.008, 0.012, 0.026])
    thick = np.interp(stations, [0, 0.30, 0.55, 1.0], [0.013, 0.010, 0.008, 0.005])
    rows = lambda extra, low, high, power, many: loft([ring((m, heel - t * long, (a + b) / 2), max(h * r + extra, 0.004), (b - a) / 2, power, (1, 0, 0), (0, 0, 1)) for t, m, h, r, a, b in zip(stations, middles, halves, round_off, low, high)], many, 3)
    height = np.interp(stations, [0, 0.05, 0.12, 0.30, 0.42, 0.55, 0.68, 0.80, 0.90, 0.96, 1.0], [0.080, 0.098, 0.106, 0.108, 0.103, 0.089, 0.074, 0.062, 0.053, 0.045, 0.036])
    upper = rows(0.0025, lift + 0.004, height, 2.4, 36)
    collar_top = ankle[2] + 0.016
    y0 = ankle[1] + 0.006
    collar = loft([ring((ankle[0] - 0.001, y0 + dy, z), rx, ry, 2.2) for z, dy, rx, ry in ((0.045, 0.004, 0.034, 0.058), (0.080, 0.000, 0.038, 0.061), (ankle[2] + 0.002, 0.000, 0.0425, 0.058), (collar_top, 0.002, 0.0430, 0.055), (collar_top + 0.02, 0.003, 0.0435, 0.054))], 32, 5)
    instep = loft([ring((np.interp(t, stations, middles), heel - t * long, z), rx, rz, 2.4, (1, 0, 0), unit(vec(0, 0.45, 1))) for t, z, rx, rz in ((0.24, 0.098, 0.033, 0.026), (0.34, 0.095, 0.033, 0.025), (0.46, 0.079, 0.032, 0.022), (0.60, 0.060, 0.030, 0.020), (0.68, 0.049, 0.027, 0.016))], 28, 5)
    points, faces = body.fuse([upper, collar, instep], 0.0045, 6)
    points = figure.outside(points, 0.0040)
    points = body.eased(points, body.edges_of(faces), 3)
    tris = body.triangles(faces)
    along = (heel - points[:, 1]) / long
    # The opening dips under the ankle bones and is higher at the heel and the tongue.
    rim = collar_top + 0.004 - 0.016 * np.cos((points[:, 1] - y0) / 0.056 * 1.5) + 0.012 * smoothstep(y0 + 0.02, y0 + 0.055, points[:, 1])
    points, tris, along = body.clip(points, tris, rim - points[:, 2], along)
    across = lambda q: q[:, 0] - np.interp((heel - q[:, 1]) / long, stations, middles)
    values = np.column_stack([along[:, 0], points[:, 2], across(points), np.zeros(len(points)), body.nearest_line(points, points[np.unique(body.border(tris))])])
    points, tris, _ = fewer(points, tris, 0.30, values)
    # Worked out again for the points that are left: a pattern follows these lines.
    values = np.column_stack([(heel - points[:, 1]) / long, points[:, 2], across(points), np.zeros(len(points)), body.nearest_line(points, points[np.unique(body.border(tris))])])
    points, tris, values = body.hemmed(points, tris, body.normals_of(points, tris), 0.005, values)
    parts = [(points, tris, values)]
    tree = BVHTree.FromPolygons([tuple(q) for q in points], [tuple(int(i) for i in t) for t in tris])

    def more(part, kind, extra=0.0):
        q, f = part
        parts.append((q, body.triangles(f), np.column_stack([(heel - q[:, 1]) / long, q[:, 2], across(q), np.full(len(q), kind), np.full(len(q), extra)])))

    # The plate follows the foot's outline and is waisted under the arch.
    waisted = 1 - 0.16 * bell(stations, 0.42, 0.14)
    halves, kept_halves = halves * waisted, halves
    more(rows(0.0045, lift, lift + thick, 4.0, 24), 1)
    halves = kept_halves
    # Studs: seven under the ball and toes, four under the heel, all a little slanted like on a real one.
    for t, across_, size in ((0.10, 0.62, 1.0), (0.10, -0.62, 1.0), (0.24, 0.66, 1.0), (0.24, -0.66, 1.0), (0.57, 0.72, 1.0), (0.59, -0.74, 1.0), (0.70, 0.76, 1.0), (0.72, -0.76, 1.0), (0.83, 0.62, 0.95), (0.85, -0.60, 0.95), (0.93, 0.0, 0.85)):
        x = np.interp(t, stations, middles) + across_ * np.interp(t, stations, kept_halves * round_off)
        y, z = heel - t * long, np.interp(t, stations, lift)
        cone = [ring((x, y, z + dz), rx * size, ry * size, 2.6, (1, 0, 0), (0, 1, 0)) for dz, rx, ry in ((0.002, 0.0062, 0.0085), (-0.004, 0.0056, 0.0078), (-0.0125, 0.0040, 0.0056))]
        more(loft(cone, 8, 1), 2)
    for k in range(6):
        t = 0.34 + 0.052 * k
        middle_x, y = np.interp(t, stations, middles), heel - t * long
        row = []
        for q in np.linspace(-1, 1, 5):
            hit = tree.ray_cast(Vector((middle_x + q * 0.019, y + (0.004 if k % 2 else -0.004) * q, 0.30)), Vector((0, 0, -1)))
            if hit[0] is not None:
                row.append(np.array(hit[0]) + np.array(hit[1]) * 0.0014)
        if len(row) == 5 and row[2][2] < collar_top + 0.004:
            more(tube(row, [0.0027] * 5, 5, 1, 0.5, (0, 0, 1)), 3)
    points, faces = merge([(a, [tuple(int(i) for i in f) for f in b]) for a, b, _ in parts])
    return points, body.triangles(faces), np.vstack([c for _, _, c in parts])


def kept(make, title, *given):
    """A garment made before with the same instructions is taken from the workshop's shelf."""
    text = "".join(inspect.getsource(f) for f in (make, *([hung, collar_line] if make is jersey else []), muscles, thick_neck, sewn.low_crotch, neat, with_pads, boxed, drape, snug, oval, leg_turn, piece, loosened, sewn.smoothed_figure)) + repr([THIGH_PAD, KNEE_PAD, WAIST, COLLAR, NECK]) + repr(given[1:]) + repr(QUICK) + inspect.getsource(muscle.athletic) + repr([muscle.ARM, muscle.LEG, muscle.LEG_MUSCLES, muscle.DEFINED])
    path = os.path.join(SHELF, "%s_%s_%s.npz" % (make.__name__, title, hashlib.md5(text.encode()).hexdigest()[:12]))
    if not os.path.exists(path):
        points, tris, values = make(*given)
        np.savez(path, points=points, tris=tris, values=values)
    found = np.load(path)
    return found["points"], found["tris"], found["values"]


def girths(title, figure):
    """How thick this build is, in centimetres, to compare with real men."""
    said = []
    tris = body.triangles(figure.polygons)
    legs = figure.w[:, [i for i, n in enumerate(figure.names) if n.split("_")[0] in ("thigh", "shin", "pelvis", "spine", "chest")]].sum(axis=1)
    for name, z, one in (("chest", 1.44, False), ("waist", 1.19, False), ("seat", 0.99, False), ("thigh", 0.89, True), ("over the knee", 0.70, True), ("calf", 0.45, True), ("ankle", 0.18, True)):
        cut = []
        for t in tris:
            q = figure.points[t]
            if legs[t].min() < 0.5 or one and q[:, 0].min() < 0.0:
                continue
            for a, b in ((0, 1), (1, 2), (2, 0)):
                if (q[a][2] - z) * (q[b][2] - z) < 0:
                    s = (z - q[a][2]) / (q[b][2] - q[a][2])
                    cut.append((q[a] * (1 - s) + q[b] * s)[:2])
        cut = np.array(cut)
        hull = cut[np.array(convex(cut))]
        said.append("%s %.0f" % (name, 100 * np.linalg.norm(hull - np.roll(hull, 1, axis=0), axis=1).sum()))
    say(title + ":", ", ".join(said))


def convex(points):
    order = sorted(range(len(points)), key=lambda i: tuple(points[i]))
    cross = lambda o, a, b: (points[a][0] - points[o][0]) * (points[b][1] - points[o][1]) - (points[a][1] - points[o][1]) * (points[b][0] - points[o][0])
    half = []
    for way in (order, order[::-1]):
        row = []
        for i in way:
            while len(row) > 1 and cross(row[-2], row[-1], i) <= 0:
                row.pop()
            row.append(i)
        half += row[:-1]
    return half


def pads(pictures, wanted):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    plain = sewn.smoothed_figure()
    rig = rigging.make_armature(plain)
    names = plain.names + with_folds(rig)
    zero = np.zeros
    figures = {}
    for title, how in BUILDS.items():
        figures[title] = muscles(plain, how)
        girths(title, figures[title])
    figure = figures["strong"]
    clothes = {}
    for title, how in BUILDS.items():
        if title not in wanted:
            continue
        shirt = kept(jersey, title, figures[title], how, title)
        legs = kept(trousers, title, figures[title], how)
        clothes[title] = (shirt, legs, belt(figures[title], legs, shirt))
        say("sewn", title)

    def put(title, part, uv, uv2, extra, weights, near, most):
        points, tris, _ = part
        shade = build.bake_shading(points, body.normals_of(points, tris), build.tree_of(near))
        if title.startswith("pants"):
            # The gusset: as light as the cloth round it.
            shade[-60:] = 0.85
        made = build.add(title, points, tris, uv, uv2, np.column_stack([shade] + extra), names, weights, rig)
        if len(tris) > most:
            # Folds need few points; the edges keep theirs.
            less = made.modifiers.new("Fewer", "DECIMATE")
            less.ratio = most / len(tris)
            bpy.context.view_layer.objects.active = made
            bpy.ops.object.modifier_move_to_index(modifier="Fewer", index=0)
            bpy.ops.object.modifier_apply(modifier="Fewer")
        say(title, len(made.data.polygons), "triangles")

    for title, (shirt, legs, strap) in clothes.items():
        own = figures[title]
        end = "" if title == "strong" else "_" + title
        naked = (own.points, own.polygons)
        # What is under the belt is cut off.
        points, tris, v = body.clip(shirt[0], shirt[1], shirt[0][:, 2] - (figure.bones["pelvis"][1][2] + WAIST - 0.023), shirt[2])
        shirt = points, tris, v
        weights, hard = shirt_weights(own, shirt, names)
        put("shirt" + end, shirt, v[:, [0, 1]], v[:, [2, 3]], [v[:, 4] * 10, v[:, 5] * 10, hard], weights, [naked, shirt[:2], legs[:2]], 26000)
        sewn_ = len(legs[0])
        legs = gusset(legs)
        v = legs[2]
        weights = leg_weights(own, legs[0], names)
        weights[sewn_:] = 0
        weights[sewn_:, names.index("pelvis")] = 1
        # Where the legs part the two sides overlap by a hair, or daylight comes through the seam.
        x, z = legs[0][:, 0], legs[0][:, 2]
        meet = smoothstep(0.830, 0.845, z) * smoothstep(0.925, 0.912, z) * smoothstep(0.016, 0.008, np.abs(x)) * (np.arange(len(x)) < sewn_)
        legs[0][:, 0] -= np.sign(x) * 0.0022 * meet
        put("pants_short" + end, legs, v[:, [0, 1]], v[:, [2, 3]], [v[:, 4] * 10, v[:, 5] * 10, np.ones(len(v))], weights, [naked, legs[:2], shirt[:2]], 18000)
        v = strap[2]
        weights = zero((len(strap[0]), len(names)))
        weights[:, names.index("pelvis")] = 1
        build.add("belt" + end, strap[0], strap[1], v[:, :2], zero((len(v), 2)), np.column_stack([np.ones(len(v)), v[:, 2], np.ones(len(v))]), names, weights, rig)

    # Long socks that end a hand under the knee, inside the trousers.
    _, legs, _ = clothes[wanted[0]]
    detail = build.skin_detail(figure)
    for side, part in zip("LR", sewn.long_sock(figure, detail["uv"][:, 1], 0.585, 1.03, 0.0012)):
        v = part[2]
        # In the shoe it lies closer and bends like the shoe.
        inside = smoothstep(0.150, 0.115, part[0][:, 2])[:, None]
        part = part[0] - body.normals_of(part[0], part[1]) * 0.003 * inside, *part[1:]
        weights = leg_weights(figure, part[0], names)
        foot = np.column_stack([build.cloth_weights(figure, part[0], part[1], [], 1), zero((len(v), len(names) - len(figure.names)))])
        shoe = np.column_stack([build.shoe_weights(plain, part[0], side), zero((len(v), len(names) - len(plain.names)))])
        foot = foot * (1 - inside) + shoe * inside
        share = smoothstep(0.30, 0.22, part[0][:, 2])[:, None]
        put("stirrup_" + side, part, v[:, [0, 1]], v[:, [2, 4]], [np.ones(len(v))] * 2, weights * (1 - share) + foot * share, [(figure.points, figure.polygons), legs[:2]], 2200)
    left = cleat(plain)
    right = body.mirrored(*left)
    points = np.vstack([left[0], right[0]])
    tris = np.vstack([left[1], right[1] + len(left[0])])
    v = np.vstack([left[2], right[2]])
    weights = np.vstack([build.shoe_weights(plain, left[0], "L"), build.shoe_weights(plain, right[0], "R")])
    weights = np.column_stack([weights, zero((len(weights), len(names) - weights.shape[1]))])
    # A low shoe bends at the ankle, over its edge.
    shade = build.bake_shading(points, body.normals_of(points, tris), build.tree_of([(points, tris)]))
    build.add("cleats", points, tris, v[:, [0, 1]], v[:, [2, 3]], np.column_stack([shade, v[:, 4] * 10, v[:, 3] / 4]), names, weights, rig)
    say("cleats", len(tris), "triangles")

    # Only what shows of the skin: below the sleeves and the neck. The head is a model of its own.
    top = clothes[wanted[0]][0]
    skin = figure.fine()
    gone = sewn.bare(skin, [(top[0], top[1], np.minimum(top[2][:, 4], top[2][:, 5]))], [0.030])
    gone |= (skin.points[:, 2] < 1.22) & (skin.w[:, [i for i, n in enumerate(skin.names) if n.split("_")[0] in ("pelvis", "spine", "chest", "thigh", "shin", "foot", "toe")]].sum(axis=1) > 0.6)
    # Nor is anything seen of his shoulders, and when he lifts an arm they would come up through the pads.
    joint, elbow = figure.bones["upper_arm_L"][1], figure.bones["upper_arm_L"][2]
    way = (elbow - joint) / np.linalg.norm(elbow - joint)
    cuff = top[0][(top[2][:, 5] < 0.002) & (top[0][:, 0] > 0.2)]
    inside = ((cuff - joint) @ way).min() - 0.020
    folded = np.column_stack([np.abs(skin.points[:, 0]), skin.points[:, 1:]])
    gone |= (folded[:, 0] > 0.135) & ((folded - joint) @ way < inside) & (skin.points[:, 2] > 1.20)
    head = np.array([skin.head_face(i) for i in range(len(skin.polygons))])
    polygons = [f for f, h in zip(skin.polygons, head) if not h and not gone[list(f)].all()]
    points = skin.points - skin.normals * skin.seam(False)[:, None]
    # Under the shirt he is a little thinner: cloth and skin move differently there, and nobody sees it.
    deep = collar_line(points) + 1.5 * np.maximum(np.hypot(points[:, 0], points[:, 1] - 0.022) - 0.088, 0) - points[:, 2]
    points = points - skin.normals * (0.014 * smoothstep(0.004, 0.036, deep) * smoothstep(0.215, 0.185, np.abs(points[:, 0])) * (points[:, 2] > 1.40))[:, None]
    used = np.unique(np.concatenate([np.array(f) for f in polygons]))
    number = np.full(len(points), -1)
    number[used] = np.arange(len(used))
    polygons = [tuple(int(number[i]) for i in f) for f in polygons]
    shade = build.bake_shading(points[used], skin.normals[used], build.tree_of([(skin.points, skin.polygons), top[:2], legs[:2]]))
    bones = np.column_stack([skin.w[used], zero((len(used), len(names) - skin.w.shape[1]))])
    detail = build.skin_detail(skin)
    build.add("skin", points[used], polygons, detail["uv"][used], detail["uv2"][used], np.column_stack([shade, detail["color"][used]]), names, bones, rig)
    say("skin")

    if pictures:
        for title in wanted:
            end = "" if title == "strong" else "_" + title
            for obj in bpy.data.objects:
                if obj.type == "MESH" and obj.parent == rig:
                    kind = obj.name
                    obj.hide_render = kind.startswith(("shirt", "pants", "belt")) and kind not in ("shirt" + end, "pants_short" + end, "belt" + end)
            build.views(pictures, "pads_" + title, [("front", 0), ("quarter", 38), ("side", 90), ("back", 180)], away=3.6, size=(720, 1100), target=(0, 0, 0.86))
    if len(wanted) < len(BUILDS):
        return
    sewn.export("pads", rig)


if __name__ == "__main__":
    folder, *wanted = sys.argv[sys.argv.index("--") + 1:]
    QUICK = "quick" in wanted
    SHELF = os.path.join(folder, "shelf")
    os.makedirs(SHELF, exist_ok=True)
    only = [w.split(":")[1] for w in wanted if ":" in w]
    sys.stdout = sys.stderr = open(os.path.join(folder, "pads_log%s.txt" % ("_" + only[0] if only else "")), "w", buffering=1)
    try:
        for title in only:
            how = BUILDS[title]
            figure = muscles(sewn.smoothed_figure(), how)
            kept(jersey, title, figure, how, title)
            kept(trousers, title, figure, how)
        if not only:
            pads(folder, [w[5:] for w in wanted if w.startswith("only=")] or list(BUILDS))
        print("DONE")
    except BaseException:
        traceback.print_exc()
        print("FAILED")
