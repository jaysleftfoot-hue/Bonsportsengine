extends SceneTree
## Looks at one kind of shot. Without a picture it prints where everything on the shooter is, 60 times a second. With one it
## films the shot from beside him, first as fast as it is and then at a quarter of that.
## Run: godot [--headless] --path . -s res://bse_sport/shots/shot_test.gd -- <kind> <tries> [film] [behind] [before] [seed=N]
## "before" leaves out ShotSweep: no drawing back, no motion for a backhand.
## Kinds are those of ShotGame.KINDS. For a film add --write-movie x.avi --fixed-fps 60 --resolution 1280x720 before the --.

const POINTS: Array[String] = ["hip_L", "hip_R", "shoulder_L", "shoulder_R", "elbow_L", "elbow_R", "wrist_L", "wrist_R", "fist_L", "fist_R", "knee_L", "knee_R", "ankle_L", "ankle_R", "stick_butt", "blade_heel", "blade_mid", "blade_toe",
	"skate_toe_L", "skate_heel_L", "skate_toe_R", "skate_heel_R"]
var view: ShotView
var game: ShotGame
var figure: SkaterFigure
var frames: Array = []
var camera: Camera3D
var label: Label


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	var args := OS.get_cmdline_user_args()
	var number := 5
	for arg in args:
		if arg.begins_with("seed="):
			number = int(arg.trim_prefix("seed="))
	seed(number)
	if "before" in args:
		LiveGame.FIX.erase("sweep")
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	view = ShotView.new()
	view.shoots(league.teams[2], league.teams[9], league.rules, rng)
	root.add_child(view)
	view.set_process(false)
	game = view.range_game()
	figure = view._figures[game.man.player.id]
	figure.posed.connect(_note)
	for i in 20:
		view._process(1.0 / 60.0)
		await process_frame
	if "film" in args:
		_set_scene()
	for attempt in int(args[1]):
		for pace: float in ([1.0, 0.25] if "film" in args else [1.0]):
			if pace < 1.0:
				rng.state = kept
			var kept_now := rng.state
			game._rng.state = kept_now
			await _one(args[0], pace, "film" in args, "behind" in args)
			kept = kept_now
	if not "film" in args:
		for frame in frames:
			print("F ", JSON.stringify(frame))
	quit()


## The dice as they lay before a try, so that it is the same shot again at a quarter of the speed.
var kept := 0
var trying := 0


func _one(kind: String, pace: float, films: bool, behind: bool) -> void:
	view.begin(kind)
	trying += 1
	if label:
		label.text = {"once": "ONE-TIMER", "turning": "WRIST SHOT, TURNING"}.get(kind, kind.to_upper() + (" SHOT" if kind != "backhand" else "")) + ("" if pace == 1.0 else "   1/4 speed")
	var began := game.clock
	while not game.is_done() and game.clock < began + ShotGame.LASTS:
		# The way up to it goes by unseen at a quarter of the speed.
		var step := pace if game.asked and (game.shot_at < 0.0 or game.clock < game.shot_at + 0.7) else 1.0
		if films and pace < 1.0 and step == 1.0:
			if game.shot_at >= 0.0:
				break
			view._process(1.0 / 60.0)
			view._draw_state(0.0)
			_look(behind)
			await process_frame
			continue
		view._process(step / 60.0)
		_look(behind)
		await process_frame


func _set_scene() -> void:
	camera = Camera3D.new()
	camera.fov = 30
	root.add_child(camera)
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 12)
	label.position = Vector2(30, 24)
	layer.add_child(label)
	# Nobody skates past in front of the picture.
	view._crew.hide()
	for each in view.find_children("*", "CanvasLayer", true, false):
		(each as CanvasLayer).hide()


## Always from the same place beside him, on the side of his stick, whatever he does.
func _look(behind: bool) -> void:
	if camera == null:
		return
	var way := (ShotGame.KINDS[game.kind]["way"] as Vector2).normalized()
	var ahead := Vector3(way.x, 0, way.y)
	var left := Vector3(way.y, 0, -way.x)
	var at := figure.position + ahead * 0.5 + Vector3(0, 0.85, 0)
	camera.look_at_from_position(at + (left * 5.2 + ahead * 2.6 if not behind else -left * 5.0 + ahead * 2.4) + Vector3(0, 0.8, 0), at)
	camera.make_current()


func _note() -> void:
	if view == null or camera != null:
		return
	var skeleton := figure.skeleton()
	var rig := RigData.of("skater")
	var frame := {"n": trying, "t": snappedf(game.clock + view._time, 0.0001), "asked": game.asked, "owner": game.owner == game.man, "do": game.man.do_at if game.man.doing != "" else -1.0, "shot": game.shot_at, "kind": game.man.kind,
		"back": game.man.back_move, "pos": [figure.position.x, figure.position.z], "face": figure.rotation.y, "puck": _flat(view._puck.position), "real": _flat(view.sim.puck_seen(view._time))}
	for point in POINTS:
		if rig.has_point(point):
			frame[point] = _flat(skeleton.global_transform * rig.at(skeleton, point))
	frames.append(frame)


func _flat(at: Vector3) -> Array:
	return [snappedf(at.x, 0.0001), snappedf(at.y, 0.0001), snappedf(at.z, 0.0001)]
