"""Builds the basketball player and the heads into assets/players.

    blender-launcher --background --factory-startup --python tools/players/build_players.py -- [player|heads] [preview folder]

One model does for every school: colors, lettering and patterns are drawn in the game by players/*.gdshader. What the points keep:
    skin        UV = (along the arm, along the leg): 0 at the shoulder or hip, 1 at the wrist or ankle. UV2 = (x, depth)
                color = soft shading, palms and soles, knuckles, elbows and knees, 0 where fingers are taped
    jersey      UV = (round the body from the middle of the front or back, height), UV2 = (depth, 0)
                color = soft shading, distance to the neck and to the armholes in tenths of a metre
    shorts      UV = (round the leg from the outer seam, height), UV2 = (depth, x)
                color = soft shading, distance to the hem and to the waist in tenths of a metre
    sock        UV = (round the leg, height above the ankle), UV2 = (depth, distance to the top)
    shoe, sole, lace   UV = (from heel to toe, height), UV2 = (across, 1 for the sole and 2 for laces)
"""
import math
import os
import sys
import traceback

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import body
import rig as rigging
from shapes import blob, merge, smoothstep, vec

OUTPUT = os.path.join(HERE, "..", "..", "assets", "shared", "body")
SHADE_RAYS, SHADE_DISTANCE = 24, 0.30
COLORS = {"skin": (0.32, 0.17, 0.10), "jersey": (0.80, 0.80, 0.78), "jersey_vee": (0.8, 0.8, 0.78), "shorts": (0.80, 0.80, 0.78), "sock": (0.85, 0.85, 0.85), "shoe": (0.85, 0.85, 0.86), "sole": (0.6, 0.6, 0.6), "lace": (0.9, 0.9, 0.9)}


def shade_directions():
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(SHADE_RAYS):
        z = 1 - (i + 0.5) / SHADE_RAYS
        r = math.sqrt(1 - z * z)
        yield math.cos(golden * i) * r, math.sin(golden * i) * r, z


def bake_shading(points, normals, tree):
    directions = list(shade_directions())
    result = np.ones(len(points))
    for i, (p, n) in enumerate(zip(points, normals)):
        n = Vector(n)
        u = n.orthogonal().normalized()
        w = n.cross(u)
        origin = Vector(p) + n * 0.004
        light = 0.0
        for x, y, z in directions:
            hit = tree.ray_cast(origin, u * x + w * y + n * z, SHADE_DISTANCE)
            light += 1.0 if hit[0] is None else min(hit[3] / SHADE_DISTANCE, 1.0) ** 0.7
        result[i] = light / SHADE_RAYS
    return 0.25 + 0.75 * result


def tree_of(parts):
    points, faces = merge([(p, [tuple(int(i) for i in f) for f in t]) for p, t in parts])
    return BVHTree.FromPolygons([tuple(p) for p in points], faces)


def add(name, points, faces, uv, uv2, color, names, weights, rig, most=0):
    """One part of the player as an object of its own, so that the game can dress him. With most it gets no more triangles than that,
    taken away where the surface is flat."""
    obj = body.make_object(name, points, faces)
    mesh = obj.data
    material = bpy.data.materials.get(name.split("_")[0]) or make_material(name.split("_")[0])
    mesh.materials.append(material)
    # A fourth color value is optional.
    color = np.asarray(color)
    if color.shape[1] == 3:
        color = np.column_stack([color, np.ones(len(points))])
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    if name.startswith("sole"):
        mesh.set_sharp_from_angle(angle=math.radians(38))
    corner = np.empty(len(mesh.loops), dtype=int)
    mesh.loops.foreach_get("vertex_index", corner)
    for layer, values in (("place", uv), ("detail", uv2)):
        # The exporter turns the second value upside down, so the shaders read 1 - it.
        mesh.uv_layers.new(name=layer).data.foreach_set("uv", np.asarray(values, dtype=np.float32)[corner].ravel())
    layer = mesh.color_attributes.new("shade", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", np.clip(color, 0, 1).astype(np.float32).ravel())
    weights = body.four(weights)
    for index, bone in enumerate(names):
        rows = np.nonzero(weights[:, index] > 0.004)[0]
        if len(rows):
            group = obj.vertex_groups.new(name=bone)
            for i in rows:
                group.add([int(i)], float(weights[i, index]), "REPLACE")
    obj.parent = rig
    obj.modifiers.new("Skeleton", "ARMATURE").object = rig
    count = sum(len(f) - 2 for f in faces)
    if most and count > most:
        fewer = obj.modifiers.new("Fewer", "DECIMATE")
        fewer.ratio = most / count
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_move_to_index(modifier="Fewer", index=0)
        bpy.ops.object.modifier_apply(modifier="Fewer")
        count = sum(len(f.vertices) - 2 for f in obj.data.polygons)
    print("  %-12s %6d triangles" % (name, count))
    return obj


def make_material(name):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    color = COLORS.get(name, (0.5, 0.5, 0.5))
    shader.inputs["Roughness"].default_value = 0.6
    tree = material.node_tree
    shade = tree.nodes.new("ShaderNodeVertexColor")
    shade.layer_name = "shade"
    split = tree.nodes.new("ShaderNodeSeparateColor")
    multiply = tree.nodes.new("ShaderNodeMix")
    multiply.data_type, multiply.blend_type = "RGBA", "MULTIPLY"
    multiply.inputs["Factor"].default_value = 1.0
    multiply.inputs[6].default_value = (*color, 1)
    tree.links.new(shade.outputs["Color"], split.inputs["Color"])
    tree.links.new(split.outputs[0], multiply.inputs[7])
    tree.links.new(multiply.outputs[2], shader.inputs["Base Color"])
    return material


def cloth_weights(figure, points, faces, without, times):
    found = figure.weights_near(points, without)
    return body.four(body.eased(found, body.edges_of(faces), times))


def build_player(preview):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = rigging.FPS
    figure = body.Figure()
    rig = rigging.make_armature(figure)
    names = figure.names
    round_neck, vee = body.jersey(figure, "round"), body.jersey(figure, "vee")
    lengths = {"short": body.shorts(figure, 0.62), "medium": body.shorts(figure), "long": body.shorts(figure, 1.03)}
    shorts = lengths["short"]
    sock = body.sock(figure)
    shoes = body.shoe(figure)
    print("shapes made")

    # What is under cloth is left out, so that it can never come through.
    skin = figure.fine()
    covered = np.zeros(len(skin.points), dtype=bool)
    for (points, tris, values), margin, columns in ((round_neck, 0.034, (3, 4)), (shorts, 0.075, (3,))):
        tree = BVHTree.FromPolygons([tuple(p) for p in points], [tuple(int(i) for i in t) for t in tris])
        edge = values[:, columns].min(axis=1)
        for i, (p, n) in enumerate(zip(skin.points, skin.normals)):
            hit = tree.ray_cast(Vector(p) - Vector(n) * 0.002, Vector(n), 0.09)
            near = tree.find_nearest(Vector(p))
            if near[0] is not None and near[3] < 0.10:
                corners = tris[near[2]]
                if edge[corners].min() > margin and (hit[0] is not None or near[3] < 0.012):
                    covered[i] = True
    # Bending opens a gap between jersey and shorts, and skin would show in it.
    trunk = skin.w[:, [figure.names.index(n) for n in ("pelvis", "spine", "chest", "thigh_L", "thigh_R")]].sum(axis=1)
    covered |= (trunk > 0.7) & (skin.points[:, 2] > 0.95) & (skin.points[:, 2] < 1.30)
    ankle = figure.bones["foot_L"][1]
    feet = skin.points[:, 2] < ankle[2] + 0.12
    covered |= feet
    hidden = [covered[list(f)].all() for f in skin.polygons]
    # The head is a model of its own. Both have the ring of skin where they meet, and dip under each other at their ends.
    is_head = np.array([skin.head_face(i) for i in range(len(skin.polygons))])
    polygons = [f for f, gone, head in zip(skin.polygons, hidden, is_head) if not gone and not head]
    points = skin.points - skin.normals * skin.seam(False)[:, None]
    used = np.unique(np.concatenate([np.array(f) for f in polygons]))
    number = np.full(len(points), -1)
    number[used] = np.arange(len(used))
    polygons = [tuple(int(number[i]) for i in f) for f in polygons]

    both = lambda part: [part, body.mirrored(*part)]
    bare = [(figure.points, figure.polygons)] + [p[:2] for p in both(sock)]
    for _, *part in shoes:
        bare += [p[:2] for p in both(part)]
    # Each jersey and each pair of shorts is shaded by itself. The folds of another one would leave dark patches.
    dressed = lambda top, low: tree_of(bare + [top[:2], low[:2]])
    tree = dressed(round_neck, shorts)
    zero = np.zeros

    detail = skin_detail(skin)
    shade = bake_shading(points[used], skin.normals[used], tree)
    add("skin", points[used], polygons, detail["uv"][used], detail["uv2"][used], np.column_stack([shade, detail["color"][used]]), names, skin.w[used], rig)
    detail = skin_detail(figure)

    arms = [("%s%s" % (a, s), to % s if "%" in to else to) for s in ("_L", "_R") for a, to in (("forearm", "upper_arm%s"), ("twist", "upper_arm%s"))]
    for title, (points, tris, values) in (("jersey_round", round_neck), ("jersey_vee", vee)):
        normals = body.normals_of(points, tris)
        shade = bake_shading(points, normals, dressed((points, tris), shorts))
        without = arms + [("thigh_L", "pelvis"), ("thigh_R", "pelvis")]
        weights = cloth_weights(figure, points, tris, without, 10)
        # What is tucked in stays with the shorts, however he bends.
        waist = figure.bones["pelvis"][1][2] + 0.055
        tucked = smoothstep(waist + 0.030, waist + 0.004, points[:, 2])[:, None]
        weights = weights * (1 - tucked) + cloth_weights(figure, points, tris, without + [("spine", "pelvis")], 14) * tucked
        add(title, points, tris, values[:, [0, 1]], np.column_stack([values[:, 2], zero(len(points))]), np.column_stack([shade, values[:, 3] * 10, values[:, 4] * 10]), names, weights, rig)
    for title, (points, tris, values) in lengths.items():
        shade = bake_shading(points, body.normals_of(points, tris), dressed(round_neck, (points, tris)))
        weights = cloth_weights(figure, points, tris, ([("shin_L", "thigh_L"), ("shin_R", "thigh_R")] if title != "long" else []) + [("spine", "pelvis")], 14)
        add("shorts_" + title, points, tris, values[:, [0, 1]], np.column_stack([values[:, 2], points[:, 0]]), np.column_stack([shade, values[:, 3] * 10, values[:, 4] * 10]), names, weights, rig, 17000)

    for side, (points, tris, values) in zip("LR", both(sock)):
        shade = bake_shading(points, body.normals_of(points, tris), tree)
        weights = cloth_weights(figure, points, tris, [("toe_" + side, "foot_" + side)], 2)
        add("sock_" + side, points, tris, values[:, [0, 1]], values[:, [2, 3]], np.column_stack([shade] * 3), names, weights, rig, 3400)
    for title, *part in shoes:
        for side, (points, tris, values) in zip("LR", both(part)):
            shade = bake_shading(points, body.normals_of(points, tris), tree)
            add("%s_%s" % (title, side), points, tris, values[:, [0, 1]], values[:, [2, 3]], np.column_stack([shade, values[:, 4] * (10 if title == "shoe" else 1), shade]), names, shoe_weights(figure, points, side), rig, {"shoe": 9600, "lace": 1500}.get(title, 0))

    # Name, along which limb, from where to where, and how far off the skin.
    for title, limb, low, high, gap in (("arm_sleeve", 0, 0.15, 0.965, 0.0016), ("leg_sleeve", 1, 0.22, 0.90, 0.0018), ("knee_pad", 1, 0.415, 0.610, 0.0070), ("wristband_short", 0, 0.925, 0.975, 0.0045), ("wristband_medium", 0, 0.885, 0.975, 0.0050), ("wristband_long", 0, 0.780, 0.975, 0.0042), ("ankle_brace", 1, 0.835, 0.955, 0.0060), ("elbow_pad", 0, 0.40, 0.63, 0.0045)):
        for side, sign in (("L", 1), ("R", -1)):
            points, tris, values = body.cover(figure, detail["uv"][:, limb], low, high, gap, sign, gap > 0.003)
            shade = bake_shading(points, body.normals_of(points, tris), tree)
            weights = cloth_weights(figure, points, tris, [], 1)
            add("%s_%s" % (title, side), points, tris, values[:, [0, 1]], values[:, [2, 3]], np.column_stack([shade] * 3), names, weights, rig)

    if preview:
        views(preview, "rest", [("front", 0), ("quarter", 38), ("side", 90), ("back", 180)], full=True)
    rigging.animate(rig, figure)
    if preview:
        ball = body.make_object("PreviewBall", *body.subdivided(*blob((0, 0, 0), (rigging.BALL,) * 3), 1))
        ball.data.materials.append(make_material("ball"))
        ball.parent, ball.parent_type, ball.parent_bone = rig, "BONE", "ball"
        ball.location = (0, -0.1, 0)
        for name, at in rigging.PREVIEWS:
            rig.animation_data.action = bpy.data.actions[name]
            bpy.context.scene.frame_set(at)
            views(preview, "%s_%d" % (name, at), [("front", 25)], full=True)
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    rigging.write_data(figure, os.path.join(OUTPUT, "rig.json"))
    wanted = [rig] + [o for o in bpy.data.objects if o.parent == rig and o.name != "PreviewBall"]
    for obj in list(bpy.data.objects):
        if obj not in wanted:
            bpy.data.objects.remove(obj)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUTPUT, "player.glb"), export_format="GLB", export_vertex_color="ACTIVE", export_yup=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=False, export_def_bones=False)
    print("exported player")


def shoe_weights(figure, points, side):
    names, sign = figure.names, 1 if side == "L" else -1
    ball, ankle = figure.bones["toe_" + side][1], figure.bones["foot_" + side][1]
    found = np.zeros((len(points), len(names)))
    toe = smoothstep(ball[1] + 0.022, ball[1] - 0.022, points[:, 1])
    leg = smoothstep(ankle[2] - 0.005, ankle[2] + 0.055, points[:, 2]) * 0.85
    found[:, names.index("toe_" + side)] = toe
    found[:, names.index("shin_" + side)] = leg * (1 - toe)
    found[:, names.index("foot_" + side)] = (1 - leg) * (1 - toe)
    return found


def skin_detail(figure):
    """Where each point of the skin is along the limbs, and what kind of skin it is."""
    p, n = figure.points, figure.normals
    uv = np.full((len(p), 2), -1.0)
    limb = {"arm": np.zeros(len(p)), "leg": np.zeros(len(p))}
    special = np.zeros((len(p), 2))
    column = figure.names.index
    for s, sign in (("_L", 1), ("_R", -1)):
        mine = p[:, 0] * sign > 0
        for k, (upper, lower, end) in enumerate((("upper_arm", "forearm", "hand"), ("thigh", "shin", "foot"))):
            a, b, c = figure.bones[upper + s][1], figure.bones[lower + s][1], figure.bones[end + s][1]
            first = (p - a) @ (b - a) / ((b - a) @ (b - a))
            second = (p - b) @ (c - b) / ((c - b) @ (c - b))
            joint = smoothstep(0.90, 1.10, first)
            along = np.where(first < 1, first * 0.5 * (1 - joint) + (0.5 + second * 0.5) * joint, 0.5 + np.maximum(second, 0) * 0.5)
            held = figure.w[:, [column(upper + s), column(lower + s), column(end + s)] + ([column("twist" + s)] + [i for i, name in enumerate(figure.names) if name.split("_")[0] in body.FINGERS and name.endswith(s)] if k == 0 else [column("toe" + s)])].sum(axis=1)
            uv[:, k] = np.where(mine & (held > 0.02), along, uv[:, k])
        # Palms, by which way the skin faces, and the wrinkled skin of the knuckles, elbows and knees.
        hand = [i for i, name in enumerate(figure.names) if name.endswith(s) and (name.startswith("hand") or name.split("_")[0] in body.FINGERS)]
        share = figure.w[:, hand].sum(axis=1)
        palm = figure.palm(s)
        special[:, 0] = np.maximum(special[:, 0], share * smoothstep(-0.10, 0.45, n @ palm))
        spots = [(figure.bones["forearm" + s][1], 0.040, 1.0), (figure.bones["shin" + s][1], 0.055, 1.0)] + [(figure.bones["%s_%d%s" % (f, k, s)][1], 0.010, 0.8) for f in body.FINGERS for k in (1, 2, 3)]
        for spot, size, much in spots:
            outward = 1.0 - special[:, 0]
            back = smoothstep(-0.1, 0.5, n[:, 1]) if size == 0.040 else (smoothstep(0.1, 0.6, -n[:, 1]) if size == 0.055 else outward)
            special[:, 1] = np.maximum(special[:, 1], much * back * np.exp(-(np.linalg.norm(p - spot, axis=1) / size) ** 4))
    # Where fingers are taped: the first two parts of the middle and ring fingers.
    taped = figure.w[:, [i for i, name in enumerate(figure.names) if name.split("_")[0] in ("middle", "ring") and name.split("_")[1] in "12"]].sum(axis=1)
    special = np.column_stack([special, 1.0 - smoothstep(0.80, 0.97, taped)])
    # Above the hips the second value is the height instead, counted down from -1.
    trunk = (uv[:, 1] < 0) | (p[:, 2] > 1.25)
    uv[:, 1] = np.where(trunk, -1.0 - p[:, 2], uv[:, 1])
    return {"uv": uv, "uv2": np.column_stack([p[:, 0], p[:, 1]]), "color": special}


# --- Pictures to look at while working ---

def views(folder, label, angles, full=True, target=None, away=4.6, size=(560, 900)):
    scene = bpy.context.scene
    if "PreviewCamera" not in bpy.data.objects:
        camera = bpy.data.objects.new("PreviewCamera", bpy.data.cameras.new("PreviewCamera"))
        scene.collection.objects.link(camera)
        scene.camera = camera
        for name, energy, direction in (("Key", 3.0, (-0.6, 0.8, -1)), ("Fill", 0.9, (0.9, 0.3, -0.4)), ("Rim", 2.0, (0.2, -1, -0.5))):
            light = bpy.data.objects.new(name, bpy.data.lights.new(name, "SUN"))
            light.data.energy = energy
            light.rotation_euler = Vector(direction).to_track_quat("-Z", "Y").to_euler()
            scene.collection.objects.link(light)
        world = bpy.data.worlds.new("World")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs[0].default_value = (0.45, 0.5, 0.56, 1)
        world.node_tree.nodes["Background"].inputs[1].default_value = 0.5
        scene.world = world
        scene.view_settings.view_transform = "Standard"
        for obj in scene.objects:
            if obj.name.startswith(("jersey_vee", "shorts_short", "shorts_long", "ankle_brace", "arm_sleeve", "leg_sleeve", "knee_pad", "wristband", "elbow_pad")):
                obj.hide_render = True
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.camera.data.lens = 60
    middle = Vector(target or (0, 0, 1.05))
    for name, angle in angles:
        a = math.radians(angle)
        scene.camera.location = middle + Vector((math.sin(a) * away, -math.cos(a) * away, 0.15))
        scene.camera.rotation_euler = (middle - scene.camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(folder, "%s_%s.png" % (label, name))
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    arguments = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    known = ["player", "heads"]
    kinds = [a for a in arguments if a in known] or known
    folders = [a for a in arguments if a not in known]
    if folders:
        # Blender's launcher hides printed text, so keep a log next to the previews.
        sys.stdout = sys.stderr = open(os.path.join(folders[0], "%s_log.txt" % "_".join(kinds)), "w", buffering=1)
    try:
        os.makedirs(OUTPUT, exist_ok=True)
        for item in kinds:
            if item == "heads":
                import build_heads
                build_heads.build(OUTPUT, bake_shading, tree_of)
            else:
                build_player(folders[0] if folders else None)
        print("DONE")
    except BaseException:
        traceback.print_exc()
        print("FAILED")
