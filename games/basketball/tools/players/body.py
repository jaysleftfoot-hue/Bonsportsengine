"""The basketball player: a bare body from the MakeHuman base model (CC0), and the jersey, shorts, socks and shoes on it.

Axes are Blender's: +x is the player's left, -y is forward and +z is up, in metres. Every point of the base model keeps its
number all the way, so the head (build_heads.py) and the body fit together exactly.
"""
import math

import bpy
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

import heads
import muscle
from shapes import blob, fuse, loft, merge, mirror, ring, smoothstep, tube, unit, vec

HEAD_SIZE = 1.04
# How high the sole of a bare foot is: what the shoe has under it.
SOLE = 0.026
# How much of the missing height the back gets. The legs get the rest.
BACK_LONGER = 1.035
ARMS_LONGER = 1.13
HANDS_LONGER = 1.06
ELBOW_IN = 0.011
FINGERS = ("thumb", "index", "middle", "ring", "pinky")
# Heights on the finished figure, filled in by Figure.
FLIP = np.array([-1.0, 1.0, 1.0])


def proportioned(points):
    """Moves points from the space heads.py works in to the finished figure. Everything above the shoulders is only this."""
    p = np.array(points, dtype=float)
    return np.stack([p[..., 0] * HEAD_SIZE, 0.010 + (p[..., 1] - 0.010) * HEAD_SIZE, 1.694 + (p[..., 2] - 1.64) * HEAD_SIZE], axis=-1)


def make_object(name, points, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in points], [], [tuple(int(i) for i in f) for f in faces])
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def subdivided(points, faces, levels=1, extra=None):
    """The smooth surface through a mesh. The original points come first and keep their order. extra is a value for every point."""
    obj = make_object("temp", points, faces)
    obj.modifiers.new("Smooth", "SUBSURF").levels = levels
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    found = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", found)
    result = found.reshape(-1, 3).astype(float), [tuple(f.vertices) for f in mesh.polygons]
    bpy.data.objects.remove(obj)
    return result


def normals_of(points, faces):
    mesh = bpy.data.meshes.new("temp")
    mesh.from_pydata([tuple(p) for p in points], [], [tuple(int(i) for i in f) for f in faces])
    found = np.empty(len(points) * 3, dtype=np.float32)
    mesh.vertex_normals.foreach_get("vector", found)
    bpy.data.meshes.remove(mesh)
    return found.reshape(-1, 3).astype(float)


def triangles(faces):
    return np.array([(f[0], f[i], f[i + 1]) for f in faces for i in range(1, len(f) - 1)], dtype=int)


def edges_of(faces):
    e = np.array([(f[i], f[(i + 1) % len(f)]) for f in faces for i in range(len(f))])
    return np.unique(np.sort(e, axis=1), axis=0)


def eased(values, edges, times, share=0.5, where=None):
    """Values evened out between neighbours."""
    values = np.array(values, dtype=float)
    count = np.zeros(len(values))
    for a, b in ((0, 1), (1, 0)):
        np.add.at(count, edges[:, a], 1)
    shape = (-1,) + (1,) * (values.ndim - 1)
    for _ in range(times):
        total = np.zeros_like(values)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(total, edges[:, a], values[edges[:, b]])
        new = values * (1 - share) + share * total / np.maximum(count, 1).reshape(shape)
        values = new if where is None else np.where(where.reshape(shape), new, values)
    return values


def clip(points, tris, field, *extras):
    """Keeps the part of a mesh where field > 0, cutting triangles exactly along the line. extras are values for every point."""
    points, field = np.asarray(points), np.asarray(field, dtype=float).copy()
    field[np.abs(field) < 1e-6] = 1e-6
    columns = [np.asarray(points, dtype=float)] + [np.asarray(e, dtype=float).reshape(len(points), -1) for e in extras]
    sizes = np.cumsum([c.shape[1] for c in columns])
    rows = np.column_stack(columns)
    made, cache, out = list(rows), {}, []

    def between(a, b):
        key = (min(a, b), max(a, b))
        if key not in cache:
            t = field[a] / (field[a] - field[b])
            cache[key] = len(made)
            made.append(rows[a] * (1 - t) + rows[b] * t)
        return cache[key]

    for t in tris:
        inside = [field[i] > 0 for i in t]
        if all(inside):
            out.append(tuple(int(i) for i in t))
        elif any(inside):
            loop = []
            for k in range(3):
                a, b = int(t[k]), int(t[(k + 1) % 3])
                if field[a] > 0:
                    loop.append(a)
                if (field[a] > 0) != (field[b] > 0):
                    loop.append(between(a, b))
            out += [(loop[0], loop[i], loop[i + 1]) for i in range(1, len(loop) - 1)]
    return tidy(np.array(made), out, sizes)


def tidy(rows, tris, sizes):
    """Drops unused points and slivers, and splits the columns up again."""
    rows = np.array(rows)
    # Melt together points that a cut left on top of each other.
    keys, back = np.unique(np.round(rows[:, :3], 5), axis=0, return_inverse=True)
    first = np.full(len(keys), -1)
    for i, k in enumerate(back.ravel()):
        if first[k] < 0:
            first[k] = i
    tris = first[back.ravel()][np.array(tris, dtype=int)]
    tris = tris[(tris[:, 0] != tris[:, 1]) & (tris[:, 1] != tris[:, 2]) & (tris[:, 2] != tris[:, 0])]
    used = np.unique(tris)
    number = np.full(len(rows), -1)
    number[used] = np.arange(len(used))
    parts = np.split(rows[used], sizes[:-1], axis=1)
    return [parts[0], number[tris]] + parts[1:]


def border(tris):
    """The edges that only one triangle has, in its direction."""
    e = np.vstack([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    seen = {}
    for a, b in e:
        seen[(min(a, b), max(a, b))] = None if (min(a, b), max(a, b)) in seen else (int(a), int(b))
    return np.array([x for x in seen.values() if x is not None], dtype=int).reshape(-1, 2)


def hemmed(points, tris, normals, depth, *extras):
    """Turns the edge of cloth inwards, so that it has a thickness where it ends."""
    line = border(tris)
    ends = np.unique(line)
    number = {int(i): len(points) + n for n, i in enumerate(ends)}
    # In, and a little back under the cloth.
    inner = points[ends] - normals[ends] * depth
    points = np.vstack([points, inner])
    more = [(a, b, number[b]) for b, a in line] + [(a, number[b], number[a]) for b, a in line]
    more = [(int(a), int(b), int(c)) for a, b, c in more]
    return [points, np.vstack([tris, np.array(more, dtype=int)])] + [np.vstack([e, e[ends]]) for e in extras]


class Figure:
    """The body with its joints, in its final proportions, and how every point follows the bones."""

    def __init__(self):
        points, self.places, faces = heads.read_obj(heads.BASE)
        self.base = (points, self.places, faces)
        shaped = heads.shape(heads.MIDDLE, points)
        self.first = heads.place(shaped, shaped)
        self.faces = [f for name, f, _ in faces if name == "body"]
        self.spots = [s for name, _, s in faces if name == "body"]
        joints = {}
        for name, f, _ in faces:
            if name.startswith("joint-"):
                joints.setdefault(name[6:], set()).update(f)
        spread = proportioned(self.first)
        self.joints = {name: spread[sorted(ids)].mean(axis=0) for name, ids in joints.items()}
        for name in list(self.joints):
            if name.startswith("l-"):
                self.joints["r-" + name[2:]] = self.joints[name] * FLIP
        used = np.unique(np.concatenate([np.array(f) for f in self.faces]))
        number = np.full(len(points), -1)
        number[used] = np.arange(len(used))
        polygons = [tuple(int(number[i]) for i in f) for f in self.faces]
        # On the smooth surface through the points.
        smooth = subdivided(self.first[used], polygons)[0][:len(used)]
        rounded = spread.copy()
        rounded[used] = proportioned(smooth)
        self.used, self.polygons = used, polygons
        self.bones = self._bones()
        weights = self._weights(rounded[used], polygons)
        self.names = list(self.bones)
        self._stretch(rounded, used, weights)
        self.weights = np.zeros((len(points), len(self.names)))
        self.weights[used] = weights
        self.final = rounded
        self.points = rounded[used]
        self.w = weights
        # No navel, or the jersey would have a hole there.
        near = np.exp(-((np.abs(self.points[:, 0]) / 0.045) ** 4 + ((self.points[:, 2] - 1.215) / 0.06) ** 4)) * (self.points[:, 1] < 0)
        smooth = eased(self.points, edges_of(polygons), 60, 0.5, near > 0.05)
        self.points = self.points * (1 - near)[:, None] + smooth * near[:, None]
        self.final[used] = self.points
        # As the base model has him, for the finer skin.
        self.plain = self.points
        muscle.athletic(self, normals_of, edges_of)
        self.sculpted = self.points.copy()
        self.normals = normals_of(self.points, polygons)
        self.tris = triangles(polygons)
        self.tree = BVHTree.FromPolygons([tuple(p) for p in self.points], polygons)

    def fine(self, above=9.0):
        """This body with the finer skin on its arms and legs. Nothing higher up than `above` gets finer."""
        kinds = ("upper_arm", "forearm", "twist", "thigh", "shin", "clavicle")
        held = self.w[:, [i for i, n in enumerate(self.names) if n[:-2] in kinds]].sum(axis=1)
        foot = self.bones["foot_L"][1][2]
        return muscle.Fine(self, (held > 0.35) & (self.points[:, 2] > foot + 0.06) & (self.points[:, 2] < above), normals_of, edges_of)

    def _bones(self):
        """name: [parent, start, end]"""
        j = self.joints
        middle = lambda a, b, t=0.5: j[a] * (1 - t) + j[b] * t
        root = vec(0, 0.030, 1.105)
        bones = {
            "pelvis": [None, root, vec(0, 0.030, 1.215)],
            "spine": ["pelvis", vec(0, 0.030, 1.215), vec(0, 0.030, 1.385)],
            "chest": ["spine", vec(0, 0.030, 1.385), vec(0, 0.034, 1.600)],
            "neck": ["chest", vec(0, 0.034, 1.625), vec(0, 0.012, 1.745)],
            "head": ["neck", vec(0, 0.012, 1.745), vec(0, 0.010, 1.945)],
        }
        for side, s in (("l-", "_L"), ("r-", "_R")):
            shoulder, elbow, wrist = j[side + "shoulder"], j[side + "elbow"], j[side + "hand"]
            # The hinge goes through the middle of the joint. It was so close to the tip of the elbow that a bent forearm lost its
            # thick end in the crook.
            line = unit(wrist - shoulder)
            back = (elbow - shoulder) - line * ((elbow - shoulder) @ line)
            elbow = elbow - unit(back) * ELBOW_IN
            bones["clavicle" + s] = ["chest", j[side + "clavicle"], shoulder]
            bones["upper_arm" + s] = ["clavicle" + s, shoulder, elbow]
            bones["forearm" + s] = ["upper_arm" + s, elbow, wrist]
            bones["twist" + s] = ["forearm" + s, elbow + (wrist - elbow) * 0.55, wrist]
            bones["hand" + s] = ["twist" + s, wrist, middle(side + "finger-3-1", side + "finger-2-1", 0.35)]
            for n, finger in enumerate(FINGERS, 1):
                for k in (1, 2, 3):
                    bones["%s_%d%s" % (finger, k, s)] = ["hand" + s if k == 1 else "%s_%d%s" % (finger, k - 1, s), j["%sfinger-%d-%d" % (side, n, k)], j["%sfinger-%d-%d" % (side, n, k + 1)]]
            hip, knee, ankle = j[side + "upper-leg"], j[side + "knee"], j[side + "ankle"]
            ball = j[side + "foot-1"]
            bones["thigh" + s] = ["pelvis", hip, knee]
            bones["shin" + s] = ["thigh" + s, knee, ankle]
            bones["foot" + s] = ["shin" + s, ankle, ball]
            bones["toe" + s] = ["foot" + s, ball, j[side + "foot-2"]]
        return bones

    def _weights(self, points, polygons):
        """Heat spreading from the bones through the body, as Blender does it."""
        data = bpy.data.armatures.new("temp")
        rig = bpy.data.objects.new("temp", data)
        bpy.context.scene.collection.objects.link(rig)
        obj = make_object("bare", points, polygons)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        for name, (_, start, end) in self.bones.items():
            if not name.startswith("twist"):
                bone = data.edit_bones.new(name)
                bone.head, bone.tail = Vector(start), Vector(end)
        bpy.ops.object.mode_set(mode="OBJECT")
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        rig.select_set(True)
        bpy.ops.object.parent_set(type="ARMATURE_AUTO")
        names = list(self.bones)
        found = np.zeros((len(points), len(names)))
        index = {g.index: names.index(g.name) for g in obj.vertex_groups}
        for v in obj.data.vertices:
            for g in v.groups:
                found[v.index, index[g.group]] = g.weight
        bpy.data.objects.remove(obj)
        bpy.data.objects.remove(rig)
        lost = found.sum(axis=1) < 1e-4
        print("  points no bone reached:", int(lost.sum()))
        found[lost, names.index("head")] = 1
        found /= found.sum(axis=1, keepdims=True)
        at = names.index
        # The head turns as one, jaw and all.
        share = smoothstep(1.665, 1.735, points[:, 2] + 0.9 * np.maximum(-points[:, 1] - 0.025, 0)) * (np.abs(points[:, 0]) < 0.11)
        found *= (1 - share)[:, None]
        found[:, at("head")] += share
        edges = edges_of(polygons)
        found = eased(found, edges, 2, 0.4)
        for s in ("_L", "_R"):
            # The skin of the forearm turns with the hand, more so towards the wrist.
            start, end = self.bones["forearm" + s][1], self.bones["forearm" + s][2]
            along = np.clip((points - start) @ (end - start) / ((end - start) @ (end - start)), 0, 1.2)
            turn = found[:, at("forearm" + s)] * smoothstep(0.30, 0.85, along)
            found[:, at("twist" + s)] += turn
            found[:, at("forearm" + s)] -= turn
        return four(found)

    def _stretch(self, points, used, weights):
        """Longer legs, arms and back. The head stays where it is and the feet reach the ground."""
        old = {name: (b[1].copy(), b[2].copy()) for name, b in self.bones.items()}
        low = points[used][:, 2].min()
        # The back grows down from the neck.
        neck = old["neck"][0]
        back = (neck[2] - old["pelvis"][0][2]) * (BACK_LONGER - 1)
        leg = old["thigh_L"][0][2] - old["shin_L"][1][2]
        legs = 1 + (low - back - SOLE) / leg
        print("  legs x%.3f, back x%.3f" % (legs, BACK_LONGER))
        size, start = {}, {}

        def along(d, longer, wider=1.0):
            d = unit(d)
            return np.eye(3) * wider + np.outer(d, d) * (longer - wider)

        for name, (parent, a, b) in self.bones.items():
            kind = name[:-2] if name[-2:] in ("_L", "_R") else name
            if kind in ("pelvis", "spine", "chest"):
                size[name] = np.diag([1, 1, BACK_LONGER])
            elif kind in ("thigh", "shin"):
                size[name] = along(old[name][1] - old[name][0], legs)
            elif kind in ("upper_arm", "forearm", "twist"):
                size[name] = along(old["upper_arm" + name[-2:]][1] - old["upper_arm" + name[-2:]][0] if kind == "upper_arm" else old["forearm" + name[-2:]][1] - old["forearm" + name[-2:]][0], ARMS_LONGER)
            elif kind == "hand" or kind[:-2] in FINGERS:
                size[name] = np.eye(3) * HANDS_LONGER
            else:
                size[name] = np.eye(3)
            if name in ("neck", "head"):
                start[name] = old[name][0]
            elif name == "pelvis":
                start[name] = neck + size[name] @ (old[name][0] - neck)
            elif kind in ("spine", "chest"):
                start[name] = neck + size[name] @ (old[name][0] - neck)
            else:
                start[name] = start[parent] + size[parent] @ (old[name][0] - old[parent][0])
        moved = np.zeros((len(used), 3))
        for i, name in enumerate(self.bones):
            moved += weights[:, i:i + 1] * ((points[used] - old[name][0]) @ size[name].T + start[name])
        # Exactly as the head was made, where only the head is.
        points[used] = moved
        for name, bone in self.bones.items():
            bone[1] = start[name]
            bone[2] = start[name] + size[name] @ (old[name][1] - old[name][0])

    def weights_near(self, points, without=()):
        """How cloth follows the bones: as the skin under it does."""
        found = np.zeros((len(points), len(self.names)))
        for i, p in enumerate(points):
            spot, _, face, _ = self.tree.find_nearest(Vector(p))
            corners = list(self.polygons[face])
            away = np.linalg.norm(self.points[corners] - np.array(spot), axis=1)
            share = 1 / np.maximum(away, 1e-5) ** 1.5
            found[i] = share @ self.w[corners] / share.sum()
        for name, to in without:
            found[:, self.names.index(to)] += found[:, self.names.index(name)]
            found[:, self.names.index(name)] = 0
        return found

    def outside(self, points, gap):
        """Moves points that are closer to the skin than gap out to it."""
        points = points.copy()
        gap = np.broadcast_to(gap, len(points))
        for i, p in enumerate(points):
            spot, normal, _, _ = self.tree.find_nearest(Vector(p))
            spot, normal = np.array(spot), np.array(normal)
            off = (p - spot) @ normal
            if off < gap[i]:
                points[i] = p + normal * (gap[i] - off)
        return points


def four(weights):
    """The graphics card takes at most four bones per point."""
    weights = np.maximum(weights, 0)
    weights = np.maximum(weights - np.sort(weights, axis=1)[:, -5][:, None], 0)
    return weights / np.maximum(weights.sum(axis=1, keepdims=True), 1e-9)


# --- Clothes ---

# Half the width and depth of the body, for measuring round it.
AROUND = (0.178, 0.122)


def _round_table():
    angles = np.linspace(0, math.pi, 400)
    x, y = AROUND[0] * np.sin(angles), AROUND[1] * np.cos(angles)
    length = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))])
    return angles, length


def around(points, middle_y=0.030):
    """How far each point is round the body from the middle of the front, or of the back for the back half. Left is above 0."""
    angles, length = _round_table()
    angle = np.arctan2(np.abs(points[:, 0]) / AROUND[0], -(points[:, 1] - middle_y) / AROUND[1])
    s = np.interp(angle, angles, length)
    s = np.where(s > length[-1] / 2, length[-1] - s, s)
    return s * np.sign(points[:, 0])


def fold(p, seed, *scale):
    return noise.noise(Vector((p[0] * scale[0] + seed, p[1] * scale[1] + seed * 0.37, p[2] * scale[2])))


def nearest_line(points, line_points):
    tree = KDTree(len(line_points))
    for i, p in enumerate(line_points):
        tree.insert(p, i)
    tree.balance()
    return np.array([tree.find(p)[2] for p in points])


def jersey(figure, neck_style):
    """A tank top, tucked into the shorts. Returns points, triangles, flat places and distances to its edges."""
    p, n = figure.points, figure.normals
    shoulder = figure.bones["upper_arm_L"][1]
    waist = figure.bones["pelvis"][1][2] + 0.055
    # A generous piece of the body: the arms and neck come off below.
    keep = (p[:, 2] > waist - 0.19) & (np.abs(p[:, 0]) < shoulder[0] + 0.07) & (p[:, 2] < shoulder[2] + 0.11)
    hand = figure.w[:, [figure.names.index("forearm_L"), figure.names.index("forearm_R")]].sum(axis=1) > 0.05
    keep &= ~hand
    # Nothing of the arm below the armhole.
    arms = figure.w[:, [figure.names.index("upper_arm_L"), figure.names.index("upper_arm_R")]].sum(axis=1)
    keep &= ~((arms > 0.5) & (p[:, 2] < shoulder[2] - 0.10))
    faces = [f for f in figure.polygons if keep[list(f)].all()]
    used = np.unique(np.concatenate([np.array(f) for f in faces]))
    number = np.full(len(p), -1)
    number[used] = np.arange(len(used))
    faces = [tuple(int(number[i]) for i in f) for f in faces]
    points, faces = subdivided(p[used], faces, 1)
    edges = edges_of(faces)
    inner = np.ones(len(points), dtype=bool)
    inner[np.unique(border(triangles(faces)))] = False
    # Cloth spans the hollows of the body and gets looser towards the waist.
    low = lambda q: smoothstep(shoulder[2] - 0.10, waist + 0.10, q[:, 2])
    side = np.abs(points[:, 0])
    gap = 0.0050 + 0.021 * low(points) + 0.005 * smoothstep(0.11, 0.19, side) * smoothstep(shoulder[2] + 0.02, shoulder[2] - 0.08, points[:, 2])
    for step in range(7):
        points = eased(points, edges, 5, 0.5, inner)
        points = figure.outside(points, gap)
    flat = points.copy()
    normals = normals_of(points, faces)
    # Long soft folds from the chest down, deeper lower on, and the cloth that gathers over the waistband.
    seed = 3.1 if neck_style == "round" else 8.4
    loose = low(points)
    blouse = np.exp(-((points[:, 2] - waist - 0.040) / 0.045) ** 2)
    push = np.array([fold(q, seed, 13, 13, 3.0) * 0.62 + fold(q, seed + 5, 27, 27, 7.0) * 0.38 for q in points])
    ripple = np.array([fold(q, seed + 9, 10, 10, 34) for q in points])
    points = points + normals * (push * (0.004 + 0.018 * loose) + blouse * (0.002 + 0.012 * ripple))[:, None]
    points = figure.outside(points, 0.0035)
    # Into the shorts.
    tuck = smoothstep(waist + 0.016, waist - 0.004, points[:, 2])
    pulled = figure.outside(points - normals * 0.045, 0.002)
    points = points * (1 - tuck)[:, None] + pulled * tuck[:, None]
    points = eased(points, edges, 1, 0.4, inner)

    tris = triangles(faces)
    x, y, z = np.abs(points[:, 0]), points[:, 1], points[:, 2]
    # The armholes: straight down the shoulder and curving out under the arm.
    bottom, tall = shoulder[2] - 0.165, 0.150
    curve = np.clip((bottom + tall - z) / tall, 0, 1.3)
    wide = 0.146 + 0.010 * smoothstep(shoulder[2] - 0.03, shoulder[2] + 0.05, z) + 0.115 * curve ** 2.6 + 0.006 * smoothstep(-0.04, 0.09, y)
    arm = np.where(z < bottom - 0.02, 0.1, wide - x)
    top = shoulder[2] + 0.060
    depth = {"round": 0.105, "vee": 0.118}[neck_style]
    ahead = smoothstep(0.055, 0.015, y)
    down = (top - z) / (depth * ahead + 0.030 * (1 - ahead))
    half = 0.092
    if neck_style == "round":
        hole = np.sqrt((x / half) ** 2 + np.clip(down, 0, None) ** 2) - 1
    else:
        front = x / half + np.clip(down, 0, None) * 0.98 - 1 + 0.05 * np.clip(1 - x / 0.02, 0, 1)
        hole = front * ahead + (np.sqrt((x / half) ** 2 + np.clip(down, 0, None) ** 2) - 1) * (1 - ahead)
    hole *= 0.09
    points, tris, flat, hole = clip(points, tris, arm, flat, hole)
    points, tris, flat = clip(points, tris, hole[:, 0], flat)
    points, tris, flat = clip(points, tris, points[:, 2] - (waist - 0.135), flat)
    line = np.unique(border(tris))
    ends = points[line]
    is_neck = (np.abs(ends[:, 0]) < half + 0.006) & (ends[:, 2] > top - depth - 0.02)
    is_low = ends[:, 2] < waist - 0.03
    from_neck = nearest_line(points, ends[is_neck])
    from_arm = nearest_line(points, ends[~is_neck & ~is_low])
    normals = normals_of(points, tris)
    values = np.column_stack([around(flat), flat[:, 2], flat[:, 1], from_neck, from_arm])
    points, tris, values = hemmed(points, tris, normals, 0.0035, values)
    return points, tris, values


def shorts(figure, hem=0.80):
    """Loose shorts that end this far down the thigh. Values: round the leg from the outer seam (front above 0), height, depth, distance to the hem and to the waist."""
    hip, knee = figure.bones["thigh_L"][1], figure.bones["thigh_L"][2]
    waist = figure.bones["pelvis"][1][2] + 0.060
    axis = unit(knee - hip)
    length = np.linalg.norm(knee - hip)
    parts = [loft([ring((0, y, z), rx, ry, power) for z, y, rx, ry, power in (
        (waist + 0.07, 0.034, 0.158, 0.106, 2.3), (waist, 0.037, 0.165, 0.112, 2.3), (waist - 0.05, 0.040, 0.181, 0.126, 2.3), (waist - 0.11, 0.045, 0.194, 0.136, 2.4),
        (waist - 0.17, 0.046, 0.198, 0.134, 2.5), (waist - 0.225, 0.046, 0.160, 0.112, 2.6), (waist - 0.255, 0.046, 0.110, 0.088, 2.6))], 48, 6)]
    u, v = unit(np.cross((0, 1, 0), axis)), None
    v = unit(np.cross(axis, u))
    leg = []
    for t, out, back, rx, ry in ((0.02, 0.000, 0.004, 0.088, 0.110), (0.20, 0.004, 0.008, 0.103, 0.124), (0.42, 0.010, 0.006, 0.107, 0.122), (0.62, 0.014, 0.002, 0.108, 0.117), (0.80, 0.017, -0.002, 0.111, 0.118), (0.90, 0.018, -0.003, 0.112, 0.118)):
        middle = hip + axis * length * t * hem / 0.80 + vec(out, back, 0)
        leg.append(ring(middle, rx, ry, 2.15, u, v))
    leg = loft(leg, 40, 6)
    points, faces = fuse(parts + [leg, mirror(leg)], 0.0085, 10)
    edges = edges_of(faces)
    # Cloth hangs across the front and between the legs instead of following the body.
    share = np.exp(-(points[:, 0] / 0.15) ** 4) * smoothstep(waist - 0.05, waist - 0.12, points[:, 2]) * smoothstep(hip[2] - 0.30, hip[2] - 0.16, points[:, 2])
    for step in range(4):
        points = points * (1 - share)[:, None] + eased(points, edges, 30) * share[:, None]
        points = figure.outside(points, 0.007)
    points = eased(points, edges, 6)
    flat = points.copy()
    normals = normals_of(points, faces)
    top = smoothstep(waist - 0.015, waist - 0.07, points[:, 2])
    # Folds run from the hips and the crotch down to the hem, which swings loosely.
    push = np.array([fold(q, 21.7, 17, 17, 4.0) * 0.65 + fold(q, 4.9, 30, 30, 9.0) * 0.35 for q in points])
    crotch = np.exp(-(points[:, 0] / 0.09) ** 2) * np.exp(-((points[:, 2] - hip[2] + 0.08) / 0.08) ** 2)
    pull = np.array([fold(q, 11.0, 9, 9, 30) for q in points])
    gather = np.sin(np.arctan2(points[:, 0], points[:, 1] - 0.04) * 46) * np.exp(-((points[:, 2] - waist + 0.045) / 0.025) ** 2)
    points = points + normals * (push * 0.015 * top + pull * crotch * 0.008 + gather * 0.0016)[:, None]
    # The waistband goes round the tucked jersey.
    points = figure.outside(points, 0.006 + 0.007 * smoothstep(waist - 0.10, waist - 0.05, points[:, 2]))
    tris = triangles(faces)
    side = points * np.sign(points[:, :1] + 1e-9) * vec(1, 0, 0) + points * vec(0, 1, 1)
    down = (side - hip) @ axis / length
    points, tris, flat, down = clip(points, tris, hem - down, flat, down)
    points, tris, flat, down = clip(points, tris, waist + 0.004 - points[:, 2], flat, down)
    side = flat * vec(1, 1, 1)
    side[:, 0] = np.abs(side[:, 0])
    middle = hip + np.outer(np.clip((side - hip) @ axis, 0, None), axis) + vec(0.010, 0.004, 0)
    off = side - middle
    turn = np.arctan2(-off[:, 1], np.maximum(off[:, 0], -0.2)) * 0.115
    values = np.column_stack([turn, flat[:, 2], flat[:, 1], (hem - down[:, 0]) * length, waist + 0.004 - points[:, 2]])
    points, tris, values = hemmed(points, tris, normals_of(points, tris), 0.004, values)
    return points, tris, values


def sock(figure):
    """Crew socks. Values: height up the shin from the ankle, round it, distance to the top edge."""
    ankle, knee = figure.bones["shin_L"][2], figure.bones["shin_L"][1]
    p = figure.points
    keep = (p[:, 0] > 0) & (p[:, 2] < ankle[2] + 0.30)
    faces = [f for f in figure.polygons if keep[list(f)].all()]
    used = np.unique(np.concatenate([np.array(f) for f in faces]))
    number = np.full(len(p), -1)
    number[used] = np.arange(len(used))
    points, faces = subdivided(p[used], [tuple(int(number[i]) for i in f) for f in faces], 1)
    normals = normals_of(points, faces)
    up = points[:, 2] - ankle[2]
    ring_fold = np.array([fold(q, 2.0, 6, 6, 46) for q in points])
    points = points + normals * (0.0032 + 0.0022 * ring_fold * smoothstep(0.13, 0.03, up))[:, None]
    tris = triangles(faces)
    top = 0.175
    points, tris, up = clip(points, tris, top - up, up)
    points, tris, up = clip(points, tris, points[:, 2] - 0.045, up)
    turn = np.arctan2(points[:, 0] - ankle[0], -(points[:, 1] - ankle[1])) * 0.045
    values = np.column_stack([turn, up[:, 0], points[:, 1], top - up[:, 0], points[:, 0]])
    return hemmed(points, tris, normals_of(points, tris), 0.003, values)


def shoe(figure):
    """A mid-cut basketball shoe on the left foot: [(material, points, faces, values)]. Values: along from the heel (0) to the toe (1), height, across, part, shine."""
    p = figure.points
    ankle = figure.bones["foot_L"][1]
    foot = p[(p[:, 0] > 0) & (p[:, 2] < ankle[2] - 0.01)]
    heel, toe = foot[:, 1].max() + 0.011, foot[:, 1].min() - 0.014
    long = heel - toe
    slab = foot[foot[:, 2] < 0.075]

    def outline(t):
        """The middle and half the width of the foot at a place along it."""
        y = heel - t * long
        near = slab[np.abs(slab[:, 1] - np.clip(y, toe + 0.030, heel - 0.022)) < 0.012]
        return (near[:, 0].max() + near[:, 0].min()) / 2, (near[:, 0].max() - near[:, 0].min()) / 2

    stations = np.array([0.0, 0.03, 0.08, 0.16, 0.27, 0.40, 0.53, 0.66, 0.77, 0.86, 0.93, 0.975, 1.0])
    middles, halves = zip(*[outline(t) for t in stations])
    middles = eased(np.array(middles), np.array([(i, i + 1) for i in range(12)]), 2)
    halves = eased(np.array(halves), np.array([(i, i + 1) for i in range(12)]), 1)
    round_off = np.array([0.42, 0.70, 0.90, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.97, 0.82, 0.58, 0.26])
    lift = np.interp(stations, [0, 0.06, 0.62, 0.85, 1.0], [0.005, 0.0, 0.0, 0.005, 0.019])
    thick = np.interp(stations, [0, 0.35, 0.7, 1.0], [0.036, 0.032, 0.027, 0.022])
    up = lambda t: np.array([0.0, 0.0, 1.0])
    rows = lambda extra, low, high, power: loft([ring((m, heel - t * long, (a + b) / 2), max(h * r + extra, 0.004), (b - a) / 2, power, (1, 0, 0), (0, 0, 1)) for t, m, h, r, a, b in zip(stations, middles, halves, round_off, low, high)], 36, 4)
    sole = rows(0.0085, lift, lift + thick, 5.0)
    # The side of the sole is pinched in along the middle.
    # The upper: over the toes, up the instep and round the ankle.
    height = np.interp(stations, [0, 0.05, 0.12, 0.30, 0.42, 0.55, 0.68, 0.80, 0.90, 0.96, 1.0], [0.080, 0.098, 0.108, 0.112, 0.108, 0.094, 0.079, 0.067, 0.058, 0.048, 0.034])
    upper = rows(0.0045, lift + 0.010, height, 2.5)
    collar_top = ankle[2] + 0.052
    y0 = ankle[1] + 0.006
    collar = loft([ring((ankle[0] - 0.001, y0 + dy, z), rx, ry, 2.2) for z, dy, rx, ry in (
        (0.050, 0.004, 0.036, 0.060), (0.085, 0.000, 0.040, 0.064), (ankle[2] + 0.005, 0.000, 0.0445, 0.060), (ankle[2] + 0.030, 0.003, 0.0440, 0.056), (collar_top, 0.004, 0.0450, 0.056), (collar_top + 0.02, 0.004, 0.0455, 0.056))], 32, 5)
    instep = loft([ring((np.interp(t, stations, middles), heel - t * long, z), rx, rz, 2.4, (1, 0, 0), unit(vec(0, 0.45, 1))) for t, z, rx, rz in ((0.24, 0.100, 0.034, 0.030), (0.34, 0.098, 0.034, 0.028), (0.46, 0.082, 0.033, 0.024), (0.60, 0.063, 0.031, 0.022), (0.68, 0.052, 0.028, 0.018))], 28, 5)
    points, faces = fuse([upper, collar, instep], 0.0042, 7)
    points = figure.outside(points, 0.0045)
    points = eased(points, edges_of(faces), 3)
    tris = triangles(faces)
    along = (heel - points[:, 1]) / long
    # Lower at the back of the ankle and at the front, where the tongue is.
    rim = collar_top - 0.012 * np.cos((points[:, 1] - y0) / 0.056 * 1.4) + 0.006 * smoothstep(y0 + 0.02, y0 + 0.055, points[:, 1])
    points, tris, along = clip(points, tris, rim - points[:, 2], along)
    normals = normals_of(points, tris)
    values = np.column_stack([along[:, 0], points[:, 2], points[:, 0] - np.interp(along[:, 0], stations, middles), np.zeros(len(points)), nearest_line(points, points[np.unique(border(tris))])])
    parts = [("shoe", *hemmed(points, tris, normals, 0.005, values))]
    sole_points, sole_faces = sole
    dents = smoothstep(0.0, 0.010, sole_points[:, 2] - 0.012) * smoothstep(0.034, 0.024, sole_points[:, 2])
    sole_values = np.column_stack([(heel - sole_points[:, 1]) / long, sole_points[:, 2], sole_points[:, 0] - np.interp((heel - sole_points[:, 1]) / long, stations, middles), np.ones(len(sole_points)), dents])
    parts.append(("sole", sole_points, triangles(sole_faces), sole_values))
    # Laces lie across the tongue, on top of whatever the upper came out as.
    tree = BVHTree.FromPolygons([tuple(q) for q in points], [tuple(t) for t in tris])
    laces = []
    for k in range(7):
        t = 0.33 + 0.050 * k
        middle_x, y = np.interp(t, stations, middles), heel - t * long
        line = []
        for q in np.linspace(-1, 1, 9):
            for lean in ((1,) if k % 2 else (-1,)):
                hit = tree.ray_cast(Vector((middle_x + q * 0.023, y + lean * q * 0.004, 0.30)), Vector((0, 0, -1)))
                if hit[0] is not None and hit[0].z < collar_top - 0.004:
                    line.append(np.array(hit[0]) + np.array(hit[1]) * 0.0016)
        if len(line) == 9:
            laces.append(tube(line, [0.0030] * 9, 6, 1, 0.55, (0, 0, 1)))
    if laces:
        lace_points, lace_faces = merge(laces)
        parts.append(("lace", lace_points, triangles(lace_faces), np.column_stack([(heel - lace_points[:, 1]) / long, lace_points[:, 2], lace_points[:, 0], np.full(len(lace_points), 2.0), np.zeros(len(lace_points))])))
    return parts


def mirrored(points, tris, values, flip_first=False):
    values = values.copy()
    return points * FLIP, tris[:, ::-1], values


# --- What only some players wear ---

def cover(figure, along, low, high, gap, side, rim=0.0):
    """A sleeve over part of a limb: along is how far down the limb each point of the skin is. Values: along, height, distance to its ends."""
    mine = (figure.points[:, 0] * side > 0) & (along > low - 0.12) & (along < high + 0.12)
    faces = [f for f in figure.polygons if mine[list(f)].all()]
    used = np.unique(np.concatenate([np.array(f) for f in faces]))
    number = np.full(len(figure.points), -1)
    number[used] = np.arange(len(used))
    faces = [tuple(int(number[i]) for i in f) for f in faces]
    count = len(used)
    points, faces = subdivided(figure.points[used], faces, 1)
    # The new points lie between the old ones.
    known = np.zeros(len(points))
    tree = KDTree(count)
    for i in range(count):
        tree.insert(figure.points[used[i]], i)
    tree.balance()
    for i, p in enumerate(points):
        found = tree.find_n(p, 4)
        share = np.array([1 / (d + 1e-5) ** 2 for _, _, d in found])
        known[i] = share @ along[used[[k for _, k, _ in found]]] / share.sum()
    known = eased(known, edges_of(faces), 3)
    normals = normals_of(points, faces)
    end = np.minimum(known - low, high - known)
    points = points + normals * (gap * smoothstep(-0.005, 0.02 if rim else 0.0, end))[:, None]
    tris = triangles(faces)
    points, tris, known = clip(points, tris, known - low, known)
    points, tris, known = clip(points, tris, high - known[:, 0], known)
    values = np.column_stack([known[:, 0], points[:, 2], points[:, 1], np.minimum(known[:, 0] - low, high - known[:, 0]), points[:, 0]])
    return hemmed(points, tris, normals_of(points, tris), min(gap, 0.002), values)


# --- Where the head joins ---

# The head model has the faces above this line, in the space of heads.py, and this far to each side.
CUT = 1.560
SIDE = 0.112


def _seam_rings(self):
    """How many faces each point is from the edge between head and body: below 0 on the body's side."""
    first = self.first[self.used]
    inside = (first[:, 2] > CUT + 0.10 * np.clip((np.abs(first[:, 0]) - 0.05) / 0.06, 0, 1)) & (np.abs(first[:, 0]) < SIDE)
    head = np.array([inside[list(f)].all() for f in self.polygons])
    edges = edges_of(self.polygons)
    far = np.full(len(first), 99)
    on_head, on_body = np.zeros(len(first), dtype=bool), np.zeros(len(first), dtype=bool)
    for f, is_head in zip(self.polygons, head):
        (on_head if is_head else on_body)[list(f)] = True
    far[on_head & on_body] = 0
    for step in range(1, 9):
        for a, b in ((0, 1), (1, 0)):
            grown = (far[edges[:, a]] == step - 1) & (far[edges[:, b]] == 99)
            far[edges[grown, b]] = step
    self.rings = np.where(on_head & ~on_body, far, -far)


def _head_face(self, index):
    """Faces that only the head model has. The two rings on either side of the seam are in both."""
    if not hasattr(self, "rings"):
        _seam_rings(self)
    return min(self.rings[list(self.polygons[index])]) >= 1


def _body_face(self, index):
    if not hasattr(self, "rings"):
        _seam_rings(self)
    return max(self.rings[list(self.polygons[index])]) <= -1


def _seam(self, for_head):
    """How far each point goes under the other model's skin where the two overlap."""
    if not hasattr(self, "rings"):
        _seam_rings(self)
    rings = -self.rings if for_head else self.rings
    return np.where(rings >= 1, 0.0008, 0.0)


def _palm(self, side):
    """Which way the palm of a hand faces."""
    wrist, middle = self.bones["hand" + side][1], self.bones["middle_1" + side][1]
    index, pinky = self.bones["index_1" + side][1], self.bones["pinky_1" + side][1]
    across = np.cross(middle - wrist, index - pinky) * (1 if side == "_L" else -1)
    return unit(across)


Figure.head_face, Figure.body_face, Figure.seam, Figure.palm = _head_face, _body_face, _seam, _palm
