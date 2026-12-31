"""Clothes for the shared body, for every sport that uses it. Each garment starts as a loose copy of the body under it, is
cut a little too big, and then really falls on the body in Blender's cloth simulation, which is where its folds come from.

blender-launcher --background --factory-startup --python tools/body/build_clothes.py -- <picture folder> [ball | pads ...]
writes engine/bse/body/clothes/<outfit>.glb and <picture folder>/clothes_log.txt.
"""
import hashlib
import inspect
import math
import os
import sys
import time
import traceback

HERE = os.path.dirname(os.path.abspath(__file__))
PLAYERS = os.path.join(HERE, "..", "..", "games", "basketball", "tools", "players")
OUTPUT = os.path.join(HERE, "..", "..", "engine", "bse", "body", "clothes")
sys.path.insert(0, PLAYERS)

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import body
import build_players as build
import rig as rigging
from shapes import smoothstep, unit, vec

began = time.time()


def say(*words):
    print("%5.0f s " % (time.time() - began), *words)


def smoothed_figure():
    """The body, without the parts of the base model that no cloth should follow."""
    figure = body.Figure()
    p = figure.points
    hip = figure.bones["thigh_L"][1][2]
    edges = body.edges_of(figure.polygons)
    near = np.exp(-((np.abs(p[:, 0]) / 0.060) ** 4 + ((p[:, 2] - hip + 0.035) / 0.115) ** 4))
    eased = body.eased(p, edges, 160, 0.5, near > 0.04)
    figure.points = p * (1 - near)[:, None] + eased * near[:, None]
    # An athlete's legs: full thighs in front and behind, a strong seat and calves.
    normals = body.normals_of(figure.points, figure.polygons)
    q, ankle = figure.points, figure.bones["shin_L"][2]
    down = (hip - q[:, 2]) / (hip - ankle[2])
    ahead = np.clip((figure.bones["thigh_L"][1][1] - 0.005 - q[:, 1]) / 0.06, -1, 1)
    bump = lambda at, wide: np.exp(-(((down - at) / wide) ** 2))
    legs = figure.w[:, [i for i, n in enumerate(figure.names) if n.split("_")[0] in ("thigh", "shin", "pelvis")]].sum(axis=1)
    more = 0.016 * bump(0.27, 0.14) * np.maximum(ahead, 0) + 0.014 * bump(0.24, 0.13) * np.maximum(-ahead, 0) + 0.014 * bump(0.02, 0.09) * np.maximum(-ahead, 0)
    more += 0.007 * bump(0.20, 0.16) + 0.014 * bump(0.63, 0.085) * np.maximum(-ahead, 0) + 0.003 * bump(0.63, 0.1)
    figure.points = q + normals * (more * legs)[:, None]
    figure.normals = body.normals_of(figure.points, figure.polygons)
    figure.tree = BVHTree.FromPolygons([tuple(q) for q in figure.points], figure.polygons)
    return figure


def kept(make, *given):
    """A garment made before with the same instructions is taken from the workshop's shelf."""
    text = "".join(inspect.getsource(f) for f in (make, smoothed_figure, piece, loosened, drape, arm_place)) + repr(given)
    path = os.path.join(SHELF, "%s_%s.npz" % (make.__name__, hashlib.md5(text.encode()).hexdigest()[:12]))
    if not os.path.exists(path):
        points, tris, values = make(FIGURE[0], *given)
        np.savez(path, points=points, tris=tris, values=values)
    found = np.load(path)
    return found["points"], found["tris"], found["values"]


FIGURE = []
SHELF = ""


def piece(figure, keep, levels):
    """The part of the body's surface under a garment, finer than the body itself."""
    faces = [f for f in figure.polygons if keep[list(f)].all()]
    used = np.unique(np.concatenate([np.array(f) for f in faces]))
    number = np.full(len(keep), -1)
    number[used] = np.arange(len(used))
    return body.subdivided(figure.points[used], [tuple(int(number[i]) for i in f) for f in faces], levels)


def loosened(figure, points, faces, gap, rounds=6, ease=10):
    """Off the skin by gap and over its hollows, as cloth goes."""
    edges = body.edges_of(faces)
    inner = np.ones(len(points), dtype=bool)
    inner[np.unique(body.border(body.triangles(faces)))] = False
    for _ in range(rounds):
        points = body.eased(points, edges, ease, 0.5, inner)
        points = figure.outside(points, gap(points))
    return points


def drape(figure, points, faces, pin, slack, frames, stiff=1.0):
    """Lets the garment fall. pin is 1 where it is held; slack is how much too big it is cut."""
    scene = bpy.context.scene
    under = body.make_object("Under", figure.points, figure.polygons)
    under.modifiers.new("Solid", "COLLISION")
    under.collision.thickness_outer = 0.004
    under.collision.cloth_friction = 12
    obj = body.make_object("Cloth", points, faces)
    group = obj.vertex_groups.new(name="pin")
    for i in np.nonzero(pin > 0.01)[0]:
        group.add([int(i)], float(pin[i]), "REPLACE")
    cloth = obj.modifiers.new("Cloth", "CLOTH")
    s = cloth.settings
    s.quality, s.mass, s.air_damping = 7, 0.18, 2.0
    s.tension_stiffness = s.compression_stiffness = 18
    s.shear_stiffness, s.bending_stiffness = 6, stiff
    s.vertex_group_mass, s.pin_stiffness = "pin", 1.0
    s.shrink_min = -slack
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
    bpy.data.objects.remove(under)
    scene.frame_set(1)
    off = np.linalg.norm(found - points, axis=1)
    say("draped %d points, moved %.1f mm on average, %.1f at most" % (len(points), off.mean() * 1000, off.max() * 1000))
    return found


def arm_place(figure, points):
    """How far along the arm each point is (0 shoulder, 0.5 elbow) and how much of it is arm at all."""
    side = points * vec(1, 1, 1)
    side[:, 0] = np.abs(side[:, 0])
    a, b = figure.bones["upper_arm_L"][1], figure.bones["forearm_L"][1]
    return (side - a) @ (b - a) / ((b - a) @ (b - a)) * 0.5


WAIST = 0.055


def neck_line(shoulder, q):
    """How high a collar goes at each point."""
    return shoulder[2] + 0.068 + 0.45 * np.clip(q[:, 1], -0.06, 0.08)


def crew(figure):
    """What shows of the undershirt inside the collar."""
    p = figure.points
    shoulder = figure.bones["upper_arm_L"][1]
    points, faces = piece(figure, (np.abs(p[:, 0]) < 0.16) & (p[:, 2] > shoulder[2] - 0.12) & (p[:, 2] < shoulder[2] + 0.19), 2)
    points = loosened(figure, points, faces, lambda q: 0.0022, 3, 4)
    tris = body.triangles(faces)
    points, tris = body.clip(points, tris, neck_line(shoulder, points) + 0.013 - points[:, 2])
    points, tris = body.clip(points, tris, points[:, 2] - neck_line(shoulder, points) + 0.012 + 0.030 * smoothstep(0.032, 0.022, np.abs(points[:, 0])) * (points[:, 1] < 0.02))
    ends = points[np.unique(body.border(tris))]
    ends = ends[ends[:, 2] > neck_line(shoulder, ends) - 0.02]
    values = np.column_stack([body.around(points), points[:, 2], points[:, 1], body.nearest_line(points, ends)])
    return body.hemmed(points, tris, body.normals_of(points, tris), 0.004, values)


def shirt(figure, sleeve=0.40, collar=0.040):
    """A button shirt with half sleeves, tucked in. Values: round the body, height, depth, along the arm, distance to the neck, distance to the hem of the sleeve."""
    p = figure.points
    shoulder = figure.bones["upper_arm_L"][1]
    waist = figure.bones["pelvis"][1][2] + WAIST
    column = figure.names.index
    far = arm_place(figure, p)
    fore = figure.w[:, [column(n + s) for n in ("hand", "twist") for s in ("_L", "_R")]].sum(axis=1) > 0.02
    keep = (p[:, 2] > waist - 0.17) & (p[:, 2] < shoulder[2] + 0.125) & ~fore
    # Hands and thighs hang next to the hips.
    keep &= (np.abs(p[:, 0]) < 0.215) | (far < sleeve + 0.13) & (figure.w[:, [column("upper_arm_L"), column("upper_arm_R"), column("forearm_L"), column("forearm_R")]].sum(axis=1) > 0.02) | (p[:, 2] > shoulder[2] - 0.08)
    points, faces = piece(figure, keep, 2)
    low = lambda q: smoothstep(shoulder[2] - 0.08, waist + 0.12, q[:, 2])

    def gap(q):
        arm = smoothstep(0.04, 0.24, arm_place(figure, q)) * (np.abs(q[:, 0]) > 0.19)
        return 0.007 + 0.015 * low(q) * (1 - arm) + 0.013 * arm - 0.004 * smoothstep(shoulder[2] + 0.02, shoulder[2] + 0.07, q[:, 2])

    points = loosened(figure, points, faces, gap)
    flat = points.copy()
    top = smoothstep(shoulder[2] + 0.030, shoulder[2] + 0.055, points[:, 2]) * (np.abs(points[:, 0]) < 0.13)
    tuck = smoothstep(waist + 0.010, waist - 0.015, points[:, 2]) * (arm_place(figure, points) < 2)
    tuck = np.where(np.abs(points[:, 0]) < 0.215, tuck, 0)
    pulled = figure.outside(points - body.normals_of(points, faces) * 0.040, 0.003)
    points = points * (1 - tuck)[:, None] + pulled * tuck[:, None]
    points = drape(figure, points, faces, np.maximum(top, tuck), 0.034, 34, 1.2)
    points = figure.outside(points, 0.0035)
    # The strip with the buttons is double cloth.
    normals = body.normals_of(points, faces)
    strip = smoothstep(0.021, 0.016, np.abs(points[:, 0] - 0.004)) * (points[:, 1] < 0.0)
    points = points + normals * (0.0016 * strip)[:, None]
    tris = body.triangles(faces)
    along = arm_place(figure, flat)
    on_arm = np.abs(flat[:, 0]) > 0.215
    # The neck opening: it leans forward round the neck and opens a little above the first button.
    outward = neck_line(shoulder, points) - 0.026 * np.clip(1 - np.abs(points[:, 0]) / 0.026, 0, 1) * (points[:, 1] < 0.02) - points[:, 2]
    outward = np.maximum(outward, (np.abs(points[:, 0]) - 0.092) * 1.5)
    points, tris, flat, along, on_arm = body.clip(points, tris, outward, flat, along, on_arm.astype(float))
    points, tris, flat, along, on_arm = body.clip(points, tris, np.where(on_arm[:, 0] > 0.5, sleeve - along[:, 0], 0.1), flat, along, on_arm)
    points, tris, flat, along, on_arm = body.clip(points, tris, np.where(on_arm[:, 0] > 0.5, 0.1, points[:, 2] - (waist - 0.032)), flat, along, on_arm)
    ends = points[np.unique(body.border(tris))]
    neck = ends[(np.abs(ends[:, 0]) < 0.12) & (ends[:, 2] > shoulder[2] - 0.06)]
    hem = ends[(np.abs(ends[:, 0]) > 0.215)]
    say("neck edge", len(neck), "sleeve edge", len(hem))
    values = np.column_stack([body.around(flat), flat[:, 2], flat[:, 1], along[:, 0] * on_arm[:, 0], body.nearest_line(points, neck), body.nearest_line(points, hem)])
    return body.hemmed(points, tris, body.normals_of(points, tris), 0.006, values)


def trousers(figure, end=0.0, snug=1.0):
    """One pair of trousers from the waist to `end` above the ankle. Values: round the leg from the outer seam, height, depth, x, distance to the hem, distance to the waist."""
    p = figure.points
    hip, knee, ankle = figure.bones["thigh_L"][1], figure.bones["thigh_L"][2], figure.bones["shin_L"][2]
    waist = figure.bones["pelvis"][1][2] + WAIST
    column = figure.names.index
    arms = figure.w[:, [i for i, n in enumerate(figure.names) if n.split("_")[0] in ("upper", "forearm", "twist", "hand") + body.FINGERS]].sum(axis=1) > 0.02
    keep = (p[:, 2] < waist + 0.10) & (p[:, 2] > ankle[2] - 0.030) & ~arms
    keep &= (p[:, 2] > ankle[2] + 0.05) | (np.abs(p[:, 1] - ankle[1]) < 0.065)
    points, faces = piece(figure, keep, 2)
    long = waist - ankle[2]

    def gap(q):
        down = (waist - q[:, 2]) / long
        g = np.interp(down, [0.0, 0.05, 0.16, 0.30, 0.48, 0.62, 0.80, 1.0], [0.006, 0.007, 0.008, 0.009, 0.011, 0.012, 0.013, 0.012]) * snug
        # Between the legs there is no room for more.
        inside = smoothstep(0.045, 0.012, np.abs(q[:, 0])) * smoothstep(hip[2] + 0.02, hip[2] - 0.06, q[:, 2])
        return g * (1 - 0.75 * inside)

    points = loosened(figure, points, faces, gap, 6, 14)
    leg = points[:, 2] < hip[2] - 0.085
    flat = points.copy()
    pin = smoothstep(waist - 0.045, waist - 0.012, points[:, 2])
    # Stretchy cloth: smooth on the thigh, with its folds behind the knee and where it stands on the shoe.
    pin = np.maximum(pin, 0.97 * smoothstep(ankle[2] + end + 0.055, ankle[2] + end + 0.015, points[:, 2]))
    points = drape(figure, points, faces, pin, 0.018, 34, 3.0)
    points = figure.outside(points, 0.0045)
    # Legs don't cross.
    sign = np.sign(flat[:, 0])
    points[leg, 0] = np.where(points[leg, 0] * sign[leg] < 0.002, 0.002 * sign[leg], points[leg, 0])
    tris = body.triangles(faces)
    points, tris, flat = body.clip(points, tris, waist + 0.006 - points[:, 2], flat)
    points, tris, flat = body.clip(points, tris, points[:, 2] - (ankle[2] + end), flat)
    side = flat * vec(1, 1, 1)
    side[:, 0] = np.abs(side[:, 0])
    axis = [hip, knee, ankle]
    middle_x = np.interp(-side[:, 2], [-axis[0][2], -axis[1][2], -axis[2][2]], [a[0] for a in axis])
    middle_y = np.interp(-side[:, 2], [-axis[0][2], -axis[1][2], -axis[2][2]], [a[1] for a in axis])
    turn = np.arctan2(-(side[:, 1] - middle_y), side[:, 0] - middle_x) * 0.095
    ends = points[np.unique(body.border(tris))]
    low = ends[ends[:, 2] < waist - 0.2]
    values = np.column_stack([turn, flat[:, 2], flat[:, 1], points[:, 0], body.nearest_line(points, low), np.maximum(waist + 0.006 - points[:, 2], 0)])
    return body.hemmed(points, tris, body.normals_of(points, tris), 0.005, values)


def with_pads(figure):
    """The body with shoulder pads, and pads on thighs and knees: what a football uniform really lies on."""
    padded = body.Figure()
    p, normals = figure.points, figure.normals
    shoulder, hip = figure.bones["upper_arm_L"][1], figure.bones["thigh_L"][1]
    knee = figure.bones["thigh_L"][2]
    names = figure.names
    arms = figure.w[:, [i for i, n in enumerate(names) if n.split("_")[0] in ("forearm", "twist", "hand") + body.FINGERS]].sum(axis=1)
    x, z = np.abs(p[:, 0]), p[:, 2]
    along = arm_place(figure, p)
    # The plates over chest and back end under the breastbone. On top they leave the neck free.
    plate = smoothstep(shoulder[2] - 0.215, shoulder[2] - 0.135, z) * smoothstep(0.070, 0.105, x + 0.6 * np.maximum(shoulder[2] + 0.045 - z, 0)) * (x < shoulder[0] + 0.03)
    # The caps over the shoulders stand off furthest and end with an edge over the arm.
    cap = smoothstep(shoulder[0] - 0.075, shoulder[0] - 0.015, x) * smoothstep(0.215, 0.150, along) * smoothstep(shoulder[2] - 0.115, shoulder[2] - 0.045, z)
    on_top = smoothstep(0.1, 0.9, normals[:, 2])
    more = np.maximum(plate * (0.024 + 0.014 * on_top), cap * (0.036 + 0.010 * on_top)) * (1 - arms)
    # Thigh pads lie in front, a little outside; knee pads on the kneecap.
    ahead = smoothstep(0.15, 0.75, -normals[:, 1])
    down = (hip[2] - z) / (hip[2] - knee[2])
    legs = figure.w[:, [i for i, n in enumerate(names) if n.split("_")[0] in ("thigh", "shin")]].sum(axis=1)
    thigh = np.exp(-(((down - 0.53) / 0.23) ** 6)) * np.exp(-(((x - hip[0] - 0.022) / 0.056) ** 6))
    cap_of_knee = np.exp(-(((z - knee[2] - 0.012) / 0.060) ** 6)) * np.exp(-(((x - knee[0]) / 0.045) ** 6))
    more += (0.013 * thigh + 0.012 * cap_of_knee) * ahead * legs
    edges = body.edges_of(figure.polygons)
    padded.points = p + normals * body.eased(np.repeat(more[:, None], 3, axis=1), edges, 3, 0.5, np.ones(len(p), dtype=bool))
    padded.normals = body.normals_of(padded.points, padded.polygons)
    padded.tree = BVHTree.FromPolygons([tuple(q) for q in padded.points], padded.polygons)
    return padded


def jersey(figure, sleeve=0.31):
    """A tight shirt over shoulder pads. The same values as a shirt."""
    under = with_pads(figure)
    p = figure.points
    shoulder = figure.bones["upper_arm_L"][1]
    waist = figure.bones["pelvis"][1][2] + WAIST
    column = figure.names.index
    far = arm_place(figure, p)
    fore = figure.w[:, [column(n + s) for n in ("hand", "twist") for s in ("_L", "_R")]].sum(axis=1) > 0.02
    keep = (p[:, 2] > waist - 0.17) & (p[:, 2] < shoulder[2] + 0.125) & ~fore
    keep &= (np.abs(p[:, 0]) < 0.215) | (far < sleeve + 0.13) & (figure.w[:, [column("upper_arm_L"), column("upper_arm_R"), column("forearm_L"), column("forearm_R")]].sum(axis=1) > 0.02) | (p[:, 2] > shoulder[2] - 0.08)
    at, faces = piece(figure, keep, 2)
    points, _ = piece(under, keep, 2)
    points = loosened(under, points, faces, lambda q: 0.0045 + 0.007 * smoothstep(shoulder[2] - 0.10, waist + 0.10, q[:, 2]) * (np.abs(q[:, 0]) < 0.21), 5, 8)
    flat = at + 0.0
    top = smoothstep(shoulder[2] + 0.035, shoulder[2] + 0.060, at[:, 2]) * (np.abs(at[:, 0]) < 0.12)
    tuck = smoothstep(waist + 0.010, waist - 0.015, at[:, 2]) * np.where(np.abs(at[:, 0]) < 0.215, 1, 0)
    pulled = under.outside(points - body.normals_of(points, faces) * 0.040, 0.003)
    points = points * (1 - tuck)[:, None] + pulled * tuck[:, None]
    # The sleeve is elastic: it holds on to the arm.
    along = arm_place(figure, flat)
    on_arm = np.abs(flat[:, 0]) > 0.215
    cuff = smoothstep(sleeve - 0.030, sleeve - 0.008, along) * on_arm
    points = drape(under, points, faces, np.maximum(np.maximum(top, tuck), 0.97 * cuff), 0.012, 34, 1.6)
    points = under.outside(points, 0.0035)
    tris = body.triangles(faces)
    outward = neck_line(shoulder, points) - points[:, 2] - 0.010
    # On top of the pads the opening is round and close to the neck.
    middle = figure.bones["neck"][1]
    outward = np.maximum(outward, (np.hypot(points[:, 0] / 0.074, (points[:, 1] - middle[1] + 0.012) / 0.100) - 1) * 0.074)
    points, tris, flat, along, on_arm = body.clip(points, tris, outward, flat, along, on_arm.astype(float))
    points, tris, flat, along, on_arm = body.clip(points, tris, np.where(on_arm[:, 0] > 0.5, sleeve - along[:, 0], 0.1), flat, along, on_arm)
    points, tris, flat, along, on_arm = body.clip(points, tris, np.where(on_arm[:, 0] > 0.5, 0.1, points[:, 2] - (waist - 0.032)), flat, along, on_arm)
    ends = points[np.unique(body.border(tris))]
    neck = ends[(np.abs(ends[:, 0]) < 0.13) & (ends[:, 2] > shoulder[2] - 0.06)]
    hem = ends[(np.abs(ends[:, 0]) > 0.215)]
    say("neck edge", len(neck), "sleeve edge", len(hem))
    values = np.column_stack([body.around(flat), flat[:, 2], flat[:, 1], along[:, 0] * on_arm[:, 0], body.nearest_line(points, neck), body.nearest_line(points, hem)])
    return body.hemmed(points, tris, body.normals_of(points, tris), 0.006, values)


def padded_trousers(figure, end=0.355):
    """Tight trousers that end under the knee, over thigh and knee pads."""
    return trousers(with_pads(figure), end, 0.42)


def belt(figure, pants):
    """A strip round the top of the trousers. Values: round the body from the buckle, height on it from 0 to 1."""
    points, tris, values = pants
    waist = figure.bones["pelvis"][1][2] + WAIST
    tree = BVHTree.FromPolygons([tuple(q) for q in points], [tuple(int(i) for i in t) for t in tris])
    around, high = 96, 5
    made, faces, given = [], [], []
    length = 0.0
    before = None
    for i in range(around + 1):
        a = i / around * math.tau
        way = Vector((math.sin(a), -math.cos(a), 0))
        middle = Vector((0, 0.035, waist - 0.020))
        # As far out as the cloth is anywhere under it.
        far = 0.0
        for down in (-0.012, 0.0, 0.010, 0.020):
            for side in (-0.05, 0.0, 0.05):
                near = Vector((math.sin(a + side), -math.cos(a + side), 0))
                start = middle - Vector((0, 0, down))
                hit = tree.ray_cast(start + near * 0.5, -near, 0.5)
                far = max(far, (hit[0] - start).length if hit[0] is not None else 0.0)
        far = far or 0.15
        spot = middle + way * far
        if before is not None:
            length += (spot - before).length
        before = spot
        for k in range(high):
            t = k / (high - 1)
            out = 0.0062 if 0 < k < high - 1 else -0.002
            z = waist - 0.040 + 0.038 * (0.02 + 0.96 * [0, 0.02, 0.5, 0.98, 1][k])
            made.append(np.array(middle + way * (far + out)) * vec(1, 1, 0) + vec(0, 0, z))
            given.append([length, t])
        if i:
            for k in range(high - 1):
                b = i * high + k
                faces.append((b - high, b, b + 1, b - high + 1))
    given = np.array(given)
    given[:, 0] = np.where(given[:, 0] > length / 2, given[:, 0] - length, given[:, 0])
    return np.array(made), body.triangles(faces), given


def long_sock(figure, place, low, high, gap=0.0028):
    return [body.cover(figure, place, low, high, gap, sign, 0.0) for sign in (1, -1)]


def bare(figure, garments, margins):
    """The skin that still shows under these garments."""
    covered = np.zeros(len(figure.points), dtype=bool)
    for (points, tris, edge), margin in zip(garments, margins):
        tree = BVHTree.FromPolygons([tuple(q) for q in points], [tuple(int(i) for i in t) for t in tris])
        for i, (q, n) in enumerate(zip(figure.points, figure.normals)):
            if covered[i]:
                continue
            hit = tree.ray_cast(Vector(q) - Vector(n) * 0.002, Vector(n), 0.10)
            near = tree.find_nearest(Vector(q), 0.10)
            if near[0] is not None and edge[tris[near[2]]].min() > margin and (hit[0] is not None or near[3] < 0.012):
                covered[i] = True
    return covered


def export(name, rig):
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    wanted = [rig] + [o for o in bpy.data.objects if o.parent == rig]
    for obj in list(bpy.data.objects):
        if obj not in wanted:
            bpy.data.objects.remove(obj)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUTPUT, name + ".glb"), export_format="GLB", export_vertex_color="ACTIVE", export_yup=True, export_animations=False, export_def_bones=False)


def ball(pictures):
    """Baseball: shirt, long trousers, short trousers with high socks, belt, and the skin between them."""
    dressed(pictures, "ball", shirt, [("pants_long", (trousers, 0.004)), ("pants_short", (trousers, 0.235, 0.85))], 0.60, 0.0)


def dressed(pictures, outfit, above, below, sock, stiff):
    """An outfit: what goes above and below, where the socks begin, and how much the shoulders of the shirt stay with the chest."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    figure = smoothed_figure()
    FIGURE[:] = [figure]
    say("body")
    rig = rigging.make_armature(figure)
    names = figure.names
    top = kept(above)
    say("shirt")
    inner = kept(crew)
    legs = [(title, kept(*made)) for title, made in below]
    long = legs[0][1]
    say("trousers")
    strap = belt(figure, long)
    detail = build.skin_detail(figure)
    place = 1.0 - 0.0 + 0 * detail["uv"][:, 1] + detail["uv"][:, 1] - 1.0
    socks = long_sock(figure, place, sock, 0.955)
    naked = (figure.points, figure.polygons)
    zero = np.zeros

    def put(title, part, uv, uv2, extra, without, times, others):
        points, tris, _ = part
        normals = body.normals_of(points, tris)
        shade = build.bake_shading(points, normals, build.tree_of([naked, part[:2]] + [o[:2] for o in others]))
        weights = build.cloth_weights(figure, points, tris, without, times)
        if title == "shirt" and stiff:
            # Hard pads go with the chest and collar bone, not with the arm that moves under them.
            on = smoothstep(stiff, stiff - 0.10, part[2][:, 3])
            for side in ("_L", "_R"):
                arm = weights[:, names.index("upper_arm" + side)].copy()
                weights[:, names.index("upper_arm" + side)] = arm * (1 - 0.62 * on)
                weights[:, names.index("clavicle" + side)] += arm * 0.62 * on
        if title.startswith("pants"):
            # The top is held by the belt, however far he bends.
            held = smoothstep(0.15, 0.05, part[2][:, 5])[:, None]
            weights = weights * (1 - held)
            weights[:, names.index("pelvis")] += held[:, 0]
        made = build.add(title, points, tris, uv, uv2, np.column_stack([shade] + extra), names, weights, rig)
        if len(tris) > 20000:
            # The folds need few points; the edges keep theirs.
            fewer = made.modifiers.new("Fewer", "DECIMATE")
            fewer.ratio = 0.6
            bpy.context.view_layer.objects.active = made
            bpy.ops.object.modifier_move_to_index(modifier="Fewer", index=0)
            bpy.ops.object.modifier_apply(modifier="Fewer")
        say(title)

    forearms = [("%s%s" % (a, s), "upper_arm" + s) for s in ("_L", "_R") for a in ("forearm", "twist")]
    v = top[2]
    put("shirt", top, v[:, [0, 1]], v[:, [2, 3]], [v[:, 4] * 10, v[:, 5] * 10, np.ones(len(v))], forearms + [("thigh_L", "pelvis"), ("thigh_R", "pelvis"), ("head", "chest")], 8, [long])
    v = inner[2]
    put("crew", inner, v[:, [0, 1]], v[:, [2, 2]], [v[:, 3] * 10, np.ones(len(v))], [("head", "neck")], 4, [])
    for title, part in legs:
        v = part[2]
        put(title, part, v[:, [0, 1]], v[:, [2, 3]], [v[:, 4] * 10, v[:, 5] * 10, np.ones(len(v))], [("spine", "pelvis")] + [(n + s, "shin" + s) for s in ("_L", "_R") for n in ("foot", "toe")], 10, [top])
    v = strap[1:]
    weights = zero((len(strap[0]), len(names)))
    weights[:, names.index("pelvis")] = 1
    build.add("belt", strap[0], strap[1], strap[2], zero((len(strap[0]), 2)), np.ones((len(strap[0]), 3)), names, weights, rig)
    for side, part in zip("LR", socks):
        v = part[2]
        put("stirrup_" + side, part, v[:, [0, 1]], v[:, [2, 3]], [np.ones(len(v))] * 2, [], 1, [])

    # Only what shows of the skin: below the sleeves and the neck. The head is a model of its own.
    gone = bare(figure, [(top[0], top[1], np.minimum(top[2][:, 4], top[2][:, 5]))], [0.030])
    gone |= (figure.points[:, 2] < 1.22) & (figure.w[:, [i for i, n in enumerate(names) if n.split("_")[0] in ("pelvis", "spine", "chest", "thigh", "shin", "foot", "toe")]].sum(axis=1) > 0.6)
    head = np.array([figure.head_face(i) for i in range(len(figure.polygons))])
    polygons = [f for f, h in zip(figure.polygons, head) if not h and not gone[list(f)].all()]
    points = figure.points - figure.normals * figure.seam(False)[:, None]
    used = np.unique(np.concatenate([np.array(f) for f in polygons]))
    number = np.full(len(points), -1)
    number[used] = np.arange(len(used))
    polygons = [tuple(int(number[i]) for i in f) for f in polygons]
    shade = build.bake_shading(points[used], figure.normals[used], build.tree_of([naked, top[:2], long[:2]]))
    build.add("skin", points[used], polygons, detail["uv"][used], detail["uv2"][used], np.column_stack([shade, detail["color"][used]]), names, figure.w[used], rig)
    say("skin")
    if pictures:
        for obj in bpy.data.objects:
            if len(legs) > 1 and obj.name.startswith(("pants_short", "stirrup")):
                obj.hide_render = True
        build.COLORS["pants"] = (0.8, 0.8, 0.78)
        build.views(pictures, outfit, [("front", 0), ("quarter", 38), ("side", 90), ("back", 180)])
    export(outfit, rig)


def pads(pictures):
    """Football: a shirt over shoulder pads, short padded trousers, belt, long socks, and the skin between them."""
    dressed(pictures, "pads", jersey, [("pants_short", (padded_trousers,))], 0.50, 0.24)


GARMENTS = {"shirt": (shirt,), "long": (trousers, 0.004), "crew": (crew,), "short": (trousers, 0.235, 0.85), "jersey": (jersey,), "padded": (padded_trousers,)}

if __name__ == "__main__":
    folder, *wanted = sys.argv[sys.argv.index("--") + 1:]
    SHELF = os.path.join(folder, "shelf")
    os.makedirs(SHELF, exist_ok=True)
    # "garment:shirt" only makes that one for the shelf, so that several can be made at the same time.
    only = [w for w in wanted if ":" in w]
    sys.stdout = sys.stderr = open(os.path.join(folder, "clothes_log%s.txt" % (only[0].replace(":", "_") if only else "")), "w", buffering=1)
    try:
        os.makedirs(OUTPUT, exist_ok=True)
        for name in only:
            FIGURE[:] = [smoothed_figure()]
            make, *given = GARMENTS[name.split(":")[1]]
            kept(make, *given)
        for outfit in [] if only else wanted or ["ball"]:
            {"ball": ball, "pads": pads}[outfit](folder)
        print("DONE")
    except BaseException:
        traceback.print_exc()
        print("FAILED")
