"""Builds the players' head and hairstyles into assets/shared/body/heads.glb. Run by build_players.py.

There is one head, the middle of all faces. Every face, feature and expression is a "blend shape" of it: how far each point
moves. players/head_shapes.gd adds them up in a player's own amounts. Besides the picture's texture points the skin holds:
    UV2       = where the point sits on the middle head: (x, height) in metres, so that beards and hairlines can be placed
    color     = soft shading in red, where a beard grows in green, and how far above the hairline it is in blue
Locks of hair have the picture in UV, their root's (x, height) in UV2, shade in red, luck in green and the hairline in blue.
"""
import os

import bpy
import numpy as np

import beards
import body
import hair
import heads
import rig as rigging
from shapes import merge, tube, vec

FIGURE = OFFSET = HEAD_SHARE = None


def add(name, material, verts, faces, corner_uvs, colors, weights, facing=None):
    """One object. corner_uvs are two arrays with a row for every corner of every face. facing replaces the normals."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    mesh.materials.append(bpy.data.materials.get(material) or bpy.data.materials.new(material))
    for layer, values in zip(("first", "second"), corner_uvs):
        mesh.uv_layers.new(name=layer).data.foreach_set("uv", np.round(np.asarray(values, dtype=np.float32), 5).ravel())
    color = mesh.color_attributes.new("shade", "FLOAT_COLOR", "POINT")
    color.data.foreach_set("color", np.column_stack([colors, np.ones(len(verts))]).astype(np.float32).ravel())
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()
    if facing is not None:
        mesh.normals_split_custom_set_from_vertices([tuple(n) for n in facing])
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    for bone, amounts in (("head", weights), ("neck", 1 - weights)):
        group = obj.vertex_groups.new(name=bone)
        for i in np.nonzero(amounts > 0.01)[0]:
            group.add([int(i)], float(amounts[i]), "REPLACE")
    return obj


def smoothed(verts, faces, uvs, colors):
    """The same surface with four times the faces. The original points come first, in the same order."""
    obj = add("temp", "temp", verts, faces, uvs, colors, np.ones(len(verts)))
    obj.modifiers.new("Smooth", "SUBSURF").levels = 1
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    read = lambda items, field, size, kind=np.float32: _read(items, field, size, kind)
    points = read(mesh.vertices, "co", 3)
    normals = read(mesh.vertex_normals, "vector", 3)
    made = [read(layer.data, "uv", 2) for layer in mesh.uv_layers]
    tones = read(mesh.color_attributes["shade"].data, "color", 4)[:, :3]
    faces = [tuple(p.vertices) for p in mesh.polygons]
    bpy.data.objects.remove(obj)
    return points, normals, faces, made, tones


def _read(items, field, size, kind):
    values = np.empty(len(items) * size, dtype=kind)
    items.foreach_get(field, values)
    return values.reshape(-1, size)


def finish(obj, rig):
    """Moves the points to real proportions and ties the object to the skeleton."""
    mesh = obj.data
    points = _read(mesh.vertices, "co", 3, np.float32)
    mesh.vertices.foreach_set("co", body.proportioned(points).astype(np.float32).ravel())
    mesh.update()
    obj.parent = rig
    obj.modifiers.new("Skeleton", "ARMATURE").object = rig
    return obj


def corners(faces, values):
    return values[[i for f in faces for i in f]]


def build(output, bake_shading, shading_tree):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    faces_folder = os.path.join(output, "faces")
    heads.textures(faces_folder)
    hair.strands(faces_folder)
    beards.whiskers(faces_folder)
    figure = body.Figure()
    global FIGURE
    FIGURE = figure
    base = figure.base
    rig = rigging.make_armature(figure)
    first = heads.first(base)
    points, normals, polygons, growth = head(base, first, figure, rig, bake_shading, shading_tree)
    face = beards.Face(points, normals, polygons, growth)
    grown = [beards.grow(face, name, seed) for seed, name in enumerate(beards.SETS)]
    kept = np.unique(np.concatenate([g[4].ravel() for g in grown]))
    for name, values in zip(beards.SETS, grown):
        beard(face, name, values, kept, rig)
    skin_points(face, kept, rig)

    verts, _, faces, _ = heads.make(heads.MIDDLE, base, first)["skin"]
    polygons = [f[0] for f in faces]
    points, _, fine, _, _ = smoothed(verts, polygons, (np.zeros((sum(map(len, polygons)), 2)),) * 2, np.zeros((len(verts), 3)))
    scalp = hair.Scalp(points, fine)
    for seed, style in enumerate(hair.RIBBONS):
        stack, copies, spots, tones, roots, facing = hair.ribbon(scalp, style, seed)
        tones[:, 2] = np.clip((tones[:, 2] + 0.04) / 0.08, 0, 1)
        finish(add("hair_" + style, "hair", stack, copies, (corners(copies, spots), corners(copies, roots[:, [0, 2]])), tones, np.ones(len(stack)), facing), rig)
        print("%s: %d faces" % (style, len(copies)))
    for seed, style in enumerate(hair.ROPES):
        stack, copies, spots, tones, roots = hair.ropes(scalp, style, seed)
        finish(add("hair_" + style, "rope", stack, copies, (corners(copies, spots), corners(copies, roots[:, [0, 2]])), np.clip(tones, 0, 1), np.ones(len(stack))), rig)
        print("%s: %d faces" % (style, len(copies)))
    for title, half in (("thin", 0.0085), ("medium", 0.0155), ("wide", 0.0230)):
        headband(points, fine, rig, title, half)
    goggles(points, fine, rig)
    face_mask(points, fine, rig)
    bpy.ops.export_scene.gltf(filepath=os.path.join(output, "heads.glb"), export_format="GLB", export_animations=False, export_vertex_color="ACTIVE", export_yup=True,
                              export_morph=True, export_morph_normal=True, export_morph_tangent=False, export_try_sparse_sk=True)


def beard(face, name, grown, kept, rig):
    """One set of beard hair. It has the picture in UV, its root's (x, height) in UV2, and in color how deep inside it is, luck, how
    thickly a beard grows at the root. The third and fourth layers hold the numbers
    of three skin points, each with its share behind the point, and how high above the skin it is. The points themselves
    are stored without that height."""
    points, spots, roots, tones, holds, shares, rises, faces = grown
    held = np.searchsorted(kept, holds) + 0.98 * shares
    corner = lambda x, y: corners(faces, np.column_stack([x, y]))
    mesh = bpy.data.meshes.new("beard_" + name)
    mesh.from_pydata([tuple(p) for p in points], [], faces)
    mesh.materials.append(bpy.data.materials.get("beard") or bpy.data.materials.new("beard"))
    # The exporter turns the second value of every layer upside down.
    for layer, values in (("first", corners(faces, spots)), ("second", corner(roots[:, 0], roots[:, 2])), ("third", corner(held[:, 0], 1 - held[:, 1])), ("fourth", corner(held[:, 2], 1 - rises * 1000))):
        mesh.uv_layers.new(name=layer).data.foreach_set("uv", values.astype(np.float32).ravel())
    color = mesh.color_attributes.new("shade", "FLOAT_COLOR", "POINT")
    color.data.foreach_set("color", tones.astype(np.float32).ravel())
    _tied(mesh, rig, HEAD_SHARE[holds[:, 0]])
    print("beard %s: %d faces" % (name, len(faces)))


def skin_points(face, kept, rig):
    """The skin points that beards hold on to, with their numbers in UV: the model file stores points in another order."""
    index = {int(i): n for n, i in enumerate(kept)}
    faces = [tuple(index[int(i)] for i in t) for t in face.triangles if all(int(i) in index for i in t)]
    print("beards hold on to %d points" % len(kept))
    mesh = bpy.data.meshes.new("beard_points")
    mesh.from_pydata([tuple(p) for p in body.proportioned(face.points[kept]) + OFFSET[kept]], [], faces)
    mesh.materials.append(bpy.data.materials["beard"])
    mesh.uv_layers.new(name="first").data.foreach_set("uv", corners(faces, np.column_stack([np.arange(len(kept)), kept * 0 + 1])).astype(np.float32).ravel())
    _tied(mesh, rig, np.ones(len(kept)))


def _tied(mesh, rig, weights):
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    for bone, amounts in (("head", weights), ("neck", 1 - weights)):
        group = obj.vertex_groups.new(name=bone)
        for i in np.nonzero(amounts > 0.01)[0]:
            group.add([int(i)], float(amounts[i]), "REPLACE")
    obj.parent = rig
    obj.modifiers.new("Skeleton", "ARMATURE").object = rig


def head(base, first, figure, rig, bake_shading, shading_tree):
    """The middle head with everything it can become: "face_1" to "face_20", and the shapes in heads.py."""
    growth, above = heads.beard(first), hair.hairline(first)
    # The faces that the body leaves to the head, and one row more. Near the seam nobody's head differs from the body.
    chosen = {tuple(f) for i, f in enumerate(figure.faces) if not figure.body_face(i)}
    middle = heads.make(heads.MIDDLE, base, first, chosen)
    verts, places, faces, used = middle["skin"]
    polygons = [f[0] for f in faces]
    picture = np.array([places[i] for f in faces for i in f[1]])
    tones = np.column_stack([np.ones(len(verts)), growth[used], np.clip((above[used] + 0.04) / 0.08, 0, 1)])

    def rounded(points):
        """The points moved onto a smooth surface through them."""
        made = smoothed(points, polygons, (picture, picture), tones)
        return made[0][:len(points)], made[1][:len(points)]

    def all_points(made):
        return np.vstack([rounded(made["skin"][0])[0]] + [made[part][0] for part in made if part != "skin"])

    tree = shading_tree([(heads.place(heads.shape(heads.MIDDLE, base[0]), heads.shape(heads.MIDDLE, base[0]))[figure.used], figure.polygons)])
    points, normals = rounded(verts)
    index = np.full(len(first), -1)
    index[figure.used] = np.arange(len(figure.used))
    mine = index[used]
    fade = np.clip((figure.rings[mine] - 1) / 5.0, 0, 1)
    fade = fade * fade * (3 - 2 * fade)
    sunk = figure.points - figure.normals * figure.seam(True)[:, None]
    global OFFSET, HEAD_SHARE
    OFFSET = sunk[mine] - body.proportioned(points)
    HEAD_SHARE = figure.w[mine][:, figure.names.index("head")]
    print("  head moved at most", np.abs(OFFSET[fade == 1]).max(), "above the seam")
    tones[:, 0] = bake_shading(points, normals, tree)
    start = all_points(middle)
    offsets, fades = np.zeros((len(start), 3)), np.ones(len(start))
    offsets[:len(points)], fades[:len(points)] = OFFSET, fade
    final = lambda p: body.proportioned(p) + offsets
    mesh = bpy.data.meshes.new("face")
    everything, materials, uvs, seconds, colors, count = [], [], [], [], [], 0
    for number, (part, (p, t, f, _)) in enumerate(middle.items()):
        mesh.materials.append(bpy.data.materials.new(part))
        everything += [tuple(i + count for i in g[0]) for g in f]
        materials += [number] * len(f)
        uvs.append(np.array([t[i] for g in f for i in g[1]]))
        seconds.append(corners([g[0] for g in f], first[used][:, [0, 2]]) if part == "skin" else uvs[-1] * 0)
        shade = np.ones(len(p))
        if part == "eye":
            shade = bake_shading(p, _normals(p, [g[0] for g in f]), tree)
        colors.append(tones if part == "skin" else np.column_stack([shade] * 3))
        count += len(p)
    mesh.from_pydata([tuple(p) for p in final(start)], [], everything)
    mesh.polygons.foreach_set("material_index", materials)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    for layer, values in (("first", uvs), ("second", seconds)):
        mesh.uv_layers.new(name=layer).data.foreach_set("uv", np.round(np.vstack(values).astype(np.float32), 5).ravel())
    color = mesh.color_attributes.new("shade", "FLOAT_COLOR", "POINT")
    color.data.foreach_set("color", np.column_stack([np.vstack(colors), np.ones(count)]).astype(np.float32).ravel())
    mesh.update()
    # Not "head", because a bone has that name.
    obj = bpy.data.objects.new("face", mesh)
    bpy.context.scene.collection.objects.link(obj)
    share = np.zeros((count, len(figure.names)))
    share[:, figure.names.index("head")] = 1
    share[:len(points)] = body.four(figure.w[mine])
    for number, bone in enumerate(figure.names):
        rows = np.nonzero(share[:, number] > 0.004)[0]
        if len(rows):
            group = obj.vertex_groups.new(name=bone)
            for i in rows:
                group.add([int(i)], float(share[i, number]), "REPLACE")
    obj.shape_key_add(name="Basis")

    def shape(name, moved):
        change = (moved - start) * fades[:, None]
        change[np.linalg.norm(change, axis=1) < 0.00004] = 0
        key = obj.shape_key_add(name=name)
        key.data.foreach_set("co", final(start + change).astype(np.float32).ravel())

    for number, settings in enumerate(heads.HEADS, 1):
        shape("face_%d" % number, all_points(heads.make(settings, base, first, chosen)))
    for name in heads.SHAPES:
        more, less = [all_points(heads.make(heads.with_shape(name, amount), base, first, chosen)) for amount in (1, -1)]
        shape(name, start + (more - less) / 2)
    obj.parent = rig
    obj.modifiers.new("Skeleton", "ARMATURE").object = rig
    print("head: %d points, %d shapes" % (count, len(obj.data.shape_keys.key_blocks) - 1))
    return points, normals, polygons, growth[used]

def headband(points, faces, rig, title, half):
    """A band round the head, over the hairline and above the ears."""
    p = np.asarray(points, dtype=float)
    # Higher at the front than at the back.
    height = p[:, 2] - (1.8150 - 0.115 * (p[:, 1] - 0.0))
    normals = body.normals_of(p, faces)
    band = half - np.abs(height)
    ear = hair._is_ear
    faces = [f for f in faces if band[list(f)].max() > -0.02 and p[list(f)][:, 2].min() > 1.78]
    moved = p + normals * (0.0052 * np.clip(band / 0.004, 0, 1) ** 0.5)[:, None]
    # Straight across the hollows of the head.
    edges = body.edges_of(faces)
    moved = body.eased(moved, edges, 3)
    q, tris, turn = body.clip(moved, body.triangles(faces), band, np.arctan2(p[:, 0], -p[:, 1]) * 0.09)
    q, tris, turn, _ = body.hemmed(q, tris, body.normals_of(q, tris), 0.004, turn, turn)
    faces = [tuple(int(i) for i in t) for t in tris]
    uvs = (corners(faces, np.column_stack([turn[:, 0], q[:, 2]])), corners(faces, np.column_stack([q[:, 0], q[:, 1]])))
    finish(add("gear_headband_" + title, "headband", q, faces, uvs, np.ones((len(q), 3)), np.ones(len(q))), rig)


# The middle of the eyes in the space that heads are made in.
EYE_HEIGHT = 1.64 + (1.8256 - 1.694) / body.HEAD_SIZE


def _strap(p, faces, middle, half, keep, rise=0.0042):
    """A strap round the head, where `middle` is its height at each point and `keep` is above 0 where it runs."""
    band = np.minimum(half - np.abs(p[:, 2] - middle), keep)
    near = [f for f in faces if band[list(f)].max() > -0.02 and p[list(f)][:, 2].min() > EYE_HEIGHT - 0.07]
    moved = body.eased(p + body.normals_of(p, faces) * (rise * np.clip(band / 0.003, 0, 1) ** 0.5)[:, None], body.edges_of(near), 3)
    q, tris = body.clip(moved, body.triangles(near), band)[:2]
    return q, [tuple(int(i) for i in t) for t in tris]


def _gear(name, material, parts, rig):
    q, faces = merge(parts)
    uvs = (corners(faces, np.column_stack([q[:, 0], q[:, 2]])), corners(faces, np.column_stack([q[:, 1], q[:, 1]])))
    finish(add(name, material, q, faces, uvs, np.ones((len(q), 3)), np.ones(len(q))), rig)


def goggles(points, faces, rig):
    """Sports goggles: two lenses in a thick frame, and a strap over the ears."""
    p = np.asarray(points, dtype=float)
    eyes = EYE_HEIGHT
    front = p[(np.abs(p[:, 2] - eyes) < 0.024) & (np.abs(p[:, 0]) > 0.012) & (np.abs(p[:, 0]) < 0.06)][:, 1].min() - 0.007
    away = lambda x: front + 5.0 * x * x
    frame, lenses = [], []
    for side in (1, -1):
        turn = np.linspace(0, 2 * np.pi, 33)
        across = np.sign(np.cos(turn)) * np.abs(np.cos(turn)) ** 0.7
        up = np.sign(np.sin(turn)) * np.abs(np.sin(turn)) ** 0.7
        x = side * (0.0365 + 0.0290 * across)
        rim = np.column_stack([x, away(x), eyes - 0.001 + 0.0205 * up - 0.10 * (np.abs(x) - 0.0365) * 0])
        frame.append(tube([vec(*q) for q in rim], [0.0030] * 33, 8, 1, 1.0, (0, 1, 0)))
        middle = vec(side * 0.0365, away(0.0365) - 0.0015, eyes)
        lenses.append((np.vstack([rim[:-1], middle]), [((i + 1) % 32, i, 32) if side > 0 else (i, (i + 1) % 32, 32) for i in range(32)]))
        # The arm that holds the strap.
        frame.append(tube([vec(side * a, away(a) + b, eyes + c) for a, b, c in ((0.0640, 0.0, 0.0), (0.0690, 0.008, 0.001), (0.0725, 0.022, 0.003))], [0.0045, 0.0050, 0.0050], 8, 3, 0.6, (1, 0, 0)))
    frame.append(tube([vec(x, away(x) - 0.002, eyes + 0.006 - 40 * x * x) for x in np.linspace(-0.010, 0.010, 7)], [0.0032] * 7, 8, 1, 1.0, (0, 1, 0)))
    _gear("gear_goggles", "frame", frame, rig)
    _gear("gear_goggles_lens", "lens", lenses, rig)
    middle = np.interp(p[:, 1], [-0.07, 0.0, 0.09], [eyes + 0.002, eyes + 0.017, eyes + 0.002])
    _gear("gear_goggles_strap", "strap", [_strap(p, faces, middle, 0.0075, p[:, 1] - (front + 0.036))], rig)


def face_mask(points, faces, rig):
    """The clear mask that players wear over a broken nose."""
    p = np.asarray(points, dtype=float)
    eyes = EYE_HEIGHT
    x, z = np.abs(p[:, 0]), p[:, 2]
    eye = np.sqrt(((x - 0.033) / 0.0235) ** 2 + ((z - eyes) / 0.0150) ** 2) - 1
    low = eyes - 0.066 + 0.22 * np.clip(x - 0.018, 0, 1)
    inside = np.minimum.reduce([0.064 - x - 0.25 * np.abs(z - eyes), z - low, eyes + 0.045 - 0.10 * x - z, eye * 0.018, -0.030 - p[:, 1]])
    near = [f for f in faces if inside[list(f)].max() > -0.012]
    moved = p + body.normals_of(p, faces) * 0.0062
    moved = body.eased(moved, body.edges_of(near), 5)
    q, tris = body.clip(moved, body.triangles(near), inside)[:2]
    q, tris = body.hemmed(q, tris, body.normals_of(q, tris), 0.0016)[:2]
    _gear("gear_face_mask", "mask", [(q, [tuple(int(i) for i in t) for t in tris])], rig)
    _gear("gear_face_mask_strap", "strap", [_strap(p, faces, eyes + 0.022 - 0.06 * p[:, 1], 0.0065, p[:, 1] + 0.055)], rig)


def _normals(verts, faces):
    mesh = bpy.data.meshes.new("temp")
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    result = _read(mesh.vertex_normals, "vector", 3, np.float32)
    bpy.data.meshes.remove(mesh)
    return result