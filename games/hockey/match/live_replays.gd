class_name LiveReplays
extends Node3D
## Shows goals and penalties of a live game again, like a TV broadcast: a wipe, a few cameras in slow motion, and back to
## the live picture. The game can't know what is coming, so everything drawn is recorded all the time, at every speed, and
## a replay is made from what was kept.
##
## The match stands still meanwhile and goes on exactly where it was. Nothing here can change a result: a replay only moves
## the players that are drawn, and puts them back. See ReplayRecorder for what is kept, ReplayClip for how it's played,
## ReplayAngles for the cameras, ReplayGraphics for the wipe and Replays for the setting. LiveTv writes who scored.

## How long after a goal and after the whistle for a penalty the wipe comes, in seconds. The celebration is seen first.
const WAITS := 2.2
## That is after the referee has shown what it was for.
const WAITS_PENALTY := 0.3
## Run fast, the match has gone on a long way in that time. The wipe comes after this many seconds of the match at the latest.
const MOST_WAIT := 9.0
## In a match that runs faster than this, no penalty is shown again by itself. Goals always are.
const PENALTY_SPEED := 2
## How long a wipe takes, in seconds.
const WIPE_TIME := 0.95
## How much of the play before a goal a replay can use, and how much it needs, in seconds of the match.
const BEFORE := 7.0
const NEEDS := 1.0
## A foul is kept as soon as this much of what follows has been seen, because the whistle can come much later.
const AFTER_FOUL := 1.8
## The longest hole in the recording of a foul. A goal is shown at any speed.
const LONGEST_GAP := 0.3
## How many can be picked from the list.
const MOST_KEPT := 16

enum State { LIVE, COMING, SHOWING, LEAVING }

var state := State.LIVE
var is_showing := false
## What is being shown: { what, event, story, clip, label }. And its cameras.
var current := {}
var shots: Array[ReplayAngles.Shot] = []
var shot_number := 0
## The moment of the match that is on screen, and how fast it plays right now.
var time := 0.0
var pace := 1.0
var recorder: ReplayRecorder
## Everything worth seeing so far, oldest first.
var kept: Array[Dictionary] = []
## Goals and penalties that weren't shown, by reason. For the tests.
var left_out := {}
## What the game wrote down about the one being shown, for LiveTv.
var event := {}

var _view: Node3D
var _graphics := ReplayGraphics.new()
var _camera := Camera3D.new()
var _focus := CameraAttributesPractical.new()
var _snow := IceSpray.new()
var _menu: MenuButton
var _choice := ""
## Seconds until the next one starts, or -1. LiveTv keeps the picture clear for it.
var _starts_in := -1.0
## What kind that one is: "goal" or "penalty".
var due := ""
var _waited := 0.0
var _next := {}
var _wipe := 1.0
var _is_picked := false
## The last wipe has begun.
var _is_leaving := false
var _seen := 0
## Every foul of the last while: { event, at, clip }.
var _fouls: Array[Dictionary] = []
## Work that is done on the side, so that the match doesn't stutter: the cameras, and smaller copies for the list.
var _planning := -1
var _shrinking: Array[Dictionary] = []


## Call it when the arena and everyone in it are there.
func setup(view: Node3D) -> void:
	_view = view
	_choice = Replays.choice()
	recorder = ReplayRecorder.new(view._crew.along_with(view._figures), view._puck, view._nets, view._rink._gates, view._bowl, view._spray)
	recorder.loose = view._loose
	_seen = view.sim.live.events.size()
	add_child(_snow)
	_snow.hide()
	_camera.near = view._camera.near
	_camera.far = view._camera.far
	_focus.dof_blur_far_transition = 5.0
	_focus.dof_blur_amount = 0.07
	add_child(_camera)
	_graphics.setup(view._home, view._prints.crest_for(view._home))
	_graphics.skipped.connect(stop)
	add_child(_graphics)
	_add_menu()


## The wipe in the colors of the network, and the button that skips clear of the others.
func on_air(network: Dictionary, buttons_on_top: bool) -> void:
	_graphics.on_air(network, buttons_on_top)


## Call it before every frame, with whether the match is paused and how fast it runs. Returns true while the match has to
## stand still.
func run(delta: float, paused: bool, speed: int) -> bool:
	recorder.finish()
	_collect(false)
	delta = minf(delta, 0.1)
	# Something picked from the list while the match is paused plays anyway.
	var held := 0.0 if paused and not _is_picked else delta
	match state:
		State.LIVE:
			_look(speed)
			if _starts_in >= 0.0 and due == "penalty" and _view.sim.phase == MatchDirector.Phase.PLAY:
				# Too late for a penalty.
				_starts_in = -1.0
				_next = {}
			if _starts_in >= 0.0:
				if due != "penalty" or not _view._crew.officials.is_showing_fouls():
					_starts_in -= held
				_waited += held * speed
				if _starts_in < 0.0 or _waited > MOST_WAIT:
					_starts_in = 0.0
					_announce(_next)
		State.COMING:
			_wipe += held / WIPE_TIME
			_graphics.wipe_to(minf(_wipe, 0.5))
			if _wipe >= 0.5:
				_begin()
			if state == State.LIVE:
				return false
			# A fast match would be somewhere else by the time the wipe is through, so it waits for it. So does the puck.
			if state == State.SHOWING or _is_picked or speed > PENALTY_SPEED or _view.sim.phase == MatchDirector.Phase.PLAY:
				return true
		State.SHOWING:
			if _advance(held):
				return true
		State.LEAVING:
			_wipe += delta / WIPE_TIME
			_graphics.wipe_to(_wipe)
			if _wipe >= 1.0:
				state = State.LIVE
	recorder.begin(0.0 if paused else delta * speed, 1)
	return false


## Back to the live match. One that is still to be shown comes anyway, unless nothing is wanted any more.
func stop(for_good := false) -> void:
	if state == State.SHOWING:
		_put_back()
	state = State.LIVE
	current = {}
	_is_picked = false
	if for_good or _next.is_empty():
		_starts_in = -1.0
		_next = {}
	_graphics.show_words(false)
	_graphics.wipe_to(1.0)


## The match has gone on a long way unseen: nothing from before is shown again, except from the list.
func jump() -> void:
	stop(true)
	recorder.forget()
	_fouls.clear()
	_seen = _view.sim.live.events.size()


## Shows something from the list again, whatever the speed and the setting.
func pick(number: int) -> void:
	if number < 0 or number >= kept.size() or state != State.LIVE or _starts_in >= 0.0:
		return
	_is_picked = true
	_announce(kept[number].duplicate())


func _input(pressed: InputEvent) -> void:
	if state != State.SHOWING or not pressed.is_pressed() or pressed.is_echo():
		return
	if pressed is InputEventMouseButton:
		if (pressed as InputEventMouseButton).button_index > MOUSE_BUTTON_MIDDLE:
			return
		# The buttons of the match go on doing what they say.
		var row: Control = _view._row
		if row.is_visible_in_tree() and row.get_global_rect().has_point((pressed as InputEventMouseButton).position):
			return
	elif pressed is InputEventKey:
		if (pressed as InputEventKey).keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_PRINT]:
			return
	elif not (pressed is InputEventJoypadButton or pressed is InputEventScreenTouch):
		return
	get_viewport().set_input_as_handled()
	stop()


# --- What happened ---

## Reads what the game has written down since the last frame.
func _look(speed: int) -> void:
	var events: Array[Dictionary] = _view.sim.live.events
	var sent: Array[Dictionary] = []
	while _seen < events.size():
		var noted := events[_seen]
		_seen += 1
		match noted["what"]:
			"foul":
				if noted["called"]:
					_fouls.append({"event": noted, "at": recorder.now, "clip": null})
					if _fouls.size() > 8:
						_fouls.pop_front()
			"goal":
				# The goal that wins a shootout is no goal to show.
				if _view.sim.live.law.decided_in != "SO":
					var item := _goal(noted, _seen - 1)
					if _keep(item) and _choice != "off":
						_plan(item, WAITS)
			"penalty":
				sent.append(noted)
	for noted in sent:
		var item := _penalty(noted)
		if _keep(item) and _choice == "all" and speed <= PENALTY_SPEED and _next.is_empty():
			_plan(item, WAITS_PENALTY)
	for foul in _fouls:
		if foul["clip"] == null and recorder.now >= float(foul["at"]) + AFTER_FOUL:
			foul["clip"] = _clip_of(foul)


func _plan(item: Dictionary, wait: float) -> void:
	_next = item
	due = item["what"]
	_starts_in = wait
	_waited = 0.0


## Adds it to the list. Returns false if there is nothing to show.
func _keep(item: Dictionary) -> bool:
	if item.is_empty():
		return false
	kept.append(item)
	if kept.size() > MOST_KEPT:
		kept.pop_front()
	_fill_menu()
	return true


func _leave_out(why: String) -> void:
	left_out[why] = int(left_out.get(why, 0)) + 1


## `number` is where the goal stands in the game's own list, to find the shot and the pass before it.
func _goal(goal: Dictionary, number: int) -> Dictionary:
	var sim: LiveDirector = _view.sim
	var side := int(goal["side"])
	var scorer := int(goal["player"])
	var clip := ReplayClip.new(recorder.since(maxf(recorder.now - BEFORE, 0.0)))
	if scorer == 0 or clip.frames.size() < 4 or clip.end() - clip.start() < NEEDS:
		_leave_out("the recording is too short")
		return {}
	# The recording knows best when the puck was over the line.
	var in_at := clip.end()
	var way := sim.attack_direction(side)
	for i in range(clip.frames.size() - 1, -1, -1):
		var puck := clip.frames[i].puck.origin
		if puck.x * way < MatchDirector.GOAL_LINE or absf(puck.z) > 1.0:
			break
		in_at = clip.frames[i].time
	# How long before the goal he shot, had it, and was passed it.
	var shot_ago := INF
	var got_ago := INF
	var pass_ago := INF
	var is_rebound := false
	var events := sim.live.events
	for i in range(number - 1, -1, -1):
		var noted := events[i]
		var ago := float(goal["time"]) - float(noted["time"])
		if noted["period"] != goal["period"] or ago > BEFORE or noted["what"] == "faceoff":
			break
		if int(noted["side"]) != side:
			is_rebound = is_rebound or (noted["what"] == "save" and shot_ago < INF and ago - shot_ago < 2.0)
			continue
		match noted["what"]:
			"shot", "tip":
				if shot_ago == INF and int(noted["player"]) == scorer:
					shot_ago = ago
			"has":
				if got_ago == INF and shot_ago < INF and int(noted["player"]) == scorer:
					got_ago = ago
			"pass":
				if pass_ago == INF and shot_ago < INF and int(noted.get("to", 0)) == scorer:
					pass_ago = ago
	var shot_at := clampf(in_at - (shot_ago if shot_ago < 3.0 else 0.4), clip.start() + 0.1, in_at - 0.05)
	var got_at := in_at - got_ago
	var pass_at := in_at - pass_ago if pass_ago < shot_ago + 2.5 else shot_at - 2.0
	var goalie := 0
	var others: Array[int] = []
	for player: Player in sim.dressed[1 - side]:
		if clip.is_on_ice(player.id, shot_at):
			if player.is_goalie():
				goalie = player.id
			else:
				others.append(player.id)
	var story := {"scorer": scorer, "goalie": goalie, "way": way, "pass_at": pass_at, "shot_at": shot_at, "in_at": in_at}
	var kind := "shot"
	var spot := clip.spot_of(scorer, shot_at)
	var net := Vector3(way * MatchDirector.GOAL_LINE, 0, 0)
	if goal.get("empty_net", false) or goalie == 0:
		kind = "empty net"
	elif is_rebound:
		kind = "rebound"
	elif shot_at - got_at < 0.5:
		kind = "one-timer"
	elif spot.distance_to(net) < 14.0 and others.all(func(id: int) -> bool:
			var other := clip.spot_of(id, shot_at)
			return other.distance_to(net) >= spot.distance_to(net) and other.distance_to(spot) >= 2.5):
		kind = "breakaway"
	elif float(goal.get("distance", 0.0)) > 14.0:
		kind = "point"
	story["kind"] = kind
	# What follows the goal is still to be seen: _ready_clip() adds it.
	return {"what": "goal", "event": goal, "story": story, "clip": clip, "label": _label(goal, "Goal")}


## What was kept of a foul, or null if it is too little.
func _clip_of(foul: Dictionary) -> ReplayClip:
	var at: float = foul["at"]
	var clip := ReplayClip.new(recorder.since(maxf(at - 2.4, 0.0)))
	if clip.frames.is_empty() or clip.start() > at - 0.6 or clip.longest_gap() > LONGEST_GAP:
		return null
	return clip


func _penalty(penalty: Dictionary) -> Dictionary:
	var found := {}
	for foul in _fouls:
		var noted: Dictionary = foul["event"]
		if noted["foul"] == penalty["foul"] and noted["side"] == penalty["side"] and noted["on"] == penalty.get("on", 0):
			found = foul
	if found.is_empty() or penalty.get("bench", false):
		_leave_out("nothing to see")
		return {}
	_fouls.erase(found)
	var clip: ReplayClip = found["clip"] if found["clip"] else _clip_of(found)
	if clip == null:
		_leave_out("the recording is too short")
		return {}
	var hit_at: float = found["at"]
	var guilty := int(found["event"]["player"])
	# The puck over the glass has no victim.
	var victim := int(penalty.get("on", 0))
	if victim == 0:
		victim = guilty
	if not clip.is_on_ice(guilty, hit_at) or not clip.is_on_ice(victim, hit_at):
		_leave_out("nothing to see")
		return {}
	var story := {"guilty": guilty, "victim": victim, "is_mutual": false, "hit_at": hit_at, "from": maxf(hit_at - 2.0, clip.start()), "to": hit_at + 1.7}
	return {"what": "penalty", "event": penalty, "story": story, "clip": clip, "label": _label(penalty, "Penalty")}


func _label(noted: Dictionary, what: String) -> String:
	var sim: LiveDirector = _view.sim
	var team: Team = _view._home if int(noted["side"]) == 0 else _view._away
	var who: Player = sim._players.get(int(noted["player"]))
	var left := ceili(maxf(sim.live.period_length - float(noted["time"]), 0.0))
	return "%s %d:%02d  %s: %s%s" % [TvFacts.period_name(sim, int(noted["period"])), left / 60, left % 60, what, team.id, " " + who.last_name if who else ""]


# --- Showing it ---

## What has been recorded since goes on the end, and a smaller copy is made for the list.
func _ready_clip(item: Dictionary) -> void:
	if item.get("is_ready", false):
		return
	item["is_ready"] = true
	var clip: ReplayClip = item["clip"]
	var last: float = item["story"]["in_at" if item["what"] == "goal" else "hit_at"] + 2.2
	if clip.end() < last and not recorder.frames.is_empty() and recorder.frames[0].time <= clip.end():
		var frames := clip.frames.duplicate()
		for frame in recorder.frames:
			if frame.time > clip.end() and frame.time <= last:
				frames.append(frame)
		clip = ReplayClip.new(frames)
	item["clip"] = clip
	var job := {"item": item, "clip": null, "task": -1}
	job["task"] = WorkerThreadPool.add_task(func() -> void: job["clip"] = clip.thinned())
	_shrinking.append(job)


## The wipe is about to come, and the cameras are chosen meanwhile.
func _announce(item: Dictionary) -> void:
	_finish_planning()
	_ready_clip(item)
	current = item.duplicate()
	event = item["event"]
	state = State.COMING
	_next = {}
	_wipe = 0.0
	var stand: Vector3 = _view._broadcast.place
	var clip: ReplayClip = current["clip"]
	var story: Dictionary = current["story"].duplicate()
	var is_goal: bool = current["what"] == "goal"
	if not is_goal:
		story["to"] = minf(story["to"], clip.end())
	_planning = WorkerThreadPool.add_task(func() -> void:
		var angles := ReplayAngles.new(clip, stand)
		var found: Array[ReplayAngles.Shot] = []
		if is_goal:
			found = angles.goal(story)
		else:
			var shot := angles.foul(story)
			if shot:
				found.append(shot)
		shots = found)


func _finish_planning() -> void:
	if _planning >= 0:
		WorkerThreadPool.wait_for_task_completion(_planning)
		_planning = -1


## Swaps the recordings in the list for the smaller copies that are ready.
func _collect(all: bool) -> void:
	for job in _shrinking.duplicate():
		if all or WorkerThreadPool.is_task_completed(job["task"]):
			WorkerThreadPool.wait_for_task_completion(job["task"])
			job["item"]["clip"] = job["clip"]
			_shrinking.erase(job)
	# Whatever isn't going to be shown now is only kept small, too. Its last moments have been seen by then.
	for item in kept:
		if not item.get("is_ready", false) and not is_same(item, _next) and recorder.now > (item["clip"] as ReplayClip).end() + 2.5:
			_ready_clip(item)


func _exit_tree() -> void:
	_finish_planning()
	_collect(true)


## The picture is covered: the live match stops here, and the arena goes back in time.
func _begin() -> void:
	_finish_planning()
	_starts_in = -1.0
	if shots.is_empty():
		_leave_out("no camera could see it")
		stop()
		return
	(current["clip"] as ReplayClip).hold(_view)
	_view._spray.hide()
	_view._spray.speed_scale = 0.0
	_snow.show()
	_graphics.show_words(true)
	state = State.SHOWING
	is_showing = true
	_start_shot(0)
	_draw(0.0)
	_camera.current = true


func _start_shot(number: int) -> void:
	shot_number = number
	time = shots[number].starts
	_snow.restart()
	_snow.emitting = false


## Moves the replay on. Returns false when the live match is back.
func _advance(delta: float) -> bool:
	var shot := shots[shot_number]
	pace = shot.pace_at(time)
	time += delta * pace
	if _wipe < 1.0:
		_wipe += delta / WIPE_TIME
		_graphics.wipe_to(_wipe)
	if time >= shot.ends:
		if shot_number + 1 < shots.size():
			_start_shot(shot_number + 1)
		else:
			time = shot.ends
	# The last wipe starts early enough to cover the picture when the replay is over.
	if shot_number == shots.size() - 1 and _wipe >= 1.0 and shot.ends - time <= WIPE_TIME * 0.5 * shot.pace_at(time):
		_wipe = 0.0
		_is_leaving = true
	if _is_leaving and _wipe >= 0.5:
		_put_back()
		state = State.LEAVING
		current = {}
		_is_picked = false
		return false
	_draw(delta)
	return true


func _draw(delta: float) -> void:
	var shot := shots[shot_number]
	(current["clip"] as ReplayClip).show(_view, time, _snow)
	_snow.speed_scale = pace if delta > 0.0 else 0.0
	_camera.fov = shot.fov_at(time)
	_camera.look_at_from_position(shot.place_at(time), shot.aim_at(time))
	_camera.attributes = _focus if shot.is_close else null
	_focus.dof_blur_far_enabled = shot.is_close
	_focus.dof_blur_far_distance = shot.place_at(time).distance_to(shot.aim_at(time)) + 1.8


func _put_back() -> void:
	(current["clip"] as ReplayClip).let_go(_view)
	is_showing = false
	_is_leaving = false
	_snow.hide()
	_view._spray.show()
	_view._camera.current = true
	_graphics.show_words(false)


# --- The list ---

## In the row with the other buttons, as soon as there is something in it.
func _add_menu() -> void:
	_menu = MenuButton.new()
	_menu.text = "Highlights"
	_menu.flat = false
	_menu.tooltip_text = "Watch a goal or a penalty of this game again"
	_menu.hide()
	_menu.get_popup().index_pressed.connect(func(index: int) -> void: pick(kept.size() - 1 - index))
	(_view._row as Control).add_child(_menu)


## The newest is at the top.
func _fill_menu() -> void:
	var list := _menu.get_popup()
	list.clear()
	for i in range(kept.size() - 1, -1, -1):
		list.add_item(kept[i]["label"])
	_menu.show()


## What the recording and the list take up, in bytes.
func memory() -> Dictionary:
	var total := 0
	for item in kept:
		total += (item["clip"] as ReplayClip).bytes()
	return {"recording": recorder.bytes(), "list": total}
