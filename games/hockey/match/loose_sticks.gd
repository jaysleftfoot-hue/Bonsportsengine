class_name LooseSticks
extends Node3D
## Draws the sticks that broke or got away in a live game. Each is made from the stick of whoever lost it, with his own colours
## and tape, and sets off from where that was drawn.

## How long a piece takes from where it was in his hands to where the game has it, in seconds.
const COMES_LOOSE := 0.3
## How many are kept once they are off the ice, for replays.
const KEPT := 12
## How far the blade curves away from the shaft, in metres.
const BLADE := 0.07


class Drawn:
	var piece: LiveSticks.Piece
	var node: MeshInstance3D
	var owner: SkaterFigure
	var size := 1.0
	var from := Transform3D()
	var left := COMES_LOOSE
	## Whose hand it is in: his own, or that of the official who picked it up.
	var hand: SkaterFigure
	## One that fell with its player, how far he is down to it and how far up with it again.
	var drop := StickDrop.new()
	var down := 0.0
	var up := 0.0
	var since := 0.0


var _view: Node3D
var _all := {}
## Whole ones by whose they are, made before they are needed.
var _whole := {}


func setup(view: Node3D) -> void:
	_view = view
	var everyone: Dictionary = view._crew.along_with(view._figures)
	for id: int in everyone:
		var figure: SkaterFigure = everyone[id]
		# Once a figure stands the way it is drawn, whatever is in its hand goes along.
		figure.skeleton().skeleton_updated.connect(_go_along.bind(figure))
	_get_ready()


## Has everything a loose stick needs drawn once under the ice, so that the first one doesn't hold up the picture.
func _get_ready() -> void:
	for figure: SkaterFigure in _view._figures.values():
		if figure.is_goalie():
			continue
		var first := MeshInstance3D.new()
		first.mesh = figure.stick_mesh("shaft", 0.9)
		var second := MeshInstance3D.new()
		second.mesh = first.mesh
		figure.show_stick(false)
		for node: MeshInstance3D in [first, second]:
			node.position = Vector3(0, -1.5, 0)
			node.extra_cull_margin = 100.0
			add_child(node)
		for surface in second.mesh.get_surface_count():
			second.set_surface_override_material(surface, SkaterFigure._gone)
		figure.show_stick(true)
		for i in 3:
			await get_tree().process_frame
		first.queue_free()
		second.queue_free()
		break
	for figure: SkaterFigure in _view._figures.values():
		if not figure.is_goalie():
			_mesh_of(figure, "whole", 0.0)
			await get_tree().process_frame


func _mesh_of(figure: SkaterFigure, part: String, cut: float) -> ArrayMesh:
	if part != "whole":
		return figure.stick_mesh(part, cut)
	if not _whole.has(figure):
		_whole[figure] = figure.stick_mesh(part, cut)
	return _whole[figure]


func draw(sim: LiveDirector, ahead: float, time: float) -> void:
	var there := sim.live.sticks.pieces
	if there.is_empty() and _all.is_empty():
		return
	for piece in there:
		if not _all.has(piece.number):
			_make(piece)
	for number: int in _all.keys():
		var one: Drawn = _all[number]
		one.node.visible = one.piece in there
		if not one.node.visible:
			one.hand = null
			if _all.size() > KEPT:
				one.node.queue_free()
				_all.erase(number)
			continue
		if one.piece.fell and not one.piece.carried:
			_draw_fallen(one, sim, ahead, time)
			continue
		var was := one.hand
		one.hand = one.owner if one.piece.held > 0.0 else (_view._crew.along_with({})[-1 - one.piece.carried_by] if one.piece.carried else null)
		if one.hand != was:
			one.from = one.node.transform
			one.left = COMES_LOOSE
		one.left = maxf(one.left - time, 0.0)
		if one.hand == null:
			one.node.transform = _eased(one, _lying(one, ahead))


## One that its player let go of when he was knocked down. See StickDrop.
func _draw_fallen(one: Drawn, sim: LiveDirector, ahead: float, time: float) -> void:
	var piece := one.piece
	var half := piece.length() * 0.5
	var reaches := sim.live.sticks.dropped.reaches(piece.player)
	var takes := reaches.y > 0.0
	one.down = move_toward(one.down, 0.0 if takes else reaches.x, time / (reaches.x if takes else DroppedSticks.BENDS * 0.8))
	one.since += time
	one.up = move_toward(one.up, 1.0, time / reaches.x) if takes else 0.0
	if piece.held > 0.0:
		one.hand = one.owner
	else:
		var to := _lying(one, ahead)
		if one.hand:
			one.drop.lets_go(one.node.transform, to, half, piece.air)
		one.hand = null
		one.node.transform = one.drop.falls(to, half, BLADE, _view._figures.values(), Vector3(piece.vel.x, 0, piece.vel.y), time)
	one.owner.reaches_down(one.node.transform, one.down)


func _make(piece: LiveSticks.Piece) -> void:
	var one := Drawn.new()
	one.piece = piece
	one.owner = _view._figures[piece.player.id]
	one.node = MeshInstance3D.new()
	one.node.mesh = _mesh_of(one.owner, piece.part, piece.cut)
	add_child(one.node)
	one.node.transform = one.owner.stick_drawn if piece.fell and one.owner.stick_drawn != Transform3D() else one.owner.stick_place()
	one.size = one.node.transform.basis.get_scale().y
	one.from = one.node.transform
	one.hand = one.owner if piece.fell else null
	_all[piece.number] = one


func _eased(one: Drawn, to: Transform3D) -> Transform3D:
	return to if one.left <= 0.0 else one.from.interpolate_with(to, 1.0 - smoothstep(0.0, 1.0, one.left / COMES_LOOSE))


## Flat on the ice, or turning over in the air. On the mesh the shaft runs along y, and the blade curves towards -x.
func _lying(one: Drawn, ahead: float) -> Transform3D:
	var piece := one.piece
	var at := piece.pos + piece.vel * ahead
	var turn := Vector2.from_angle(piece.turn + piece.spin * ahead)
	var along := Vector3(turn.x, 0, turn.y)
	var down := Vector3.DOWN
	var half := piece.length() * 0.5
	var high := 0.012
	if piece.up > 0.0:
		var over := TAU * piece.flips * clampf(1.0 - (piece.air - ahead) / maxf(piece.air_all, 0.01), 0.0, 1.0)
		var tip := along.cross(Vector3.UP)
		along = along.rotated(tip, over)
		down = down.rotated(tip, over)
		# An end that points down doesn't go through the ice.
		high += maxf(piece.up + piece.rise * ahead, half * absf(along.y))
	var basis := Basis(down, along, down.cross(along))
	var middle := half + (piece.cut if piece.part == "blade" else 0.0)
	return Transform3D(basis.scaled(Vector3.ONE * one.size), Vector3(at.x, high, at.y) - along * middle * one.size)


func _go_along(figure: SkaterFigure) -> void:
	if _all.is_empty():
		return
	for number: int in _all:
		var one: Drawn = _all[number]
		if one.hand != figure or not one.node.visible:
			continue
		if figure == one.owner:
			one.node.transform = figure.stick_place() if one.up <= 0.0 else one.drop.comes_up(figure.stick_place(), figure.top_fist(), one.up, figure, _view._figures.values(), one.since)
			one.since = 0.0
		else:
			var hand := figure.hand_place()
			var basis := Basis(hand.basis.y, hand.basis.z, hand.basis.y.cross(hand.basis.z)).orthonormalized().scaled(Vector3.ONE * one.size)
			var middle := one.piece.length() * 0.5 + (one.piece.cut if one.piece.part == "blade" else 0.0)
			one.node.transform = _eased(one, Transform3D(basis, hand.origin - basis.y * middle))


# --- For replays ---

## Where all of them are, by number.
func places() -> Dictionary:
	var all := {}
	for number: int in _all:
		if _all[number].node.visible:
			all[number] = _all[number].node.transform
	return all


## Puts them where they were, and hides the rest.
func put(places_then: Dictionary) -> void:
	for number: int in _all:
		var node: MeshInstance3D = _all[number].node
		node.visible = places_then.has(number)
		if node.visible:
			node.transform = places_then[number]


static func between(one: Dictionary, two: Dictionary, share: float) -> Dictionary:
	var all := {}
	for number: int in one:
		all[number] = (one[number] as Transform3D).interpolate_with(two[number], share) if two.has(number) else one[number]
	return all


# --- Making them ---

## What it looks like inside where it broke.
static var _torn: StandardMaterial3D


## A stick, or the part of it above ("shaft") or below ("blade") where it broke. `surfaces` are the arrays of each surface with its
## material, and `into` takes them to the bone, where the shaft runs along y from the end he holds.
static func build(surfaces: Array, into: Transform3D, part: String, cut: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var turns := into.basis.inverse().transposed()
	var edge := PackedVector3Array()
	var least := Vector3.ONE * INF
	var most := -least
	for pair: Array in surfaces:
		var from: Array = pair[0]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var spots: PackedVector3Array = into * (from[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var normals := PackedVector3Array()
		for normal in from[Mesh.ARRAY_NORMAL] as PackedVector3Array:
			normals.append((turns * normal).normalized())
		var colors: PackedColorArray = from[Mesh.ARRAY_COLOR].duplicate()
		var uvs: PackedVector2Array = from[Mesh.ARRAY_TEX_UV].duplicate()
		var uv2s: PackedVector2Array = from[Mesh.ARRAY_TEX_UV2].duplicate()
		var index: PackedInt32Array = from[Mesh.ARRAY_INDEX]
		if part != "whole":
			# Broken at a slant, never straight across. Above 0 is what stays.
			var sign_of := 1.0 if part == "blade" else -1.0
			var off := PackedFloat32Array()
			for spot in spots:
				off.append(sign_of * (spot.y - cut - spot.x * 1.4 - spot.z * 0.9))
			var kept := PackedInt32Array()
			for t in range(0, index.size(), 3):
				var inside := int(off[index[t]] > 0.0) + int(off[index[t + 1]] > 0.0) + int(off[index[t + 2]] > 0.0)
				if inside == 3:
					kept.append_array(index.slice(t, t + 3))
				elif inside > 0:
					var ring := PackedInt32Array()
					for corner in 3:
						var a := index[t + corner]
						var b := index[t + (corner + 1) % 3]
						if off[a] > 0.0:
							ring.append(a)
						if (off[a] > 0.0) != (off[b] > 0.0):
							var share := off[a] / (off[a] - off[b])
							ring.append(spots.size())
							spots.append(spots[a].lerp(spots[b], share))
							normals.append(normals[a].lerp(normals[b], share).normalized())
							colors.append(colors[a].lerp(colors[b], share))
							uvs.append(uvs[a].lerp(uvs[b], share))
							uv2s.append(uv2s[a].lerp(uv2s[b], share))
							edge.append(spots[-1])
					for i in range(1, ring.size() - 1):
						kept.append_array([ring[0], ring[i], ring[i + 1]])
			index = kept
		if index.is_empty():
			continue
		for corner in index:
			least = least.min(spots[corner])
			most = most.max(spots[corner])
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		arrays[Mesh.ARRAY_INDEX] = index
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, pair[1])
	if edge.size() >= 3:
		_close(mesh, edge, 1.0 if part == "shaft" else -1.0)
	# The half that is gone still has its corners in there, which aren't drawn.
	mesh.custom_aabb = AABB(least, most - least).grow(0.01)
	return mesh


## Fills in the broken end, with a few splinters standing out of it.
static func _close(mesh: ArrayMesh, edge: PackedVector3Array, way: float) -> void:
	var middle := Vector3.ZERO
	for spot in edge:
		middle += spot / edge.size()
	var ring := Array(edge)
	ring.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2(a.z - middle.z, a.x - middle.x) < atan2(b.z - middle.z, b.x - middle.x))
	var spots := PackedVector3Array()
	for i in ring.size():
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % ring.size()]
		var top := middle.lerp((a + b) * 0.5, 0.45) + Vector3(0, way * (0.012 + 0.045 * fposmod(sin(i * 12.99) * 437.5, 1.0)), 0)
		spots.append_array([a, b, top, b, middle, top, middle, a, top])
	var normals := PackedVector3Array()
	normals.resize(spots.size())
	normals.fill(Vector3(0, way, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _torn == null:
		_torn = StandardMaterial3D.new()
		_torn.albedo_color = Color(0.20, 0.19, 0.18)
		_torn.roughness = 0.95
		_torn.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(mesh.get_surface_count() - 1, _torn)
