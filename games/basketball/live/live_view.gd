class_name LiveView
extends Node3D
## Watch a game while it is really played. LiveGame moves ten bodies and a ball, and this only shows them: the players are bent to
## what the engine worked out, and the ball is where their hands or the physics have it.

## The game is over, or the user has skipped to its end.
signal finished(result: GameResult)

const SPEEDS: Array[int] = [1, 2, 4, 8, 16]
## A picture that takes longer than this, in seconds of the game, is walked step by step.
const LONG := 0.09
## Pictures until everybody has taken up his stance. Nobody sees the players before that.
const SETTLES := 14
const COMES_UP := 0.5
## How long skipping works in every picture, in milliseconds.
const SKIP_SHARE := 100
## How much is kept for replays, in seconds of the game, and how long one waits for the next.
const KEEPS := 22.0
const AGAIN := 40.0

var league: League
var fixture: Fixture
var sim: LiveGame
var speed := 1
var is_paused := false
## For tests and films: the game that is played, and no replays.
var game_seed := 0
## For a guest from another game, see GuestGame: what television shows, and how big the place is.
var shown_by := {}
var size := -1
var replays := true

var bug: BseScorebug
var camera: LiveCamera
var figures := {}
## The officials and the coaches.
var crew: LiveCrew
var sound: LiveSound

var _gym: Gym
var _ball: MeshInstance3D
var _net_ball: Ball
var _ball_turn := Basis()
var _ball_off := Vector3.ZERO
var _ball_wanted := Vector3.ZERO
var _before: LiveFrame
var _after: LiveFrame
var _kept: Array[LiveFrame] = []
## BSE: the shared clock.
var clock := BseClock.new(LiveGame.STEP)
var _settles := SETTLES
var _cover: ColorRect
var _hud: Control
var _row: HBoxContainer
var _speed_buttons: Array[Button] = []
var _pause: Button
var _done: Button
var _word: Label
var _skipping := false
var _told := false
var _seats := {}
var _lines := 0
var _marks := 0
var _shown := -1.0
## The replay that runs: { frames, at, angle, end }, and the big play that waits for one.
var _replay := {}
var _big := {}
var _last_replay := -99.0


func _ready() -> void:
	if sim == null: # BSE: an exhibition brings its own.
		sim = LiveGame.new()
	sim.happened.connect(_on_happened)
	sim.begin(fixture.home, fixture.away, fixture.neutral, game_seed)
	var host := fixture.home
	_gym = Gym.make(host.school, host.name, host.primary, host.secondary, league.sponsors, [], size if size >= 0 else GymScreen.size_of(league, host), sim.rules)
	add_child(_gym)
	_gym.fill([host.primary, host.secondary, fixture.away.primary, fixture.away.secondary] as Array[Color], host.id.hash())
	camera = LiveCamera.new()
	add_child(camera)
	camera.stand_in(_gym.rows)
	camera.current = true
	_calm_lights()
	_ball = Ball.picture()
	add_child(_ball)
	# The nets are pushed by a ball of their own that goes where the real one is.
	_net_ball = Ball.new()
	_net_ball.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	_net_ball.freeze = true
	_net_ball.visible = false
	add_child(_net_ball)
	for side in 2:
		var team := fixture.home if side == 0 else fixture.away
		var seat := 0
		for line: GameSim.Man in sim.squad(side).men:
			var figure := LiveFigure.new()
			figure.takes_ball = _ball_taken
			figure.id = line.player.id
			figure.side = side
			add_child(figure)
			figure.wear(line.player, team, "home" if side == 0 else "away")
			figures[line.player.id] = figure
			_seats[line.player.id] = Vector2((-1.0 if side == 0 else 1.0) * (5.4 + seat * 0.56), -(Court.WIDE / 2.0 + 1.60))
			seat += 1
	crew = LiveCrew.new()
	add_child(crew)
	crew.begin(sim, [fixture.home, fixture.away] as Array[Team], game_seed if game_seed else host.id.hash())
	_build_hud()
	sound = LiveSound.new()
	add_child(sound)
	_after = _picture()
	_before = _after
	camera.jump(sim.ball.at)
	RenderingServer.frame_pre_draw.connect(_settle_ball)


func _exit_tree() -> void:
	LiveCores.let_go(true)
	RenderingServer.frame_pre_draw.disconnect(_settle_ball)


## Ten moving players would be drawn again for the shadow of every lamp. Two lamps are enough to see them stand on the floor.
func _calm_lights() -> void:
	var lamps: Array = _gym.find_children("*", "SpotLight3D", true, false)
	for lamp: SpotLight3D in lamps:
		lamp.shadow_enabled = absf(lamp.position.x) < 1.0
	for part: GeometryInstance3D in _gym.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if _settles > 0:
		_settles -= 1
		_draw(0.06)
		camera.follow(sim.ball.at, sim.attack, 0.0, 0.05)
		if _settles == 0:
			camera.jump(sim.ball.at)
		return
	if _cover:
		_cover.color.a -= minf(delta, 0.05) / COMES_UP
		if _cover.color.a <= 0.0:
			_cover.queue_free()
			_cover = null
	if _skipping:
		_skip_on()
		return
	if not _replay.is_empty():
		_run_replay(delta)
		return
	var passed := 0.0
	# What is left of it after the steps that were walked one by one.
	var left := 0.0
	var walked := 0.0
	clock.paused = is_paused
	if sim.phase != LiveGame.Phase.OVER:
		passed = clock.add(delta, speed)
		left = passed
		while clock.due() and sim.phase != LiveGame.Phase.OVER:
			clock.take()
			sim.step()
			crew.step()
			_before = _after
			_note_big()
			_after = _picture()
			_kept.append(_after)
			if passed > LONG and sim.phase != LiveGame.Phase.OVER:
				walked += _walk()
			clock.done()
		while _kept.size() > KEEPS / LiveGame.STEP:
			_kept.pop_front()
		if _replay_now():
			return
	_gym.crowd.advance(passed / clampf(speed, 1, 4), _nerves())
	if walked > 0.0:
		left = maxf(left - walked, 0.0005)
	_draw(left)
	var way := sim.way(sim.attack) if sim.attack >= 0 else 0.0
	camera.follow(_ball_wanted, sim.attack, way, delta * clampf(speed, 1, 4))
	_show_score(delta)
	if sim.phase == LiveGame.Phase.OVER and not _told:
		_end()


## A long picture, on a slow computer or at high speed: everybody's feet go through every step of it, or they would stay behind him.
func _walk() -> float:
	var ball := _after.ball
	for id: int in _after.men:
		if figures.has(id):
			_walk_one(figures[id], _before.men.get(id), _after.men[id], ball)
	for who in crew.all:
		_walk_one(who.figure, _before.others.get(who.id), _after.others.get(who.id), ball)
	return LiveGame.STEP


func _walk_one(figure: LiveFigure, before: LiveFrame.Pose, after: LiveFrame.Pose, ball: Vector3) -> void:
	if before == null or after == null or figure.pose == null or figure.seat != Vector2.INF:
		return
	figure.show_between(before, after, 1.0, LiveGame.STEP + figure.waited, ball)
	figure.waited = 0.0


## The game as it is now, with the officials and the coaches.
func _picture() -> LiveFrame:
	var made := LiveFrame.take(sim)
	crew.put(made)
	return made


## 1 in the last minutes of a close game.
func _nerves() -> float:
	if not sim.rules.is_late(sim.period()):
		return 0.0
	return smoothstep(240.0, 60.0, sim.seconds_left()) * smoothstep(12.0, 5.0, absf(sim.squad(0).points - sim.squad(1).points))


## Who minds the ball, while all are worked out on many cores. Nobody else is told meanwhile where it went.
var _minds: Array[LiveBody] = []
## The edges of what the camera shows.
var _sees: Array[Plane] = []


## Everybody and the ball as they are between the last two steps.
func _draw(passed: float) -> void:
	_meet()
	_draw_between(_before, _after, clock.share(), passed)


## Nobody goes through anybody: whoever stand close push each other's arms, legs and bodies aside.
func _meet() -> void:
	var on: Array[LiveFigure] = []
	for figure: LiveFigure in _everybody():
		if figure.pose and figure.sits <= 0.0 and not figure.body.solid.parts.is_empty():
			on.append(figure)
			figure.body.solid.near.clear()
	for figure in on:
		if figure.pose.has_ball and figure.pose.dribbles:
			figure.body.solid.meet_ball(_ball_wanted, BallFlight.R)
	for i in on.size():
		for k in range(i + 1, on.size()):
			if on[i].place.distance_squared_to(on[k].place) < 1.7:
				LiveSolid.meet(on[i].body.solid, on[k].body.solid)
				on[i].body.solid.near.append(on[k].body.solid)
				on[k].body.solid.near.append(on[i].body.solid)
				_mind_feet(on[i], on[k])
				_mind_feet(on[k], on[i])


## A shoe on its way down looks for room between the shoes that already stand there.
func _mind_feet(one: LiveFigure, other: LiveFigure) -> void:
	for i in 2:
		if one.feet[i].is_down:
			continue
		var own: Array = one.body.solid.parts["foot_L" if i == 0 else "foot_R"]
		for name: String in ["foot_L", "foot_R", "calf_L", "calf_R"]:
			var his: Array = other.body.solid.parts[name]
			var near := Geometry3D.get_closest_points_between_segments(own[0], own[1], his[0], his[1])
			var gap := Vector2(near[0].x - near[1].x, near[0].z - near[1].z)
			var deep: float = own[2] + his[2] + 0.02 - gap.length()
			if deep > 0.0 and absf(near[0].y - near[1].y) < 0.25:
				var out := gap.normalized() if gap.length() > 0.005 else (one.place - other.place).normalized()
				one.dodge[i] += out * deep


func _everybody() -> Array:
	var found: Array = figures.values()
	for one in crew.all:
		found.append(one.figure)
	return found


func _draw_between(one: LiveFrame, two: LiveFrame, share: float, passed: float) -> void:
	_ball_wanted = LiveFrame.between(one.ball, one.pace, two.ball, two.pace, share) if one.held and two.held else one.ball.lerp(two.ball, share)
	var turn := two.spin * passed
	if turn.length() > 0.0001:
		_ball_turn = (Basis(turn.normalized(), minf(turn.length(), 1.2)) * _ball_turn).orthonormalized()
	if passed > 0.0:
		_ball_off = _ball_off.move_toward(Vector3.ZERO, passed * 1.6)
	for figure: LiveFigure in _everybody():
		figure.ball_aside = _ball_off
		figure.ball_speed = two.pace
		figure.ball_loose = not one.held and not two.held
	_sees = camera.get_frustum() if camera and camera.is_inside_tree() else ([] as Array[Plane])
	# Everybody who moves in this picture, seen or not: the engine works them all out at the end of it, in this order.
	var moved: Array[LiveBody] = []
	# Whoever has it moves first: where his hands take the ball, everybody else's hands make room for it in the same picture.
	var order := figures.keys()
	for id: int in two.men:
		if two.men[id].has_ball and figures.has(id):
			order.erase(id)
			order.push_front(id)
	for id: int in order:
		var figure: LiveFigure = figures[id]
		if two.men.has(id):
			var after: LiveFrame.Pose = two.men[id]
			figure.waited += passed
			var hides := passed > 0.0 and figure.waited < 0.06 and not after.has_ball and figure.sits <= 0.0 and figure.place.distance_squared_to(Vector2(_ball_wanted.x, _ball_wanted.z)) > 9.0 and _out_of_sight(figure.place)
			figure.rest_bones(hides)
			if hides and (Engine.get_process_frames() + id) % 3 != 0:
				continue
			figure.show_between(one.men.get(id, after), after, share, figure.waited, _ball_wanted)
			if hides:
				figure.skeleton.advance(figure.waited)
			moved.append(figure.body)
			figure.waited = 0.0
		else:
			figure.waited = 0.0
			figure.sit(_seats[id], passed, _out_of_sight(_seats[id]))
			figure.watch = _ball_wanted
	for who in crew.all:
		if two.others.has(who.id):
			var after: LiveFrame.Pose = two.others[who.id]
			# Nobody looks closely at somebody who only stands there: he moves at every third picture.
			var figure: LiveFigure = who.figure
			figure.waited += passed
			var stands: bool = passed > 0.0 and figure.waited < 0.06 and not after.has_ball and ((after.sign == 0 and after.speed.length() < 0.15) or _out_of_sight(figure.place))
			figure.rest_bones(stands)
			if stands and (Engine.get_process_frames() + who.id) % 3 != 0:
				continue
			figure.show_between(one.others.get(who.id, after), after, share, figure.waited, _ball_wanted)
			if stands:
				figure.skeleton.advance(figure.waited)
			moved.append(figure.body)
			figure.waited = 0.0
	if LiveCores.on:
		var groups := LiveCores.groups_of(moved)
		_minds = groups[0]
		LiveCores.work_out(groups)
		_minds = []
	for figure: LiveFigure in _everybody():
		figure.ball_aside = _ball_off


## Whether nobody can see who stands there, nor his shadow. He is worked out at every third picture then.
func _out_of_sight(place: Vector2) -> bool:
	for plane: Plane in _sees:
		if plane.distance_to(Vector3(place.x, 1.0, place.y)) > 2.6:
			return true
	return false


## Called as soon as the hands of the man who has it are where they are.
func _ball_taken(off: Vector3) -> void:
	_ball_off = off
	if _minds:
		for body in _minds:
			body.figure.ball_aside = off
		return
	for figure: LiveFigure in _everybody():
		figure.ball_aside = off


## Just before it is drawn, with everybody's hands where they are: a ball in somebody's hands is where his palms are.
func _settle_ball() -> void:
	if _ball == null:
		return
	for figure: LiveFigure in _everybody():
		if figure.pose == null or not figure.pose.has_ball or figure.sits > 0.5:
			continue
		if figure.hand_ball[0] * figure.hand_share[0] + figure.hand_ball[1] * figure.hand_share[1] > 0.0:
			_ball_off = figure.body.ball_off()
	var at := _ball_wanted + _ball_off
	at.y = maxf(at.y, Ball.RADIUS)
	_ball.global_transform = Transform3D(_ball_turn, at)
	_ball.force_update_transform()


func _physics_process(delta: float) -> void:
	if _net_ball and _ball:
		_net_ball.linear_velocity = (_ball.global_position - _net_ball.global_position) / maxf(delta, 0.001)
		_net_ball.global_position = _ball.global_position


# --- Replays ---

## A dunk, a block or a three is worth another look.
func _note_big() -> void:
	if sim.highlights.size() > _marks:
		_marks = sim.highlights.size()
		var last: Array = sim.highlights[-1]
		var worth: int = {"dunk": 3, "block": 2, "three": 1}.get(last[1], 0)
		if worth > 0 and sim.time - float(last[0]) < 0.2 and worth >= int(_big.get("worth", 0)):
			_big = {"at": sim.time, "worth": worth, "end": signf(sim.ball.at.x), "what": last[1]}


func _on_happened(what: String, where: Vector3) -> void:
	if sim.quick:
		return
	if speed <= 4 and sound:
		match what:
			"dribble":
				if speed <= 2:
					sound.at("dribble", Vector3(where.x, 0, where.z), -4.0)
			"rim", "glass":
				sound.at(what, where, 0.0)
			"made", "dunk":
				sound.at("made" if what == "made" else "rim", where, 2.0)
			"bump":
				if speed <= 2:
					sound.at("squeak", where, -16.0)
			"whistle":
				sound.at("whistle_1", where, -2.0)
	if what == "buzzer" and sound:
		sound.at("buzzer", where, -4.0)
	if what == "buzzer" and _gym.crowd:
		_gym.crowd.cheer(2, 0.6, 3.0)
	if what == "made" and sim.attack >= 0:
		var by: LiveMan = sim.flight.get("by")
		if by:
			var big: bool = sim.flight.get("points", 2) == 3 or sim.flight.get("dunk", false)
			for id: int in figures:
				var one: LiveFigure = figures[id]
				if one.side == by.side and (big or (id + sim.squad(0).points) % 3 == 0):
					one.react(LiveGesture.CHEER if big and id % 3 else LiveGesture.CLAP, 1.6 + 0.25 * (id % 5))
				elif big and id % 4 == 0:
					one.react(LiveGesture.HEAD, 2.0)
			_gym.crowd.cheer(by.side, clampf((0.62 if by.side == 0 else 0.55) + (0.25 if big else 0.0) + 0.2 * _nerves(), 0.0, 1.0), 3.2 if big else 1.8)
			if sound and speed <= 4:
				sound.people("cheer" if by.side == 0 and not fixture.neutral else "applause", -7.0 if by.side == 0 else -18.0)


## A big play is shown again once the ball is dead.
func _replay_now() -> bool:
	if _big.is_empty():
		return false
	var old: float = sim.time - float(_big["at"])
	if old > KEEPS - 4.0:
		_big = {}
		return false
	if not replays or speed > 2 or old < 1.4 or sim.time - _last_replay < AGAIN or sim.phase == LiveGame.Phase.LIVE or sim.phase == LiveGame.Phase.OVER or (sim.phase != LiveGame.Phase.BREAK and sim.restart.get("why", "") == "made" and int(_big["worth"]) < 3):
		return false
	var frames := _kept.filter(func(frame: LiveFrame) -> bool: return frame.time > float(_big["at"]) - 2.2 and frame.time < float(_big["at"]) + 1.1)
	if frames.size() < 30:
		_big = {}
		return false
	_last_replay = sim.time
	var across := 0.0
	for frame: LiveFrame in frames:
		across += frame.ball.z
	_replay = {"frames": frames, "at": 0.0, "angle": randi() % 3, "end": _big["end"], "side": -1.0 if across < 0.0 else 1.0}
	_big = {}
	_word.text = "REPLAY"
	_word.show()
	for figure: LiveFigure in _everybody():
		figure.pose = null
		figure.seat = Vector2.INF
	return true


func _run_replay(delta: float) -> void:
	var frames: Array = _replay["frames"]
	var step := 0.0 if is_paused else minf(delta, 0.05) * 0.5
	_replay["at"] = float(_replay["at"]) + step
	var place: float = float(_replay["at"]) / LiveGame.STEP
	if int(place) >= frames.size() - 1:
		end_replay()
		return
	_gym.crowd.advance(step, _nerves())
	_draw_between(frames[int(place)], frames[int(place) + 1], fmod(place, 1.0), step)
	camera.look_again(_ball_wanted, _replay["end"], _replay["angle"], _replay["side"])


func end_replay() -> void:
	_replay = {}
	_word.hide()
	for figure: LiveFigure in _everybody():
		figure.pose = null
		figure.seat = Vector2.INF
	_ball_off = Vector3.ZERO
	camera.jump(sim.ball.at)
	_draw(0.0)


# --- The score and the buttons ---

func _state() -> BugState:
	var state := BugState.new()
	state.rules = sim.rules
	for side in 2:
		var team := sim.squad(side)
		state.points[side] = team.points
		state.fouls[side] = team.fouls
		state.timeouts[side] = team.timeouts
	state.period = sim.rules.short_name(sim.period())
	var left := sim.seconds_left()
	state.clock = BugState.clock_text(left if left < 60.0 else ceilf(left))
	state.share = snappedf(left / sim.rules.length_of(sim.period()), 0.002)
	state.ball = sim.attack if sim.phase != LiveGame.Phase.BREAK else -1
	state.shot_clock = ceili(sim.shot_clock) if sim.shot_clock < left and sim.phase == LiveGame.Phase.LIVE else -1
	if left <= 0.0 and sim.phase == LiveGame.Phase.BREAK:
		state.clock = sim.rules.break_name(sim.period())
		state.period = "" if sim.rules.is_half(sim.period()) else state.period
		state.ball = -1
	if sim.phase == LiveGame.Phase.OVER:
		return BugState.final(sim.result, state)
	if not sim.highlights.is_empty() and sim.time - float(sim.highlights[-1][0]) < 1.0 and sim.highlights[-1][1] in ["dunk", "three"]:
		state.big = str(sim.highlights[-1][1]).to_upper()
	return state


func _show_score(delta: float) -> void:
	var state := _state()
	bug.show_state(state)
	bug.advance(delta, 0.0 if is_paused else float(speed))
	var log := sim.lines()
	if log.size() > _lines:
		_lines = log.size()
		var text := str(log[-1][3])
		if speed <= 4 and ("foul" in text.to_lower() or "timeout" in text.to_lower() or "steal" in text.to_lower() or "block" in text.to_lower()):
			bug.tell(text)
	for basket in _gym.court.baskets:
		basket.show_time(state.shot_clock)
	var mark := floorf(sim.seconds_left()) + sim.period() * 10000.0 + state.points[0] * 0.01 + state.points[1] * 0.0001
	if mark != _shown and _gym.scoreboard or mark != _shown and not _gym.walls.is_empty():
		_shown = mark
		_gym.show_data(_board(state))


func _board(state: BugState) -> Dictionary:
	var teams: Array[Team] = [fixture.home, fixture.away]
	var data := Jumbotron.empty_data(teams[0].school, teams[0].primary, CourtPrints.ink_on(teams[0].primary, teams[0].secondary), teams[1].school, teams[1].primary, CourtPrints.ink_on(teams[1].primary, teams[1].secondary))
	data["clock"] = state.clock
	data["period"] = sim.rules.board_name(sim.period())
	data["ball"] = state.ball
	data["many_fouls"] = sim.rules.foul_limit - 1
	for side in 2:
		var players: Array = []
		for man: LiveMan in sim.fives[side]:
			players.append([man.player.number, man.player.last_name, man.line.pts, man.line.pf])
		data["home" if side == 0 else "away"].merge({"points": state.points[side], "fouls": state.fouls[side], "timeouts": state.timeouts[side], "players": players}, true)
	return data


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Control.new()
	_hud.theme = UiKit.make_theme(league.user_team)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bug = Scorebug.create(Networks.plan(league, fixture) if shown_by.is_empty() else shown_by, fixture.home, fixture.away, sim.rules)
	bug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(bug)
	bug.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bug.jump(_state())
	_word = UiKit.headline(_hud, "REPLAY", UiKit.TITLE + 8)
	_word.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_word.offset_left = -190
	_word.offset_top = 20 if bug.place != Scorebug.Place.TOP_RIGHT else 120
	_word.add_theme_constant_override("outline_size", 8)
	_word.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_word.hide()
	_row = UiKit.row(_hud, 4)
	# The buttons go where the score graphic isn't.
	_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT if bug.is_low() else Control.PRESET_BOTTOM_RIGHT)
	_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_row.grow_vertical = Control.GROW_DIRECTION_END if bug.is_low() else Control.GROW_DIRECTION_BEGIN
	_row.offset_left = -14
	_row.offset_right = -14
	_row.offset_top = 14 if bug.is_low() else -14
	_row.offset_bottom = _row.offset_top
	if bug.is_low():
		_word.offset_top = 64
	_pause = UiKit.button(_row, "Pause", toggle_pause)
	_pause.tooltip_text = "Space"
	for one in SPEEDS:
		var button := UiKit.button(_row, "%dx" % one, set_speed.bind(one))
		button.toggle_mode = true
		button.tooltip_text = "Key %d" % (SPEEDS.find(one) + 1)
		_speed_buttons.append(button)
	var loud := UiKit.button(_row, "Sound off", func() -> void: pass)
	loud.pressed.connect(func() -> void:
		sound.turn(not sound.is_on)
		loud.text = "Sound off" if sound.is_on else "Sound on")
	UiKit.button(_row, "Skip to end", skip_to_end).tooltip_text = "Plays the rest of the game at once"
	_done = UiKit.main_button(_row, "Continue", func() -> void: finished.emit(sim.result))
	_done.hide()
	set_speed(speed)


func set_speed(to: int) -> void:
	speed = to
	for i in SPEEDS.size():
		_speed_buttons[i].set_pressed_no_signal(SPEEDS[i] == to)


func toggle_pause() -> void:
	is_paused = not is_paused
	_pause.text = "Play" if is_paused else "Pause"


func skip_to_end() -> void:
	if sim.phase == LiveGame.Phase.OVER:
		return
	if not _replay.is_empty():
		end_replay()
	_skipping = true
	sim.quick = true
	sim.leaving.clear()
	_word.text = "SIMMING"
	_word.show()


func _skip_on() -> void:
	var stop := Time.get_ticks_msec() + SKIP_SHARE
	while Time.get_ticks_msec() < stop and sim.phase != LiveGame.Phase.OVER:
		sim.step()
	bug.jump(_state())
	bug.advance(0.05, 1.0)
	if sim.phase == LiveGame.Phase.OVER:
		_skipping = false
		_after = _picture()
		_before = _after
		_word.hide()
		_end()


func _end() -> void:
	_told = true
	bug.jump(_state())
	_gym.show_data(_board(_state()))
	for button: Node in _row.get_children():
		(button as Control).visible = button == _done
	_done.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE and not _told:
		if _replay.is_empty():
			toggle_pause()
		else:
			end_replay()
	elif key.keycode >= KEY_1 and key.keycode <= KEY_5:
		set_speed(SPEEDS[key.keycode - KEY_1])
	else:
		return
	get_viewport().set_input_as_handled()
