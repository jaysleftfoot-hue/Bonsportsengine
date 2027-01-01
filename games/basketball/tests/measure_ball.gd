extends SceneTree
## Measures how deep the drawn ball is in fingers, thumbs, palms and forearms of both hands in a watched game, by what he is doing.
## It isn't a test. args: seconds seed, and 1 for where the deepest are.

## The same skin as on the bones of a hand, in metres: a finger, the palm and the forearm at the wrist and at the elbow.
const FINGER := 0.0085
const PALM := 0.011
const WRIST := 0.026
const ELBOW := 0.040

var view: LiveView
var held := {}
var seen := {}
var worst: Array = []


func _init() -> void:
	_run.call_deferred()


func _keep(figure: LiveFigure) -> void:
	var bones := figure.skeleton
	var out := bones.global_transform
	var parts: Array = []
	for side: String in ["_L", "_R"]:
		var at := func(name: String) -> Vector3: return out * bones.get_bone_global_pose(bones.find_bone(name + side)).origin
		var set: Array = []
		for name: String in ["thumb", "index", "middle", "ring", "pinky"]:
			var last := out * bones.get_bone_global_pose(bones.find_bone(name + "_3" + side))
			var tip := last.origin + last.basis.orthonormalized().y * 0.016
			var kind := "thumb" if name == "thumb" else "finger"
			set.append([kind, at.call(name + "_1"), at.call(name + "_2"), FINGER, FINGER])
			set.append([kind, at.call(name + "_2"), at.call(name + "_3"), FINGER, FINGER])
			set.append([kind, last.origin, tip, FINGER, FINGER])
			if name != "thumb":
				set.append(["palm", at.call("hand"), at.call(name + "_1"), PALM, PALM])
		set.append(["forearm", at.call("lowerarm") if bones.find_bone("lowerarm" + side) >= 0 else at.call("forearm"), at.call("hand"), ELBOW, WRIST])
		parts.append(set)
	held[figure] = parts


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var long := float(a[0]) if a.size() > 0 else 120.0
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[3]
	fixture.away = league.teams[40]
	league.user_team = fixture.home
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	view = LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = int(a[1]) if a.size() > 1 else 5
	view.replays = false
	root.add_child(view)
	view.set_process(false)
	while view._settles > 0 or view._cover:
		view._process(1.0 / 60.0)
		await process_frame
	for figure: LiveFigure in view.figures.values():
		figure.skeleton.skeleton_updated.connect(_keep.bind(figure))
	var until := view.sim.time + long
	var ends := {}
	while view.sim.time < until and view.sim.phase != LiveGame.Phase.OVER:
		view._process(1.0 / 60.0)
		await process_frame
		view._settle_ball()
		var ball := view._ball.global_position
		for figure: LiveFigure in held:
			if figure.pose == null or figure.sits > 0.0 or figure.place.distance_to(Vector2(ball.x, ball.z)) > 1.6:
				continue
			var act: String = LiveMan.Do.keys()[figure.pose.act].to_lower()
			var state := "no ball" if not figure.pose.has_ball else ("dribble" if figure.pose.dribbles else "held")
			if figure.pose.has_ball:
				ends[figure] = view.sim.time
			elif view.sim.time - float(ends.get(figure, -9.0)) < 0.4:
				state = "just left"
			elif figure.meets > 0.0:
				state = "meets it"
			for i in 2:
				var deep := {"finger": -1.0, "thumb": -1.0, "palm": -1.0, "forearm": -1.0}
				for part: Array in held[figure][i]:
					var near := Geometry3D.get_closest_point_to_segment(ball, part[1], part[2])
					var share := near.distance_to(part[1]) / maxf((part[1] as Vector3).distance_to(part[2]), 0.001)
					deep[part[0]] = maxf(deep[part[0]], Ball.RADIUS + lerpf(part[3], part[4], share) - near.distance_to(ball))
				for what: String in deep:
					var key := "%-9s %-8s %s" % [state, act, what]
					if not seen.has(key):
						seen[key] = [0, 0, 0, 0.0]
					var counts: Array = seen[key]
					counts[0] += 1
					counts[1] += int(deep[what] > 0.005)
					counts[2] += int(deep[what] > 0.015)
					if deep[what] > counts[3]:
						counts[3] = deep[what]
					if deep[what] > 0.015:
						worst.append([deep[what], "%.2f %s hand %d %s, on %.2f" % [view.sim.time, figure.player.last_name, i, key, figure.hand_ball[i]]])
	var all := [0, 0, 0]
	var keys := seen.keys()
	keys.sort()
	for key: String in keys:
		var counts: Array = seen[key]
		for n in 3:
			all[n] += counts[n]
		if counts[1] > 0:
			print("BALL %-30s %6d looks, over 5 mm %5.1f%%, over 15 mm %5.1f%%, most %.0f mm" % [key, counts[0], 100.0 * counts[1] / counts[0], 100.0 * counts[2] / counts[0], counts[3] * 1000.0])
	print("BALL all: %d looks, over 5 mm %.2f%% (%d), over 15 mm %.2f%% (%d)" % [all[0], 100.0 * all[1] / all[0], all[1], 100.0 * all[2] / all[0], all[2]])
	if a.size() > 2:
		worst.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		for one: Array in worst.slice(0, 40):
			print("BALL   %.0f mm at %s" % [one[0] * 1000.0, one[1]])
	quit()
