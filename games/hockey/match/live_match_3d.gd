class_name LiveMatch3D
extends Node3D
## Shows a game while it is being played by a LiveGame. The puck is drawn where it really is, and sticks go to the puck,
## never the other way round. This is the view for every game that is watched.

const ARENA := preload("res://rink/arena.tscn")
const SPEEDS: Array[int] = [1, 2, 4, 8, 16]

## The user wants to go back to the menus.
signal left
## The game is over and the user has seen enough.
signal finished(result: GameResult)

## A friendly from the menus: it says so on screen, and nothing about it is kept.
var is_test := false

## LIVE TV: the network and its score graphic, from LiveTv.plan_for() or Networks.plan(). Empty for the usual one.
var on_tv := {}
## What is shown before the game, from Opening.plan(). Empty to start straight away.
var opening := {}

var sim: LiveDirector

var _home: Team
var _away: Team
var _sponsors: Array[Dictionary] = []
var _speed := 1
var _paused := false
var _tv: LiveTv
## "Sim period" works on it for this long in every frame, in milliseconds.
const SIM_SHARE := 24

## How many pictures everybody gets to take up his stance before he is seen, how much time each of them stands for, and
## how long the picture then takes to come up, in seconds.
const SETTLES := 16
const SETTLE_TIME := 0.08
const COMES_UP := 0.4

## The same for "Skip to end", which has more to do.
const SKIP_SHARE := 150

var _is_simming := false
var _is_skipping := false
var _opening: Opening
## Pictures until everybody has taken up his stance. Nobody sees the players before that.
var _settles := 0
var _cover: ColorRect
var _row: HBoxContainer
var _continue: Button
var _heads_button: Button
var _period_button: Button
## BSE: the shared clock. `_time` is what is left of the picture's time after the last step.
var clock := BseClock.new(MatchDirector.STEP)
var _time: float:
	get:
		return clock.left
var _camera: Camera3D
var _broadcast: Broadcast
var _bowl: Bowl
var _rink: Rink
var _puck: PuckView
var _nets: NetMotion
var _spray := IceSpray.new()
var _loose := LooseSticks.new()
var _shadows := IceShadows.new()
var _prints := JerseyPrints.new()
var _figures := {}
var _score: Label
var _crew := OfficialCrew.new()
var _replays: LiveReplays
var _sound := RinkSound.new()


func setup(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator, sponsors := Sponsors.complete(League.DEFAULT_SPONSORS)) -> void:
	_home = home
	_away = away
	_sponsors = sponsors
	sim = LiveDirector.create(home, away, rules, rng)


func _ready() -> void:
	add_child(_prints)
	if opening.is_empty() or not Opening.is_on():
		_build()
		return
	_opening = Opening.new()
	_opening.setup(opening, _home, _away, _prints.crest_for(_home), on_tv)
	_opening.outside_over.connect(_build)
	_opening.finished.connect(_on_opened)
	_opening.waits_for = func() -> bool: return _settles == 0
	add_child(_opening)


## Goes straight to the ice if the opening is still showing.
func skip_opening() -> void:
	if _opening:
		_opening.skip()


func _on_opened() -> void:
	_opening = null
	_tv.process_mode = Node.PROCESS_MODE_INHERIT
	_tv.bug.show()
	(_row.get_parent() as Control).show()


func _build() -> void:
	RenderingServer.frame_pre_draw.connect(_settle_puck)
	var arena := ARENA.instantiate()
	add_child(arena)
	_camera = arena.get_node("Camera3D")
	_rink = arena.get_node("Rink")
	_rink.set_badge(_prints.crest_for(_home), _home.primary)
	_rink.set_picture(TeamArt.ice_picture(_home))
	if not on_tv.is_empty():
		_rink.set_event(EventIce.picture(on_tv), EventIce.middle(on_tv, _home))
	_bowl = arena.get_node("Bowl")
	_bowl.dress(_home, _away, _sponsors, _prints.crest_for(_home))
	_broadcast = Broadcast.new(_camera, _bowl.camera_offset())
	if not opening.is_empty():
		_bowl.show_sky(opening["weather"])
	var trim: Dictionary = _bowl.design["boards"]
	_rink.set_trim(ArenaDesign.color(trim["cap"], _home), ArenaDesign.color(trim["kick"], _home))
	_puck = PuckView.new()
	add_child(_puck)
	_nets = NetMotion.new(_rink)
	add_child(_nets)
	add_child(_spray)
	for side in 2:
		for player: Player in sim.dressed[side]:
			var figure := SkaterFigure.new()
			figure.side = side
			figure.setup(_home if side == 0 else _away, side == 0, player.position == "G", _prints)
			figure.become(player)
			add_child(figure)
			_figures[player.id] = figure
	_crew.officials = LiveOfficials.new()
	add_child(_crew)
	_crew.setup(sim, "%s-%s" % [_home.id, _away.id], _prints)
	add_child(_loose)
	_loose.setup(self)
	add_child(_shadows)
	_shadows.follow(_figures.values() + _crew.figures)
	_build_hud()
	_replays = LiveReplays.new()
	add_child(_replays)
	_replays.setup(self)
	add_child(_sound)
	# LIVE TV
	_tv = LiveTv.new()
	add_child(_tv)
	_tv.setup(self, on_tv)
	_replays.on_air(_tv._on_tv["network"], _tv.bug.is_low())
	if _opening:
		# They come up once the opening is over.
		_tv.process_mode = Node.PROCESS_MODE_DISABLED
		_tv.bug.hide()
		(_row.get_parent() as Control).hide()
	else:
		_cover_up()
	_settles = SETTLES
	_draw_state(0.0)


func _process(delta: float) -> void:
	if _settles > 0:
		# Behind the cover: everybody gets down into his stance, and the bench sits down.
		_settles -= 1
		_draw_state(SETTLE_TIME)
		return
	if _cover:
		_cover.color.a -= minf(delta, 0.05) / COMES_UP
		if _cover.color.a <= 0.0:
			_cover.get_parent().queue_free()
			_cover = null
	if _opening:
		if _opening.part == Opening.Part.INSIDE:
			# They breathe and look around while the camera swings in, and the clock waits.
			_draw_state(minf(delta, 0.05))
			_camera.transform = _opening.inside_camera(_camera.transform)
		return
	if _is_simming:
		_sim_on()
		return
	# A goal is being shown again: the match stands still.
	if _replays.run(delta, _paused, _speed):
		_sound.hush(delta)
		return
	clock.paused = _paused
	_passed = clock.add(delta, _speed)
	while clock.due():
		clock.take()
		sim.step()
		_sound.notice(sim, _speed)
		_crew.step(sim)
		_puck.notice(sim)
		_nets.notice(sim)
		if _speed < 4:
			_spray.notice(sim, _figures)
		clock.done()
	_draw_state(delta)
	_sound.draw(sim, delta, 0.0 if _paused else float(_speed))
	if sim.is_finished() and not _continue.visible and not is_test:
		_show_end()


## A gate of the bench stays shut while somebody behind the boards walks by this close, in metres along them.
const WALKS_PAST := 1.7


## The gate somebody on his way off is about to go through, or nothing: the door is opened for him as he gets there.
func _gate_for(skater: MatchDirector.Skater) -> Vector2:
	var in_box: bool = sim.resting_place(skater.player, skater.side).get("in_box", false)
	var gate := Benches.box_gate(skater.side) if in_box else Benches.bench_gate(skater.side, skater.pos.x)
	var is_near := absf(skater.pos.y - gate.y) < 4.0 and absf(skater.pos.x - gate.x) < (4.0 if in_box else SkaterFigure.TAKES_GATE)
	return gate if is_near else Vector2.INF


## A black picture until everybody is in his place, for a game that starts without the opening shot.
func _cover_up() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_cover)


## Plays the rest of the period without showing it.
func sim_period() -> void:
	if _is_simming or sim.is_finished():
		return
	_replays.stop(true)
	sim.start_sim_period()
	_is_simming = true
	_period_button.disabled = true


## Plays the rest of the game without showing it.
func skip_to_end() -> void:
	if sim.is_finished():
		return
	_is_skipping = true
	sim_period()


## Only the way back to the menus is left.
func _show_end() -> void:
	_speed = 1
	_paused = false
	for button: Node in _row.get_children():
		if button is Button:
			(button as Button).visible = button == _continue or (button == _replays._menu and not _replays.kept.is_empty())


func _sim_on() -> void:
	if not sim.sim_period(SKIP_SHARE if _is_skipping else SIM_SHARE):
		var left := int(ceilf(sim.clock))
		_period_button.text = "%s  %d:%02d" % [sim.period_text(), left / 60, left % 60]
		return
	if _is_skipping and not sim.is_finished():
		sim.start_sim_period()
		return
	_is_simming = false
	_is_skipping = false
	_period_button.disabled = false
	_period_button.text = "Sim period"
	clock.left = 0.0
	_crew.place(sim)
	_replays.jump()
	_sound.jump(sim)
	_tv.jump()
	_draw_state(0.0)


## How much of the game this picture has moved on by, in seconds.
var _passed := 0.0
var _on_blade := Vector2.ZERO
var _held_by: SkaterFigure
var _puck_from := Vector2.ZERO
## How far the drawn puck may be from where the game has it: all the way out to his blade, and nothing by the time it is struck.
var _leash := 1.3
var _settle_time := 0.0


## Just before the picture is drawn, when every stick is in its final place for this frame: a carried puck goes on the
## blade that carries it. Placed any earlier it would trail the stick by a frame.
var _led := -1
## The carrier has it on the back of his blade.
var _backs := false
## Which way he is about to send it, or nothing.
var _sends := Vector2.ZERO
## Who had the puck on his stick last, and how long ago he let it go, in seconds of the game.
var _sent_by := -1
var _sent_for := 0.0
## How long before he lets it go his blade is on the puck, how late he can still go round to its other side, and how long
## after it he minds where it is.
const ON_IT := 0.1
const LAST_TURN := 0.03
const STRIKES := 0.06
const MINDS := 0.35
## How long he has had it on that side of his blade, in seconds of the game.
var _side_for := 0.0


func _settle_puck() -> void:
	if _held_by == null or not is_instance_valid(_held_by) or not is_inside_tree():
		# Whoever gets it next brings it onto his blade from where it is drawn now. It never jumps there.
		_leash = _on_blade.length()
		return
	var blade := _held_by.blade_spot()
	var off := Vector2(blade.x, blade.z) - _puck_from
	var left := sim.lets_go_in()
	if left < 1.0:
		# Winding up: the stick goes back without the puck, which stays in front of him where it will be struck, and the
		# blade comes through to it. Dragged back with the stick it would look tied to it, and snap forward when it goes.
		_leash = move_toward(_leash, 0.0, _settle_time * maxf(_leash / maxf(left, 0.05), 2.0))
		_on_blade = _on_blade.limit_length(_leash)
	else:
		_leash = move_toward(_leash, 1.3, _settle_time * 4.0)
		_on_blade = off.limit_length(_leash)
	_puck.position.x = _puck_from.x + _on_blade.x
	_puck.position.z = _puck_from.y + _on_blade.y


## Which side of his blade the carrier has the puck on. A puck he sends goes off the side that faces where he sends it.
func _pick_side(skater: MatchDirector.Skater, figure: SkaterFigure, at: Vector3, ahead: float, time: float) -> void:
	_sends = Vector2.ZERO
	var takes := 0.11
	if _led != skater.player.id:
		# As it comes to him.
		_backs = figure.side_of_blade(at) < 0.0
		_side_for = 0.0
		takes = 0.001
	var left := sim.sends_in() - ahead
	if left < 0.35:
		_sends = sim.sends_to()
		var fits := _sends.dot(figure.forehand()) * (-1.0 if _backs else 1.0)
		if left > LAST_TURN and fits < -0.12:
			_backs = not _backs
			_side_for = 0.0
		takes = clampf(left - 0.03, 0.02, 0.11)
	figure.backhand(_backs, time, takes)


## A blade and the puck never go through each other: not while he carries it, not as he sends it, and not just after.
func _keep_sides(holder: MatchDirector.Skater, at: Vector3, ahead: float, time: float) -> void:
	var by := holder.player.id if holder and holder.role != "G" else -1
	if by < 0 and _sent_by >= 0:
		var sender: SkaterFigure = _figures[_sent_by]
		if _sent_for <= 0.0 and time > 0.0:
			# Sent with no time to turn his blade over: it goes off the side it has to.
			if _sends.dot(sender.forehand()) * (-1.0 if _backs else 1.0) < -0.4:
				_backs = not _backs
				sender.backhand(_backs, 1.0)
		_sent_for += time
		if _sent_for < MINDS and holder == null and at.y < 0.15:
			sender.keep(at, false, true)
			return
	if _sent_by >= 0 and by != _sent_by:
		(_figures[_sent_by] as SkaterFigure).keep(Vector3.INF)
	_sent_by = by
	_sent_for = 0.0
	if by < 0:
		return
	var left := sim.sends_in() - ahead
	# His blade is off it while he winds up for a slap shot.
	var away := sim.slaps() and sim.lets_go_in() < 1.0 and left > STRIKES
	(_figures[by] as SkaterFigure).keep(Vector3.INF if away else at, left < ON_IT, false, left < 0.35)


## Where the puck he has was in the last picture, how fast it went, and how much that changes at most, in m/s².
var _puck_was := Vector2.ZERO
var _puck_run := Vector2.INF
const PUCK_PULL := 150.0


## The game puts a puck that a blade has got into back beside it at once, some centimetres off. Drawn, it is there a moment
## later: what it jumped by is left over and eases away, and his blade and his hands, which go with it, don't jump either.
func _calm_puck(at: Vector3, time: float) -> void:
	if time <= 0.0:
		return
	var now := Vector2(at.x, at.z)
	var run := (now - _puck_was) / time
	_on_blade = _on_blade.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * time))
	if _puck_run.is_finite():
		var goes := _puck_run.move_toward(run, PUCK_PULL * time)
		_on_blade = (_on_blade + (goes - run) * time).limit_length(0.3)
		_puck_run = goes
	else:
		_puck_run = run if now.distance_to(_puck_was) < 1.0 else Vector2.ZERO
	_puck_was = now


func _draw_state(delta: float) -> void:
	var ahead := _time
	var rate := 0.0 if _paused else float(_speed)
	if _paused and _passed > 0.0 and delta > 0.0:
		# One step at a time.
		rate = _passed / delta
	var time := delta * rate
	_settle_time = time
	var at := sim.puck_seen(ahead)
	var holder := sim.puck_holder()
	if holder and holder.role != "G":
		_calm_puck(at, time)
	else:
		_puck_run = Vector2.INF
		_puck_was = Vector2(at.x, at.z)
	var spot := Vector2(at.x, at.z) + (_on_blade if _puck_run.is_finite() else Vector2.ZERO)
	var on_ice := {}
	var held_at := Vector2.INF
	for skater in sim.skaters:
		var figure: SkaterFigure = _figures[skater.player.id]
		on_ice[skater.player.id] = true
		figure.aims = sim.aims(skater)
		figure.show_skater(skater, sim, ahead, delta, rate)
		var is_bare := sim.is_bare(skater)
		figure.empty_handed(is_bare, is_bare and sim.holds_half(skater), time)
		if is_bare:
			figure.stretch(Vector2.ZERO, 0.0, time, 7.0)
			continue
		# Only for a slap shot does his blade leave the puck before it strikes it.
		var winds := skater == holder and sim.lets_go_in() < 1.0 and sim.slaps()
		figure.carrying(skater == holder and skater.role != "G" and not winds)
		figure.one_handed(sim.one_hand(skater))
		if skater == holder and skater.role != "G":
			_pick_side(skater, figure, at, ahead, time)
		elif skater.player.id != _sent_by:
			figure.backhand(false, time)
		figure.roll(sim.along_blade(skater), time)
		var rest := figure.puck_spot()
		var gap := spot - Vector2(rest.x, rest.z)
		var blade: Vector2 = sim.blade_seen(skater, Vector2(figure.position.x, figure.position.z), ahead)
		if skater == holder:
			held_at = blade
		# Round anyone his stick would otherwise go through. The carrier's blade is the game's, and stays where it is.
		var clear := _clear_of(skater, figure, time) if skater != holder and skater.role != "G" and LiveGame.FIX.has("vclear") else Vector2.ZERO
		if winds:
			# Winding up: the pass or shot motion has his stick. As it comes through, his arms bring the blade onto the puck.
			var strikes := 1.0 - smoothstep(0.03, 0.13, sim.lets_go_in() - ahead)
			# From where his arms alone have it: keep() moves it too, and the two would push against each other.
			var from := figure.own_spot()
			var short := Vector2(_puck.position.x - from.x, _puck.position.z - from.z)
			figure.stretch(((figure.stretched() + short) * strikes).limit_length(PuckHandling.STRETCH * 1.3), 0.0, time, 6.0 + 10.0 * strikes)
		elif skater == holder and skater.role != "G":
			# His blade is exactly where the game has it: it is what moves the puck.
			# Which side of his blade the game's blade pushes it with, as his stick is drawn.
			var pushed := spot - blade
			var faces := pushed.normalized().dot(figure.forehand()) if pushed.length() > 0.03 and pushed.length() < 0.3 else 0.2
			if LiveGame.FIX.has("vside"):
				# Which side of his body the puck is on decides it, as it does for a real stickhandler: forehand in front
				# of him and on his stick side, backhand once it is well across. He doesn't flip from one to the other.
				var right := Vector2(cos(figure.rotation.y), -sin(figure.rotation.y))
				var mine := signf((Vector2(rest.x, rest.z) - Vector2(figure.position.x, figure.position.z)).dot(right))
				var across := -(spot - Vector2(figure.position.x, figure.position.z)).dot(right) * mine
				_side_for += time
				if _led != skater.player.id or _sends != Vector2.ZERO:
					# Settled by _pick_side().
					pass
				elif float(LiveGame.FIX["vside"]) >= 2.0:
					# His blade is behind the puck the way he is taking it, never in front of it being dragged along.
					var takes := skater.vel.normalized() * clampf(skater.vel.length() / 3.0, 0.0, 1.0) + (pushed.normalized() * 0.5 if pushed.length() < 0.3 else Vector2.ZERO)
					var fits := takes.dot(figure.forehand())
					if _side_for > 0.25 and (fits < -0.4 and across > 0.0 if not _backs else fits > -0.05 or across < -0.1):
						_backs = not _backs
						_side_for = 0.0
				elif _side_for > 0.3 and (across > 0.3 if not _backs else across < 0.08):
					_backs = not _backs
					_side_for = 0.0
			elif _led != skater.player.id or faces > 0.05:
				_backs = false
			elif faces < -0.45:
				_backs = true
			# The figure's blade point is the middle of a puck lying against it, so with the puck on his stick that is the puck.
			var goal := blade.lerp(spot, smoothstep(0.30, 0.16, spot.distance_to(blade)))
			if LiveGame.FIX.has("vface"):
				# The puck is never drawn inside his blade: the face stops at it.
				var face := figure.forehand() * (-1.0 if _backs else 1.0)
				var inside := (spot - goal).dot(face)
				if inside < 0.0 and inside > -0.2 and absf((spot - goal).dot(face.orthogonal())) < 0.16:
					goal += face * inside
			_led = skater.player.id
			figure.carry_to(goal, time)
		elif blade.is_finite() and (skater == holder or sim.reaches(skater)):
			# His stick goes as far from where he holds it as the game's blade has gone: out to a puck, and back in with it.
			if LiveGame.FIX.has("vreach"):
				# His blade is drawn where the game has it: that is the blade the puck will meet.
				var drawn := figure.own_spot()
				figure.stretch((figure.stretched() + blade + clear - Vector2(drawn.x, drawn.z)).limit_length(PuckHandling.STRETCH * 1.3), 0.0, time, maxf(float(LiveGame.FIX["vreach"]), 9.0))
			else:
				figure.stretch(sim.reach_seen(skater, ahead).limit_length(PuckHandling.STRETCH * 1.3), 0.0, time, 7.0)
		else:
			figure.stretch(clear, 0.0, time, 3.0 if clear == Vector2.ZERO else 12.0)
	var gates: Array[Vector2] = []
	var by_the_boards: Array[Vector2] = []
	# The gates that can wait until nobody walks past them, and who does.
	var late: Array[Vector2] = []
	var passing: Array[float] = []
	for skater in sim.skaters:
		var figure: SkaterFigure = _figures[skater.player.id]
		if skater.leaving:
			late.append(_gate_for(skater))
			if late[-1] == Vector2.INF and skater.pos.y < 3.0 - MatchDirector.HALF_WIDTH:
				# He climbs over in a moment and walks from there.
				passing.append(skater.pos.x)
		if figure.gate != Vector2.INF:
			gates.append(figure.gate)
			by_the_boards.append(Vector2(figure.position.x, figure.position.z))
	for side in 2:
		for player: Player in sim.dressed[side]:
			if on_ice.has(player.id):
				continue
			var figure: SkaterFigure = _figures[player.id]
			var place := sim.resting_place(player, side)
			figure.visible = not place.is_empty()
			figure.empty_handed(false, false, time)
			if not place.is_empty():
				figure.gate_open = _rink.gate_open(figure.gate) if figure.gate != Vector2.INF else 0.0
				figure.door_swings = _rink.swings_near(Vector2(figure.position.x, figure.position.z))
				figure.rest(place["spot"], place["standing"], "cheer" if sim.celebrating == side else "", delta, rate)
				if place.get("in_box", false):
					gates.append(figure.gate)
				else:
					late.append(figure.gate)
					if figure.gate == Vector2.INF and figure.is_walking():
						passing.append(figure.position.x)
				if place.get("goes_out", false):
					gates.append(Benches.box_gate(side))
				by_the_boards.append(Vector2(figure.position.x, figure.position.z))
	for gate in late:
		if gate != Vector2.INF and (gate.y > 0.0 or _rink.gate_open(gate) > 0.0 or not passing.any(func(x: float) -> bool: return absf(x - gate.x) < WALKS_PAST)):
			gates.append(gate)
	_rink.swing_gates(gates, by_the_boards, time)
	SkaterFigure.tell_apart(_figures.values(), time, _crew.along_with({}).values())
	_loose.draw(sim, ahead, time)
	_crew.show_crew(sim, ahead, delta, rate)
	_shadows.run()
	_nets.advance(time)
	_spray.speed_scale = rate
	# A carried puck is drawn on his blade, which is going to where the game has the puck. Let go, it eases back onto its own way.
	if holder == null or holder.role != "G":
		if not _puck_run.is_finite():
			_on_blade = _on_blade.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * maxf(time, 0.0)))
	at += Vector3(_on_blade.x, 0, _on_blade.y)
	_puck.place(at + _nets.give(at), sim.puck_vel, holder != null, time)
	_keep_sides(holder, at + _nets.give(at), ahead, time)
	_held_by = _figures[holder.player.id] if holder and holder.role == "G" else null
	_puck_from = spot
	_puck.visible = not sim.is_finished() and not sim.is_covered() and Rink.is_inside(at)
	if sim.phase == MatchDirector.Phase.LINE_UP:
		# Picked up by the linesman, and then in his hand until he drops it.
		var left_now := sim.time_to_faceoff() - ahead
		_puck.visible = _puck.visible and (left_now >= LiveGame.FETCHED or left_now < MatchDirector.DROP_TIME)
		if left_now < MatchDirector.DROP_TIME:
			_puck.position.y += maxf(4.9 * (pow(MatchDirector.DROP_TIME, 2.0) - pow(MatchDirector.DROP_TIME - left_now, 2.0)), 0.0)
	_broadcast.update(sim, _crew.along_with(_figures), delta, rate, _time)
	_bowl.cheer(1.0 if sim.celebrating == 0 else (0.12 if sim.celebrating == 1 else 0.0), time)
	_bowl.set_score("%s %d   %s %d" % [_away.id, sim.goals[1], _home.id, sim.goals[0]])
	var left := int(ceilf(sim.clock))
	_score.text = "%s %d   %s %d      %s  %d:%02d      Shots %d - %d      %s" % [_away.id, sim.goals[1], _home.id, sim.goals[0], "FINAL" if sim.is_finished() else sim.period_text(), left / 60, left % 60, sim.shots[1], sim.shots[0], LiveTv.TEST_NOTICE if is_test else ""]


## How far round a body a stick is held, in meters from its middle.
const BODY_ROUND := 0.42
var _clears := {}


## How far his blade has to move so that his stick goes round the players near him and not through them. It builds up
## while the stick is in somebody and eases off once it is clear, so it rests against him like a real one.
func _clear_of(skater: MatchDirector.Skater, figure: SkaterFigure, time: float) -> Vector2:
	var id := skater.player.id
	var clear: Vector2 = _clears.get(id, Vector2.ZERO) * exp(-1.5 * time)
	var drawn := figure.blade_spot()
	var tip := Vector2(drawn.x, drawn.z)
	var me := Vector2(figure.position.x, figure.position.z)
	var grip := me + (tip - me).limit_length(0.4)
	for other in sim.skaters:
		if other == skater:
			continue
		var body: SkaterFigure = _figures[other.player.id]
		var there := Vector2(body.position.x, body.position.z)
		if there.distance_to(me) > 2.4:
			continue
		var near := Geometry2D.get_closest_point_to_segment(there, grip, tip)
		var off := near - there
		var deep := BODY_ROUND - off.length()
		if deep <= 0.0:
			continue
		# The stick turns about his hands, so the blade has further to go than the part that is in the way.
		var along := clampf(grip.distance_to(near) / maxf(grip.distance_to(tip), 0.1), 0.35, 1.0)
		var way := off.normalized() if off.length() > 0.02 else (tip - grip).orthogonal().normalized()
		clear += way * deep / along * minf(time * 40.0, 1.0)
	clear = clear.limit_length(1.1)
	_clears[id] = clear
	return clear


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := VBoxContainer.new()
	root.position = Vector2(16, 12)
	layer.add_child(root)
	_score = Label.new()
	_score.add_theme_font_size_override("font_size", 20)
	_score.add_theme_color_override("font_outline_color", Color.BLACK)
	_score.add_theme_constant_override("outline_size", 6)
	root.add_child(_score)
	var row := HBoxContainer.new()
	root.add_child(row)
	_row = row
	var pause := Button.new()
	pause.text = "Pause"
	pause.pressed.connect(func() -> void:
		_paused = not _paused
		pause.text = "Play" if _paused else "Pause")
	row.add_child(pause)
	for speed in SPEEDS:
		var button := Button.new()
		button.text = "%dx" % speed
		button.pressed.connect(func() -> void: _speed = speed)
		row.add_child(button)
	var view := Button.new()
	view.text = "Ice level"
	view.toggle_mode = true
	var behind := Button.new()
	behind.text = "End view"
	behind.toggle_mode = true
	behind.tooltip_text = "From high up behind one end, looking down the length of the ice"
	behind.toggled.connect(func(on: bool) -> void:
		_broadcast.behind = on
		if on:
			view.button_pressed = false)
	row.add_child(behind)
	view.tooltip_text = "From just inside the boards"
	view.toggled.connect(func(on: bool) -> void:
		_broadcast.ice_level = on
		if on:
			behind.button_pressed = false)
	row.add_child(view)
	_heads_button = Button.new()
	_heads_button.tooltip_text = "What is written above the players: numbers, names, both or nothing. The N key does the same"
	_heads_button.pressed.connect(_turn_heads)
	_heads_button.text = "Labels: " + OverHeads.word()
	row.add_child(_heads_button)
	_period_button = Button.new()
	_period_button.text = "Sim period"
	_period_button.tooltip_text = "Plays the rest of this period at once and stops at the horn"
	_period_button.pressed.connect(sim_period)
	row.add_child(_period_button)
	var sound := Button.new()
	sound.text = "Sound on" if RinkSound.is_on() else "Sound off"
	sound.tooltip_text = "How loud the ice and the crowd are is under Settings"
	sound.pressed.connect(func() -> void:
		RinkSound.set_on(not RinkSound.is_on())
		sound.text = "Sound on" if RinkSound.is_on() else "Sound off")
	row.add_child(sound)
	var skip := Button.new()
	skip.text = "Skip to end"
	skip.tooltip_text = "Plays the rest of the game at once. It is played in full, so this takes a little while"
	skip.pressed.connect(skip_to_end)
	row.add_child(skip)
	_continue = Button.new()
	_continue.text = "Continue"
	_continue.custom_minimum_size = Vector2(200, 44)
	_continue.pressed.connect(func() -> void: finished.emit(sim.live.result()))
	_continue.hide()
	row.add_child(_continue)
	if is_test:
		var back := Button.new()
		back.text = "Back to menus"
		back.pressed.connect(func() -> void: left.emit())
		row.add_child(back)


## On to the next of what OverHeads offers to write above the players.
func _turn_heads() -> void:
	OverHeads.turn()
	_heads_button.text = "Labels: " + OverHeads.word()
	for figure: SkaterFigure in _figures.values():
		figure.write_over_head()
		figure.show_number(true)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_N and _heads_button:
		_turn_heads()
	if is_test and event.is_action_pressed("ui_cancel"):
		left.emit()
