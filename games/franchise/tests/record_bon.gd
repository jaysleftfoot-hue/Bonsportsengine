extends SceneTree
## Records the draft show for games with players of their own: Commissioner Bon with everything he wears and does, and how a
## drafted player walks out and waves. -- <folder of the stage in that game>. Run with --fixed-fps 30. It writes bon.scn and
## walk.res. Needed again only when Bon, his moves or the way over the stage change.

const STEPS := 30.0 ## Pictures a second.
const STAYS := 9.0 ## How long he is recorded after the player has arrived. The end of it goes round.

var stage: DraftStage
var poses := {}


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w := World.make("baseball", false, "", 77)
	app.show_world(w)
	var club: Club = w.clubs[0]
	# Somebody of usual size who bats right.
	var who: Man = null
	for man: Man in club.men:
		if who == null or absf(man.height - 73) < absf(who.height - 73):
			who = man
	stage = app.show_stage(func() -> Array: return [1, club, who], true)
	while not stage.ready_to_show or stage._busy:
		await process_frame
	var bon := stage._bon
	var man := stage._figure
	var ends := stage._arrives + STAYS
	watch(bon.skeleton)
	watch(man.figure.skeleton)
	var host := take_of(bon.skeleton)
	var walk := take_of(man.figure.skeleton)
	var mouths: Array = []
	var cards: Array = []
	var places: Array = []
	while stage.clock < ends:
		await process_frame
		await RenderingServer.frame_post_draw
		note(host, bon.skeleton)
		note(walk, man.figure.skeleton)
		mouths.append([stage.clock, bon._mouth])
		cards.append([stage.clock, bon._card.visible, bon._card.transform])
		places.append([stage.clock, man.position, man.rotation.y])
	print("RECORDED %d pictures, %.2f seconds, he arrives at %.2f" % [mouths.size(), stage.clock, stage._arrives])
	save_walk(folder, walk, places, man)
	save_bon(folder, host, mouths, cards, bon)
	quit()


func watch(skeleton: Skeleton3D) -> void:
	skeleton.skeleton_updated.connect(func() -> void:
		var now: Array = []
		for bone in skeleton.get_bone_count():
			now.append([skeleton.get_bone_pose_rotation(bone), skeleton.get_bone_pose_position(bone), skeleton.get_bone_global_pose(bone)])
		poses[skeleton] = now)


func take_of(_skeleton: Skeleton3D) -> Dictionary:
	return {"at": [], "poses": []}


func note(take: Dictionary, skeleton: Skeleton3D) -> void:
	if poses.has(skeleton):
		take["at"].append(stage.clock)
		take["poses"].append(poses[skeleton])


## The walk, for a skeleton of any other size: how far every bone has turned from where it points in the model, and how high the
## hips are as a share of how high they are when he stands.
func save_walk(folder: String, take: Dictionary, places: Array, man: BallActor) -> void:
	var skeleton: Skeleton3D = man.figure.skeleton
	var kept := Resource.new()
	var names := PackedStringArray()
	var rests := {}
	for bone in skeleton.get_bone_count():
		names.append(skeleton.get_bone_name(bone))
		rests[skeleton.get_bone_name(bone)] = skeleton.get_bone_global_rest(bone)
	var turns: Array[PackedVector4Array] = []
	var hips := PackedVector3Array()
	var hip := skeleton.find_bone("pelvis")
	# In metres, as seen from the spot he stands on.
	var to_him := man.global_transform.affine_inverse() * skeleton.global_transform
	var feet: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var knees: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for now: Array in take["poses"]:
		var row := PackedVector4Array()
		for bone in now.size():
			var turned: Quaternion = ((now[bone][2] as Transform3D).basis.orthonormalized() * skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()).get_rotation_quaternion()
			row.append(Vector4(turned.x, turned.y, turned.z, turned.w))
		turns.append(row)
		hips.append(to_him * (now[hip][2] as Transform3D).origin)
		for side in 2:
			feet[side].append(to_him * (now[skeleton.find_bone(["foot_L", "foot_R"][side])][2] as Transform3D).origin)
			knees[side].append(to_him * (now[skeleton.find_bone(["shin_L", "shin_R"][side])][2] as Transform3D).origin)
	kept.set_meta("names", names)
	kept.set_meta("rests", rests)
	kept.set_meta("at", PackedFloat32Array(take["at"]))
	kept.set_meta("turns", turns)
	kept.set_meta("hips", hips)
	kept.set_meta("feet", feet)
	kept.set_meta("knees", knees)
	kept.set_meta("to_him", to_him)
	kept.set_meta("rest_hip", to_him * skeleton.get_bone_global_rest(hip).origin)
	print("to him ", to_him, " hips ", hips[0], hips[-1], " foot ", feet[0][-1])
	kept.set_meta("places", places)
	kept.set_meta("arrives", stage._arrives)
	print("walk saved: ", ResourceSaver.save(kept, folder + "/walk.res", ResourceSaver.FLAG_COMPRESS), " bones ", names.size(), " ", names)


func save_bon(folder: String, take: Dictionary, mouths: Array, cards: Array, bon: Commissioner) -> void:
	var top := Node3D.new()
	top.name = "Bon"
	var from := bon.skeleton
	var bones := Skeleton3D.new()
	bones.name = "Skeleton"
	for bone in from.get_bone_count():
		bones.add_bone(from.get_bone_name(bone))
	for bone in from.get_bone_count():
		bones.set_bone_parent(bone, from.get_bone_parent(bone))
		bones.set_bone_rest(bone, from.get_bone_rest(bone))
		bones.set_bone_pose_position(bone, from.get_bone_pose_position(bone))
		bones.set_bone_pose_rotation(bone, from.get_bone_pose_rotation(bone))
		bones.set_bone_pose_scale(bone, from.get_bone_pose_scale(bone))
	bones.transform = bon.global_transform.affine_inverse() * from.global_transform
	top.add_child(bones)
	bones.owner = top
	var head: MeshInstance3D = bon.looks.head
	for part: MeshInstance3D in bon.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() and part != bon._card or part.mesh == null or part == head:
			continue
		var made := copy_of(part, part.mesh, String(part.name))
		if part == bon._card:
			top.add_child(made)
			made.transform = part.transform
			made.name = "Card"
		else:
			place(bones, made, part, from)
		made.owner = top
		print("  part ", part.name, " skin ", part.skin != null, " parent ", part.get_parent().name, " points ", part.mesh.get_faces().size() / 3)
	for i in bon._mouths.size():
		var made := copy_of(head, bon._mouths[i], "Head%d" % i)
		for surface in made.mesh.get_surface_count():
			var part := bon._mouths[i].surface_get_material(surface).resource_name
			made.set_surface_override_material(surface, own(bon._paint.get(part, bon.looks._teeth() if part == "teeth" else head.get_surface_override_material(surface))))
		place(bones, made, head, from)
		made.visible = i == 0
		made.owner = top
	var clip := Animation.new()
	clip.length = take["at"][-1]
	for bone in from.get_bone_count():
		var name := from.get_bone_name(bone)
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath("Skeleton:" + name))
		var moves := false
		var at: Array = take["at"]
		var first: Vector3 = take["poses"][0][bone][1]
		for i in at.size():
			clip.rotation_track_insert_key(track, at[i], take["poses"][i][bone][0])
			moves = moves or first.distance_to(take["poses"][i][bone][1]) > 0.0002
		if moves:
			track = clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(track, NodePath("Skeleton:" + name))
			for i in at.size():
				clip.position_track_insert_key(track, at[i], take["poses"][i][bone][1])
	for i in bon._mouths.size():
		var track := clip.add_track(Animation.TYPE_VALUE)
		clip.track_set_path(track, NodePath("Skeleton/Head%d:visible" % i))
		clip.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
		var last := -1
		for one: Array in mouths:
			var on := int(one[1] == i)
			if on != last:
				clip.track_insert_key(track, one[0] if last >= 0 else 0.0, on == 1)
				last = on
	var shows := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(shows, NodePath("Card:visible"))
	clip.value_track_set_update_mode(shows, Animation.UPDATE_DISCRETE)
	var moved := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(moved, NodePath("Card"))
	var turned := clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(turned, NodePath("Card"))
	var was := -1
	for one: Array in cards:
		if int(one[1]) != was:
			clip.track_insert_key(shows, one[0] if was >= 0 else 0.0, one[1])
			was = int(one[1])
		if one[1]:
			clip.position_track_insert_key(moved, one[0], (one[2] as Transform3D).origin)
			clip.rotation_track_insert_key(turned, one[0], (one[2] as Transform3D).basis.get_rotation_quaternion())
	clip.optimize(0.0005, 0.0005, 4)
	var all := AnimationLibrary.new()
	all.add_animation("show", clip)
	var player := AnimationPlayer.new()
	player.name = "Moves"
	top.add_child(player)
	player.owner = top
	player.add_animation_library("", all)
	var packed := PackedScene.new()
	print("packed ", packed.pack(top), " saved ", ResourceSaver.save(packed, folder + "/bon.scn", ResourceSaver.FLAG_COMPRESS))
	for path in ResourceLoader.get_dependencies(folder + "/bon.scn"):
		print("STILL NEEDS ", path)


func place(bones: Skeleton3D, made: MeshInstance3D, part: MeshInstance3D, from: Skeleton3D) -> void:
	var holder := part.get_parent()
	if holder is BoneAttachment3D:
		var made_holder := BoneAttachment3D.new()
		made_holder.name = "On" + String(part.name)
		bones.add_child(made_holder)
		made_holder.owner = bones.owner
		made_holder.bone_name = (holder as BoneAttachment3D).bone_name
		made_holder.add_child(made)
		made.transform = part.transform
	else:
		bones.add_child(made)
		made.transform = from.global_transform.affine_inverse() * part.global_transform
		if part.skin:
			made.skin = part.skin.duplicate()
			made.skeleton = NodePath("..")


func copy_of(part: MeshInstance3D, mesh: Mesh, name: String) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = name
	# A copy keeps the simpler versions for far away.
	var body: Mesh = mesh.duplicate()
	if body is ArrayMesh:
		(body as ArrayMesh).shadow_mesh = null
	for surface in mesh.get_surface_count():
		body.surface_set_material(surface, null)
	made.mesh = body
	for surface in mesh.get_surface_count():
		made.set_surface_override_material(surface, own(part.get_active_material(surface)))
	made.cast_shadow = part.cast_shadow
	return made


var _own := {}


## A material that needs no other file: its pictures and the words of its shader go with it.
func own(material: Material) -> Material:
	if material == null:
		return null
	if _own.has(material):
		return _own[material]
	var made: Material = material.duplicate()
	_own[material] = made
	if made is ShaderMaterial:
		var shader := (material as ShaderMaterial).shader
		if not _own.has(shader):
			var whole := Shader.new()
			whole.code = expanded(shader.code, shader.resource_path.get_base_dir(), {})
			_own[shader] = whole
		(made as ShaderMaterial).shader = _own[shader]
		for one: Dictionary in shader.get_shader_uniform_list():
			var value: Variant = (material as ShaderMaterial).get_shader_parameter(one["name"])
			if value is Texture2D:
				value = picture(value)
			if value != null:
				(made as ShaderMaterial).set_shader_parameter(one["name"], value)
	for one in made.get_property_list():
		if made is BaseMaterial3D and made.get(one["name"]) is Texture2D:
			made.set(one["name"], picture(made.get(one["name"])))
	if made.next_pass:
		made.next_pass = own(material.next_pass)
	return made


func picture(from: Texture2D) -> Texture2D:
	if not _own.has(from):
		var image := from.get_image()
		print("  picture ", from.resource_path, " ", image.get_size(), " ", image.get_format())
		if image.is_compressed():
			image.decompress()
		if not image.has_mipmaps():
			image.generate_mipmaps()
		image.compress(Image.COMPRESS_BPTC)
		_own[from] = ImageTexture.create_from_image(image)
	return _own[from]


func expanded(code: String, folder: String, seen: Dictionary) -> String:
	var lines := PackedStringArray()
	for line in code.split("\n"):
		if line.begins_with("#include"):
			var path := line.get_slice("\"", 1)
			if not path.begins_with("res://"):
				path = folder + "/" + path
			if not seen.has(path):
				seen[path] = true
				lines.append(expanded((load(path) as ShaderInclude).code, path.get_base_dir(), seen))
		else:
			lines.append(line)
	return "\n".join(lines)
