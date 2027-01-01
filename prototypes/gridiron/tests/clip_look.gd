extends SceneTree
## Still pictures of chosen moments, close up and from four sides at once. Words: run|pass seed=N at=1.22,2.10 of=ball|ID:bone [far=1.2] [alone] [with=ID,ID] [name=x] [side=degrees,...] [high=0.2] [steps=N pictures in a row per time]
## sack: the passer keeps the ball until they have him, and the times count from there (-0.3,0,0.2).
## Sides are degrees round him from straight ahead, to his right.
var crew: PlayCrew
var snap: Snap
var times: Array = []
var of := "ball"
var far := 1.3
var alone := false
var with: Array = []
var name := "look"
var sides: Array = [20, 80, 130, 200]
var high := 0.25
var steps := 1
var n := 0
var wait := 0
var shot := 0
var made := 0
var left := 0
var sack := false
var cameras: Array[Camera3D] = []
var views: Array[SubViewport] = []

func _initialize() -> void:
	var kind := "run"; var seed_ := 1
	for w in OS.get_cmdline_user_args():
		if w in ["run", "pass"]: kind = w
		elif w == "alone": alone = true
		elif w == "sack":
			sack = true
			kind = "pass"
		else:
			var v := w.get_slice("=", 1)
			match w.get_slice("=", 0):
				"seed": seed_ = int(v)
				"at": times = Array(v.split(",")).map(func(x: String) -> float: return float(x))
				"of": of = v
				"far": far = float(v)
				"with": with = Array(v.split(",")).map(func(x: String) -> int: return int(x))
				"name": name = v
				"side": sides = Array(v.split(",")).map(func(x: String) -> int: return int(x))
				"high": high = float(v)
				"steps": steps = int(v)
	if sack:
		snap = Snap.new(seed_, kind)
		while snap.crowd.held(snap.man_at("QB")) == 0 and snap.time < 15.0: _waits(); snap.step()
		var then := snap.time
		times = times.map(func(t: float) -> float: return t + then)
	snap = Snap.new(seed_, kind); crew = PlayCrew.new(snap)
	root.add_child(Stadium.new()); root.add_child(crew)
	for i in sides.size():
		var v := SubViewport.new(); v.size = Vector2i(480, 480); v.render_target_update_mode = SubViewport.UPDATE_DISABLED; v.msaa_3d = Viewport.MSAA_4X
		root.add_child(v); v.world_3d = root.world_3d
		var c := Camera3D.new(); c.fov = 30.0; c.near = 0.05; c.far = 900.0; v.add_child(c); c.current = true
		views.append(v); cameras.append(c)
	left = steps

func _process(_d: float) -> bool:
	n += 1
	if n < 6: return false
	if wait > 0:
		wait -= 1
		if wait == 0:
			var all := Image.create(480 * views.size(), 480, false, Image.FORMAT_RGB8)
			for i in views.size():
				var one := views[i].get_texture().get_image(); one.convert(Image.FORMAT_RGB8)
				all.blit_rect(one, Rect2i(0, 0, 480, 480), Vector2i(480 * i, 0))
				views[i].render_target_update_mode = SubViewport.UPDATE_DISABLED
			all.save_png("res://out/%s_%02d.png" % [name, made]); print("LOOK %s_%02d.png t %.3f" % [name, made, snap.time]); made += 1
			left -= 1
			if left <= 0: times.pop_front(); left = steps
			if times.is_empty(): quit(); return true
			if steps > 1 and left < steps: _step()
		return false
	while snap.time < times[0] - 0.004: _step()
	var who: int = snap.ball.holder.id if of == "ball" and snap.ball.holder else 6 if of == "ball" else int(of.get_slice(":", 0))
	var spot := crew.ball.global_position
	if of != "ball":
		var sk := crew.men[who].wearer.skeleton
		spot = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(of.get_slice(":", 1)))).origin
	for m in snap.crowd.men: crew.men[m.id].visible = not alone or m.id == who or m.id in with
	var ahead := snap.crowd.men[who].facing.z; ahead.y = 0; ahead = ahead.normalized()
	for i in sides.size():
		var way := ahead.rotated(Vector3.UP, -deg_to_rad(sides[i]))
		cameras[i].global_position = spot + (way + Vector3.UP * high).normalized() * far / 0.54 * 1.0
		cameras[i].global_position.y = maxf(cameras[i].global_position.y, 0.06)
		cameras[i].look_at(spot)
		views[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS
	wait = 3
	return false

func _waits() -> void:
	if sack and not snap._covers_up and snap.crowd.held(snap.man_at("QB")) == 0:
		snap._wind = -1.0
		snap.target = null

func _step() -> void:
	_waits()
	crew.remember(); snap.step(); crew.draw(1.0, 1.0 / 60)
