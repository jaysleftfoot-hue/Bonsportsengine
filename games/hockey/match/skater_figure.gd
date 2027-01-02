class_name SkaterFigure
extends Node3D
## A 3D player: the model in team colours, animated to match what the MatchDirector says they're doing.
## The models come from tools/players.

const SKATER_MODEL := preload("res://assets/hockey/pro/players/skater.glb")
const GOALIE_MODEL := preload("res://assets/hockey/pro/players/goalie.glb")
const JERSEY_SHADER := preload("res://match/jersey.gdshader")
const GEAR_SHADER := preload("res://match/gear.gdshader")
const GOALIE_GEAR_SHADER := preload("res://match/goalie_gear.gdshader")
const MASK_SHADER := preload("res://match/mask.gdshader")
## Real surfaces for the gear. Each has a picture, the width of one repeat in metres, and how bumpy it is.
const MATERIALS := {
	"leather": [preload("res://assets/shared/players/materials/leather.png"), 0.26, 1.5],
	"hide": [preload("res://assets/shared/players/materials/leather.png"), 0.12, 0.7],
	"nylon": [preload("res://assets/shared/players/materials/nylon.png"), 0.30, 1.0],
	"mesh": [preload("res://assets/shared/players/materials/mesh.png"), 0.15, 1.3],
	"plastic": [preload("res://assets/shared/players/materials/plastic.png"), 0.30, 0.35],
	"rubber": [preload("res://assets/shared/players/materials/rubber.png"), 0.12, 1.2],
}
## What each part is made of.
const MADE_OF := {
	"jersey": "mesh", "sock": "mesh", "pants": "nylon", "base": "nylon", "strap": "nylon", "lace": "nylon",
	"glove": "hide", "glove_trim": "leather", "pad": "leather", "pad_trim": "leather",
	"boot": "plastic", "toe": "plastic", "holder": "plastic", "helmet": "plastic", "fitting": "rubber", "tape": "nylon",
}

const LOOPS: Array[String] = [
	"ready", "sit", "stand", "skate", "sprint", "glide", "lean_left", "lean_right", "cross_left", "cross_right", "backward", "stop", "stop_left", "shuffle_left", "shuffle_right", "cheer", "fist_pump",
	"cruise", "cruise_left", "cruise_right", "stroll", "thighs", "trail", "tap", "tap_right", "pat", "hug", "slump", "shake", "shove", "tired", "lined_up", "draw", "hurt", "bench_tap",
	"relax", "cover", "raise", "battle",
]
## Moods from Stoppage that take the legs as well. The others leave them gliding. Goalies always use their whole body.
const WHOLE_BODY: Array[String] = ["tired", "lined_up", "draw", "hurt", "battle"]
## Moods in which the lower hand is off the stick.
const ONE_HANDED: Array[String] = ["trail", "tap", "tap_right", "pat", "hug", "slump", "shake", "hurt"]
## Moods in which the head does something of its own instead of looking around.
const HEAD_BUSY: Array[String] = ["slump", "shake", "tired", "draw", "cover", "hurt"]
## Players further than this from the puck, and slower than this, stand up and glide while they can.
const EASY_DISTANCE := 5.0
const EASY_SPEED := 6.6
## How long it takes to get over the boards, and how high.
const HOP_TIME := 0.7
const HOP_HEIGHT := 0.95
## Walking pace behind the boards.
const WALK_SPEED := 1.9
const LOWER_BODY: Array[String] = ["pelvis", "thigh_L", "thigh_R", "shin_L", "shin_R", "foot_L", "foot_R"]
## The puck is drawn bigger than a real one so it can be seen from the stands.
const PUCK_RADIUS := 0.06
const PUCK_HEIGHT := 0.036
## Skating speed (m/s) at which the stride animation plays at its normal rate.
const STRIDE_SPEED := 6.5
const STRIDE_GAIN := 0.55
const STRIDE_TIME := 0.32
## What the ice and the air take from a skater, in m/s², at no speed and for each (m/s)² of it.
const ICE_DRAG := 0.06
const AIR_DRAG := 0.0035
## How long the body takes to come round to where he's heading, in seconds.
const TURN_DELAY := 0.16
const AIM_DELAY := 0.08
## Two opponents this close, and slower than this, are fighting for the puck with their bodies.
const BATTLE_ROOM := 1.35
const BATTLE_SPEED := 3.0
## Seconds after a save in which the goalie is still down on the ice, and how far into the clip he's down.
const DOWN_FOR := 0.85
const DOWN_AFTER := 0.18
## Where each skating animation sits: left to right for turning, and up from backwards through standing and gliding to striding.
const SKATING := {
	"backward": Vector2(0, -1), "ready": Vector2(0, 0), "glide": Vector2(0, 1), "skate": Vector2(0, 2),
	"lean_left": Vector2(-1, 1), "lean_right": Vector2(1, 1), "cross_left": Vector2(-1, 2), "cross_right": Vector2(1, 2), "sprint": Vector2(0, 3),
}
const SKATING_TRIANGLES: Array[Array] = [
	["backward", "ready", "lean_left"], ["backward", "ready", "lean_right"], ["ready", "glide", "lean_left"], ["ready", "glide", "lean_right"],
	["glide", "skate", "lean_left"], ["glide", "skate", "lean_right"], ["skate", "cross_left", "lean_left"], ["skate", "cross_right", "lean_right"],
	["skate", "sprint", "cross_left"], ["skate", "sprint", "cross_right"],
]
## Sideways push (m/s²) that takes a full lean, and slowing down that starts and finishes turning the skates sideways to stop.
const FULL_LEAN := 8.0
## A change of speed up to the first, in m/s, is only a touch and doesn't show on a body. From the second on all of it does.
const TOUCH := 0.7
const BLOW := 2.4
## No blow is shown as more than this, in m/s: with more than that he couldn't keep his feet.
const STAYS_UP := 3.0
## The part of the fall animations that gets him up, in seconds: still lying there, and on his feet. See tools/players/falls.py.
const GETS_UP := Vector2(1.14, 2.6)
## A blow this hard, in m/s, sends him over its own way.
const SENT_OVER := 1.5
## How far his head and his skates are from his hips when he lies there, in metres.
const HEAD_REACH := 1.25
const FEET_REACH := 0.7
const STOP_FROM := 4.5
## About how long he takes, in seconds, to go from one way of skating to another: into a lean, into a stop, from working to
## gliding and back, and a goalie into a shuffle.
const LEANS_IN := 0.24
const STOPS_IN := 0.2
const EASES_IN := 0.4
const WORKS_IN := 0.24
const SHUFFLES_IN := 0.16
const STOP_FULL := 7.5
## Every move that can be started with play(), and how many seconds in the puck is hit, let go or stopped. Cheers have no such moment.
const MOMENTS := {"shoot": 0.35, "wrist": 0.35, "backhand": 0.35, "pass": 0.15, "save": 0.17, "glove": 0.17, "blocker": 0.17, "half_left": 0.17, "half_right": 0.17, "kick_left": 0.17, "kick_right": 0.17,
	"lunge_left": 0.17, "lunge_right": 0.17, "check": 0.28, "cheer": 0.0, "fist_pump": 0.0}
## How long a cheer started with play() lasts, in seconds.
const CHEER_TIME := 2.4
## Shots from further out than this are slap shots.
const SLAP_RANGE := 14.0

## Sent when the pose for this frame is finished, which is after everything has had its _process.
signal posed

## 0 for home, 1 for away.
var side := 0

var _is_goalie := false
var _prints: JerseyPrints
var _team: Team
var _tree: AnimationTree
var _jersey: ShaderMaterial
var _looks: PlayerLooks
var _label: Label3D
var _player: Player
var _moves_seen := 0
## Where the player is on the SKATING map. For goalies x is the shuffle: -1 left, 1 right.
var _motion := Vector2.ZERO
## How fast each of these is changing. A body gathers way and loses it: it never starts or stops leaning at full speed.
var _motion_speed := Vector2.ZERO
var _easy_speed := 0.0
var _easy_motion_speed := Vector2.ZERO
var _stop_speed := 0.0
var _cheer := 0.0
## 1 when sitting on the bench or in the box, and 0 when standing there.
var _sit := 0.0
## 1 when off the ice.
var _off := 0.0
var _resting := false
var _is_walking := false
## Time a player sitting still hasn't been animated for yet.
var _owed := 0.0
## Coming on: where from, relative to the skater, and how much of it is left.
var _hop_from := Vector3.ZERO
var _hop_left := 0.0
var _hop_time := HOP_TIME
## The gate he is going through, or nothing, and how far open it is. See LiveMatch3D.
var gate := Vector2.INF
var gate_open := 0.0
## The hinge of a door that is swinging next to him while he walks behind the boards: he lets it swing first.
var door_swings := Vector2.INF
## Whoever comes off no further than this from a gate, along the boards, goes through it. The others climb over the boards.
const TAKES_GATE := 2.4
## How fast he glides along the boards to it, where he waits for the door, and how long it takes to climb over.
const GLIDES := 3.6
const OFF_BOARDS := 0.5
const OVER_TIME := 0.8
var _over_left := 0.0
var _over_from := Vector3.ZERO
var _body: MeshInstance3D
var _cheer_left := 0.0
var _stop := 0.0
## 1 when standing up and gliding along, and 0 when bent over and working.
var _easy := 0.0
var _easy_motion := Vector2.ZERO
## The rest turns of joints that need one of their own, for skaters and for goalies.
static var _rests := {}

var _faceoff: FaceoffMotion
var _mood := ""
var _mood_share := 0.0
var _mood_layer: AnimationNodeBlend2
var _mood_clip: AnimationNodeAnimation
## A goalie at his post, and nothing for skaters.
var _hug: PostHug
var _slide: PadSlide
## Seconds played, starting at a different number for everyone so that nobody moves in step.
var _age := 0.0
## How far the head is turned to look at something: across and up, in radians.
var _look := Vector2.ZERO
var _push := 0.0
var _last_vel := Vector2.ZERO
var _accel := Vector2.ZERO
## How fast he's turning, in radians a second.
var _spin := 0.0
## He is lining up a pass or a shot, or following through: his body goes where he aims, not where he skates.
var aims := false
var _turns_in := TURN_DELAY
## How far the blade is from where the animation has it, in the world.
var _stretch := Vector2.ZERO
## How fast the blade is moving, from where the animation has it. The stick has weight: arms speed it up and slow it down.
var _stretch_vel := Vector2.ZERO
var _stretch_to := Vector2.ZERO
## Strides are pushes: each one gives him about STRIDE_GAIN m/s. They build up as his legs have to make up for what he's gaining and for what
## the ice and the air take, and a stride lasts STRIDE_TIME once it has begun.
var _stride_due := 0.0
var _stride_left := 0.0
## Seconds left of a fight for the puck, so that it doesn't start and stop with every step.
var _battle := 0.0
var _skeleton: Skeleton3D
var _footing: Footing
var _balance: BodyMotion
## How his age has him skate and stand, see AgeLooks.
var _carriage := AgeLooks.Carriage.new()
## Blows on his body, shown from numbers: see BodyImpact. The game calls impact.strike(), knock() or go_down().
## Officials, who build their own skeleton, have none.
var impact: BodyImpact
var _falls_seen := 0
## Which way he is falling or fell, along the ice, and whether he is on his way up.
var _fall_way := Vector2.ZERO
var _is_rising := false
## How far he is drawn from where the game has him, to keep all of him on the ice side of the boards.
var _kept_in := Vector2.ZERO
## The same to keep him out of other bodies, the boards and the nets, and whether the boards are in his way. See SolidBodies.
var _shoved := Vector2.ZERO
var stays_inside := false
var _fall_clip: AnimationNodeAnimation
## The clips that are swapped to vary shots, saves and celebrations.
var _shot_clip: AnimationNodeAnimation
var _save_clip: AnimationNodeAnimation
## For a save from down on the ice, straight after another one.
var _again_clip: AnimationNodeAnimation
var _last_save := -10.0
## Both his knees are down in front of him, so that he can push across from there.
var _is_square := true
var _saves_low := false
var _cheer_clip: AnimationNodeAnimation


## The home team wears its main colour and the away team wears white.
func setup(team: Team, is_home: bool, is_goalie: bool, prints: JerseyPrints) -> void:
	_is_goalie = is_goalie
	_team = team
	_prints = prints
	var model: Node3D = (GOALIE_MODEL if is_goalie else SKATER_MODEL).instantiate()
	# The models face +z but the game treats -z as forward.
	model.rotation.y = PI
	add_child(model)
	var worn := _dress(model, team, is_home)
	_looks = PlayerLooks.new(model, _body, worn, team, is_goalie)
	_build_animation(model)

	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 2.2
	_label.font_size = 48
	_label.outline_size = 12
	_label.pixel_size = 0.0055
	_label.modulate.a = 0.85
	add_child(_label)


## Dresses the figure as one player for the whole game.
func become(player: Player) -> void:
	_wear(player)
	_age = float(hash(player.id) % 1000) / 100.0
	_tree.advance(_age)


## How fast he's moving over the ice.
func velocity() -> Vector3:
	return Vector3.ZERO if _resting else Vector3(_last_vel.x, 0, _last_vel.y)


## Shows him without a helmet or mask, which the menus do. Call it after become().
func bare_head(bare := true) -> void:
	_looks.bare_head(bare)


## Gives him another look on his face than his usual one. Call it before become().
func show_expression(expression: String) -> void:
	_looks.expression = expression


func is_resting() -> bool:
	return _resting


## How high his eyes are right now, above the ice.
func eye_height() -> float:
	return (_skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("head"))).origin.y + 0.1


## Whether he's on his way to his seat, or getting up from it.
func is_walking() -> bool:
	return _is_walking


func is_seated() -> bool:
	return _sit == 1.0


## Leaves the bench or the box. Someone who was close by comes over the boards or through the gate; at the start of a
## period everyone is simply in place.
func _come_on(skater: MatchDirector.Skater) -> void:
	_resting = false
	_is_walking = false
	_show_shadow(true)
	_footing.active = true
	_moves_seen = skater.move_count
	_falls_seen = skater.falls
	skater.knock = Vector2.ZERO
	_balance.still()
	_fall_way = Vector2.ZERO
	_is_rising = false
	_kept_in = Vector2.ZERO
	if impact:
		impact.still()
	if _faceoff:
		_faceoff.still()
	_last_vel = skater.vel
	_accel = Vector2.ZERO
	_spin = 0.0
	_stretch = Vector2.ZERO
	_footing.reach = Vector3.ZERO
	_battle = 0.0
	_motion = Vector2.ZERO
	_motion_speed = Vector2.ZERO
	_easy_speed = 0.0
	_easy_motion_speed = Vector2.ZERO
	_stop_speed = 0.0
	_push = 0.0
	_stop = 0.0
	_easy = 0.0
	_mood_share = 0.0
	_cheer = 0.0
	_cheer_left = 0.0
	_hop_left = 0.0
	gate = Vector2.INF
	_over_left = 0.0
	var gap := position - Vector3(skater.pos.x, 0, skater.pos.y)
	if gap.length() < 5.0:
		_hop_from = gap
		_hop_time = HOP_TIME
		if position.z > 0.0 or _is_goalie:
			# In front of the opening first, and then straight out.
			gate = Benches.box_gate(skater.side) if position.z > 0.0 else Benches.bench_gate(skater.side, skater.pos.x)
			_hop_time = 0.45 + absf(position.x - gate.x) * 0.3
			_hop_from = position
		_hop_left = _hop_time
		if gap.z < 0.0 and not _is_goalie:
			_tree.set("parameters/hop/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	else:
		_off = 0.0
		rotation.y = atan2(-skater.facing.x, -skater.facing.y)


## Where he is on his way out through the gate to `spot`, so long after he set off.
func _out_of_gate(spot: Vector3, after: float) -> Vector3:
	var along := _hop_time - 0.45
	if after < along:
		return Vector3(lerpf(_hop_from.x, gate.x, after / along), _hop_from.y, _hop_from.z)
	var share := (after - along) / 0.45
	var found := Vector3(spot.x, lerpf(_hop_from.y, 0.0, share), lerpf(_hop_from.z, spot.z, share))
	# Straight through the opening, and only then where he skates.
	var clear := smoothstep(MatchDirector.HALF_WIDTH - 0.25, MatchDirector.HALF_WIDTH - 0.75, absf(found.z))
	found.x = lerpf(gate.x, spot.x, minf(clear, share))
	return found


## Shows a player who isn't on the ice: walking to `spot` behind the boards, sitting there, or on his feet at the boards.
## `gesture` is "cheer", "bench_tap" for a glove held out over the boards, or nothing.
func rest(spot: Vector3, standing: bool, gesture: String, delta: float, rate: float) -> void:
	var cheering := gesture == "cheer"
	var time := delta * rate
	_footing.gone_by = delta
	var side_of_ice := signf(spot.z)
	var wall := MatchDirector.HALF_WIDTH
	if not _resting:
		_resting = true
		_shoved = Vector2.ZERO
		_balance.still()
		if impact:
			impact.still()
		if _faceoff:
			_faceoff.still()
		_hop_left = 0.0
		_over_left = 0.0
		gate = Vector2.INF
		_motion = Vector2.ZERO
		_motion_speed = Vector2.ZERO
		_label.hide()
		_show_shadow(false)
		_tree.set("parameters/motion/blend_position", 0.0 if _is_goalie else Vector2.ZERO)
		if not _is_goalie:
			_tree.set("parameters/stop/blend_amount", 0.0)
		if position.z * side_of_ice < wall - 2.5:
			# The period is over, so he has had time to get there.
			position = spot
			_sit = 1.0
			_off = 1.0
		else:
			_sit = 0.0
	var aisle := side_of_ice * (wall + Benches.AISLE)
	var target := spot
	var has_arrived := absf(position.x - spot.x) < 0.12
	var speed := WALK_SPEED
	var is_outside := position.z * side_of_ice < wall + 0.3
	if is_outside and gate == Vector2.INF and _over_left <= 0.0:
		gate = Benches.box_gate(side) if side_of_ice > 0.0 else Benches.bench_gate(side, position.x)
		if side_of_ice < 0.0 and not _is_goalie and absf(position.x - gate.x) > TAKES_GATE:
			gate = Vector2.INF
			_over_left = OVER_TIME
			_over_from = position
			_tree.set("parameters/hop/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	if _over_left > 0.0:
		target = Vector3(_over_from.x, Benches.FLOOR, aisle)
	elif is_outside:
		var is_in_front := absf(position.x - gate.x) < 0.06
		target = Vector3(gate.x, Benches.FLOOR, aisle)
		if not is_in_front or gate_open < 0.85 and position.z * side_of_ice <= wall - OFF_BOARDS + 0.01:
			target = Vector3(gate.x, 0.0, side_of_ice * (wall - OFF_BOARDS))
			speed = GLIDES
	elif gate != Vector2.INF and position.z * side_of_ice < wall + Benches.AISLE - 0.02:
		target = Vector3(gate.x, Benches.FLOOR, aisle)
	elif not has_arrived:
		target = Vector3(spot.x, Benches.FLOOR, aisle)
	elif cheering:
		# Clear of the boards, with room for a stick in the air.
		target.z = aisle + side_of_ice * 0.35
		if Benches.BENCH_GATES.any(func(middle: float) -> bool: return absf(absf(spot.x) - middle) < 0.75):
			# And of a door that may open.
			target.z = aisle + side_of_ice * 0.6
	elif standing or gesture != "":
		target.z = aisle
	var from := position
	if not is_outside and _over_left <= 0.0 and position.z * side_of_ice >= wall + Benches.AISLE - 0.02:
		gate = Vector2.INF
	if _over_left > 0.0:
		_over_left = maxf(_over_left - time, 0.0)
		var done := 1.0 - _over_left / OVER_TIME
		position = _over_from.lerp(target, smoothstep(0.1, 0.9, done))
		position.y += sin(done * PI) * HOP_HEIGHT
	else:
		var next := position.move_toward(target, speed * time)
		var gap := Vector2(position.x, position.z).distance_to(door_swings) if door_swings != Vector2.INF else 0.0
		if is_outside or gate != Vector2.INF or gap == 0.0 or Vector2(next.x, next.z).distance_to(door_swings) >= minf(gap, Benches.GATE_WIDTH + 0.35):
			position = next
	_is_walking = position != target or not has_arrived
	var wants_seat := has_arrived and not standing and gesture == ""
	_sit = move_toward(_sit, 1.0 if wants_seat else 0.0, time * 2.2)
	# Still on his skates until he is behind the boards.
	_off = move_toward(_off, 0.0 if _over_left > 0.0 or is_outside else 1.0, time * 3.0)
	_tree.set("parameters/sit/blend_amount", smoothstep(0.0, 1.0, _off))
	_tree.set("parameters/stand/blend_amount", smoothstep(0.0, 1.0, 1.0 - _sit))
	var look := Vector3(0, 0, -side_of_ice)
	if _over_left > 0.0 or is_outside and absf(position.z - from.z) > absf(position.x - from.x):
		look = Vector3(0, 0, side_of_ice)
	elif not has_arrived and absf(position.x - from.x) > absf(position.z - from.z):
		look = position - from
	rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-10.0 * time))
	if not _is_goalie:
		if gesture != "" and _cheer == 0.0:
			# Both arms up. A fist pump would swing the stick through the boards.
			_cheer_clip.animation = gesture
		_cheer_left = maxf(_cheer_left - time, 0.0)
		_cheer = move_toward(_cheer, 1.0 if gesture == _cheer_clip.animation else 0.0, time * 4.0)
		_tree.set("parameters/cheer/blend_amount", _cheer)
		_footing.grip = 1.0 - _cheer
		_footing.plays = false
		_footing.turn = Vector2.ZERO
	# Players sitting still take turns being animated, which saves a lot of work.
	_owed += time
	var is_still := _sit == 1.0 and _off == 1.0 and not _is_walking and _cheer == 0.0
	# The sitting pose needs no help to keep skates and stick in place.
	if _footing.active == is_still:
		_footing.active = not is_still
	if is_still and (Engine.get_process_frames() + get_index()) % 6:
		return
	_tree.advance(_owed)
	_owed = 0.0


const GONE_SHADER := preload("res://match/gone.gdshader")
static var _gone: ShaderMaterial
## What his stick and its tape are made of, by surface, while it isn't shown.
var _put_by := {}


## Lets each of these know where the bodies next to him are, so that he keeps his stick out of them.
static func tell_apart(figures: Array, time := 0.0, officials: Array = []) -> void:
	var there: Array = figures.filter(func(figure: SkaterFigure) -> bool: return figure.visible and not figure.is_resting())
	if time > 0.0:
		SolidBodies.apart(there, time)
	# A stick stays out of the officials too, who mind their own way.
	var everybody := there + officials.filter(func(figure: SkaterFigure) -> bool: return figure.visible)
	for figure: SkaterFigure in figures:
		# There are no boards in an open door.
		figure._footing.goes_through = figure.gate != Vector2.INF or figure.is_resting()
	for figure: SkaterFigure in there:
		figure._footing.others.clear()
		for other: SkaterFigure in everybody:
			var off := other.global_position - figure.global_position
			if other == figure or off.length_squared() > CLOSE_BY * CLOSE_BY:
				continue
			var into := figure._skeleton.global_transform.affine_inverse() * other._skeleton.global_transform
			for part: Array in other._outline:
				# Where they are by the time this frame is drawn, going on the way they went.
				figure._footing.others.append([into * (part[0] + part[3]), into * (part[1] + part[4]), part[2]])
			for boot in other._boots:
				figure._footing.others.append([into * (boot[0] as Vector3), into * (boot[1] as Vector3), boot[2]])


## Takes down where his body and legs are now, and how far they came since the last frame.
func _draw_outline() -> void:
	if _footing.empty < 1.0:
		stick_drawn = stick_place()
	var now := _footing.outline(_skeleton)
	_boots = _footing.boots(_skeleton)
	# A pose can be worked out more than once for the same frame.
	var frame := Engine.get_process_frames()
	if frame != _outlined:
		_outlined = frame
		_outline_was = _outline
	for i in now.size():
		var before: Array = _outline_was[i] if i < _outline_was.size() else now[i]
		now[i].append((now[i][0] - before[0]).limit_length(MOST_AHEAD))
		now[i].append((now[i][1] - before[1]).limit_length(MOST_AHEAD))
	_outline = now


var _outline_was: Array[Array] = []
var _outlined := -1
const MOST_AHEAD := 0.12
## How near somebody has to be for a stick to get to him, in metres.
const CLOSE_BY := 2.6
## His body and legs as they were last drawn, see Footing.outline().
var _outline: Array[Array] = []
## And his boots, which only sticks mind.
var _boots: Array[Array] = []


func skeleton() -> Skeleton3D:
	return _skeleton


## Where his skates run over the ice.
func edges() -> EdgeLine:
	return _footing.edges


## How his shaft is bent, for a replay: see Footing.bow.
func shaft_bow() -> Vector4:
	return _footing.bow


## Draws the shaft bent like this, or as his hands have it now.
func bend_shaft(bow: Vector4) -> void:
	if bow.w <= 0.0 and not _is_bent:
		return
	_is_bent = bow.w > 0.0
	var stick := _skeleton.get_bone_global_pose(_footing._stick)
	var way := stick.basis * Vector3(bow.x, bow.y, bow.z)
	for part: String in ["stick", "tape"]:
		var material: ShaderMaterial = _looks._worn[part]
		material.set_shader_parameter("shaft_top", stick.origin)
		material.set_shader_parameter("shaft_heel", stick * _footing._blade[0])
		material.set_shader_parameter("shaft_bow", Vector4(way.x, way.y, way.z, bow.w))


var _is_bent := false

func _bend_shaft() -> void:
	bend_shaft(_footing.bow)


func has_no_stick() -> bool:
	return not _put_by.is_empty()


## Without a stick, and perhaps with half of a broken one still in his hands. Call it after show_skater().
func empty_handed(is_bare: bool, holds_half: bool, time: float) -> void:
	show_stick(not is_bare)
	var free := is_bare and not holds_half
	if free:
		_footing.grip = 0.0
		_footing.plays = false
	# Celebrations and falls have something else for his arms to do.
	var busy := maxf(_cheer, _mood_share if not _mood in ["", "battle"] else 0.0)
	# The stick is gone at once, and his arms take a moment.
	_footing.empty = 1.0 if free else 0.0
	_footing.hangs = move_toward(_footing.hangs, 1.0 - busy if free else 0.0, time / 0.3)
	if not is_bare:
		_footing.picks.share = 0.0


func show_stick(shown: bool) -> void:
	if shown == _put_by.is_empty():
		return
	if _gone == null:
		_gone = ShaderMaterial.new()
		_gone.shader = GONE_SHADER
	if shown:
		for surface: int in _put_by:
			_body.set_surface_override_material(surface, _put_by[surface])
		_put_by.clear()
		return
	for surface in _stick_surfaces():
		_put_by[surface] = _body.get_surface_override_material(surface)
		_body.set_surface_override_material(surface, _gone)


func _stick_surfaces() -> Array:
	return range(_body.mesh.get_surface_count()).filter(func(surface: int) -> bool: return _body.mesh.surface_get_material(surface).resource_name in ["stick", "tape"])


## Read from the graphics card only once, because that takes long enough to be seen.
static var _stick_arrays := {}


## A loose stick just like his, or half of it: see LooseSticks.build().
func stick_mesh(part: String, cut: float) -> ArrayMesh:
	var surfaces := []
	if not _stick_arrays.has(_body.mesh):
		_stick_arrays[_body.mesh] = _stick_surfaces().map(func(surface: int) -> Array: return _body.mesh.surface_get_arrays(surface))
	var arrays: Array = _stick_arrays[_body.mesh]
	for surface: int in _stick_surfaces():
		surfaces.append([arrays[surfaces.size()], _put_by.get(surface, _body.get_surface_override_material(surface))])
	for bind in _body.skin.get_bind_count():
		if str(_body.skin.get_bind_name(bind)) == "stick":
			return LooseSticks.build(surfaces, _body.skin.get_bind_pose(bind), part, cut)
	return ArrayMesh.new()


## Where his stick was in the last picture that he had it.
var stick_drawn := Transform3D()


## Where his stick is drawn, or would be. Only while his pose is made: at any other time it is without what the ice, the
## boards and other people do to it.
func stick_place() -> Transform3D:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("stick"))


## His left fist, with y along the hand and z towards the thumb.
func hand_place() -> Transform3D:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("hand_L")) * Transform3D(Basis(), Vector3(0, Footing.FIST, 0))


## Where the hand is that holds the end of his stick.
func top_fist() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_footing._top_arm[2]) * Vector3(0, Footing.FIST, 0))


## He bends down for his stick, which lies there. See StickReach.
func reaches_down(stick: Transform3D, share: float) -> void:
	var here := _skeleton.global_transform.affine_inverse()
	_footing.picks.share = share
	_footing.picks.at = here * (stick * Vector3(0, 0.08, 0))
	_footing.picks.along = (here.basis * stick.basis.y).normalized()


func _show_shadow(shown: bool) -> void:
	for mesh: MeshInstance3D in [_body, _looks.head, _looks.pads]:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shown else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func is_goalie() -> bool:
	return _is_goalie


## ahead is how far past the sim's last step to draw, in seconds. rate is the playback speed.
func show_skater(skater: MatchDirector.Skater, sim: MatchDirector, ahead: float, delta: float, rate: float) -> void:
	var time := delta * rate
	_footing.rate = rate
	_footing.gone_by = delta
	if _resting:
		_come_on(skater)
	var spot := skater.seen(ahead)
	position = Vector3(spot.x, 0, spot.y)
	if _hop_left > 0.0:
		_hop_left = maxf(_hop_left - time, 0.0)
		var done := 1.0 - _hop_left / _hop_time
		if gate != Vector2.INF:
			position = _out_of_gate(position, done * _hop_time)
			if _hop_left == 0.0:
				gate = Vector2.INF
		else:
			position += _hop_from * (1.0 - smoothstep(0.12, 0.95, done))
			position.y += sin(pow(done, 0.75) * PI) * HOP_HEIGHT
	_off = move_toward(_off, 0.0, time * 6.0)
	_tree.set("parameters/sit/blend_amount", smoothstep(0.0, 1.0, _off))
	var speed := skater.vel.length()
	_turn_body(skater, speed, time, skater.pos.distance_to(sim.puck))

	# The sim moves in steps, so its changes of speed are smoothed out over a few of them.
	_accel = _accel.lerp(((skater.vel - skater.was_vel) / MatchDirector.STEP).limit_length(10.0), 1.0 - exp(-12.0 * time))
	_last_vel = skater.vel
	_age += time
	# A draw is a fight for the puck of its own.
	_show_mood("battle" if _is_battling(skater, sim, speed, time) and not skater.mood in FaceoffMotion.MOODS else skater.mood, time)
	if _is_goalie:
		_hug.advance(_tree, skater.post if skater.mood == "" else 0, skater.is_low, time)
		# Across his crease on his pads, when he is down from a save and still moving.
		var since := _age - _last_save
		_slide.advance(_tree, skater.vel.dot(skater.facing.orthogonal()), _is_square and since > 0.15 and since < DOWN_FOR and skater.mood == "" and _hug.share < 0.3, time)
		var shift := skater.facing * _hug.ahead(_looks.shape) - skater.facing.orthogonal() * _hug.side * _hug.room(_looks.shape)
		position += Vector3(shift.x, 0, shift.y)
	_look_around(skater, sim, ahead, time)
	if _is_goalie:
		var right := Vector2(cos(rotation.y), -sin(rotation.y))
		var shuffled := Broadcast._ease(_motion.x, _motion_speed.x, clampf(skater.vel.dot(right) / 1.2, -1.0, 1.0), SHUFFLES_IN, time)
		_motion.x = shuffled[0]
		_motion_speed.x = shuffled[1]
		_tree.set("parameters/motion/blend_position", _motion.x)
	else:
		_move_legs(skater, sim, speed, time)
		var cheering := skater.side == sim.celebrating and not skater.mood in ["hug", "pat", "tap", "tap_right"]
		if cheering and _cheer == 0.0:
			play("fist_pump" if (skater.player.id + sim.goals[skater.side]) % 2 else "cheer")
		_cheer_left = maxf(_cheer_left - time, 0.0) if skater.mood == "" or cheering else 0.0
		_cheer = move_toward(_cheer, 1.0 if cheering or _cheer_left > 0.0 else 0.0, time * 4.0)
		_tree.set("parameters/cheer/blend_amount", _cheer)
		var free := maxf(_cheer, _mood_share if _mood in ONE_HANDED else 0.0)
		_footing.grip = 1.0 - free
		# Flat out his lower hand comes off all at once and swings with his strides: a hand is on the shaft or well away from it.
		_footing.sprints = clampf(_motion.y - 2.0, 0.0, 1.0) * (1.0 - _easy)
		_sprints_free = _footing.sprints > (0.2 if _sprints_free else 0.4)
		# Faceoffs, stoppages and celebrations have grips of their own.
		_footing.plays = _mood in ["", "battle"] and _cheer <= 0.0
		_footing.minds = _mood in ["", "battle", "draw", "lined_up", "thighs", "trail"] and _cheer <= 0.0
		if skater.falls != _falls_seen:
			_falls_seen = skater.falls
			_lose_feet(skater)
		_footing.is_down = skater.down > 0.0
		if skater.down > 0.0:
			_show_fall(skater, ahead)
			_stay_inside(skater, time)
		elif _fall_way != Vector2.ZERO:
			# Back in the game before he was up, after a whistle or a replay.
			_fall_way = Vector2.ZERO
			_is_rising = false
			if impact.is_down():
				impact.get_up()
		if skater.down <= 0.0 and _kept_in != Vector2.ZERO:
			_kept_in = _kept_in.move_toward(Vector2.ZERO, time * 2.0)
			position += Vector3(_kept_in.x, 0, _kept_in.y)
	stays_inside = _hop_left <= 0.0 and _off <= 0.0 and not skater.leaving
	position += Vector3(_shoved.x, 0, _shoved.y)
	if _faceoff:
		_faceoff.advance(skater, sim.from_faceoff(ahead), sim.last_draw(), time)
		_faceoff.active = _faceoff.active and _is_in_picture()
	_keep_balance(skater, sim, speed, time)
	# Real skaters push about twice a second when they cruise and three to four times flat out.
	var pace := remap(speed, 0.0, 3.0, 0.65, 1.0) if speed < 3.0 else minf(remap(speed, 3.0, 8.0, 1.0, 1.8), 1.9)
	_tree.set("parameters/pace/scale", pace if _is_goalie else _keeps_step(pace, time))
	if skater.move_count != _moves_seen:
		_moves_seen = skater.move_count
		_start_move(skater, sim)
	# Everything runs on match time, so it all holds still while paused and fades keep up at high speeds.
	_tree.advance(time)


## How far he turns his body to the line he glides on, when he looks well away from it, in radians.
const SQUARES_UP := 0.35

## Comes round to where he's going without a jerk, and keeps up with a long turn instead of trailing behind it.
func _turn_body(skater: MatchDirector.Skater, speed: float, time: float, from_puck: float) -> void:
	var look := atan2(-skater.facing.x, -skater.facing.y)
	var turning := skater.spin
	if not _is_goalie and not aims and skater.down <= 0.0 and speed > 2.0:
		# In a turn the sim's facing trails behind the way the player is going, which would look like skidding.
		var share := smoothstep(0.45, 0.8, skater.vel.dot(skater.facing) / speed) * smoothstep(2.0, 3.5, speed)
		# Nobody skates sideways for long. Away from the puck he has his body nearer to the line he glides on, forwards or backwards, and
		# his head does the looking.
		var off := angle_difference(atan2(-skater.vel.x, -skater.vel.y), look)
		look -= sin(2.0 * off) * SQUARES_UP * smoothstep(2.0, 3.5, from_puck) * smoothstep(2.0, 3.5, speed)
		look = lerp_angle(look, atan2(-skater.vel.x, -skater.vel.y), share)
		turning = lerpf(turning, skater.vel.cross(_accel) / (speed * speed), share)
	_turns_in = move_toward(_turns_in, AIM_DELAY if aims else TURN_DELAY, time * 0.4)
	var target := rotation.y + angle_difference(rotation.y, look) - clampf(turning, -2.5, 2.5) * _turns_in
	var moved := Broadcast._ease(rotation.y, _spin, target, _turns_in, time)
	rotation.y = moved[0]
	_spin = moved[1]


## He goes over the way the blow sent him. Tripped, there is no blow to speak of: his skates stop and the rest of him goes on.
func _lose_feet(skater: MatchDirector.Skater) -> void:
	_fall_way = skater.knock
	if _fall_way.length() < SENT_OVER:
		_fall_way = skater.vel if skater.vel.length() > 1.0 else -skater.facing
	_fall_way = _fall_way.normalized()
	_is_rising = false
	impact.weight = Contact.weight(_player)
	impact.go_down(_fall_way)


## Going down and lying there is the blow's own doing: see BodyImpact. From how he lies the animation gets him up, in the
## time his balance takes: off his back he sits up first, off his front or his side he comes up on his hands and knees.
func _show_fall(skater: MatchDirector.Skater, ahead: float) -> void:
	# Between two steps of the game too, or he would get up in jerks.
	var left := maxf(skater.down - ahead, 0.0)
	if skater.down_for <= 0.0 or _fall_way == Vector2.ZERO or left > skater.up_for:
		return
	if not _is_rising:
		_is_rising = true
		_fall_clip.animation = "fall_back" if _fall_way.dot(skater.facing) < -0.6 else "fall_front"
		_tree.set("parameters/fall/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		impact.rise()
	var done := 1.0 - left / maxf(skater.up_for, 0.01)
	_footing.grip *= maxf(1.0 - done / 0.15, smoothstep(0.85, 1.0, done))
	_tree.set("parameters/fall_seek/seek_request", lerpf(GETS_UP.x, GETS_UP.y, done))


## Lying down he is far longer than standing up, and the game only knows where his hips are: his head and his skates stay on
## this side of the boards, and out of the back and the sides of a net. On his way up he comes back to where the game has him.
func _stay_inside(skater: MatchDirector.Skater, time: float) -> void:
	var wants := Vector2.ZERO
	if not _is_rising or skater.down > skater.up_for * 0.6:
		for reach: float in [HEAD_REACH, -FEET_REACH]:
			var spot := skater.pos + _fall_way * reach
			wants += MatchDirector.inside_rink(spot, 0.2) - spot
			if absf(skater.pos.x) > MatchDirector.GOAL_LINE:
				wants += MatchDirector.outside_nets(spot, 1.1) - spot
	_kept_in = _kept_in.lerp(wants, 1.0 - exp(-(9.0 if not _is_rising else 5.0) * time))
	position += Vector3(_kept_in.x, 0, _kept_in.y)


## Whether he's shoulder to shoulder with an opponent over the puck, slow enough to dig in.
func _is_battling(skater: MatchDirector.Skater, sim: MatchDirector, speed: float, time: float) -> bool:
	if _is_goalie or skater.down > 0.0 or skater.leaving or sim.phase != MatchDirector.Phase.PLAY:
		_battle = 0.0
		return false
	_battle -= time
	if speed < BATTLE_SPEED and skater.pos.distance_squared_to(sim.puck) < 4.0:
		for other in sim.skaters:
			if other.side != skater.side and other.role != "G" and other.down <= 0.0 and other.pos.distance_squared_to(skater.pos) < BATTLE_ROOM * BATTLE_ROOM:
				_battle = 0.5
				break
	return _battle > 0.0


## A blow the game has given him, shown on his body: what his speed changed by, landing at the shoulders. Someone who is hit
## harder is hit higher up his body, since the other man comes up into him. Players touch all the time, so a light one shows
## little or nothing. The hardest level off at STAYS_UP: as long as the game has him on his feet, he must look as if he could
## be. How much more of a blow is shown than there was is up to BodyImpact. Returns whether it was shown here.
func _take_hit(change: Vector2) -> bool:
	var hard := change.length()
	if impact == null or hard < TOUCH or not LiveGame.FIX.has("oomph"):
		return false
	impact.weight = Contact.weight(_player)
	var shown := STAYS_UP * (1.0 - exp(-hard / STAYS_UP)) * smoothstep(TOUCH, BLOW, hard)
	impact.knock(change / hard * shown * float(LiveGame.FIX["oomph"]), lerpf(1.05, 1.35, clampf((hard - 1.0) / 4.0, 0.0, 1.0)))
	return true


## Leans into turns and stops, gives way when he's hit, and puts his shoulder into whoever he's fighting for the puck.
func _keep_balance(skater: MatchDirector.Skater, sim: MatchDirector, speed: float, time: float) -> void:
	if not _take_hit(skater.knock):
		_balance.hit(skater.knock * (0.35 if _is_goalie else 1.0))
	skater.knock = Vector2.ZERO
	# What his edges are about to do, not what they did: he has to lean before the turn can pull him round.
	_balance.accel = Vector2.ZERO if _is_goalie or skater.leaving and _hop_left > 0.0 else _accel.lerp(skater.accel.limit_length(10.0), 0.6)
	_balance.way = skater.vel / speed if speed > 0.5 else skater.facing
	_balance.shown = _motion.x * (1.0 - _easy) + _easy_motion.x * 0.5 * _easy
	_balance.hips = lerpf(_balance.hips, _hips_for(skater, speed), 1.0 - exp(-12.0 * time))
	_balance.carriage = _carriage.now(_easy, _stride_left / (STRIDE_TIME * _carriage.lasts), clampf(speed - 0.8, 0.0, 1.0)) if skater.down <= 0.0 else Vector2.ZERO
	_balance.rises = _rises_for(skater)
	_crouch_down(skater, sim)
	_balance.press = Vector2.ZERO
	if sim.phase == MatchDirector.Phase.PLAY and not _is_goalie:
		for other in sim.skaters:
			var gap := other.pos - skater.pos
			if other.side != skater.side and absf(gap.x) < 1.4 and absf(gap.y) < 1.4 and other.role != "G":
				_balance.press += gap.normalized() * clampf((1.4 - gap.length()) / 0.4, 0.0, 1.0)
		_balance.press = _balance.press.limit_length(1.0)
	_set_for_contact(skater, sim)
	# Between whistles nobody is cutting hard: they stand up and coast to where they are going.
	var eases := 1.0 if sim.phase == MatchDirector.Phase.PLAY else 0.3
	_footing.edges.speed = skater.vel
	_footing.edges.stops = maxf(_stop, _off)
	_footing.is_seen = _is_headless or _is_goalie or _footing.carrying or skater.down > 0.0 or _is_in_picture()
	# Also out of the picture: his blade moves with his body, and the puck with his blade, whoever is looking.
	_balance.advance(time, clampf((speed - 0.8) / 2.0, 0.0, 1.0) * eases if skater.down <= 0.0 else 0.0, true)
	if impact:
		if impact.is_new():
			impact.hips_were = _balance.hips
		impact.advance(time)


## How long before a blow a man sets himself for it, from the first sign to all of it, in seconds, how fast they have to come at each other,
## in metres a second, and how near past each other, in metres. Somebody who doesn't see it coming is caught as he stands.
const SEES_IT := Vector2(0.55, 0.2)
const COMES_AT := Vector2(1.2, 3.0)
const BODIES := 0.95
const SEES_BESIDE := 1.9

## Turns the near shoulder into whoever he is about to meet, before they meet. Only how it looks: the blow itself is all the engine's.
func _set_for_contact(skater: MatchDirector.Skater, sim: MatchDirector) -> void:
	var most := 0.0
	if sim.phase == MatchDirector.Phase.PLAY and not _is_goalie and skater.down <= 0.0 and _shot_left <= 0.0:
		for other in sim.skaters:
			if other.side == skater.side or other.role == "G" or other.down > 0.0:
				continue
			var gap := other.pos - skater.pos
			var far := gap.length()
			if far > 5.0 or far < 0.1:
				continue
			var goes := skater.vel - other.vel
			var closing := goes.dot(gap) / far
			if closing < COMES_AT.x:
				continue
			var past := absf(gap.cross(goes)) / goes.length()
			var left := maxf(far - BODIES, 0.0) / closing
			var from := (-global_basis.z).signed_angle_to(Vector3(gap.x, 0, gap.y), Vector3.UP)
			if absf(from) > SEES_BESIDE:
				continue
			var set := smoothstep(SEES_IT.x, SEES_IT.y, left) * smoothstep(COMES_AT.x, COMES_AT.y, closing) * smoothstep(BODIES * 1.3, BODIES * 0.8, past)
			if set > most:
				most = set
				_balance.meets = gap / far
	_balance.braces = most


## How quickly a push gets going and dies away, in shares a second.
const PUSHES := Vector2(6.5, 3.5)
## How long a stride is for the worst and the best skater, as a share of a full one, and what tired legs take off it. From so long into a
## shift on they are tired, and after the second they are as tired as they get, in seconds.
const REACHES := Vector2(0.80, 1.0)
const TIRED := 0.16
const TIRES := Vector2(25.0, 70.0)

## How far he pushes off: a good skater gets his leg all the way out, and a tired one leaves it at half.
func _strength(skater: MatchDirector.Skater) -> float:
	if _player == null:
		return 1.0
	var shift: Variant = skater.get("shift")
	return lerpf(REACHES.x, REACHES.y, clampf((_player.rating("skating") - 45.0) / 45.0, 0.0, 1.0)) - TIRED * smoothstep(TIRES.x, TIRES.y, float(shift) if shift != null else 0.0)


## Where in a stride his weight is on one skate and the other leg is about to push, from 0 to 1. The same half a stride later.
const LOADED := 0.27

## Strides go on for as long as he pushes. Gliding, he comes to rest over one skate, and the next push starts from there and not
## somewhere in the middle of one.
func _keeps_step(pace: float, time: float) -> float:
	if _push > 0.05 or absf(_motion.x) > 0.25 or _motion.y < 0.3 or time <= 0.0:
		return pace
	var at: Variant = _tree.get("parameters/motion/skate/current_position")
	var lasts: Variant = _tree.get("parameters/motion/skate/current_length")
	if at == null or float(lasts) <= 0.0:
		return pace
	var left := fposmod(LOADED - float(at) / float(lasts), 0.5)
	return minf(pace, left * float(lasts) / time) if left < 0.49 else 0.0


## How much higher than in the clips his hips are, in metres: while he glides or just stands there, and while he pushes. The clips sit as
## deep as a man does at full stretch, and nobody holds that for a whole shift. In a turn, a stop, a shot and a battle he does sit down.
const RISES := Vector2(0.040, 0.025)

func _rises_for(skater: MatchDirector.Skater) -> float:
	if _is_goalie or skater.down > 0.0 or _mood != "":
		return 0.0
	var sits := maxf(maxf(absf(_motion.x) * 0.6, _stop * 0.8), 0.7 if _shot_left > 0.0 else 0.0)
	sits = maxf(sits, _balance.braces)
	return lerpf(RISES.x, RISES.y, _push) * (1.0 - sits) * (1.0 - smoothstep(0.0, 1.0, _easy))


## Whether he gets down in a skater's crouch. Officials don't: they skate upright.
var gets_low := true
## How far down everybody is at least and at most, by habit, and what is left of it out of the play, from this far off the puck, in metres.
const CROUCHED := Vector2(0.3, 0.95)
const AT_EASE := 0.55
const CLIPS_SIT := 0.35
const OUT_OF_IT := Vector2(12.0, 22.0)

## In play he sits in his skates: low, his hips back and his feet well apart, most of all backwards and near the puck.
func _crouch_down(skater: MatchDirector.Skater, sim: MatchDirector) -> void:
	var low := 0.0
	if gets_low and not _is_goalie and skater.down <= 0.0 and sim.phase == MatchDirector.Phase.PLAY and _mood in ["", "battle"]:
		low = lerpf(CROUCHED.x, CROUCHED.y, float(posmod(hash(_player.id), 100)) * 0.01)
		low *= lerpf(1.0, AT_EASE, smoothstep(OUT_OF_IT.x, OUT_OF_IT.y, skater.pos.distance_to(sim.puck)))
		if _runs_back:
			low = maxf(low, 1.0)
	# The skating clips sit low by themselves. Only standing still takes all of it.
	low *= lerpf(1.0, CLIPS_SIT, clampf(maxf(absf(_motion.y), _stop), 0.0, 1.0))
	_balance.crouch = low
	# A push goes out to the side by itself, and through a crossover his feet go where they have to.
	_balance.wide = minf(low, 1.0) * _feet_apart * (1.0 - 0.6 * _push) * (1.0 - 0.8 * absf(_motion.x)) * (1.0 - _stop)


## Whether his skates run backwards just now, and how far past straight across he goes before they change over, in radians.
var _runs_back := false
const CHANGES_OVER := 0.3

## How far his skates should turn from where he faces to run along the ice. Forwards and backwards are both fine: he stays with the one
## until the other is clearly nearer, and then his hips open and come round to it.
func _hips_for(skater: MatchDirector.Skater, speed: float) -> float:
	if _is_goalie or speed < 0.8 or skater.down > 0.0:
		return 0.0
	var off := angle_difference(rotation.y, atan2(-skater.vel.x, -skater.vel.y))
	_runs_back = absf(off) > PI / 2.0 + (-CHANGES_OVER if _runs_back else CHANGES_OVER)
	if _runs_back:
		off -= signf(off) * PI
	return clampf(off, -BodyMotion.MOST_HIPS, BodyMotion.MOST_HIPS) * (1.0 - _stop) * smoothstep(0.8, 1.8, speed)


## Checks without a picture look at everybody.
static var _is_headless := DisplayServer.get_name() == "headless"


func _is_in_picture() -> bool:
	var camera := get_viewport().get_camera_3d()
	var chest := global_position + Vector3.UP
	var ahead := -camera.global_basis.z
	# Someone at the edge still shows an arm or a stick.
	var middle := camera.global_position + ahead * ahead.dot(chest - camera.global_position)
	return camera.is_position_in_frustum(chest.move_toward(middle, 1.8))


## Fades from one mood to the next, standing plainly in between.
func _show_mood(mood: String, time: float) -> void:
	if mood == "easy":
		mood = ""
	if _faceoff and mood != _mood and (mood in FaceoffMotion.EASED or _mood in FaceoffMotion.EASED):
		# The arms turn too far between these and the others for the tree to mix them: it would fling the stick about.
		_faceoff.ease_from_here()
		_mood = mood
		_mood_share = 1.0 if mood != "" else 0.0
		if mood != "":
			_mood_clip.animation = mood
			_mood_layer.filter_enabled = not mood in WHOLE_BODY
	elif mood != _mood:
		_mood_share = move_toward(_mood_share, 0.0, time * 5.0)
		if _mood_share == 0.0:
			_mood = mood
			if mood != "":
				_mood_clip.animation = mood
				_mood_layer.filter_enabled = not _is_goalie and not mood in WHOLE_BODY
	else:
		_mood_share = move_toward(_mood_share, 1.0 if mood != "" else 0.0, time * 4.0)
	_tree.set("parameters/mood/blend_amount", smoothstep(0.0, 1.0, _mood_share))


## Turns the head towards the puck, or whatever has his attention while play is stopped.
func _look_around(skater: MatchDirector.Skater, sim: MatchDirector, ahead: float, time: float) -> void:
	var target := Vector2.ZERO
	var spot := skater.gaze
	if sim.phase == MatchDirector.Phase.PLAY:
		spot = sim.puck_seen(ahead)
		if skater.sees.is_finite():
			spot = Vector3(skater.sees.x, spot.y, skater.sees.y)
	var carries := skater == sim.carrier and not _is_goalie
	if carries and sim.phase == MatchDirector.Phase.PLAY:
		# Down at the puck now and then, but mostly up: at whoever gets the pass, or else at the net.
		var to_mate := sim.pass_way() if sim.lets_go_in() < 0.9 else Vector2.ZERO
		if to_mate != Vector2.ZERO:
			spot = Vector3(skater.pos.x + to_mate.x * 8.0, 1.2, skater.pos.y + to_mate.y * 8.0)
		elif sin(_age * 2.3) > -0.4:
			spot = Vector3(sim.attack_direction(skater.side) * MatchDirector.GOAL_LINE, 1.0, 0.0)
		else:
			spot = Vector3.INF
	if spot.is_finite() and (carries or skater != sim.carrier) and skater.down <= 0.0 and not _mood in HEAD_BUSY:
		var way := to_local(spot) - Vector3(0, 1.7, 0)
		var across := atan2(-way.x, -way.z)
		# Nobody can see behind himself.
		var turned := _hug.turned() if _is_goalie else 0.0
		if absf(across - turned) < 2.2 and way.length() > 0.6:
			target = Vector2(clampf(across - turned, -1.15, 1.15), clampf(atan2(way.y, Vector2(way.x, way.z).length()) + 0.12, -0.45, 0.4))
	_look = _look.lerp(target, 1.0 - exp(-5.0 * time))
	_footing.turn = _look


## Picks the skating animation from how the player is moving, speeding up and turning.
func _move_legs(skater: MatchDirector.Skater, sim: MatchDirector, speed: float, time: float) -> void:
	var way := skater.vel / maxf(speed, 0.1)
	var gaining := _accel.dot(way)
	var stopped := sim.phase != MatchDirector.Phase.PLAY
	var works: bool = skater == sim.carrier or skater.pos.distance_to(sim.puck) < EASY_DISTANCE or speed > EASY_SPEED or absf(gaining) > 2.0
	# A stride only when his legs really have to push: to speed up, or to make up for what the ice and the air took.
	var needed := gaining + ICE_DRAG + AIR_DRAG * speed * speed if speed > 0.8 else 0.0
	_stride_due += maxf(needed, 0.0) * time / (STRIDE_GAIN * _carriage.needs)
	if _stride_left <= 0.0 and _stride_due >= 1.0:
		_stride_due = minf(_stride_due - 1.0, 1.0)
		_stride_left = STRIDE_TIME * _carriage.lasts
	_stride_left -= time
	if needed < -1.0:
		_stride_due = 0.0
	var in_step := _stride_left > 0.0
	# Players stride while speeding up or holding speed, and glide while slowing down.
	var rest := 0.0
	if OverHeads.choice() == "carrier":
		_label.visible = skater == sim.carrier and not _resting
	if skater == sim.carrier:
		# With the puck he keeps his feet under him: never quite still in a glide.
		rest = 0.3
	var pushing := speed > 1.0 and gaining > -1.5 and (in_step or gaining > 1.2 or speed > 7.4)
	_push = move_toward(_push, _strength(skater) if pushing else rest, time * (PUSHES.x if pushing else PUSHES.y))
	var lined_up := stopped and skater.mood == ""
	var eased := Broadcast._ease(_easy, _easy_speed, 0.0 if gets_low and (lined_up or not stopped) else (0.35 if speed > 7.0 else 1.0), EASES_IN if stopped or not works else WORKS_IN, time)
	_easy = eased[0]
	_easy_speed = eased[1]
	_tree.set("parameters/easy/blend_amount", smoothstep(0.0, 1.0, _easy))
	var pushes := speed > 0.8 and (gaining > 1.0 or (in_step and gaining > -0.6 and speed > 1.6))
	var cruises := Vector2(clampf(way.cross(_accel) / 4.0, -1.0, 1.0) * clampf(speed - 0.8, 0.0, 1.0), 1.0 if pushes else 0.0)
	var cruised := Broadcast._ease(_easy_motion, _easy_motion_speed, cruises, EASES_IN, time)
	_easy_motion = cruised[0]
	_easy_motion_speed = cruised[1]
	_tree.set("parameters/cruise/blend_position", _easy_motion)
	_tree.set("parameters/easy_pace/scale", clampf(speed / 4.0, 0.75, 1.3))
	# One hand for the first strides and in a chase, but both of them back on the stick through a turn.
	var bends := absf(way.cross(_accel)) / maxf(speed, 1.0)
	var races: bool = skater != sim.carrier and speed > 6.4 and gaining > -0.5 and skater.pos.distance_to(sim.puck) > 2.5 and not stopped and bends < (0.6 if _races else 0.4)
	races = races and (gaining > 1.2 or _habit(1.9, 1) < 0.4)
	_races = races
	_hold_stick(skater, sim, speed, stopped, time)
	var target := Vector2(0, clampf((speed - 0.3) / 0.6, 0.0, 1.0))
	if way.dot(skater.facing) < -0.4:
		target.y = -target.y
	else:
		target.y += _push * clampf((speed - 1.0) / 1.5, 0.0, 1.0) + (1.0 if races and pushing else 0.0)
		target.x = clampf(way.cross(_accel) / FULL_LEAN, -1.0, 1.0) * clampf(speed - 1.5, 0.0, 1.0)
	var moved := Broadcast._ease(_motion, _motion_speed, target, LEANS_IN, time)
	_motion = moved[0]
	_motion_speed = moved[1]
	_tree.set("parameters/motion/blend_position", _motion)
	var stopping := clampf((-gaining - STOP_FROM) / (STOP_FULL - STOP_FROM), 0.0, 1.0) if speed > 1.2 and target.y > 0.0 else 0.0
	if _stop < 0.02 and stopping > 0.0:
		# He comes round the way he was turning already, or the way he likes.
		_tree.set("parameters/stop_side/blend_amount", 1.0 if (_motion.x > 0.0 if absf(_motion.x) > 0.12 else _habit(1.1, 5) < 0.5) else 0.0)
	var stopped_by := Broadcast._ease(_stop, _stop_speed, stopping, STOPS_IN, time)
	_stop = stopped_by[0]
	_stop_speed = stopped_by[1]
	_tree.set("parameters/stop/blend_amount", _stop)


var _races := false
var _sprints_free := false
var _raises := false
var _gaps := false
## The other team has the puck, or had it last.
var _against := false
var _shot_left := 0.0
var _shot_wide := 0.0
## How far away the puck has to be for him to carry his stick off the ice, and when it is back down, in metres.
const STICK_UP := 7.0
const STICK_DOWN := 5.5
## How long he takes to bring it up or down, and how much of the time he has it up when he could, from 0 to 1.
const RAISING := 0.35
const RAISED := 0.0
## How near a carrier is when a defender backing up puts both hands on his stick again, and how far off he starts, in metres.
const GAP := Vector2(2.6, 13.0)
## How far apart his hands are for a wrist shot and for a slap shot, in metres, and how long they stay there.
const WRIST_APART := 0.40
const SLAP_APART := 0.50
const SHOT_HANDS := 0.75


## A number from 0 to 1 that stays the same for about this many seconds, different for everybody and every habit.
func _habit(lasts: float, which: int) -> float:
	var own := hash([_player.id, which])
	return absf(float(hash([own, floori(_age / lasts + (own % 100) * 0.01)]) % 1000)) * 0.001


## What he does with his stick when he hasn't got the puck: up across his waist, one hand on it to hold a gap, or down on the ice.
func _hold_stick(skater: MatchDirector.Skater, sim: MatchDirector, speed: float, stopped: bool, time: float) -> void:
	var off := skater.pos.distance_to(sim.puck)
	var free := skater != sim.carrier and not stopped and _mood == "" and skater.down <= 0.0 and _shot_left <= 0.0 and _stretch.length() < 0.25
	var by_net := absf(skater.pos.x) > MatchDirector.GOAL_LINE - 7.0 and absf(skater.pos.y) < 7.0
	if sim.carrier:
		_against = sim.carrier.side != skater.side
	_gaps = free and _against and speed > 1.0 and skater.vel.dot(skater.facing) < -0.35 * speed and off > (GAP.x if _gaps else GAP.x + 0.5) and off < GAP.y and _habit(3.1, 2) < 0.85
	_raises = free and not _gaps and not _races and not by_net and off > (STICK_DOWN if _raises else STICK_UP) and _habit(2.3, 3) < RAISED
	_footing.frees = _gaps or _sprints_free
	_footing.raised = move_toward(_footing.raised, 1.0 if _raises else 0.0, time / RAISING)
	_shot_left = maxf(_shot_left - time, 0.0)
	_footing.spread = Vector2(_shot_wide, move_toward(_footing.spread.y, 1.0 if _shot_left > 0.0 else 0.0, time / 0.18))


## Starts one of the MOMENTS by name, over whatever the player is doing. "save", "glove", "blocker" and the
## ones with a side to them are for goalies and the rest for skaters.
func play(move: String) -> void:
	var slot := move
	match move:
		"shoot", "wrist", "backhand":
			_shot_clip.animation = move
			_shot_left = SHOT_HANDS
			if _player:
				_footing.flex.starts(move, float(MOMENTS[move]) - _shot_clip.start_offset, _player.looks.weight, _player.rating("strength"))
			_shot_wide = SLAP_APART if move == "shoot" else WRIST_APART
			slot = "shoot"
		"save", "glove", "blocker", "half_left", "half_right", "kick_left", "kick_right", "lunge_left", "lunge_right":
			_is_square = move in ["save", "glove", "blocker"]
			# Still down from the last one: he reaches from where he is, without standing up first.
			var is_down := _age - _last_save < DOWN_FOR
			_saves_low = is_down and not _saves_low
			_last_save = _age
			slot = "again" if _saves_low else "save"
			var clip := _again_clip if _saves_low else _save_clip
			clip.animation = move
			clip.start_offset = DOWN_AFTER if is_down else 0.0
		"cheer", "fist_pump":
			_cheer_clip.animation = move
			_cheer_left = CHEER_TIME
			return
	_tree.set("parameters/%s/request" % slot, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _start_move(skater: MatchDirector.Skater, sim: MatchDirector) -> void:
	if _is_goalie and _hug.share > 0.5:
		# At the post he already covers everything that is left.
		return
	if skater.move == "shoot":
		var net := Vector2(sim.attack_direction(skater.side) * MatchDirector.GOAL_LINE, 0)
		play("shoot" if skater.pos.distance_to(net) > SLAP_RANGE else "wrist")
	elif skater.move in ["slap", "wrist", "backhand"]:
		# A quick one is already part of the way through its motion.
		_shot_clip.start_offset = clampf(float(MOMENTS["wrist"]) - skater.strikes_in, 0.0, 0.2)
		play("shoot" if skater.move == "slap" else skater.move)
	else:
		play(_low_save(skater, sim) if skater.move == "save" else skater.move)


## How far to his side of a goalie a low puck passes, in metres, for him to put only that pad down, to kick the pad out at it, and to throw
## himself after it, and how fast he has to be going that way already, in metres a second, to end up throwing himself.
const HALF_AT := 0.18
const KICK_AT := 0.38
const LUNGE_AT := 0.72
const LUNGE_PACE := 1.6

## Which way he goes down for a low one: what he sees of the puck decides. Straight at him it is the butterfly. Only how it looks: whether he
## stops it is all the engine's.
func _low_save(skater: MatchDirector.Skater, sim: MatchDirector) -> String:
	var ahead := (sim.puck - skater.pos).dot(skater.facing)
	var comes := -sim.puck_vel.dot(skater.facing)
	if comes < 3.0 or ahead < 0.1 or ahead / comes > 0.6:
		return "save"
	var left := skater.facing.orthogonal()
	var across := (sim.puck - skater.pos + (sim.puck_vel - skater.vel) * (ahead / comes)).dot(left)
	var side := "_left" if across > 0.0 else "_right"
	var off := absf(across)
	if off > LUNGE_AT or (off > KICK_AT and skater.vel.dot(left) * signf(across) > LUNGE_PACE):
		return "lunge" + side
	if off > KICK_AT:
		return "kick" + side
	# With both pads down already he doesn't get up on a skate for one near him.
	return "half" + side if off > HALF_AT and _age - _last_save > DOWN_FOR else "save"


## Numbers float over players in the wide view and disappear in close-ups.
func show_number(shown: bool) -> void:
	_label.visible = shown and not _resting


## Sends the blade this far, in the world, from where the animation has it, and lifts it a little.
## How near his own middle his blade can come, in meters: his skates and legs are there.
const OWN_ROOM := 0.72
## And how near the shaft can come to it.
const OWN_SHAFT := 0.27


## How near the shaft can come to the middle of one of his own thighs, in meters.
const LEG_ROOM := 0.17
## How far his blade is held off its place to keep the shaft out of his own legs.
var _leg_clear := Vector2.ZERO
var _leg_bones := PackedInt32Array()


## His legs swing into where the shaft is as he strides and turns. The stick gives way to them, as his arms would.
func _mind_legs(time: float) -> void:
	if _leg_bones.is_empty():
		for bone: String in ["stick", "thigh_L", "shin_L", "thigh_R", "shin_R"]:
			_leg_bones.append(_skeleton.find_bone(bone))
	_leg_clear *= exp(-3.0 * time)
	var whole := _skeleton.global_transform
	var top: Vector3 = whole * _skeleton.get_bone_global_pose(_leg_bones[0]).origin
	var tip := blade_spot()
	var from := top.lerp(tip, 0.3)
	for leg in 2:
		var hip: Vector3 = whole * _skeleton.get_bone_global_pose(_leg_bones[1 + leg * 2]).origin
		var knee: Vector3 = whole * _skeleton.get_bone_global_pose(_leg_bones[2 + leg * 2]).origin
		var near := Geometry3D.get_closest_points_between_segments(from, tip, hip, knee)
		var off: Vector3 = near[0] - near[1]
		var deep := LEG_ROOM - off.length()
		if deep <= 0.0:
			continue
		var way := Vector2(off.x, off.z)
		if way.length() < 0.02:
			# Right through the middle of it: out to the side his stick is on.
			way = Vector2(tip.x - position.x, tip.z - position.z).orthogonal()
			way *= 1.0 if way.dot(Vector2(tip.x - hip.x, tip.z - hip.z)) >= 0.0 else -1.0
		var along := clampf(from.distance_to(near[0]) / maxf(from.distance_to(tip), 0.1), 0.35, 1.0)
		_leg_clear += way.normalized() * deep / along * minf(time * 30.0, 1.0)
	_leg_clear = _leg_clear.limit_length(0.6)


## How far his blade was from where he carries the puck, on him, and how much of that he makes up for in a second.
var _missed := Vector3.ZERO
var _carried := false
const MAKES_UP := 6.0


## With `at_once` it is where a puck on his blade is, which moves smoothly already.
func stretch(by: Vector2, lift: float, time: float, speed := PuckHandling.STRETCH_SPEED, at_once := false) -> void:
	_carried = false
	# In a faceoff stance, or with his stick resting on his thighs, the stick is where the pose has it: near his legs on purpose.
	var is_posed := _mood in FaceoffMotion.EASED or (_faceoff != null and _faceoff.is_easing())
	if is_posed:
		_leg_clear = Vector2.ZERO
	elif not _is_goalie and LiveGame.FIX.has("vself") and time > 0.0:
		_mind_legs(time)
		by += _leg_clear
	if _faceoff and _faceoff.active:
		by += _faceoff.reach
		lift += _faceoff.lift
	if by == Vector2.ZERO and _stretch == Vector2.ZERO:
		_footing.lift = 0.0
		return
	# A spring for his arms and a damper for the stick's weight, as fast as `speed` allows at most.
	var firm := clampf(speed * 4.0, 10.0, 60.0)
	var before := _stretch
	var left := 0.0 if at_once else time
	if at_once:
		var goes := Footing.follow(Vector3(_stretch.x, 0, _stretch.y), Vector3(_stretch_vel.x, 0, _stretch_vel.y), Vector3(by.x, 0, by.y), Vector3(_stretch_to.x, 0, _stretch_to.y), Footing.BLADE_PULL * (4.0 if _footing.soon or _footing.sends else 1.0), time)
		_stretch = Vector2(goes[0].x, goes[0].z)
		_stretch_vel = Vector2(goes[1].x, goes[1].z)
	_stretch_to = by
	while left > 0.0:
		var part := minf(left, 0.008)
		left -= part
		_stretch_vel += ((by - _stretch) * firm * firm - _stretch_vel * 2.0 * firm) * part
		_stretch_vel = _stretch_vel.limit_length(maxf(speed, 3.0) * 1.3)
		_stretch += _stretch_vel * part
	if not at_once and _stretch.distance_to(by) < 0.002 and _stretch_vel.length() < 0.05:
		_stretch = by
		_stretch_vel = Vector2.ZERO
	if not _is_goalie and not is_posed and LiveGame.FIX.has("vself"):
		# His own legs are in the way: the blade goes round him to get to his other side, never through him.
		var blade := own_spot()
		var usual := Vector2(blade.x - position.x, blade.z - position.z) - before
		var from_him := usual + _stretch
		if from_him.length() < OWN_ROOM:
			var out := from_him.normalized() if from_him.length() > 0.05 else usual.normalized()
			_stretch = out * OWN_ROOM - usual
			_stretch_vel -= out * minf(_stretch_vel.dot(out), 0.0)
			from_him = usual + _stretch
		# Nor does the shaft cross his body to a blade behind him: his hands are in front of him.
		var hands := usual.normalized() * 0.35
		var near := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, hands, from_him)
		if near.length() < OWN_SHAFT:
			var side := hands.orthogonal().normalized()
			side *= 1.0 if from_him.dot(side) >= 0.0 else -1.0
			var along := clampf(hands.distance_to(near) / maxf(hands.distance_to(from_him), 0.1), 0.35, 1.0)
			_stretch += side * (OWN_SHAFT - near.length()) / along * minf(time * 30.0, 1.0)
			_stretch_vel -= side * minf(_stretch_vel.dot(side), 0.0)
	var local := _skeleton.global_basis.orthonormalized().inverse() * Vector3(_stretch.x, 0, _stretch.y)
	_footing.reach = Vector3(local.x, 0, local.z)
	_footing.lift = lift


## The carrier's blade goes to `spot` on the ice. How far that is from where his stick is without any reach is known, so he
## reaches just that far. Correcting where it was drawn last, picture after picture, his arms would swing to and fro round it.
func carry_to(spot: Vector2, time: float) -> void:
	if time <= 0.0:
		return
	var into := _skeleton.global_transform.affine_inverse()
	var to := into * Vector3(spot.x, 0, spot.y)
	var off := to - _footing.own
	off.y = 0.0
	if not _carried:
		_missed = Vector3.ZERO
	_carried = true
	# What his arms leave of it, and the way his body is in between, he makes up for more slowly.
	_missed = (_missed + off * minf(time * MAKES_UP, 0.5)).limit_length(0.25)
	var by := _skeleton.global_basis.orthonormalized() * (to - _footing.rests + _missed)
	stretch(Vector2(by.x, by.z).limit_length(PuckHandling.STRETCH * 1.5), 0.0, time, 14.0, true)
	_carried = true


## The game has one of his hands off the stick, so it is off here too.
func one_handed(is_one: bool) -> void:
	_footing.one_hand = is_one


func carrying(is_carrying: bool) -> void:
	_footing.carrying = is_carrying


## Has the puck on the back of his blade, or the front. He takes a moment to bring his blade over it.
func backhand(is_back: bool, time: float, takes := 0.11) -> void:
	_footing.back = move_toward(_footing.back, 1.0 if is_back else 0.0, time / takes)


## Where along his blade the puck is, from the heel (less than 0) to the toe, in metres. It rolls there.
func roll(along: float, time: float) -> void:
	_footing.along = move_toward(_footing.along, along, ROLLS * time)


func stretched() -> Vector2:
	return _stretch


## Where the blade really is, stretched or not: the middle of a puck against its forehand.
func blade_spot() -> Vector3:
	return _skeleton.global_transform * _footing.held


## The same without what keep() moves it by: where his reach alone has it.
func own_spot() -> Vector3:
	return _skeleton.global_transform * (_footing.held - _footing.kept)


## Keeps his blade on the side of the puck it is on, at `spot` in the world, so that neither ever goes through the other. With
## `presses` it is also on the puck, to pass or shoot it. Vector3.INF for no puck.
func keep(spot: Vector3, presses := false, sends := false, soon := false) -> void:
	_footing.soon = soon
	_footing.sends = sends or presses
	_footing.puck = _skeleton.global_transform.affine_inverse() * spot if spot.is_finite() else Vector3.INF
	_footing.presses = presses


## Which side of his blade something on the ice is on: above 0 on the forehand.
func side_of_blade(spot: Vector3) -> float:
	var off := spot - _skeleton.global_transform * _footing.middle
	return Vector2(off.x, off.z).dot(forehand())


## How fast the puck rolls along the blade at most, in metres a second.
const ROLLS := 2.5


## Points from the blade to its forehand side, on the ice.
func forehand() -> Vector2:
	var way := _skeleton.global_basis * _footing.face
	return Vector2(way.x, way.z).normalized()


func turning() -> float:
	return _spin


## Where a puck this player is carrying goes: on the ice against the forehand of the blade.
func puck_spot() -> Vector3:
	var spot := _skeleton.global_transform * _footing.carry
	spot.y = 0.0
	return spot


## Writes what the user wants to see above the players. See OverHeads.
func write_over_head() -> void:
	_label.text = OverHeads.text_for(_player)
	# Names are longer, so they are smaller and get in each other's way less.
	_label.font_size = 48 if OverHeads.choice() == "numbers" else 38


## How different skaters skate, whatever their age: from short quick strides to long slow ones (how much speed a stride is good for and how
## long it lasts, as shares either way), how much more bent or upright a back is, in radians, how much lower the lowest sit, in metres, and
## how far apart they have their feet, as a share of everybody's, at least and at most. Tall ones have the longer strides, mostly.
const OWN_STRIDE := Vector2(0.20, 0.13)
const OWN_BACK := 0.10
const OWN_SEAT := 0.03
const OWN_FEET := Vector2(0.65, 1.35)
var _feet_apart := 1.0


## Everybody can be told from behind by how he skates: always the same for a player, in every save. Only how it looks.
func _skates_his_way(player: Player) -> void:
	_feet_apart = 1.0
	if player.is_goalie():
		return
	var own := RandomNumberGenerator.new()
	own.seed = hash([player.id, "skates"])
	var long := clampf((float(player.looks.height) - 185.0) / 14.0, -1.0, 1.0) * 0.5 + own.randf_range(-0.5, 0.5)
	_carriage.needs *= 1.0 + OWN_STRIDE.x * long
	_carriage.lasts *= 1.0 + OWN_STRIDE.y * long
	_carriage.straight += own.randf_range(-OWN_BACK, OWN_BACK)
	_carriage.sits += own.randf_range(0.0, OWN_SEAT)
	_feet_apart = own.randf_range(OWN_FEET.x, OWN_FEET.y)


func _wear(player: Player) -> void:
	_player = player
	if _footing:
		# Everybody has a place of his own he likes to have his top hand.
		var own := RandomNumberGenerator.new()
		own.seed = hash([player.id, "hands"])
		_footing.habit = Vector3(own.randf_range(-0.03, 0.04), own.randf_range(-0.05, 0.05), own.randf_range(-0.06, 0.06))
	write_over_head()
	_jersey.set_shader_parameter("back_print", _prints.back_for(player, _team))
	var letter := Captains.letter(player, _team)
	_jersey.set_shader_parameter("has_letter", letter != "")
	if letter != "":
		_jersey.set_shader_parameter("letter", _prints.letter_for(letter, _team))
	_looks.wear(player)
	_carriage = AgeLooks.carriage(player)
	_skates_his_way(player)
	_footing.lengthen(_looks.shape.stick)
	_footing.girth = _looks.shape.girth()


# --- Uniform ---

## Returns the materials it made, by part.
func _dress(model: Node3D, team: Team, is_home: bool) -> Dictionary:
	var white := Color(0.86, 0.87, 0.89)
	var main := team.primary if is_home else white
	var accent := team.secondary if is_home else team.primary
	# Lettering and stripes need to stand out from the jersey.
	if absf(accent.get_luminance() - main.get_luminance()) < 0.18:
		accent = white if main.get_luminance() < 0.5 else Color(0.08, 0.08, 0.1)
	var stripe := white if is_home else team.secondary
	if is_home and absf(stripe.get_luminance() - main.get_luminance()) < 0.18:
		stripe = team.secondary
	var dark := team.primary.darkened(0.55)

	_jersey = ShaderMaterial.new()
	_jersey.shader = JERSEY_SHADER
	_jersey.set_shader_parameter("base_color", main)
	_jersey.set_shader_parameter("stripe_color", stripe)
	_jersey.set_shader_parameter("edge_color", accent)
	_jersey.set_shader_parameter("print_color", _number_for(accent, main))
	_jersey.set_shader_parameter("crest", _prints.crest_for(team))
	_jersey.set_shader_parameter("style", Team.JERSEYS.find(team.jersey))
	_jersey.set_shader_parameter("grain", Rink.grain())
	_jersey.set_shader_parameter("outline_color", _outline_for(_number_for(accent, main), main, stripe))
	TeamArt.paint_jersey(_jersey, team, is_home)
	var mask := ShaderMaterial.new()
	mask.shader = MASK_SHADER
	mask.set_shader_parameter("grain", Rink.grain())
	mask.set_shader_parameter("crest", _prints.crest_for(team))
	mask.set_shader_parameter("base_color", team.primary)
	mask.set_shader_parameter("accent_color", team.secondary)
	TeamArt.paint_mask(mask, team)
	var sock := _gear(main, 0.9, 0.0, 0.006)
	sock.set_shader_parameter("triple_stripe", team.jersey == "stripes")
	sock.set_shader_parameter("stripe", Vector2(0.30, 0.44))
	sock.set_shader_parameter("stripe_color", stripe)
	sock.set_shader_parameter("edge_color", accent)
	var helmet := _gear(main, 0.35)
	helmet.set_shader_parameter("gloss", 0.8)
	var pants := _gear(dark, 0.6, 0.0, 0.004)
	pants.set_shader_parameter("seams", 2)
	if team.jersey != Team.JERSEYS[0]:
		pants.set_shader_parameter("side_stripe", 0.024)
		pants.set_shader_parameter("stripe_color", white if dark.get_luminance() < 0.5 else accent)
		pants.set_shader_parameter("edge_color", team.secondary)
	pants.set_shader_parameter("thread_color", dark.lightened(0.25))
	# Skates and sticks are mostly black, so their artwork uses whichever team colour shows up on it.
	var bright := team.primary if team.primary.get_luminance() > 0.08 else team.secondary
	var shaft := _decorated(6 if _is_goalie else 5, bright, Color(0.085, 0.085, 0.092), 0.25)
	shaft.set_shader_parameter("gloss", 0.6)
	# Both have white grips. The home team tapes its blades black and the away team white.
	var cloth := Color(0.80, 0.80, 0.77)
	var tape := _decorated(7, Color(0.085, 0.085, 0.088) if is_home and not _is_goalie else cloth, cloth, 0.95)
	if _is_goalie:
		shaft.set_shader_parameter("blade_tilt", deg_to_rad(19))
		tape.set_shader_parameter("blade_tilt", deg_to_rad(19))
	var visor := StandardMaterial3D.new()
	visor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	visor.albedo_color = Color(0.85, 0.9, 0.95, 0.05)
	visor.roughness = 0.05
	visor.metallic_specular = 0.9

	var pad := ShaderMaterial.new()
	pad.shader = GOALIE_GEAR_SHADER
	pad.set_shader_parameter("grain", Rink.grain())
	pad.set_shader_parameter("color", white)
	pad.set_shader_parameter("edge_color", team.secondary)

	var boot := _decorated(1, bright, Color(0.105, 0.107, 0.118), 0.35)
	boot.set_shader_parameter("gloss", 0.7)
	var trim := _decorated(2, bright, Color(0.032, 0.032, 0.035), 0.42)
	trim.set_shader_parameter("gloss", 0.35)

	var glove := _gear(team.primary.darkened(0.35), 0.45, 0.0, 0.0)
	glove.set_shader_parameter("pieced", true)
	glove.set_shader_parameter("stripe_color", accent)

	var materials := {
		"mask": mask, "strap": _gear(Color(0.80, 0.73, 0.58), 0.95, 0.0, 0.003),
		"jersey": _jersey, "sock": sock, "visor": visor,
		"pants": pants, "helmet": helmet, "base": _gear(Color(0.02, 0.02, 0.022), 0.8, 0.0, 0.004),
		"glove": glove, "glove_trim": _gear(accent, 0.5, 0.0, 0.004),
		"boot": boot, "toe": trim,
		"holder": _decorated(3, bright, Color(0.88, 0.88, 0.88), 0.35), "steel": _decorated(4, bright, Color(0.75, 0.77, 0.8), 0.25, 0.9),
		"lace": _gear(Color(0.85, 0.85, 0.82), 0.9), "fitting": _gear(Color(0.03, 0.03, 0.03), 0.6),
		"stick": shaft, "tape": tape,
		"pad": pad, "pad_trim": _gear(team.primary, 0.55),
	}
	for part: String in MADE_OF:
		var made: Array = MATERIALS[MADE_OF[part]]
		materials[part].set_shader_parameter("surface", made[0])
		materials[part].set_shader_parameter("surface_size", made[1])
		materials[part].set_shader_parameter("surface_strength", made[2])
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	_body = body
	for surface in body.mesh.get_surface_count():
		body.set_surface_override_material(surface, materials[body.mesh.surface_get_material(surface).resource_name])
	return materials


## The number in the team's colour, but on a light shirt so much darker that it can be read from the stands.
const READS_FROM := 0.5
func _number_for(color: Color, jersey: Color) -> Color:
	for i in 7:
		if jersey.get_luminance() < 0.5 or jersey.get_luminance() - color.get_luminance() >= READS_FROM:
			break
		color = color.darkened(0.12)
	return color


## Number outlines use the stripe colour unless it would vanish against the number or the jersey.
func _outline_for(number: Color, jersey: Color, stripe: Color) -> Color:
	for option: Color in [stripe, Color(0.93, 0.94, 0.95), Color(0.03, 0.03, 0.04)]:
		if absf(option.get_luminance() - number.get_luminance()) > 0.18 and absf(option.get_luminance() - jersey.get_luminance()) > 0.18:
			return option
	return jersey


func _gear(color: Color, roughness: float, metallic := 0.0, relief := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GEAR_SHADER
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("roughness", roughness)
	material.set_shader_parameter("metallic", metallic)
	material.set_shader_parameter("relief", relief)
	material.set_shader_parameter("grain", Rink.grain())
	return material


## A skate or stick part. artwork is the design drawn by skates_sticks.gdshaderinc.
func _decorated(artwork: int, accent: Color, color: Color, roughness: float, metallic := 0.0) -> ShaderMaterial:
	var material := _gear(color, roughness, metallic)
	material.set_shader_parameter("artwork", artwork)
	material.set_shader_parameter("stripe_color", accent)
	return material


# --- Animation ---

func _build_animation(model: Node3D) -> void:
	var animations: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	for loop in LOOPS:
		if animations.has_animation(loop):
			animations.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	if not _is_goalie:
		SkateClips.lay_into(animations, model.find_children("*", "Skeleton3D", true, false)[0])
	if animations.has_animation("draw"):
		FaceoffMotion.mend(animations.get_animation("draw"))
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_footing = Footing.new(_skeleton, _is_goalie)
	_balance = BodyMotion.new(_skeleton, _footing)
	if not _is_goalie:
		_faceoff = FaceoffMotion.new(_skeleton, _footing)
		_skeleton.add_child(_faceoff)
	impact = BodyImpact.new(_skeleton, _footing, _is_goalie)
	_skeleton.add_child(_balance)
	_skeleton.add_child(impact)
	_skeleton.add_child(_footing)
	_rest_ready(_skeleton, animations, "goalie" if _is_goalie else "skater")
	_footing.modification_processed.connect(posed.emit)
	_footing.modification_processed.connect(_draw_outline)
	_footing.modification_processed.connect(_bend_shaft)

	var graph := AnimationNodeBlendTree.new()
	graph.add_node("motion", _shuffling() if _is_goalie else _skating())
	graph.add_node("pace", AnimationNodeTimeScale.new())
	graph.connect_node("pace", 0, "motion")
	var last := "pace"
	if _is_goalie:
		_hug = PostHug.new()
		last = _hug.add_to(graph, last)
		_mood_clip = _clip("relax")
		last = _add_blend(graph, animations, "mood", _mood_clip, last, false)
		_mood_layer = graph.get_node("mood")
		last = _add_off_ice(graph, last)
		_save_clip = _clip("save")
		last = _add_move(graph, animations, "save", _save_clip, last, false)
		_again_clip = _clip("save")
		last = _add_move(graph, animations, "again", _again_clip, last, false)
		for clip: AnimationNodeAnimation in [_save_clip, _again_clip]:
			clip.use_custom_timeline = true
			clip.stretch_time_scale = false
			clip.timeline_length = animations.get_animation("save").length
		_slide = PadSlide.new()
		last = _slide.add_to(graph, animations, _skeleton, last)
	else:
		last = _add_blend(graph, animations, "stop", _clip("stop"), last, false)
		# Either side of him can come round first.
		graph.add_node("stop_left", _clip("stop_left"))
		graph.add_node("stop_side", AnimationNodeBlend2.new())
		graph.disconnect_node("stop", 1)
		graph.connect_node("stop_side", 0, "stop_clip")
		graph.connect_node("stop_side", 1, "stop_left")
		graph.connect_node("stop", 1, "stop_side")
		graph.add_node("cruise", _cruising())
		graph.add_node("easy_pace", AnimationNodeTimeScale.new())
		graph.connect_node("easy_pace", 0, "cruise")
		graph.add_node("easy", AnimationNodeBlend2.new())
		graph.connect_node("easy", 0, last)
		graph.connect_node("easy", 1, "easy_pace")
		_mood_clip = _clip("trail")
		last = _add_blend(graph, animations, "mood", _mood_clip, "easy", true)
		_mood_layer = graph.get_node("mood")
		last = _add_off_ice(graph, last)
		_shot_clip = _clip("wrist")
		_shot_clip.use_custom_timeline = true
		_shot_clip.stretch_time_scale = false
		_shot_clip.timeline_length = maxf(animations.get_animation("wrist").length, animations.get_animation("shoot").length)
		last = _add_move(graph, animations, "pass", _clip("pass"), last, true)
		last = _add_move(graph, animations, "shoot", _shot_clip, last, false)
		last = _add_move(graph, animations, "check", _clip("check"), last, false)
		_cheer_clip = _clip("cheer")
		last = _add_blend(graph, animations, "cheer", _cheer_clip, last, true)
		last = _add_move(graph, animations, "hop", _clip("hop"), last, false)
		_fall_clip = _clip("fall_back")
		last = _add_move(graph, animations, "fall", _fall_clip, last, false)
		# Getting up is played at the pace of what really happens to him: see _show_fall(). It is eased in from how he lies, so
		# not also from how he would stand.
		(graph.get_node("fall") as AnimationNodeOneShot).fadein_time = 0.0
		graph.disconnect_node("fall", 1)
		graph.add_node("fall_seek", AnimationNodeTimeSeek.new())
		graph.connect_node("fall_seek", 0, "fall_clip")
		graph.connect_node("fall", 1, "fall_seek")
	graph.connect_node("output", 0, last)

	_tree = AnimationTree.new()
	_tree.tree_root = graph
	model.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(animations)
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_tree.active = true


## Godot mixes animations by how far each joint has turned from its rest pose, so this rests the skeleton in the ready stance.
## In the pose it was modelled in, some joints turn about halfway round, go opposite ways there and fling the stick into the air.
func _rest_ready(skeleton: Skeleton3D, animations: AnimationPlayer, model: String) -> void:
	var stance := animations.get_animation("ready")
	if not _rests.has(model):
		_rests[model] = _middle_turns(animations, stance)
	var turns: Dictionary = _rests[model]
	for track in stance.get_track_count():
		var bone := skeleton.find_bone(stance.track_get_path(track).get_concatenated_subnames())
		var rest := skeleton.get_bone_rest(bone)
		if stance.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			rest.basis = Basis(turns.get(stance.track_get_path(track), stance.rotation_track_interpolate(track, 0.0)))
		elif stance.track_get_type(track) == Animation.TYPE_POSITION_3D:
			rest.origin = stance.position_track_interpolate(track, 0.0)
		skeleton.set_bone_rest(bone, rest)
	# He stands in it at once, and not with his arms out as he was modelled until something moves him.
	skeleton.reset_bone_poses()


## A few joints still turn nearly halfway round from the ready stance in some animation, such as an arm at a faceoff.
## Those rest in between instead, as close to all of them as they can.
static func _middle_turns(animations: AnimationPlayer, stance: Animation) -> Dictionary:
	# A hair's breadth in one clip can put the middle somewhere else altogether, so keyed clips that come later don't move it.
	if stance.has_meta("middle_turns"):
		return stance.get_meta("middle_turns")
	var turns := {}
	for track in stance.get_track_count():
		if stance.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path := stance.track_get_path(track)
		var ready := stance.rotation_track_interpolate(track, 0.0)
		var seen: Array[Quaternion] = [ready]
		var furthest := 0.0
		for clip in animations.get_animation_list():
			var animation := animations.get_animation(clip)
			var same := animation.find_track(path, Animation.TYPE_ROTATION_3D)
			for i in 13 if same >= 0 else 0:
				seen.append(animation.rotation_track_interpolate(same, animation.length * i / 12.0))
				furthest = maxf(furthest, ready.angle_to(seen[-1]))
		if furthest < 2.0:
			continue
		# Moves towards whichever is furthest away, in ever smaller steps.
		var middle := ready
		for i in 80:
			var far := middle
			for turn in seen:
				if turn.angle_to(middle) > far.angle_to(middle):
					far = turn
			middle = middle.slerp(far, 1.0 / (i + 2.0)).normalized()
		turns[path] = middle
	return turns


func _skating() -> AnimationNodeBlendSpace2D:
	var space := AnimationNodeBlendSpace2D.new()
	space.min_space = Vector2(-1, -1)
	space.max_space = Vector2(1, 3)
	space.auto_triangles = false
	# Everything keeps time together, so strides and crossovers mix on the same step.
	space.sync = true
	for animation: String in SKATING:
		space.add_blend_point(_clip(animation), SKATING[animation], -1, animation)
	var order := SKATING.keys()
	for corners in SKATING_TRIANGLES:
		space.add_triangle(order.find(corners[0]), order.find(corners[1]), order.find(corners[2]))
	return space


## Gliding upright, straight or in a curve, with a lazy push now and then.
func _cruising() -> AnimationNodeBlendSpace2D:
	var space := AnimationNodeBlendSpace2D.new()
	space.min_space = Vector2(-1, 0)
	space.max_space = Vector2(1, 1)
	space.auto_triangles = false
	space.sync = true
	space.add_blend_point(_clip("cruise_left"), Vector2(-1, 0), -1, "left")
	space.add_blend_point(_clip("cruise"), Vector2(0, 0), -1, "straight")
	space.add_blend_point(_clip("cruise_right"), Vector2(1, 0), -1, "right")
	space.add_blend_point(_clip("stroll"), Vector2(0, 1), -1, "push")
	space.add_triangle(0, 1, 3)
	space.add_triangle(1, 2, 3)
	return space


func _shuffling() -> AnimationNodeBlendSpace1D:
	var space := AnimationNodeBlendSpace1D.new()
	space.add_blend_point(_clip("shuffle_left"), -1.0, -1, "left")
	space.add_blend_point(_clip("ready"), 0.0, -1, "still")
	space.add_blend_point(_clip("shuffle_right"), 1.0, -1, "right")
	return space


## Sitting or standing on the bench, faded in over the skating.
func _add_off_ice(graph: AnimationNodeBlendTree, below: String) -> String:
	graph.add_node("sit_clip", _clip("sit"))
	graph.add_node("stand_clip", _clip("stand"))
	graph.add_node("stand", AnimationNodeBlend2.new())
	graph.connect_node("stand", 0, "sit_clip")
	graph.connect_node("stand", 1, "stand_clip")
	graph.add_node("sit", AnimationNodeBlend2.new())
	graph.connect_node("sit", 0, below)
	graph.connect_node("sit", 1, "stand")
	return "sit"


## Adds an animation that can be faded in over the graph so far.
func _add_blend(graph: AnimationNodeBlendTree, animations: AnimationPlayer, move: String, clip: AnimationNodeAnimation, below: String, upper_body: bool) -> String:
	var blend := AnimationNodeBlend2.new()
	if upper_body:
		_spare_legs(blend, animations.get_animation(clip.animation))
	graph.add_node(move + "_clip", clip)
	graph.add_node(move, blend)
	graph.connect_node(move, 0, below)
	graph.connect_node(move, 1, move + "_clip")
	return move


## Adds a one-off move on top of the graph so far.
func _add_move(graph: AnimationNodeBlendTree, animations: AnimationPlayer, move: String, clip: AnimationNodeAnimation, below: String, upper_body: bool) -> String:
	var shot := AnimationNodeOneShot.new()
	shot.fadein_time = 0.1
	shot.fadeout_time = 0.25
	if upper_body:
		_spare_legs(shot, animations.get_animation(clip.animation))
	graph.add_node(move + "_clip", clip)
	graph.add_node(move, shot)
	graph.connect_node(move, 0, below)
	graph.connect_node(move, 1, move + "_clip")
	return move


## Makes a move only use the upper body, leaving the legs skating.
func _spare_legs(node: AnimationNode, clip: Animation) -> void:
	node.filter_enabled = true
	for track in clip.get_track_count():
		var path := clip.track_get_path(track)
		if not path.get_concatenated_subnames() in LOWER_BODY:
			node.set_filter_path(path, true)


func _clip(animation: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = animation
	return node


## A human arm that holds a stick, to find out how comfortable a way to bend it is. The limits are those of real joints.
class Arm:
	## How far a wrist bends back or towards the palm, towards the thumb (x) and the little finger (y), and how far the
	## forearm twists from thumb up to either side, all in radians. A stick lies slanted across the palm, which adds to the
	## bend towards the little finger.
	const FLEX := 0.75
	const ASIDE := Vector2(0.1, 0.7)
	const TWIST := 1.2
	## No wrist ever goes further than this, whatever the rest of him is doing.
	const FURTHEST := 0.95
	## How much he would rather leave his elbow hanging where it hangs by itself.
	const LAZY := 0.2
	## How far an elbow comes up above the shoulder, in metres.
	const ELBOW_UP := 0.02

	var shoulder: Vector3
	var fist: Vector3
	var along: Vector3
	var own: Vector3
	var front: Vector3
	var aside: Vector3
	var bend: Vector3
	var upper: float
	var lower: float
	## The middle of his hips, the way up his body and how much of it there is either way, for an arm that stays out of it.
	var hips: Vector3
	var trunk: Vector3
	var room := Vector2.ONE
	## How much of the stick there is above his fist, and how far the middle of a sleeve stays from the shaft, in metres.
	var above := 0.1
	## The top hand goes over the stick, the back of its glove to the front and outside, and the lower one under it. So the top
	## hand's fingers never point in across him from the outside, which is how far this is from being so and what it costs.
	var is_top := false
	const OVER := 0.10
	static var over_costs := 6.0
	const SLEEVE := 0.085
	const ELBOW_PAD := 0.115

	## How far his sleeves are over the shaft, in metres: at the elbow, along the forearm and along the upper arm.
	func over_shaft(elbow: Vector3, wrist: Vector3) -> float:
		var over := 0.0
		for i in 4:
			var place := elbow.lerp(shoulder, 0.4) if i == 3 else elbow.lerp(wrist, i * 0.375)
			var off := place - fist
			var down := off.dot(along)
			if down > -above - 0.04:
				over += maxf((ELBOW_PAD if i == 0 or i == 3 else SLEEVE) - (off - along * down).length(), 0.0)
		return over

	func _init(from: Vector3, elbow: Vector3, wrist: Vector3, fist_at: Vector3, shaft: Vector3, ahead: Vector3, out: Vector3) -> void:
		shoulder = from
		fist = fist_at
		along = shaft
		# Back and down: no stick in front of him ever points anywhere near that way, so it is square to every one of them.
		var behind := Vector3.DOWN * 0.53 - ahead * 0.85
		own = (behind - shaft * behind.dot(shaft)).normalized()
		front = ahead
		aside = out
		# An elbow is most at ease out to the side, a little down and back.
		bend = out * 0.8 + Vector3.DOWN * 0.4 - ahead * 0.5
		upper = from.distance_to(elbow)
		lower = elbow.distance_to(wrist)

	## Where the elbow is with the wrist there, turned by so much round the line between shoulder and wrist.
	func elbow_at(wrist: Vector3, by: float) -> Vector3:
		var line := wrist - shoulder
		var reach := clampf(line.length(), absf(upper - lower) + 0.01, (upper + lower) * 0.999)
		line = line.normalized()
		var ahead := (upper * upper - lower * lower + reach * reach) / (2.0 * reach)
		var out := (bend - line * bend.dot(line)).normalized().rotated(line, by)
		return shoulder + line * ahead + out * sqrt(maxf(upper * upper - ahead * ahead, 0.0))

	## Which way the elbow points off the arm, turned by so much.
	func points(wrist: Vector3, by: float) -> Vector3:
		var line := (wrist - shoulder).normalized()
		return (bend - line * bend.dot(line)).normalized().rotated(line, by)

	## The other way round: how far an elbow that points this way is turned. INF when that can't be told.
	func swing_of(wrist: Vector3, way: Vector3) -> float:
		var line := (wrist - shoulder).normalized()
		var from := bend - line * bend.dot(line)
		var to := way - line * way.dot(line)
		if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
			return INF
		return from.signed_angle_to(to, line)

	## How far the wrist is bent towards palm or back, with the hand turned round the shaft and the elbow round the arm by these.
	func bent(turn: float, swing: float) -> float:
		var out := own.rotated(along, turn)
		var wrist := fist - out * Footing.FIST - along * TrueArms.LEANS
		var fore := wrist - elbow_at(wrist, swing)
		return atan2(fore.dot(out.cross(along)), fore.dot(out))

	## The nearest turn of the hand to this one that bends the wrist no further than `most`, with the elbow there.
	func within(turn: float, swing: float, most: float) -> float:
		# The wrist is straight with the hand pointing away from the elbow, seen along the shaft.
		var straight := turn
		for i in 4:
			var away := fist - elbow_at(fist - own.rotated(along, straight) * Footing.FIST - along * TrueArms.LEANS, swing)
			away -= along * away.dot(along)
			if away.length_squared() < 0.0001:
				break
			var nearer := own.signed_angle_to(away, along)
			var step := absf(angle_difference(straight, nearer))
			straight = nearer
			if step < 0.02:
				break
		var off := angle_difference(straight, turn)
		if most <= 0.0:
			return straight
		for i in 5:
			if absf(bent(straight + off, swing)) <= most:
				break
			off *= 0.6
		return straight + off

	## How his joints are with the hand turned round the shaft and the elbow round the arm by these, and the stick by `turned`
	## round `blade`: how far the wrist is bent towards palm or back, towards the little finger, how far the forearm is
	## twisted, and how much the elbow is out of place.
	func joints(turn: float, swing: float, turned: Basis, blade: Vector3) -> Vector4:
		var shaft := turned * along
		var out := turned * own.rotated(along, turn)
		var wrist := blade + turned * (fist - blade) - out * Footing.FIST - shaft * TrueArms.LEANS
		var elbow := elbow_at(wrist, swing)
		var fore := (wrist - elbow).normalized()
		var flex := atan2(fore.dot(out.cross(shaft)), fore.dot(out))
		var tilt := asin(clampf(fore.dot(shaft), -1.0, 1.0))
		# With the elbow bent and the thumb up, the thumb points back along the upper arm.
		var up := (shoulder - elbow).normalized()
		var plain := up - fore * up.dot(fore)
		var thumb := shaft - fore * shaft.dot(fore)
		var twist := plain.angle_to(thumb) * smoothstep(0.15, 0.8, plain.length()) if plain.length_squared() > 0.0001 and thumb.length_squared() > 0.0001 else 0.0
		var arm := -up
		var wrong := maxf(elbow.y - shoulder.y - ELBOW_UP, 0.0) * 8.0 + maxf(-arm.dot(aside) - 0.05, 0.0) * 4.0 + maxf(-arm.dot(front) - 0.75, 0.0) * 4.0
		wrong += maxf((blade + turned * (fist - blade)).distance_to(shoulder) - upper - lower - Footing.FIST, 0.0) * 5.0
		# An arm that is stretched all the way looks stiff, and has nothing left to reach with.
		wrong += maxf(shoulder.distance_to(wrist) - (upper + lower) * 0.94, 0.0) * 8.0
		# Neither his elbow nor his forearm goes through him.
		wrong += (inside(elbow) + inside(elbow.lerp(wrist, 0.5)) + inside(wrist)) * 8.0
		wrong += over_shaft(elbow, wrist) * 25.0
		# It takes effort to hold an elbow up, and a hand that comes from under the shaft is upside down.
		var effort := pow(maxf(elbow.y - shoulder.y + 0.2, 0.0), 2.0) * 15.0 + pow(maxf(out.y + 0.1, 0.0), 2.0) * 12.0
		if is_top:
			effort += pow(maxf(-out.dot(aside) - OVER, 0.0), 2.0) * over_costs
		return Vector4(flex, tilt, twist, wrong + effort)

	## How far inside his body a place is: 0 on the outside, 1 right in the middle. Behind his back is no place for an elbow either.
	func inside(place: Vector3) -> float:
		var off := place - hips
		off -= trunk * off.dot(trunk)
		var x := off.dot(aside) / room.x
		var z := off.dot(front) / room.y
		z *= 1.0 if z > 0.0 else 0.4
		return maxf(1.0 - x * x - z * z, 0.0)

	## The same for the arm as a whole, with the hand and the elbow turned by these.
	func through(turn: float, swing: float) -> float:
		var wrist := fist - own.rotated(along, turn) * Footing.FIST - along * TrueArms.LEANS
		var elbow := elbow_at(wrist, swing)
		return inside(elbow) + inside(elbow.lerp(wrist, 0.5)) + over_shaft(elbow, wrist) * 8.0

	func cost(turn: float, swing: float, turned := Basis.IDENTITY, blade := Vector3.ZERO) -> float:
		var at := joints(turn, swing, turned, blade)
		var tilt := at.y - 0.45
		var over := maxf(absf(at.x) - FLEX, 0.0) + maxf(at.y - ASIDE.y, 0.0) + maxf(-at.y - ASIDE.x, 0.0)
		var wrung := maxf(at.z - TWIST, 0.0)
		return at.x * at.x * 2.0 + tilt * tilt * 2.5 + at.z * at.z * 0.5 + swing * swing * LAZY + (over * over + wrung * wrung) * 8.0 + at.w * at.w * 4.0



## Halfway between two animations the skates and stick can end up in the ice, and the lower hand off the stick.
## This puts them back, bending the knee or elbow to suit.
class Footing extends SkeletonModifier3D:
	## The corners of the steel under each skate and the lower edge of the blade, as RigData names them. Where they are comes
	## from the models themselves.
	const STEEL: Array[String] = ["skate_toe", "skate_front", "skate_back", "skate_heel"]
	const BLADE: Array[String] = ["blade_heel", "blade_mid", "blade_toe"]
	## A clip that has the blade lower than this means it to be on the ice or just over it, and it is held to that height
	## however the clips are mixed. Higher up the stick is left where the mix has it.
	const MEANT_LOW := 0.12
	const SURELY_LOW := 0.04
	## The middle of a puck held against the forehand, clear of the deepest part of the curve by about a centimetre.
	const ON_BLADE := Vector3(-PUCK_RADIUS - 0.023, -0.995, 1.088)
	## The same against the back of the blade, which bulges out where the forehand is hollow.
	const ON_BACK := Vector3(PUCK_RADIUS + 0.012, -0.995, 1.088)
	## How far along his blade from its middle a puck still lies well on it, how far off it is none of his blade's business.
	const ALONG_BLADE := 0.1
	const NEAR_BLADE := 0.45
	const SOON_NEAR := 0.9
	## How high it hops over the puck to get to its other side.
	const HOPS := 0.06
	const ON_GOALIE_BLADE := Vector3(-PUCK_RADIUS - 0.021, -0.950, 1.070)
	## A blade higher than this has left the puck behind.
	const LIFTED := 0.06
	## How much of a reach the chest turns along with, how far at most, in radians, how far it leans after it, in radians
	## for each metre and at most, and how quickly it follows the hands.
	const ALONG := 0.55
	const MOST_ALONG := 0.4
	const DIP := 0.22
	const MOST_DIP := 0.13
	const BODY_PACE := 15.0
	## From the wrist to the middle of the fist, as in rig.py.
	const FIST := 0.10
	## The furthest the lower hand slides along the shaft to stay on it, in metres, where the pose decides how he holds it.
	const HAND_SLIDE := 0.3
	## How long his arms take to come in once the puck is gone, in seconds.
	const ARMS_IN := 0.25
	## How quickly his hands go from holding the stick to play with to how they are in a fall, in shares a second.
	const FALL_CHANGE := 3.0
	## How far forward each leg is swung at the hip, in radians, and how fast that changes at most while he is down.
	var _hip_swing := PackedFloat32Array([0.0, 0.0])
	const HIP_PACE := 14.0
	## The furthest a leg goes out to the side, as the sine of it.
	const MOST_SPLIT := 0.74
	## Where each hand and elbow was drawn last, from the shoulder, lower hand first. For this long after a fall they go no faster than that.
	var _hand_was: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var _elbow_was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var _calm := 0.0
	const CALM_FOR := 2.0
	const CALM_HAND := 7.0
	## As near as a hand gets to its own shoulder, in metres.
	const FOLDED := 0.22
	## How much longer his elbows go on from where they lay once he is getting up, in seconds.
	var _still_lies := 0.0
	const LIES_ON := 0.5
	## How far a knee on the ice is holding his hips up, in metres, and how fast that comes, in metres a second.
	var _lifted := 0.0
	const LIFT_PACE := 4.2
	## How far above the ice the middles of a hand or foot, and of an elbow or knee, are when they lie on it.
	const END_LIES := 0.04
	const JOINT_LIES := 0.06
	## How fast an elbow or knee swings out of the ice at most, in radians a second.
	const KNEE_PACE := 14.0
	## How far in and out of straight ahead a knee points at most, how far it folds, and how far a skate turns on its ankle.
	const KNEE_IN := 0.35
	const KNEE_OUT := 0.85
	const MOST_FOLD := 2.7
	const MOST_ANKLE := 0.7
	## On the ice his hands are this much further apart than in the clips, and never closer together than this, from fist to
	## fist in metres. Real players hold the stick about a forearm's length apart.
	const WIDER := 0.06
	const LEAST_APART := 0.30
	const MOST_APART := 0.52
	## The top hand is not brought higher than this below its shoulder, in metres.
	const TOP_HAND_DOWN := 0.25
	## Half the width and depth of his clothes at the hips, the chest and the neck, and how thick his thighs and shins are at
	## the top and at the bottom, in metres. How much room the shaft and a glove need next to them.
	## A skater's are measured when his model is built (RigData.worn), so gear that changes there changes here. These are a goalie's.
	var hips_size := Vector2(0.250, 0.190)
	var chest_size := Vector2(0.235, 0.190)
	var collar_size := Vector2(0.165, 0.150)
	var thigh_size := Vector2(0.180, 0.140)
	var shin_size := Vector2(0.130, 0.090)
	const SHAFT_ROOM := 0.025
	## The same next to somebody else, who may move a little otherwise than it looked.
	const OTHERS_ROOM := 0.05
	const HAND_BACK := 0.06
	const GLOVE_ROOM := 0.060
	## Where along the shaft it is looked at, in metres from the top fist towards the blade.
	const LOOKS := [-0.08, 0.0, 0.12, 0.24, 0.36, 0.50, 0.65]
	## How often the stick is pushed clear of everything in turn each frame, how quickly he goes back to where he is at ease
	## when nothing is in the way, in shares a second, and how fast the top hand gives way, in metres a second.
	const PUSHES := 6
	const COMES_BACK := 6.0
	const GIVES_WAY := 9.0
	## The closest together his hands get before he would rather let go.
	const CLOSEST := Grip.CLOSEST
	## How quickly his blade comes back to where he wants it once nothing keeps it away any more, in shares a second, and the
	## furthest another player keeps it away from a puck he is carrying, in metres.
	const SWINGS_BACK := 8.0
	const PUCK_GIVES := 0.35
	const MOST_SWUNG := 1.2
	const STILL_IN := 0.06
	## Once he has brought it round another way he stays with that for so long, in seconds.
	const GOES_ROUND := 0.4
	var _round_for := 0.0
	## Whether he may in this picture, and where he starts looking in it: the same if it is drawn again with no time passed.
	var _may_go_round := true
	var _swung_from := Vector3.ZERO
	## The furthest his top hand gives way to somebody he is up against, in metres.
	const HAND_GIVES := 0.18
	## The nearest his top fist comes to its shoulder, in metres.
	const NOT_FOLDED := 0.36
	## Where along the shaft it is kept out of his body, in metres from the top fist.
	const ALONG_SHAFT: Array[float] = [0.10, 0.20, 0.32, 0.48, 0.68]
	## How far the shaft may lie askew in the fist, in radians, to take more of the bend out of the wrist.
	const ASKEW := 0.2
	## How much of the way to where his top hand is at ease the stick is turned from where the clip has it. See Grip.
	const EASED := 0.85
	## How far apart the poses are that are tried out, in radians.
	const PROBE := 0.1
	## How long it is before he looks for a better way to hold his stick again, in seconds, how many places he could put an elbow, and how much
	## better another one has to be before he changes to it.
	const THINKS := 0.07
	## How far inside his body an elbow or forearm may be before it has to move out of there at once.
	const IN_THE_WAY := 0.25
	const ELBOW_PLACES := 10
	const WORTH_IT := 2.5
	## How much more it has to be worth for each radian he has to roll his hand over to get there.
	const ROLL := 25.0
	## How long he stays with a new one, in seconds, so that he doesn't go back and forth between two that are about as good.
	const STAYS_WITH := 0.5
	## How much of the rest of the way a hand that rolls over goes each frame, on top of its pace.
	const CATCH := 0.3
	## A hand is never further behind where it should be round the shaft than this, in radians.
	const FURTHEST_BEHIND := 0.45
	## About how long a hand takes to turn round the shaft, an elbow to swing round and the stick to be moved clear, in seconds.
	const HAND_IN := 0.09
	const ELBOW_IN := 0.16
	const ELBOW_OUT_IN := 0.07
	const CLEAR_IN := 0.07
	const REACH_IN := 0.05
	## How quickly a hand turns round the shaft and the stick is moved for the hands, in radians and metres a second.
	const TURN_PACE := 14.0
	## Where the top fist is, from the end of the stick in metres.
	const TOP_FIST := Vector2(0.05, 0.12)
	## Further out of reach than this, in metres, he lets go and reaches with one hand, as real players do. He takes hold again
	## once it is back within reach. How quickly the hand comes off and on, in shares a second.
	## The lower hand is meant to be this much nearer than it can just get to.
	const EASY_REACH := 0.06
	const LETS_GO := 0.05
	## He takes hold again once it is this much nearer than that.
	const TAKES_HOLD := 0.0
	## When the game has him play it with one hand, the other one only comes off where the stick is nearly out of its reach, by this much in
	## metres. Closer in he has time and room for both.
	const HOLDS_ANYWAY := 0.05
	## An arm this uncomfortable, for this long, lets go too, and stays off for a moment.
	const SORE := 60.0
	const SORE_FOR := 0.1
	const STAYS_OFF := 0.6
	## The same for an arm that has to go through his body to get there: how far inside.
	const THROUGH := 0.12
	const LET_GO_IN := 0.06
	## And off a stick that would take his arm through him.
	const LET_GO_NOW := 0.045
	var _crosses := false
	const CLOSES_IN := 0.045
	var _let_go_speed := 0.0
	## How long a hand stays off at least, in seconds.
	const OFF_AT_LEAST := 0.2
	var _off_since := 0.0
	## The same through a shot of his own: his sleeve may brush his jersey, a couple of centimetres, and he still holds on.
	const SHOT_THROUGH := 0.6
	## The most the stick comes nearer to his lower hand to keep it on through a shot, in metres.
	const SHOT_NEARER := 0.25

	## How firmly the lower hand holds the stick. Goalies and players who are cheering have that hand free.
	var grip := 0.0
	## How far his lower hand has closed on it by now, and how fast it does.
	var _grips := 0.0
	var _grips_speed := 0.0
	## How far something else has taken that hand off the stick for now, 0 to 1: BodyImpact does when he falls or is hit hard.
	var loose := 0.0
	## Whether a blow has him on his way to the ice, also before the game says he is down.
	var falls := false
	## How much time has gone by in the game since his arms were last drawn while something had hold of him, in seconds.
	var went_by := 0.0
	## The last picture he stood on his feet in, and how his chest was turned then: a fall takes his arms from there.
	var stood_in := -100
	var chest_was := Basis()
	## The stick was wrenched out of his lower hand in a fall, 0 to 1. It takes hold again once he is up.
	var _wrenched := 0.0
	## How firmly his lower hand holds the stick in this picture, 0 to 1.
	var low_holds := 1.0
	const HOLDS_AGAIN := 0.35
	## Fallen, and not back on his skates yet.
	var is_down := false
	## How much he thinks about where his stick is, 0 to 1. Falling he doesn't.
	var _minds_stick := 1.0
	## 1 when he has no stick: his arms hang loose and swing with his legs.
	var empty := 0.0
	## How far his arms have got used to that.
	var hangs := 0.0
	## Whether he plays the stick with both hands, so that they stay apart. Off in poses that hold it in a way of their own.
	var plays := false
	## How far the lower hand is off the stick because it can't get there, 0 to 1.
	var let_go := 0.0
	## How much of the arm that is free swings the way it does flat out, 0 to 1.
	var sprints := 0.0
	var _lets_go := false
	## The bones of his gloves' fingers, lower hand first, as [bone, its turn when the hand is shut, its turn when it hangs
	## open], and how open each hand is, 0 to 1. A goalie's gloves have none.
	var _fingers: Array[Array] = [[], []]
	var _open := PackedFloat32Array([0.0, 0.0])
	var one_hand := false
	var _sore := 0.0
	var _off_for := 0.0
	## How far the hands are being moved apart, 0 to 1, so that nothing jumps when a pose begins or ends.
	var _apart := 0.0
	## How far each hand is turned round the shaft from hanging down and each elbow round the arm from its easiest place,
	## lower hand first, and whether they have taken over from the clip. How far the stick is turned
	## for the lower hand and to stay clear of his body.
	var _turned := PackedFloat32Array([0.0, 0.0])
	var _elbows := PackedFloat32Array([0.0, 0.0])
	## How each arm is bent now.
	var _arms: Array[Arm] = [null, null]
	## Which way each elbow points off its arm, on his body. An angle alone means nothing from one frame to the next: what it is
	## measured from turns right over when the arm points out to the side.
	var _pointed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	## How far the stick is swung round for a reach and his back is twisted after it, in radians, and how fast.
	var _swings_by := 0.0
	var _swings_speed := 0.0
	var _twists_by := 0.0
	var _twists_speed := 0.0
	## Where they are on their way to: for each arm how far the hand (x) and the elbow (y) are turned.
	var _best: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	var _thought := randi() % 60
	var _stays := PackedFloat32Array([0.0, 0.0])
	var _waited := PackedFloat32Array([randf() * THINKS, randf() * THINKS])
	var _holds: Array[bool] = [false, false]
	## How far each elbow is swung from where the clip has it, in radians. Kept so that it goes on the way it was going.
	var _elbow_round := PackedFloat32Array([0.0, 0.0])
	## How far his body, his legs and his other arm keep the top hand from where it is at ease: to his side, up and in front.
	var _kept := Vector3.ZERO
	var _kept_speed := Vector3.ZERO
	## How fast each hand and elbow is turning, in radians a second.
	var _turned_speed := PackedFloat32Array([0.0, 0.0])
	var _elbow_speed := PackedFloat32Array([0.0, 0.0])
	## How far his blade is from where he wants it because his hands can't put it there with the shaft clear of everybody.
	var _swung := Vector3.ZERO
	var _over := 0.0
	## The bodies and legs of players close by: from, to, and how thick at both ends, in the skeleton's space.
	var others: Array[Array] = []
	## He carries his stick up across his waist, with both hands, from 0 to 1.
	var raised := 0.0
	## How far his chest is turned to help his lower hand reach, in radians, how fast it comes and the most it does.
	var _turned_to := 0.0
	## The same as this picture is drawn with: drawn again with no time passed it must come out the same.
	var _turns_now := 0.0
	const TURNS_TO := 20.0
	const MOST_TURNED := 0.6
	## How far round to the side of his lower hand he likes the blade to be from where his chest faces, in radians.
	const BLADE_ASIDE := 0.72
	## He has one hand on his stick because he wants to.
	var frees := false
	## How far apart he wants his hands for a shot, in metres, and how much of the way there they are.
	var spread := Vector2.ZERO
	## Where this one likes to have his top hand, from where most do, in metres.
	var habit := Vector3.ZERO
	## He holds his stick the way he would if nobody told him how, also when he isn't playing: standing, lining up or waiting.
	var minds := false
	var _minded := 0.0
	## How much wider and deeper his body is than the model's, and how much thicker his legs are.
	var girth := Vector3.ONE
	## Where his hips, chest and neck are now, and which way his side with the top hand, his back and his front are.
	var _hips := Vector3.ZERO
	var _ribs := Vector3.ZERO
	var _collar := Vector3.ZERO
	var _body := Basis.IDENTITY
	var _time := 0.0
	## The pose he came with last, what was made of it, by bone, and in which picture that was.
	var _came: Array[Transform3D] = []
	var _shaped := {}
	var _shaped_on := -1
	## Where the puck was from his blade, off its face and along it, and for how long the blade is still over it.
	var _puck_was := Vector2.INF
	var _hopping := 0.0
	const HOPS_FOR := 0.15
	const HALF_BLADE := 0.2
	## How firmly the blade is held to the height the clips meant for it: 0 leaves it wherever the mix has it.
	var hold := 1.0
	## How far to turn the head from where the animation has it: across and up, in radians.
	var turn := Vector2.ZERO
	## Where the puck is carried, in the skeleton's space. It stays put while the blade is up for a slap shot.
	var carry := Vector3.ZERO
	## How far to move the blade from where the animation has it, and how high to lift it, in the skeleton's space.
	var reach := Vector3.ZERO
	var lift := 0.0
	## With the puck on it his blade stays on the ice, and he gives it all the reach his arms have.
	var carrying := false
	## Out of the picture his arms and his stick are worked out only in every so many pictures.
	var is_seen := true
	var _unseen_for := 0.0
	const UNSEEN_EVERY := 3
	## The same, let go of over a moment: losing the puck doesn't snap his arms back.
	var _stretches := 0.0
	## How far the puck is round on the back of his blade: 0 on the forehand, 1 on the backhand.
	var back := 0.0
	## And how far along the blade it is from its middle: towards the heel (less than 0) or the toe, in metres.
	var along := 0.0
	## Where a puck on the blade is after that, and which way the forehand faces.
	var held := Vector3.ZERO
	var face := Vector3.LEFT
	## The middle of the blade, in the skeleton's space.
	var middle := Vector3.ZERO
	## How high off the ice the blade is.
	var blade_low := 0.0
	## The puck, in the skeleton's space, when his blade has to stay on its own side of it. See keep().
	var puck := Vector3.INF
	var presses := false
	## He is sending it or just has: the blade is with it at once.
	var sends := false
	## He sends it in a moment: his blade comes to it from further off.
	var soon := false
	## How far that moves his blade.
	var kept := Vector3.ZERO
	var _kept_run := Vector3.ZERO
	## How long the blade takes to its own side of the puck, and to a puck he sends, in seconds.
	const KEEPS_IN := 0.035
	const SENDS_IN := 0.012
	## Where the middle of a puck on his blade is without any reach, and where his arms have it before it minds the puck.
	var rests := Vector3.ZERO
	var own := Vector3.ZERO
	## How fast the game is played.
	var rate := 1.0
	## The time that went by for the rest of him since his last picture, in seconds. Arms that go by a clock of their own trail behind his
	## body, or run ahead of it, whenever a picture takes longer or shorter than the game thinks. Less than 0 when nobody says.
	var gone_by := -1.0
	## How much what these arms do on top of the clips speeds up or slows down at most, in m/s²: the blade, the hands and, in
	## rad/s², an elbow round its arm. What moves evenly is followed exactly, however fast it is.
	const BLADE_PULL := 200.0
	const HAND_PULL := 105.0
	const ELBOW_PULL := 250.0
	## The fastest an elbow swings round its arm, in radians a second.
	const ELBOW_PACE := 14.0
	## How far top fist, blade and lower hand are from where the clips have them, and how far down the shaft the lower one is.
	## Where that should be, and how fast it changes.
	var _drawn := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var _meant := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var _runs := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	## Which way each elbow was drawn, on his body, which way it should have been, and how fast it goes round.
	var _elbow_drawn: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var _elbow_meant: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var _elbow_runs := PackedFloat32Array([0.0, 0.0])
	## How far his lower elbow sticks out from the line between shoulder and hand, in metres, where it should, and how fast that changes.
	var _bent := Vector3.ZERO
	var _bent_meant := Vector3.ZERO
	var _bent_runs := Vector3.ZERO
	## The most his hand gives way for that, in metres.
	const BENDS_BY := 0.05
	## The lower hand as eased, before the stick it holds has its say.
	var _hand_eased := Vector3.ZERO
	var _follows := false
	## The stick was drawn where his lower arm only gets to right through himself.
	var _reaches_through := false
	## Where his body is has been worked out in this picture. His arms don't move it.
	var _found := false
	var _axis_low := Vector3.ZERO
	var _axis_high := Vector3.ZERO
	var _widest := 1.0
	## How far these are eased as seen from the clip and not from his body, now and for each when it was drawn, and where the clip
	## had each of them and how fast that went.
	var _by_clip := 1.0
	var _by_for := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	var _clip_at := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var _clip_runs := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	## How far a fall has taken over from all this, and in what time it does. Arms that were on their way don't jump there.
	var _falls := 0.0
	const FALLS_IN := 0.15
	## How many pictures it takes until he is in his stance once he is made. Nothing is eased from those.
	var _new := 3
	## His lower hand was on the stick in the last picture.
	var _held_on := false

	## Goes after something without a jerk: just as it moves while it moves evenly, and with no more than so much of a pull where
	## that jumps. `was` is where it was in the last picture. Returns the place and its speed.
	static func follow(from: Vector3, speed: Vector3, to: Vector3, was: Vector3, pull: float, delta: float) -> Array[Vector3]:
		var lags := was - from
		var far := lags.length()
		var wants := (to - was) / delta
		if far > 0.00001:
			wants += lags * minf(minf(30.0, 0.5 / delta), sqrt(1.3 * pull / far))
		speed = speed.move_toward(wants, pull * delta)
		return [from + speed * delta, speed]

	## An arm that gets to the end of its reach is straight within a picture or two, with its elbow snapping in: the last
	## centimetres of reach take most of the bend. The hand stops short by those, and the elbow comes in as fast as elbows do.
	func _ease_bend(skeleton: Skeleton3D, free: float) -> void:
		var shoulder := skeleton.get_bone_global_pose(_arm[0]).origin
		var elbow := skeleton.get_bone_global_pose(_arm[1]).origin
		var hand := skeleton.get_bone_global_pose(_arm[2])
		var line := (hand.origin - shoulder).normalized()
		var to := Vector3((elbow - shoulder).slide(line).length(), 0, 0)
		if not _follows:
			_bent = to
			_bent_runs = Vector3.ZERO
		elif _time > 0.0:
			var eased := follow(_bent, _bent_runs, to, _bent_meant, HAND_PULL * maxf(rate * rate, 1.0), _time)
			_bent = eased[0].lerp(to, maxf(1.0 - free, _falls))
			_bent_runs = eased[1].lerp((to - _bent_meant) / _time, _falls)
		if _time > 0.0 or not _follows:
			_bent_meant = to
		var upper := shoulder.distance_to(elbow)
		var lower := elbow.distance_to(hand.origin)
		# Not a hand that holds the stick: that is where the stick is.
		var out := clampf(lerpf(to.x, _bent.x, free), 0.0, minf(upper, lower) * 0.98)
		if absf(out - to.x) < 0.002 or (elbow - shoulder).dot(line) < 0.05 or (hand.origin - elbow).dot(line) < 0.05:
			return
		var reach := sqrt(upper * upper - out * out) + sqrt(lower * lower - out * out)
		BseLimb.move_end(skeleton, _arm, hand, line * clampf(reach - shoulder.distance_to(hand.origin), -BENDS_BY, BENDS_BY))

	## The stick goes from one way of holding it to another as arms with a weight in them do.
	func _ease_stick(skeleton: Skeleton3D, stick: Transform3D, top_was: Vector3, blade_was: Vector3) -> Transform3D:
		var fist := skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0)
		var blade := stick * _middle
		var hand_to := _after(0, fist - top_was, HAND_PULL)
		var blade_to := _after(1, blade - blade_was, BLADE_PULL * (4.0 if sends else 1.0))
		# A blade on the ice stays on it.
		blade_to.y = lerpf(blade.y - blade_was.y, blade_to.y, smoothstep(0.02, 0.12, blade_height(stick)))
		var hops := puck.is_finite() and blade_height(stick) < 0.12
		if hops:
			# And one that hops over the puck is over it.
			blade_to.y = maxf(blade_to.y, blade.y - blade_was.y)
		if hand_to.distance_squared_to(fist - top_was) < 0.000004 and blade_to.distance_squared_to(blade - blade_was) < 0.000004:
			return stick
		if sends and puck.is_finite():
			blade_to = _behind_puck(stick, blade_was, blade_to)
		# Never through him on the way.
		var tip := stick * _blade[0]
		var bones: Array[Vector3] = []
		for leg in legs:
			for bone in leg:
				bones.append(skeleton.get_bone_global_pose(bone).origin)
		var long := fist.distance_to(tip)
		var deep := _pierces(bones, top_was + hand_to, blade_was + blade_to + tip - blade, long)
		if deep > 0.0:
			# Only as far back as it takes, so that it slides along him.
			var clear := _pierces(bones, fist, tip, long) + 0.002
			var back_to := 1.0
			var too_far := 0.0
			for i in 5:
				var half := (back_to + too_far) * 0.5
				if _pierces(bones, top_was + hand_to.lerp(fist - top_was, half), (blade_was + blade_to).lerp(blade, half) + tip - blade, long) > clear:
					too_far = half
				else:
					back_to = half
			# As fast as a stick can be pulled out of there, and not from one side of him to the other at once.
			back_to = minf(back_to, PULLED_OUT * (1.0 + minf(deep / ROOM_KEPT, 1.0)) * rate * _time / maxf(blade_to.distance_to(blade - blade_was), 0.01))
			hand_to = hand_to.lerp(fist - top_was, back_to)
			blade_to = blade_to.lerp(blade - blade_was, back_to)
			_drawn[0] = hand_to
			_drawn[1] = blade_to
		# The stick keeps its length: the blade is where it goes, and the fist as far from it as it was.
		var low := blade_was + blade_to
		var height := blade_height(stick)
		stick = _hold_from(skeleton, stick, low + low.direction_to(top_was + hand_to) * fist.distance_to(blade), low)
		for i in 2:
			var up := blade_height(stick) - height
			if absf(up) < 0.003 or up < 0.0 and not hops or up > 0.0 and height > 0.02:
				break
			# Tipped over it stands on another corner, and that arm may be at its end: down to the ice from where the fist is.
			fist = skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0)
			stick = _hold_from(skeleton, stick, fist, stick * _middle - Vector3(0, up, 0))
		return stick

	## A blade that is late doesn't let the puck he sends through it: that takes it along.
	func _behind_puck(stick: Transform3D, blade_was: Vector3, to: Vector3) -> Vector3:
		if back > 0.0 and back < 1.0:
			return to
		var at := stick * _middle
		var out := stick * (_on_blade if back <= 0.0 else _on_back) - at
		out.y = 0.0
		var lies := out.length()
		out = out.normalized()
		var late := blade_was + to - at
		var off := puck - at - late
		off.y = 0.0
		var ahead := late.dot(out)
		var deep := lies - off.dot(out)
		if ahead <= 0.0 or deep <= 0.0 or deep > SOON_NEAR or absf(off.dot(Vector3.UP.cross(out))) > ALONG_BLADE * 2.0:
			return to
		to -= out * minf(ahead, deep)
		_drawn[1] = to
		return to

	## How deep the shaft is in his body or his legs, in metres. As thick as they are, without the room he likes to keep.
	const ROOM_KEPT := 0.035
	## The middle of his forearm stays this far off his body.
	const ARM_ROOM := -0.02
	## And his elbow and upper arm, which lie against it: his body as it is, without the room a stick keeps.
	const ELBOW_ROOM := -0.01
	## How fast it comes out of there at most, in m/s at the blade.
	const PULLED_OUT := 25.0
	func _pierces(bones: Array[Vector3], fist: Vector3, tip: Vector3, far: float) -> float:
		var most := 0.0
		var along := tip.direction_to(fist)
		# The stick is as long as it is, however near that hand is.
		fist = tip + along * far
		if _near_body(fist.lerp(tip, -0.06), fist.lerp(tip, 0.1), -0.02):
			for look: float in [-0.06, 0.02, 0.1]:
				most = maxf(most, _off_body(fist.lerp(tip, look), -0.02, along).length())
		if _near_body(fist.lerp(tip, 0.25), fist.lerp(tip, 0.85), -0.02):
			for look: float in [0.25, 0.4, 0.55, 0.7, 0.85]:
				most = maxf(most, _off_body(fist.lerp(tip, look), -0.02, along).length())
		for first: int in [0, 1, 3, 4]:
			var thick := (thigh_size if first % 3 == 0 else shin_size) * girth.z - Vector2(ROOM_KEPT, ROOM_KEPT)
			most = maxf(most, _off_leg(tip, fist, far, bones[first], bones[first + 1], thick).length())
		# Nor in anybody else.
		for other in others:
			most = maxf(most, _off_limb(fist, -along, far, other[0], other[1], other[2] - Vector2(OTHERS_ROOM, OTHERS_ROOM), false).length())
		return most

	## Where one of these is seen from, with the clip having it at `at`. As that changes, what is known of it is counted from there.
	func _seen(which: int, at: Vector3) -> Vector3:
		if _time <= 0.0:
			return at * _by_for[which]
		var less := _by_for[which] - _by_clip
		if less != 0.0:
			_drawn[which] += _clip_at[which] * less
			_meant[which] += _clip_at[which] * less
			_runs[which] += _clip_runs[which] * less
			_by_for[which] = _by_clip
		_clip_runs[which] = (at - _clip_at[which]) / _time
		_clip_at[which] = at
		return at * _by_clip

	## The same for one of these: how far it is drawn from where the clip has it.
	func _after(which: int, to: Vector3, pull: float) -> Vector3:
		if _follows and _time <= 0.0:
			# Asked for again within the same picture.
			return _drawn[which]
		if _follows:
			var eased := follow(_drawn[which], _runs[which], to, _meant[which], pull * maxf(rate * rate, 1.0), _time)
			_drawn[which] = eased[0].lerp(to, _falls)
			_runs[which] = eased[1].lerp((to - _meant[which]) / _time, _falls)
		else:
			_drawn[which] = to
			_runs[which] = Vector3.ZERO
		_meant[which] = to
		return _drawn[which]

	## How far a late elbow may be from where it belongs, as a share of that turn, without the arm being any deeper in his own body.
	func _outside(shoulder: Vector3, elbow: Vector3, wrist: Vector3, line: Vector3, turn: float) -> float:
		var upper := elbow - shoulder
		if _arm_in(shoulder, shoulder + upper.rotated(line, turn), wrist) <= 0.0:
			return 1.0
		var least := _arm_in(shoulder, elbow, wrist) + 0.005
		var fits := 0.0
		var over := 1.0
		for i in 5:
			var half := (fits + over) * 0.5
			if _arm_in(shoulder, shoulder + upper.rotated(line, turn * half), wrist) > least:
				over = half
			else:
				fits = half
		return fits

	func _arm_in(shoulder: Vector3, elbow: Vector3, wrist: Vector3) -> float:
		if not _near_body(elbow, elbow.lerp(wrist, 0.7), ARM_ROOM):
			return _elbow_in(shoulder, elbow)
		return maxf(_elbow_in(shoulder, elbow), maxf(_off_body(elbow.lerp(wrist, 0.35), ARM_ROOM, _body.y).length(), _off_body(elbow.lerp(wrist, 0.7), ARM_ROOM, _body.y).length()))

	func _elbow_in(shoulder: Vector3, elbow: Vector3) -> float:
		if not _near_body(shoulder.lerp(elbow, 0.75), elbow, ELBOW_ROOM):
			return 0.0
		return maxf(_off_body(elbow, ELBOW_ROOM, _body.y).length(), _off_body(shoulder.lerp(elbow, 0.75), ELBOW_ROOM, _body.y).length())

	## How far round his arm an elbow that is in his ribs has to go to be out of them, the way that is nearer.
	func _out_of_ribs(shoulder: Vector3, elbow: Vector3, line: Vector3) -> float:
		var upper := elbow - shoulder
		var wide := maxf(upper.slide(line).length(), 0.08)
		var turn := 0.0
		var deep := _elbow_in(shoulder, elbow)
		for i in 4:
			if deep < 0.003:
				break
			var one := _elbow_in(shoulder, shoulder + upper.rotated(line, turn + deep / wide))
			var other := _elbow_in(shoulder, shoulder + upper.rotated(line, turn - deep / wide))
			if minf(one, other) >= deep:
				break
			turn += deep / wide * (1.0 if one < other else -1.0)
			deep = minf(one, other)
		return turn

	## His lower hand and both elbows in the same way.
	func _ease_arms(skeleton: Skeleton3D, hand_was: Vector3, free: float) -> void:
		var hand := skeleton.get_bone_global_pose(_arm[2])
		# A hand that holds the stick is on it, and that moves smoothly already.
		if _time > 0.0 or not _follows:
			_hand_eased = _after(2, hand.origin - hand_was, HAND_PULL)
		var to := _hand_eased.lerp(hand.origin - hand_was, 1.0 - free)
		_drawn[2] = to
		var by := hand_was + to - hand.origin
		if by.length_squared() > 0.000004 and free > 0.0:
			# Round himself, not through himself.
			var push := _off_body(hand.origin + by, ARM_ROOM, _body.y)
			var deep := push.length()
			if deep > 0.0:
				by += push * maxf(1.0 - _off_body(hand.origin, ARM_ROOM, _body.y).length() / deep, 0.0) * free
				_drawn[2] = hand.origin + by - hand_was
		if by.length_squared() > 0.000004:
			BseLimb.move_end(skeleton, _arm, hand, by)
		_ease_bend(skeleton, free)
		for which in 2:
			var limb := _arm if which == 0 else _top_arm
			var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
			var line := (skeleton.get_bone_global_pose(limb[2]).origin - shoulder).normalized()
			var out := (skeleton.get_bone_global_pose(limb[1]).origin - shoulder).slide(line)
			if out.length_squared() < 0.0001:
				continue
			out = out.normalized()
			var drawn := (_body * _elbow_drawn[which]).slide(line)
			var meant := (_body * _elbow_meant[which]).slide(line)
			if _follows and _time <= 0.0 and drawn.length_squared() > 0.04:
				BseLimb.turn_joint(skeleton, limb, out.signed_angle_to(drawn, line))
				continue
			if _follows and drawn.length_squared() > 0.04 and meant.length_squared() > 0.04:
				var lags := drawn.signed_angle_to(meant, line)
				var pull := ELBOW_PULL * maxf(rate * rate, 1.0)
				var wants := meant.signed_angle_to(out, line) / _time
				wants += signf(lags) * minf(absf(lags) * minf(25.0, 0.5 / _time), sqrt(1.3 * pull * absf(lags)))
				_elbow_runs[which] = move_toward(_elbow_runs[which], clampf(wants, -ELBOW_PACE * maxf(rate, 1.0), ELBOW_PACE * maxf(rate, 1.0)), pull * _time)
				var round_by := angle_difference(0.0, drawn.signed_angle_to(out, line) - _elbow_runs[which] * _time) * (1.0 - _falls)
				if absf(round_by) > 0.005:
					round_by *= _outside(shoulder, skeleton.get_bone_global_pose(limb[1]).origin, skeleton.get_bone_global_pose(limb[2]).origin, line, -round_by)
					BseLimb.turn_joint(skeleton, limb, -round_by)
				# An elbow lies against his ribs, and not in them.
				var clear := _out_of_ribs(shoulder, skeleton.get_bone_global_pose(limb[1]).origin, line)
				if clear != 0.0:
					BseLimb.turn_joint(skeleton, limb, clear)
				_elbow_drawn[which] = _body.inverse() * out.rotated(line, clear - (round_by if absf(round_by) > 0.005 else 0.0))
			else:
				_elbow_drawn[which] = _body.inverse() * out
				_elbow_runs[which] = 0.0
			_elbow_meant[which] = _body.inverse() * out

	## The thigh, shin and foot on each side.
	var legs: Array[PackedInt32Array] = []
	var _arm: PackedInt32Array
	var _top_arm: PackedInt32Array
	var _stick := -1
	## Where the clips want the blade, see rig.py. -1 on models built before it.
	var _target := -1
	var _neck := -1
	var _head := -1
	var _spine := -1
	var _chest := -1
	var _pelvis := -1
	## Turns his skates along the lines they glide.
	var edges := EdgeLine.new()
	## The reach as far as his upper body has followed it.
	var _followed := Vector3.ZERO
	## A blow is still going through him: his legs are kept true.
	var strained := false
	## Which way each elbow was bent when he was last drawn, in a fall.
	var _bends: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	## How far out each knee pointed when he was last drawn, in radians, and whether that is still good.
	var _knees_out := PackedFloat32Array([0, 0])
	var _legs_known := false
	var _was_down := false
	## How much he reaches with his stick: not at all once he falls.
	var _reaches := 1.0
	var _steel: Array[PackedVector3Array] = []
	var _blade := PackedVector3Array()
	var _on_blade := Vector3.ZERO
	var _on_back := Vector3.ZERO
	var _middle := Vector3.ZERO
	var _lengthwise := Basis.IDENTITY
	## From the stick as it was modelled to its bone.
	var _bind: Transform3D

	var _true := TrueArms.new()
	var _solid := SolidBodies.new()
	## He is off the ice, or on his way there through a door.
	var goes_through := false
	var picks := StickReach.new()
	var _is_goalie := false
	var _rig: RigData

	func _init(skeleton: Skeleton3D, is_goalie: bool) -> void:
		_is_goalie = is_goalie
		_rig = RigData.of("goalie" if is_goalie else "skater")
		hips_size = _rig.worn("hips", hips_size)
		chest_size = _rig.worn("ribs", chest_size)
		thigh_size = _rig.worn("thigh", thigh_size)
		shin_size = _rig.worn("shin", shin_size)
		for side: String in ["_L", "_R"]:
			legs.append(PackedInt32Array([skeleton.find_bone("thigh" + side), skeleton.find_bone("shin" + side), skeleton.find_bone("foot" + side)]))
			_steel.append(PackedVector3Array(STEEL.map(func(point: String) -> Vector3: return _rig.local(point + side))))
		_arm = PackedInt32Array([skeleton.find_bone("upper_arm_L"), skeleton.find_bone("forearm_L"), skeleton.find_bone("hand_L")])
		_top_arm = PackedInt32Array([skeleton.find_bone("upper_arm_R"), skeleton.find_bone("forearm_R"), skeleton.find_bone("hand_R")])
		_stick = skeleton.find_bone("stick")
		_target = skeleton.find_bone("stick_target")
		_neck = skeleton.find_bone("neck")
		_head = skeleton.find_bone("head")
		_spine = skeleton.find_bone("spine")
		_chest = skeleton.find_bone("chest")
		_pelvis = skeleton.find_bone("pelvis")
		_bind = skeleton.get_bone_global_rest(_stick).affine_inverse()
		for i in 2:
			_find_fingers(skeleton, (_arm if i == 0 else _top_arm)[2], "_L" if i == 0 else "_R", _fingers[i])
		lengthen(0.0)

	const HandShapes := preload("res://match/hand_shapes.gd")
	## How far a fist is from the shaft when it begins to open and when it has, in metres, and how fast it opens and shuts.
	const HOLDS := Vector2(0.015, 0.075)
	const OPEN_PACE := 12.0

	## Each bone of his fingers with its turn when the hand is shut and when it hangs open.
	func _find_fingers(skeleton: Skeleton3D, hand: int, side: String, into: Array) -> void:
		var palm := skeleton.get_bone_global_rest(hand)
		var fist := palm * Vector3(0, FIST, 0)
		var thumbs := _shut_thumb(skeleton, palm, side)
		for part: String in HandShapes.OPENS:
			var bone := skeleton.find_bone(part + side)
			if bone < 0:
				continue
			var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(bone))
			var is_thumb := part.begins_with("thumb")
			var axis := palm.basis.y if is_thumb else palm.basis.z
			# Whichever way takes the end of the finger off the shaft.
			var joint := skeleton.get_bone_global_rest(bone)
			var end := skeleton.find_bone(("thumb_2" if is_thumb else "fingers_3") + side)
			var reach := skeleton.get_bone_global_rest(end) * Vector3(0, 0.03, 0) - joint.origin
			var off := func(by: float) -> float:
				return (joint.origin + reach.rotated(axis.normalized(), by) - fist).length()
			var way := 1.0 if off.call(0.3) > off.call(-0.3) else -1.0
			var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			into.append([bone, thumbs.get(part, rest), Quaternion((parent.basis.inverse() * axis).normalized() * way, HandShapes.OPENS[part]) * rest])

	## The turns of the two thumb bones that lay the thumb round the shaft.
	func _shut_thumb(skeleton: Skeleton3D, palm: Transform3D, side: String) -> Dictionary:
		var first := skeleton.find_bone("thumb_1" + side)
		var last := skeleton.find_bone("thumb_2" + side)
		if first < 0 or last < 0 or skeleton.find_bone("fingers_1" + side) < 0:
			return {}
		var mirror := Vector3(signf((palm.affine_inverse() * skeleton.get_bone_global_rest(last).origin).x), 1, 1)
		var was := HandShapes.THUMB_MODELLED.map(func(at: Vector3) -> Vector3: return at * mirror)
		var to := HandShapes.THUMB_SHUT.map(func(at: Vector3) -> Vector3: return at * mirror)
		var inwards := palm.basis.orthonormalized().inverse()
		var root := Basis(Quaternion((was[1] - was[0]).normalized(), (to[1] - to[0]).normalized())) * (inwards * skeleton.get_bone_global_rest(first).basis.orthonormalized())
		var tip := _corner(to[2] - to[1], to[3] - to[2]) * _corner(was[2] - was[1], was[3] - was[2]).inverse() * (inwards * skeleton.get_bone_global_rest(last).basis.orthonormalized())
		return {"thumb_1": root.get_rotation_quaternion(), "thumb_2": (root.inverse() * tip).get_rotation_quaternion()}

	static func _corner(one: Vector3, two: Vector3) -> Basis:
		var across := one.cross(two).normalized()
		return Basis(one.normalized(), across, one.normalized().cross(across))

	## A hand that is on the shaft is closed round it, and one that has come off it hangs open.
	## How his shaft bends, and how it is bent now: which way and how far where his lower hand is, as the stick has it (xyz), and how far down
	## it that is (w), in metres. Straight when w is 0.
	var flex := ShaftFlex.new()
	var bow := Vector4.ZERO

	func _work_fingers(skeleton: Skeleton3D, delta: float) -> void:
		if _fingers[0].is_empty():
			return
		var stick := skeleton.get_bone_global_pose(_stick)
		var tip := stick * _blade[0]
		for i in 2:
			var fist := skeleton.get_bone_global_pose((_arm if i == 0 else _top_arm)[2]) * Vector3(0, FIST, 0)
			if i == 0 and bow.w > 0.0:
				fist -= stick.basis * Vector3(bow.x, bow.y, bow.z)
			var off := fist.distance_to(Geometry3D.get_closest_point_to_segment(fist, stick.origin, tip))
			_open[i] = move_toward(_open[i], maxf(smoothstep(HOLDS.x, HOLDS.y, off), empty), delta * OPEN_PACE)
			for one: Array in _fingers[i]:
				skeleton.set_bone_pose_rotation(one[0], (one[1] as Quaternion).slerp(one[2], _open[i]))

	## Sets how much longer than the model's the stick is.
	func lengthen(by: float) -> void:
		var longer := _bind * Transform3D(Basis(), BodyShape.SHAFT * by)
		# A goalie's blade meets the shaft at another angle, so only its heel is watched.
		_blade = longer * PackedVector3Array((BLADE.slice(0, 1) if _is_goalie else BLADE).map(_rig.on_model))
		_on_blade = longer * (ON_GOALIE_BLADE if _is_goalie else ON_BLADE)
		_on_back = longer * (ON_GOALIE_BLADE if _is_goalie else ON_BACK)
		_middle = longer * Vector3(0, ON_BLADE.y, ON_BLADE.z)
		_lengthwise = longer.basis

	## The engine asks for every picture twice: first with no time gone by, then with the time. The pose he comes with is the same,
	## so it is worked out once, with the time, and both get that.
	func _process_modification_with_delta(delta: float) -> void:
		var skeleton := get_skeleton()
		var again := Engine.get_process_frames() == _shaped_on
		if not is_seen and not again and Engine.get_process_frames() - _shaped_on < UNSEEN_EVERY and not _shaped.is_empty():
			# Nobody sees him: he stays as he was for a picture or two, and the time counts next time.
			if delta > 0.0:
				_unseen_for += _went_by(skeleton, delta)
			for bone: int in _shaped:
				skeleton.set_bone_pose(bone, _shaped[bone])
			return
		if again and _is_as_it_came(skeleton):
			for bone: int in _shaped:
				skeleton.set_bone_pose(bone, _shaped[bone])
			return
		_came.resize(skeleton.get_bone_count())
		for bone in _came.size():
			_came[bone] = skeleton.get_bone_pose(bone)
		_shape(skeleton, 0.0 if again else _went_by(skeleton, delta) + _unseen_for)
		_unseen_for = 0.0
		_shaped.clear()
		for bone in _came.size():
			var pose := skeleton.get_bone_pose(bone)
			if pose != _came[bone]:
				_shaped[bone] = pose
		_shaped_on = Engine.get_process_frames()

	func _went_by(skeleton: Skeleton3D, delta: float) -> float:
		if gone_by >= 0.0:
			return gone_by
		return delta if delta > 0.0 else skeleton.get_process_delta_time()

	func _is_as_it_came(skeleton: Skeleton3D) -> bool:
		for bone in _came.size():
			if skeleton.get_bone_pose(bone) != _came[bone]:
				return false
		return true

	func _shape(skeleton: Skeleton3D, delta: float) -> void:
		_time = delta
		_found = false
		if delta > 0.0:
			_turns_now = _turned_to
		_stand(skeleton)
		if is_down or falls or _is_goalie:
			edges.forget()
			_folds.fill(0.0)
		else:
			edges.run(skeleton, self, delta)
			_stand(skeleton)
			_straighten(skeleton, delta)
			_hang_toes(skeleton)
		var stick := skeleton.get_bone_global_pose(_stick)
		var height := blade_height(stick)
		var meant := _meant_height(skeleton, height)
		if absf(height - meant) > 0.002:
			stick = lay_stick(skeleton, meant)
			# Tipping it brings another corner of the blade down, so once is not always enough.
			if absf(blade_height(stick) - meant) > 0.002:
				stick = lay_stick(skeleton, meant)
		# The blade curves forward towards the toe, on both sides.
		var on := _on_blade.lerp(_on_back, back) + _lengthwise * Vector3(-(0.13 + 0.3 * along) * along, 0, along)
		var spot := stick * on
		if spot.y < LIFTED:
			carry = spot
		_stretches = 1.0 if carrying else maxf(_stretches - delta / ARMS_IN, 0.0)
		# Nor does he reach for it lying down.
		_reaches = move_toward(_reaches, 0.0 if is_down else 1.0, delta / 0.15)
		var further := reach * _reaches
		# Going from one side of the puck to the other his blade hops over it.
		var high := sin(back * PI) * 0.05 if carrying else maxf(blade_height(stick), lift)
		_followed = _followed.lerp(further, 1.0 - exp(-BODY_PACE * delta))
		rests = spot
		if _followed.length_squared() > 0.0001 or _turns_now > 0.005:
			_go_along(skeleton, spot)
			stick = skeleton.get_bone_global_pose(_stick)
			# His body has done part of it, and the arms do the rest.
			further += spot - stick * on
			further.y = 0.0
		# What his arms do is eased as seen from the clip. A stick that is carried high has nothing to do with the clip, which may be
		# changing to another one: that is eased as seen from his body.
		_by_clip = 1.0 - smoothstep(0.0, 1.0, raised)
		var top_was := _seen(0, skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0))
		var blade_was := _seen(1, stick * _middle)
		if further.length_squared() > 0.00001:
			stick = _reach_out(skeleton, stick, further, high, lift, true)
			spot = stick * on
		if raised > 0.0:
			stick = _carry_high(skeleton, stick, smoothstep(0.0, 1.0, raised))
			spot = stick * on
		_apart = move_toward(_apart, 1.0 if plays and not is_down else 0.0, delta * (FALL_CHANGE if is_down else 5.0))
		var hand := skeleton.get_bone_global_pose(_arm[2])
		var closes := Broadcast._ease(_grips, _grips_speed, grip, CLOSES_IN, delta)
		_grips = grip if _new > 0 or absf(closes[0] - grip) < 0.05 else clampf(closes[0], 0.0, 1.0)
		_grips_speed = closes[1]
		if not is_down:
			_wrenched = move_toward(_wrenched, 0.0, delta / HOLDS_AGAIN)
		var firm := _grips * (1.0 - loose) * (1.0 - smoothstep(0.0, 1.0, _wrenched))
		_minds_stick = move_toward(_minds_stick, 0.0 if is_down else 1.0, delta * (FALL_CHANGE if is_down else 3.0))
		if not _is_goalie and empty < 1.0 and _minds_stick > 0.0:
			# With one hand on it or two.
			stick = _settle(skeleton, stick, hand, firm, _apart)
			spot = stick * on
		if firm <= 0.0 or _apart <= 0.0:
			_lets_go = false
			_kept = Vector3.ZERO
			_kept_speed = Vector3.ZERO
		var lets := Broadcast._ease(let_go, _let_go_speed, 1.0 if _lets_go else 0.0, LET_GO_NOW if _lets_go and _crosses or not _lets_go and spread.y > 0.0 else LET_GO_IN, delta)
		let_go = clampf(lets[0], 0.0, 1.0) if absf(lets[0] - roundf(lets[0])) > 0.02 else roundf(lets[0])
		_let_go_speed = lets[1]
		own = spot
		if puck.is_finite() or kept != Vector3.ZERO:
			_keep_side(skeleton, stick, delta, high)
			stick = skeleton.get_bone_global_pose(_stick)
		if not _is_goalie and empty < 1.0:
			if not _found:
				_find_body(skeleton)
			_falls = move_toward(_falls, 1.0 if is_down or _calm > 0.0 else 0.0, delta / FALLS_IN)
			stick = _ease_stick(skeleton, stick, top_was, blade_was)
		spot = stick * on
		if not _is_goalie and empty < 1.0 and _still_lies <= 0.0 and not is_down:
			# Whatever he reaches for: his stick goes through nobody.
			_solid.lone = let_go > 0.5
			stick = _solid.clear_stick(skeleton, self, stick, false, delta)
			spot = stick * on
		held = spot if spot.y < LIFTED * 2.0 else carry
		middle = stick * _middle
		blade_low = blade_height(stick)
		face = stick * _on_blade - stick * _middle
		_minded = move_toward(_minded, 1.0 if minds else 0.0, delta * 5.0)
		if _minded > 0.0 and not _is_goalie:
			var shaft := (stick * _blade[0] - stick.origin).normalized()
			var top := skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0)
			var on_top := stick.origin + shaft * clampf((top - stick.origin).dot(shaft), TOP_FIST.x, TOP_FIST.y)
			_line_up(skeleton, _top_arm, top.lerp(on_top, _minded), shaft, _minded)
			# The stick hangs on that hand, but is where it should be already.
			skeleton.set_bone_global_pose(_stick, stick)
		_held_on = _held_on and firm > 0.0
		if firm > 0.0:
			var fist := hand * Vector3(0, FIST, 0) - stick.origin
			var along := (stick * _blade[0] - stick.origin).normalized()
			var apart := _hand_at(skeleton, stick, along, fist)
			var shoulder := skeleton.get_bone_global_pose(_arm[0]).origin
			var elbow := skeleton.get_bone_global_pose(_arm[1]).origin
			var most := (shoulder.distance_to(elbow) + elbow.distance_to(hand.origin)) * 0.98
			# Where the shaft is out of that arm's reach, the hand slides along it to where it is not.
			var span := _within_reach(stick.origin, along, shoulder, most)
			var place := clampf(apart.x, span.x, span.y)
			place = clampf(place, apart.x - lerpf(HAND_SLIDE, maxf(apart.x - apart.y, 0.0), _minded), apart.x + HAND_SLIDE)
			# On the shaft, and not further along it than that arm is long.
			var in_clip := _seen(3, Vector3(fist.dot(along), 0, 0)).x
			if not _held_on:
				# Taking hold, it does so where it belongs.
				_drawn[3] = Vector3(place - in_clip, 0, 0)
				_meant[3] = _drawn[3]
				_runs[3] = Vector3.ZERO
			place = clampf(in_clip + _after(3, Vector3(place - in_clip, 0, 0), HAND_PULL).x, minf(span.x, place), maxf(span.y, place))
			_drawn[3].x = place - in_clip
			_held_on = true
			if delta > 0.0:
				_reaches_through = _reach_through(shoulder, stick.origin + along * place, most) > (SHOT_THROUGH if spread.y > 0.0 and ShotSweep.is_on() else (THROUGH * 0.4 if _lets_go else THROUGH))
			var swings := smoothstep(0.3, 1.0, sprints)
			var on_shaft := Transform3D(hand.basis, stick.origin + along * place - hand.basis * Vector3(0, FIST, 0))
			BseLimb.move_end(skeleton, _arm, hand, (on_shaft.origin - hand.origin).lerp((Grip.free_wrist(skeleton, self, _arm) - hand.origin) * (1.0 - swings), smoothstep(0.0, 1.0, let_go)) * firm)
			if let_go > 0.0:
				Grip.ease_arm(skeleton, self, _arm, smoothstep(0.3, 1.0, let_go) * firm * (1.0 - swings))
			var hold_on := firm * _minded * (1.0 - smoothstep(0.0, 0.6, let_go))
			var now_at := skeleton.get_bone_global_pose(_arm[2]) * Vector3(0, FIST, 0)
			_line_up(skeleton, _arm, now_at.lerp(stick.origin + along * place, hold_on), along, hold_on)
		if empty < 1.0 and not _is_goalie and firm * (1.0 - let_go) < 0.9:
			_off_shaft(skeleton, stick, 1.0 - firm * (1.0 - let_go))
		if let_go > 0.0:
			# Its elbow hangs where elbows do, and not the way the clip bends an arm that holds a stick.
			_point_elbow(skeleton, _arm)
		if hangs > 0.0:
			_let_hang(skeleton, smoothstep(0.0, 1.0, hangs) * (1.0 - loose))
		if not _is_goalie:
			if not _found:
				_find_body(skeleton)
			_ease_arms(skeleton, _seen(2, hand.origin), smoothstep(0.0, 0.1, 1.0 - firm * (1.0 - let_go)))
			if delta > 0.0 and _new > 0:
				_new -= 1
			_follows = empty < 1.0 and _new == 0
		# Last, so that nothing puts an elbow or a hand back into the ice.
		if is_down or loose > 0.0 or strained:
			_true_legs(skeleton, delta)
		else:
			_legs_known = false
		_calm = CALM_FOR if is_down else maxf(_calm - delta, 0.0)
		if _calm > 0.0:
			if _hand_was[0].is_finite():
				_point_elbow(skeleton, _top_arm)
				_point_elbow(skeleton, _arm)
			_calm_arm(skeleton, 1, delta)
			_calm_arm(skeleton, 0, delta)
		_still_lies = LIES_ON if is_down else maxf(_still_lies - delta, 0.0)
		if _still_lies > 0.0:
			if is_down and not _was_down:
				_bends.fill(Vector3.ZERO)
			_lie_on_ice(skeleton, delta)
		_was_down = is_down
		if not _is_goalie:
			var lies := _still_lies > 0.0 or falls
			picks.run(skeleton, self, delta)
			_true.top_free = maxf(hangs, empty * loose) * (1.0 - picks.share)
			TrueJoints.back(skeleton, self, firm * (1.0 - let_go))
			_true.run(skeleton, self, 1.0 - firm * (1.0 - let_go) if lies else let_go, lies, _solid if lies and empty < 1.0 else null, delta)
			if lies:
				# On his feet TrueArms has the say over his arms. Down there it is the joints, one by one.
				low_holds = firm * (1.0 - let_go)
				TrueJoints.settle(skeleton, self, _true, lies, delta)
			else:
				# Only the time since his last picture counts, not all the time he stood.
				went_by = 0.0
			if empty < 1.0:
				var holds := firm * (1.0 - let_go) > 0.5
				var arm_was: Array[Transform3D] = []
				if lies and holds:
					for bone in _arm:
						arm_was.append(skeleton.get_bone_global_pose(bone))
				var moves := _solid.last_out(skeleton, self, holds)
				if moves and lies and holds and skeleton.get_bone_global_pose(_arm[2]).origin.distance_to(arm_was[2].origin) > TrueJoints.HAND_GOES * delta:
					# The stick goes one way and his body another: nobody's hand follows that, it comes off.
					for i in 3:
						skeleton.set_bone_global_pose(_arm[i], arm_was[i])
					_wrenched = 1.0
					firm = 0.0
				# Down there his arms are where his joints took them already.
				if moves and not lies:
					_true.follow(skeleton, self, 1.0 - firm * (1.0 - let_go) if lies else let_go, lies)
		elif empty < 1.0 and not others.is_empty():
			_solid.last_out(skeleton, self, false)
		if empty < 1.0:
			# The puck stays on the blade, wherever that had to go.
			var moved := skeleton.get_bone_global_pose(_stick)
			if moved != stick:
				held = moved * stick.affine_inverse() * held
				middle = moved * _middle
				blade_low = blade_height(moved)
				face = moved * _on_blade - middle
		if not _is_goalie:
			_hop_over(skeleton, delta, firm * (1.0 - let_go) > 0.5)
		if _calm <= 0.0 and not _is_goalie:
			# Where a fall takes his arms from.
			stood_in = Engine.get_process_frames()
			chest_was = TrueJoints.facing(skeleton, _chest)
			for i in 2:
				var limb := _arm if i == 0 else _top_arm
				var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
				_hand_was[i] = skeleton.get_bone_global_pose(limb[2]).origin - shoulder
				_elbow_was[i] = skeleton.get_bone_global_pose(limb[1]).origin - shoulder
		if not _is_goalie:
			_true.calm_palms(skeleton, self, 1.0 - firm * (1.0 - let_go), _still_lies > 0.0 or falls, delta)
		if not _is_goalie:
			_flex_shaft(skeleton, delta, firm * (1.0 - let_go) if empty < 1.0 and not is_down else 0.0)
		_work_fingers(skeleton, delta)
		if not _is_goalie:
			_true.meet_wrists(skeleton, self, 1.0 - firm * (1.0 - let_go))
		_look_round(skeleton)

	## Leaning on it for a shot, his lower hand pushes the shaft out of line, and it goes along with the hand.
	func _flex_shaft(skeleton: Skeleton3D, delta: float, holds: float) -> void:
		var stick := skeleton.get_bone_global_pose(_stick)
		var along := stick * _blade[0] - stick.origin
		var length := along.length()
		along /= length
		var hand := skeleton.get_bone_global_pose(_arm[2])
		var down := (hand * Vector3(0, FIST, 0) - stick.origin).dot(along)
		flex.advance(delta, clampf(down, 0.2, length - 0.2), length, holds)
		bow = Vector4.ZERO
		if absf(flex.bend) < ShaftFlex.LEAST or holds <= 0.0:
			return
		var out := (stick * _on_blade - stick * _middle).slide(along).normalized() * flex.bend * flex.way
		BseLimb.move_end(skeleton, _arm, hand, out * holds)
		var way := stick.basis.inverse() * out
		bow = Vector4(way.x, way.y, way.z, clampf(down, 0.2, length - 0.2))

	## Keeps the skates out of the ice.
	func _stand(skeleton: Skeleton3D) -> void:
		for i in 2:
			var foot := skeleton.get_bone_global_pose(legs[i][2])
			var sunk := -_lowest(foot, _steel[i])
			if sunk > 0.002:
				move_foot(skeleton, legs[i], foot, Vector3(0, sunk, 0))

	## How fast a push straightens a knee at most, in radians a second.
	const STRAIGHTENS := 14.0
	## And how fast a leg that comes back through the air folds it.
	const FOLDS := 15.0
	## How far each knee was folded in the last picture, in radians.
	var _folds := PackedFloat32Array([0.0, 0.0])

	## The last bit of a push is where a knee opens fastest. It never snaps straight: the skate is a moment behind instead.
	func _straighten(skeleton: Skeleton3D, delta: float) -> void:
		for i in 2:
			var hip := skeleton.get_bone_global_pose(legs[i][0]).origin
			var knee := skeleton.get_bone_global_pose(legs[i][1]).origin
			var foot := skeleton.get_bone_global_pose(legs[i][2])
			var fold := (knee - hip).angle_to(foot.origin - knee)
			var least := _folds[i] - STRAIGHTENS * delta
			if delta > 0.0 and fold < least:
				var line := foot.origin - hip
				var far := BseLimb.nearest(hip.distance_to(knee), knee.distance_to(foot.origin), least)
				move_foot(skeleton, legs[i], foot, line * (far / line.length() - 1.0))
				fold = least
			var most := _folds[i] + FOLDS * delta
			if delta > 0.0 and _folds[i] > 0.0 and fold > most:
				# He leaves it behind a little longer, as far as it's clear of the ice.
				var line := foot.origin - hip
				var by := line * (BseLimb.nearest(hip.distance_to(knee), knee.distance_to(foot.origin), most) / line.length() - 1.0)
				var room := _lowest(foot, _steel[i])
				if by.y < 0.0 and room < -by.y:
					by *= maxf(room, 0.0) / -by.y
				move_foot(skeleton, legs[i], foot, by)
				fold = (skeleton.get_bone_global_pose(legs[i][1]).origin - hip).angle_to(skeleton.get_bone_global_pose(legs[i][2]).origin - skeleton.get_bone_global_pose(legs[i][1]).origin)
			_folds[i] = fold

	## How high an ankle is over the ice whose skate is on its way up, in metres.
	const IN_AIR := Vector2(0.145, 0.185)
	## How far the toes of one point down already, as a sine, and how far his heel goes up round them at most, in radians.
	const TIPPED := Vector2(0.06, 0.18)
	const HEEL_UP := 0.35

	## A skate in the air hangs its toes as far as it takes for his ankle not to fold further than it does in a boot, and as far as they are clear
	## of the ice. What is still too much then comes from his heel, which goes up round the toes.
	func _hang_toes(skeleton: Skeleton3D) -> void:
		for i in 2:
			var foot := skeleton.get_bone_global_pose(legs[i][2])
			var steel := _steel[i]
			var toe := foot.basis * (steel[0] - steel[3])
			var long := toe.length()
			toe /= long
			var air := maxf(smoothstep(IN_AIR.x, IN_AIR.y, foot.origin.y), smoothstep(TIPPED.x, TIPPED.y, -toe.y))
			if air <= 0.0:
				continue
			var over := asin(clampf(foot.origin.direction_to(skeleton.get_bone_global_pose(legs[i][1]).origin).dot(toe), -1.0, 1.0)) - BodyMotion.SHIN_OVER
			if over <= 0.0:
				continue
			over *= air
			var free := minf(over, maxf(_lowest(foot, steel), 0.0) / (long * 0.65))
			foot.basis = Basis(Vector3.UP.cross(toe).normalized(), free) * foot.basis
			skeleton.set_bone_global_pose(legs[i][2], foot)
			var heel := minf(over - free, HEEL_UP)
			if heel > 0.001:
				var tip := foot * steel[0]
				foot.basis = Basis(Vector3.UP.cross(toe).normalized(), heel) * foot.basis
				move_foot(skeleton, legs[i], foot, tip - foot * steel[0])

	## Moves a foot as far as the leg reaches. The knee folds about its own hinge: a leg that is nearly straight points nowhere, and going
	## by where its knee happens to be would twist it.
	func move_foot(skeleton: Skeleton3D, leg: PackedInt32Array, foot: Transform3D, by: Vector3) -> void:
		var thigh := skeleton.get_bone_global_pose(leg[0])
		var shin := skeleton.get_bone_global_pose(leg[1])
		var to_knee := skeleton.get_bone_pose_position(leg[1])
		var to_foot := skeleton.get_bone_pose_position(leg[2])
		var folds_about := skeleton.get_bone_rest(leg[1]).basis.x.normalized()
		var hinge := thigh.basis.orthonormalized() * folds_about
		var solved := BseLimb.solve(thigh.origin, foot.origin + by, to_knee.length(), to_foot.length(), (foot.origin + by - thigh.origin).cross(hinge), MOST_FOLD, 0.999)
		thigh.basis = BseLimb.turned((solved[0] - thigh.origin).normalized(), solved[2], to_knee.normalized(), folds_about)
		shin.basis = BseLimb.turned((solved[1] - solved[0]).normalized(), solved[2], to_foot.normalized(), Vector3.RIGHT)
		shin.origin = solved[0]
		foot.origin = solved[1]
		# The skate turns on the shin only as far as an ankle does.
		var rest := shin.basis * skeleton.get_bone_rest(leg[2]).basis.orthonormalized()
		var turns := (rest.inverse() * foot.basis.orthonormalized()).get_rotation_quaternion()
		var angle := minf(turns.get_angle(), TAU - turns.get_angle())
		if angle > MOST_ANKLE:
			foot.basis = rest * Basis(Quaternion.IDENTITY.slerp(turns, MOST_ANKLE / angle))
		skeleton.set_bone_global_pose(leg[0], thigh)
		skeleton.set_bone_global_pose(leg[1], shin)
		skeleton.set_bone_global_pose(leg[2], foot)

	func _look_round(skeleton: Skeleton3D) -> void:
		if turn.length_squared() > 0.0001:
			# The neck does part of the turning.
			var neck := skeleton.get_bone_global_pose(_neck)
			neck.basis = Basis(Vector3.UP, turn.x * 0.35) * neck.basis
			skeleton.set_bone_global_pose(_neck, neck)
			var head := skeleton.get_bone_global_pose(_head)
			head.basis = Basis(Vector3.UP, turn.x * 0.65) * head.basis
			var side_axis := Vector3(cos(turn.x), 0, -sin(turn.x))
			head.basis = Basis(side_axis, -turn.y) * head.basis
			skeleton.set_bone_global_pose(_head, head)
		# However he looks round, it is still his neck. For goalies and officials as well.
		TrueJoints.neck(skeleton)

	## Where a loose arm has its wrist, from the shoulder: out to the side, down and in front, in metres. How far it swings
	## for each metre between his feet and at most, and how far a loose hand is turned in from where the thumb points up.
	const HANGS := Vector3(0.13, 0.37, 0.19)
	const SWINGS := 0.42
	const MOST_SWING := 0.20
	const TURNED_IN := 0.5

	## Both arms the way a skater without a stick has them: bent, relaxed, each going forward with the other leg.
	func _let_hang(skeleton: Skeleton3D, share: float) -> void:
		var level := (_front(skeleton) * Vector3(1, 0, 1)).normalized()
		var chest := skeleton.get_bone_global_pose(_chest).origin
		var step := skeleton.get_bone_global_pose(legs[0][2]).origin - skeleton.get_bone_global_pose(legs[1][2]).origin
		var swing := clampf(step.dot(level) * SWINGS, -MOST_SWING, MOST_SWING)
		var held_by := skeleton.get_bone_global_pose(_top_arm[2])
		var stick := skeleton.get_bone_global_pose(_stick)
		for limb: PackedInt32Array in [_arm, _top_arm]:
			var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
			var aside := Vector3.UP.cross(level)
			aside *= signf(aside.dot(shoulder - chest))
			var forward := -swing if limb == _arm else swing
			var wrist := shoulder + aside * HANGS.x + Vector3.DOWN * (HANGS.y - maxf(forward, 0.0) * 0.5) + level * (HANGS.z + forward)
			var hand := skeleton.get_bone_global_pose(limb[2])
			BseLimb.move_end(skeleton, limb, hand, (wrist - hand.origin) * share)
			_swing_elbow(skeleton, limb, (shoulder + wrist) * 0.5 - level * 0.25 + aside * 0.10 + Vector3.DOWN * 0.12, share)
			# The hand in line with the forearm, and the thumb up and a little in.
			hand = skeleton.get_bone_global_pose(limb[2])
			var elbow := skeleton.get_bone_global_pose(limb[1]).origin
			var fore := elbow.direction_to(hand.origin)
			var up := shoulder - elbow
			up = (up - fore * up.dot(fore)).normalized()
			var thumb := (up * cos(TURNED_IN) - (aside - fore * aside.dot(fore)).normalized() * sin(TURNED_IN))
			thumb = (thumb - fore * thumb.dot(fore)).normalized()
			var easy := Basis(fore.cross(thumb), fore, thumb)
			hand.basis = Basis(hand.basis.get_rotation_quaternion().slerp(easy.get_rotation_quaternion(), share))
			skeleton.set_bone_global_pose(limb[2], hand)
		skeleton.set_bone_global_pose(_stick, skeleton.get_bone_global_pose(_top_arm[2]) * held_by.affine_inverse() * stick)

	## How far down the shaft the lower fist belongs, and the furthest up it may go, from the end of the stick.
	func _hand_at(skeleton: Skeleton3D, stick: Transform3D, along: Vector3, fist: Vector3) -> Vector2:
		var clip := fist.dot(along)
		var top := (skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0) - stick.origin).dot(along)
		var wide := lerpf(clip, clampf(clip + WIDER, top + LEAST_APART + 0.04, top + MOST_APART), _apart)
		return Vector2(lerpf(wide, top + spread.x, spread.y), top + CLOSEST)

	## Which way an elbow points when that arm is at ease: down his side, out and back. See TrueArms.
	func easy_elbow(skeleton: Skeleton3D, limb: PackedInt32Array) -> Vector3:
		var chest := skeleton.get_bone_global_pose(_chest).basis.orthonormalized() * skeleton.get_bone_global_rest(_chest).basis.orthonormalized().inverse()
		return (chest * (TrueArms.EASY * Vector3(signf(skeleton.get_bone_global_rest(limb[0]).origin.x), 1, 1))).normalized()

	## Which way his chest faces.
	func _front(skeleton: Skeleton3D) -> Vector3:
		var chest := skeleton.get_bone_global_pose(_chest).basis * skeleton.get_bone_global_rest(_chest).basis.inverse()
		return (chest * Vector3.BACK).normalized()

	## Where his body is, which his arms and his stick stay out of, also when he has only one hand on it.
	## Holds the stick where a real player could: with the blade where it is, the top hand as near as possible to where it is at
	## ease, the shaft and the hand clear of his body and his legs, and both arms long enough. Where the lower hand can't get
	## to it at all he lets go.
	func _settle(skeleton: Skeleton3D, stick: Transform3D, hand: Transform3D, firm: float, share: float) -> Transform3D:
		_find_body(skeleton)
		var ahead := _front(skeleton)
		var level := (ahead * Vector3(1, 0, 1)).normalized()
		var top_shoulder := skeleton.get_bone_global_pose(_top_arm[0]).origin
		var top_elbow := skeleton.get_bone_global_pose(_top_arm[1]).origin
		var top := skeleton.get_bone_global_pose(_top_arm[2])
		var shoulder := skeleton.get_bone_global_pose(_arm[0]).origin
		var elbow := skeleton.get_bone_global_pose(_arm[1]).origin
		var aside := _body.x
		var top_most := (top_shoulder.distance_to(top_elbow) + top_elbow.distance_to(top.origin)) * 0.94 + FIST * 0.6
		var most := (shoulder.distance_to(elbow) + elbow.distance_to(hand.origin)) * 0.98
		var blade := stick * _middle
		var fist := top * Vector3(0, FIST, 0)
		var far := fist.distance_to(blade)
		var heel := stick * _blade[0]
		var level_aside := Vector3.UP.cross(level)
		level_aside *= signf(level_aside.dot(aside))
		var ease := Grip.at_ease(_hips, blade, level_aside)
		var easy := top_shoulder + level_aside * (ease.x + habit.x) + Vector3.DOWN * (ease.y - habit.y) + level * (ease.z + habit.z)
		if raised > 0.0:
			easy = easy.lerp(_waist(top_shoulder, level, level_aside), smoothstep(0.0, 1.0, raised))
		# A hand that has the stick to itself keeps more of the swing of his stride.
		easy = blade + (blade.direction_to(fist).slerp(blade.direction_to(easy), EASED * lerpf(0.5, 1.0, firm))) * far
		# Starting from where it had to go before, it stays on the same side of what is in the way.
		var at := easy + _body * (_kept * exp(-COMES_BACK * _time))
		var bones: Array[Vector3] = []
		for leg in legs:
			for bone in leg:
				bones.append(skeleton.get_bone_global_pose(bone).origin)
		for i in (PUSHES if share > 0.0 else 0):
			at = blade + blade.direction_to(at) * far
			var before := at
			var along := blade.direction_to(at)
			var bottom := blade + Quaternion(blade.direction_to(fist), along) * (heel - blade)
			var low := at - along * 0.36
			var over := (_reach_to(low, -along, shoulder) - most + EASY_REACH) * firm
			if over > 0.0 and i < PUSHES - 2:
				at += low.direction_to(shoulder) * over * far / (far - 0.36) * 0.8
			var off := at - top_shoulder
			if off.length() > top_most:
				at -= off.normalized() * (off.length() - top_most)
			at.y = minf(at.y, top_shoulder.y - TOP_HAND_DOWN)
			for part in 4:
				var first := part / 2 * 3 + part % 2
				at += _off_leg(bottom, at, far, bones[first], bones[first + 1], (thigh_size if part % 2 == 0 else shin_size) * girth.z)
			for look: float in LOOKS:
				var s := 1.0 - look / far
				at += _off_body(bottom.lerp(at, s), SHAFT_ROOM if look != 0.0 and look != 0.36 else GLOVE_ROOM, bottom.direction_to(at)) / s
			# His top hand is beside him at the furthest, not behind his back.
			var back_by := HAND_BACK - (at - _hips).dot(_body.z)
			if back_by > 0.0:
				at += (_body.x + _body.y * 0.4) * back_by * 1.5
			if at.distance_squared_to(before) < 0.00001:
				break
		at = blade + blade.direction_to(at) * far
		# With the blade in close he takes his hand back or out rather than up beside his face.
		var most_up := top_shoulder.y - TOP_HAND_DOWN
		if at.y > most_up and share > 0.0:
			var flat := (at - blade) * Vector3(1, 0, 1)
			var wide := sqrt(maxf(far * far - (most_up - blade.y) * (most_up - blade.y), 0.0))
			at = blade + flat.normalized() * wide
			at.y = most_up
		var cleared := Broadcast._ease(_kept, _kept_speed, _body.inverse() * (at - easy), CLEAR_IN, _time)
		_kept = cleared[0]
		_kept_speed = cleared[1]
		at = _clear_hand(fist.lerp(_clear_hand(easy + _body * _kept, top_shoulder, top_most, bones), share), top_shoulder, top_most, bones)
		# From here on his hands have the stick: it swings round the top one, and the blade ends up where that leaves it.
		at = fist.lerp(at, _minds_stick)
		stick = _hold_from(skeleton, stick, at, blade.lerp(_from_hand(at, blade, far, bones, fist.direction_to(blade), heel - fist), _minds_stick))
		# With the hands as close together as they get.
		var shaft := (stick * _blade[0] - stick.origin).normalized()
		var apart := _hand_at(skeleton, stick, shaft, hand * Vector3(0, FIST, 0) - stick.origin)
		if firm * share > 0.0:
			# Through a shot of his own both hands stay on: a moment's strain isn't enough to let go of the stick.
			var shoots := spread.y > 0.0 and ShotSweep.is_on()
			var short := _reach_to(stick.origin + shaft * apart.y, shaft, shoulder) - most
			# Nor does he hold on with an arm stretched right through himself.
			var holds := _arms[0] != null and not _lets_go and let_go == 0.0 and _apart >= 1.0
			_sore = _sore + _time if holds and not shoots and _arms[0].cost(_best[0].x, _best[0].y) > SORE else 0.0
			_off_for = STAYS_OFF if _sore > SORE_FOR else maxf(_off_for - _time, 0.0)
			if shoots and short > 0.0 and not (frees or is_down):
				# The stick comes to that hand as far as it has to, swinging on its blade, and the top hand goes along.
				var place := stick.origin + shaft * apart.y
				var from := stick * _middle
				var fists := skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0)
				var nearer := place.direction_to(shoulder).slide(shaft) * minf(short + 0.01, SHOT_NEARER) * 1.25
				stick = _hold_from(skeleton, stick, _clear_hand(from + from.direction_to(fists + nearer) * from.distance_to(fists), top_shoulder, top_most, bones), from)
				shaft = (stick * _blade[0] - stick.origin).normalized()
				apart = _hand_at(skeleton, stick, shaft, hand * Vector3(0, FIST, 0) - stick.origin)
				short = _reach_to(stick.origin + shaft * apart.y, shaft, shoulder) - most
			var through := minf(_reach_through(shoulder, stick.origin + shaft * apart.x, most), _reach_through(shoulder, stick.origin + shaft * apart.y, most)) > (SHOT_THROUGH if shoots else (THROUGH * 0.4 if _lets_go else THROUGH))
			_off_since = _off_since + _time if _lets_go else 0.0
			_crosses = through or _reaches_through
			_lets_go = not is_down and (frees or one_hand and not shoots and short > -HOLDS_ANYWAY or short > (TAKES_HOLD if _lets_go else LETS_GO) or _off_for > 0.0 or _crosses or (_lets_go and not shoots and _off_since < OFF_AT_LEAST))
			# His chest comes round to bring that shoulder nearer before he lets go of anything, and as far as his top forearm would
			# be wrung right over with the blade straight in front of him.
			var off_front := blade - _ribs
			var round_side := atan2(-off_front.dot(level_aside), off_front.dot(level))
			var wrung := (BLADE_ASIDE - round_side) * 0.35 * smoothstep(0.0, 0.3, round_side)
			_turned_to = clampf(_turned_to + (0.0 if frees else clampf(maxf(short + 0.02, wrung), -0.06, 0.12)) * TURNS_TO * _time, 0.0, MOST_TURNED)
		else:
			_turned_to = move_toward(_turned_to, 0.0, _time)
		return stick

	## Where his body is, which his arms and his stick stay out of, also when he has only one hand on it.
	func _find_body(skeleton: Skeleton3D) -> void:
		_found = true
		var ahead := _front(skeleton)
		var top_shoulder := skeleton.get_bone_global_pose(_top_arm[0]).origin
		_hips = skeleton.get_bone_global_pose(_pelvis).origin
		_ribs = skeleton.get_bone_global_pose(_chest).origin
		_collar = skeleton.get_bone_global_pose(_neck).origin
		var up := (_collar - _hips).normalized()
		var aside := up.cross(ahead).normalized()
		aside *= signf(aside.dot(top_shoulder - _ribs))
		_body = Basis(aside, up, (ahead - up * ahead.dot(up)).normalized())
		_axis_low = _hips - (_ribs - _hips) * 0.56
		_axis_high = _collar + (_collar - _ribs) * 0.11
		var bends := _ribs.distance_to(Geometry3D.get_closest_point_to_segment(_ribs, _axis_low, _axis_high)) + _hips.distance_to(Geometry3D.get_closest_point_to_segment(_hips, _axis_low, _axis_high))
		_widest = maxf(hips_size.x, chest_size.x) * maxf(girth.x, girth.y) + bends + 0.001

	## Whether anything between two places can be in his body, with that much room round it. One quick look saves many slow ones.
	func _near_body(a: Vector3, b: Vector3, room: float) -> bool:
		var near := Geometry3D.get_closest_points_between_segments(a, b, _axis_low, _axis_high)
		var most := _widest + room
		return near[0].distance_squared_to(near[1]) < most * most

	## Where his top hand is with the stick across his waist.
	func _waist(shoulder: Vector3, level: Vector3, aside: Vector3) -> Vector3:
		return shoulder + aside * 0.02 + Vector3.DOWN * 0.45 + level * 0.28

	## Lifts the stick off the ice with both hands, across the front of his waist: the blade out in front on his forehand side.
	func _carry_high(skeleton: Skeleton3D, stick: Transform3D, share: float) -> Transform3D:
		var level := (_front(skeleton) * Vector3(1, 0, 1)).normalized()
		var shoulder := skeleton.get_bone_global_pose(_top_arm[0]).origin
		var aside := Vector3.UP.cross(level)
		aside *= signf(aside.dot(shoulder - skeleton.get_bone_global_pose(_chest).origin))
		var fist := skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0)
		var blade := stick * _middle
		var far := fist.distance_to(blade)
		var at := fist.lerp(_waist(shoulder, level, aside), share)
		var way := (level * (0.52 + habit.z * 4.0) - aside * 0.85 + Vector3.UP * (habit.y * 3.0 - 0.02)).normalized()
		return _hold_from(skeleton, stick, at, at + fist.direction_to(blade).slerp(way, share) * far)

	## Brings the arm that has let go round his stick instead of through it.
	func _off_shaft(skeleton: Skeleton3D, stick: Transform3D, share: float) -> void:
		var heel := stick * _blade[0]
		for i in 5:
			var hand := skeleton.get_bone_global_pose(_arm[2])
			var elbow := skeleton.get_bone_global_pose(_arm[1]).origin
			var end := hand * Vector3(0, 0.16, 0)
			var near := Geometry3D.get_closest_points_between_segments(elbow, end, stick.origin, heel)
			var way := near[0] - near[1]
			var deep := Arm.SLEEVE + 0.015 - way.length()
			if deep <= 0.0:
				return
			# Over the top of it, which is the side his shoulder is on.
			var out := (way / 0.05 + _body.z + _body.y * 0.5).normalized()
			var down := elbow.distance_to(near[0]) / elbow.distance_to(end)
			# The nearer his elbow it touches, the more of it the elbow does.
			var by_elbow := 1.0 - smoothstep(0.3, 0.7, down)
			if by_elbow > 0.0:
				_swing_elbow(skeleton, _arm, elbow + out * deep * 1.5 * by_elbow, share)
			var by_hand := smoothstep(0.05, 0.35, down)
			if by_hand > 0.0:
				BseLimb.move_end(skeleton, _arm, hand, out * deep * by_hand * share / maxf(down, 0.4))

	## A hand is never inside his own body, however quickly that moved.
	func _clear_hand(at: Vector3, shoulder: Vector3, most: float, bones: Array[Vector3]) -> Vector3:
		# Nor right up against his own shoulder, with the arm folded double round the stick.
		var folded := NOT_FOLDED - at.distance_to(shoulder)
		if folded > 0.0:
			at += (_body.z * 0.8 - _body.y * 0.6) * folded * 1.3
		for i in 2:
			at += _off_body(at, GLOVE_ROOM * 0.7, _body.y)
			for first: int in [0, 1, 3, 4]:
				var close := Geometry3D.get_closest_point_to_segment(at, bones[first], bones[first + 1])
				var thick := thigh_size if first % 3 == 0 else shin_size
				var way := at - close
				var in_leg := lerpf(thick.x, thick.y, close.distance_to(bones[first]) / maxf(bones[first].distance_to(bones[first + 1]), 0.01)) * girth.z + GLOVE_ROOM * 0.5 - way.length()
				if in_leg > 0.0:
					at += (way.normalized() + _body.z * 0.7 + _body.y * 0.3).normalized() * in_leg
		# Nor inside anybody else's, as far as his arm can help it.
		var off := Vector3.ZERO
		for other in others:
			var near := Geometry3D.get_closest_point_to_segment(at + off, other[0], other[1])
			var way := at + off - near
			var deep: float = lerpf(other[2].x, other[2].y, near.distance_to(other[0]) / maxf(other[0].distance_to(other[1]), 0.01)) + GLOVE_ROOM - way.length()
			if deep > 0.0:
				off += way.normalized() * deep
		# And only where his arm gets to.
		return shoulder + (at + off.limit_length(HAND_GIVES) - shoulder).limit_length(most)

	## Where the blade gets to with the top hand here: as near as it can to where he wants it, with the shaft clear of his own
	## body and legs and of everybody else's.
	## The shaft runs to the heel of the blade, which is `heel` from the hand as he had it, with the middle of the blade at `was`.
	func _from_hand(fist: Vector3, blade: Vector3, far: float, bones: Array[Vector3], was: Vector3, heel: Vector3) -> Vector3:
		if _time > 0.0:
			_swung_from = _swung * exp(-SWINGS_BACK * _time)
			_round_for = maxf(_round_for - _time, 0.0)
			_may_go_round = _round_for <= 0.0
		var to := _clear_blade(fist, blade + _swung_from, blade.y, far, bones, was, heel)
		if _over > STILL_IN and _may_go_round:
			# No way out from there, so he brings it round from where he had it, or from in front of him.
			var least := _over
			for start: Vector3 in [blade, fist + (_body.z * Vector3(1, 0, 1)).normalized() * far]:
				var other := _clear_blade(fist, start, blade.y, far, bones, was, heel)
				if _over < least - 0.01:
					least = _over
					to = other
					_round_for = GOES_ROUND
		if _time > 0.0:
			_swung = (to - blade).limit_length(MOST_SWUNG)
		return to

	## The same from one place to begin with. How far the shaft is still in something is in `_over` afterwards.
	func _clear_blade(fist: Vector3, start: Vector3, low: float, far: float, bones: Array[Vector3], was: Vector3, heel: Vector3) -> Vector3:
		var long := heel.length()
		var to := start
		for i in PUSHES + 2:
			to = _at_length(fist, to, far, low)
			var by := Vector3.ZERO
			var along := Quaternion(was, fist.direction_to(to)) * heel / long
			for part in 4:
				var first := part / 2 * 3 + part % 2
				by += _off_limb(fist, along, long, bones[first], bones[first + 1], (thigh_size if part % 2 == 0 else shin_size) * girth.z, true)
			if _near_body(fist, fist + along * ALONG_SHAFT[-1], SHAFT_ROOM):
				for look in ALONG_SHAFT:
					by += _off_body(fist + along * look, SHAFT_ROOM, along) * minf(far / look, 3.0) * 0.5
			var off := Vector3.ZERO
			for other in others:
				off += _off_limb(fist, along, long, other[0], other[1], other[2], false)
			if carrying:
				off = off.limit_length(PUCK_GIVES)
			_over = by.length() + off.length()
			if _over < 0.004:
				break
			to += (by + off).limit_length(0.5)
		return _at_length(fist, to, far, low)

	## The nearest place to this one that is a stick's length from his hand and not under the ice.
	func _at_length(fist: Vector3, to: Vector3, far: float, low: float) -> Vector3:
		var way := to - fist
		var down := clampf(fist.y - maxf(to.y, low), -far * 0.95, far * 0.95)
		way.y = 0.0
		way = way.normalized() * sqrt(far * far - down * down)
		return fist + way + Vector3.DOWN * down

	## How far the blade has to move, with the top hand staying where it is, for the shaft to be clear of an arm, a leg or a body.
	func _off_limb(fist: Vector3, along: Vector3, far: float, joint: Vector3, end: Vector3, thick: Vector2, is_own: bool) -> Vector3:
		var near := Geometry3D.get_closest_points_between_segments(fist, fist + along * far, joint, end)
		var off := near[0] - near[1]
		var deep := lerpf(thick.x, thick.y, joint.distance_to(near[1]) / maxf(joint.distance_to(end), 0.01)) + (SHAFT_ROOM * 0.5 if is_own else OTHERS_ROOM) - off.length()
		var down := fist.distance_to(near[0]) / far
		# Next to his hand there is nothing to be gained by swinging it. Down at the blade it only touches.
		if deep <= 0.0 or down < 0.04 or down > 0.95:
			return Vector3.ZERO
		# Round the front of his own legs, not back through them.
		var way := off.normalized() + (_body.z * (0.6 if off.dot(_body.z) < 0.0 else 0.1) if is_own else Vector3.ZERO)
		return _across(way.normalized(), deep, along) / maxf(down, 0.3)

	## Puts the top hand here with the blade there, and the stick in it.
	func _hold_from(skeleton: Skeleton3D, stick: Transform3D, at: Vector3, blade: Vector3) -> Transform3D:
		var top := skeleton.get_bone_global_pose(_top_arm[2])
		var fist := top * Vector3(0, FIST, 0)
		var was := stick * _middle
		var height := blade_height(stick)
		var swing := Basis(Quaternion(fist.direction_to(was), at.direction_to(blade)))
		stick = Transform3D(swing * stick.basis, at + swing * (stick.origin - fist))
		# Down to the ice again if that lifted it a little, and never into it.
		var now := blade_height(stick)
		var up := Vector3(0, maxf(clampf(maxf(height, 0.0) - now, -0.03, 0.0), -now), 0)
		BseLimb.move_end(skeleton, _top_arm, top, at + up - fist)
		stick.origin += skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0) - at
		skeleton.set_bone_global_pose(_stick, stick)
		return stick

	## His body and legs for the others to keep their sticks out of, in the skeleton's space.
	func outline(skeleton: Skeleton3D) -> Array[Array]:
		var at := func(bone: int) -> Vector3: return skeleton.get_bone_global_pose(bone).origin
		var body := (hips_size.x + hips_size.y) * 0.46 * girth.x
		var all: Array[Array] = [[at.call(_pelvis), at.call(_chest), Vector2(body, body)], [at.call(_chest), at.call(_neck), Vector2(body, collar_size.x)]]
		for leg in legs:
			var wide := 1.35 if _is_goalie else 1.0
			all.append([at.call(leg[0]), at.call(leg[1]), thigh_size * girth.z * wide])
			all.append([at.call(leg[1]), at.call(leg[2]), shin_size * girth.z * wide])
		for limb: PackedInt32Array in [_arm, _top_arm]:
			all.append([at.call(limb[0]), at.call(limb[1]), Vector2(0.10, 0.10) * girth.z])
			all.append([at.call(limb[1]), at.call(limb[2]), Vector2(0.095, 0.075) * girth.z])
		var head := skeleton.get_bone_global_pose(_head)
		all.append([head * Vector3(0, 0.04, 0.01), head * Vector3(0, 0.13, 0.01), Vector2(0.13, 0.13)])
		return all

	## His boots, from the heel to the toe, the same way.
	func boots(skeleton: Skeleton3D) -> Array[Array]:
		var all: Array[Array] = []
		for leg in legs:
			var foot := skeleton.get_bone_global_pose(leg[2])
			var turned := foot.basis.orthonormalized() * skeleton.get_bone_global_rest(leg[2]).basis.orthonormalized().inverse()
			all.append([foot.origin + turned * Vector3(0, -0.05, -0.05), foot.origin + turned * Vector3(0, -0.07, 0.15), BOOT * girth.z])
		return all

	const BOOT := Vector2(0.055, 0.045)

	## How far inside his body a stretched arm to that fist would be. An arm that is still bent goes round.
	func _reach_through(shoulder: Vector3, fist: Vector3, most: float) -> float:
		var deepest := 0.0
		for share: float in [0.45, 0.6, 0.75]:
			var off := shoulder.lerp(fist, share) - _hips
			var x := off.dot(_body.x) / (chest_size.x * girth.x + 0.01)
			var z := off.dot(_body.z) / (chest_size.y * girth.y + 0.03)
			deepest = maxf(deepest, 1.0 - x * x - z * z * (1.0 if z > 0.0 else 0.16))
		return deepest * smoothstep(0.85, 1.0, shoulder.distance_to(fist) / (most + FIST))

	## How far a place on the stick or a hand has to move to be out of his body: to the front of him, or to his side with the top
	## hand where it is behind him.
	func _off_body(place: Vector3, room: float, along: Vector3) -> Vector3:
		var line := _ribs - _hips
		var from := _hips
		var up := (place - _hips).dot(line) / line.length_squared()
		var size := hips_size.lerp(chest_size, clampf(up, 0.0, 1.0))
		if up < -0.55:
			return Vector3.ZERO
		if up > 1.0:
			from = _ribs
			line = _collar - _ribs
			up = (place - _ribs).dot(line) / line.length_squared()
			if up > 1.1:
				return Vector3.ZERO
			size = chest_size.lerp(collar_size, clampf(up, 0.0, 1.0))
		var off := place - from - line * up
		var x := off.dot(_body.x)
		var z := off.dot(_body.z)
		var wide := size.x * girth.x + room
		var deep := size.y * girth.y + room
		var inside := x * x / (wide * wide) + z * z / (deep * deep) - 1.0
		if inside >= 0.0:
			return Vector3.ZERO
		var ahead := deep * sqrt(maxf(1.0 - x * x / (wide * wide), 0.0)) - z
		var beside := wide * sqrt(maxf(1.0 - z * z / (deep * deep), 0.0)) - x
		# The stick only gives way across itself, so whichever way takes the smaller move is the way out.
		var to_front := _across(_body.z, ahead, along)
		var to_side := _across(_body.x, beside, along)
		return to_front if to_front.length_squared() < to_side.length_squared() else to_side

	## The move across the stick that brings it this far that way.
	func _across(way: Vector3, by: float, along: Vector3) -> Vector3:
		var free := way - along * way.dot(along)
		return free * by / maxf(free.length_squared(), 0.15)

	## How far the top hand has to move for the shaft to be clear of a thigh or a shin.
	func _off_leg(blade: Vector3, fist: Vector3, far: float, joint: Vector3, end: Vector3, thick: Vector2) -> Vector3:
		var near := Geometry3D.get_closest_points_between_segments(blade, fist + blade.direction_to(fist) * 0.08, joint, end)
		var off := near[0] - near[1]
		var deep := lerpf(thick.x, thick.y, joint.distance_to(near[1]) / joint.distance_to(end)) + SHAFT_ROOM * 0.5 - off.length()
		var s := blade.distance_to(near[0]) / far
		if deep <= 0.0 or s < 0.2:
			return Vector3.ZERO
		# Out to the front rather than back through him.
		var way := (off.normalized() + _body.z * (0.6 if off.dot(_body.z) < 0.0 else 0.1)).normalized()
		return _across(way, deep, blade.direction_to(fist)) / maxf(s, 0.35)

	## Turns the stick round its blade and brings the top hand along.
	func _swing(skeleton: Skeleton3D, stick: Transform3D, swing: Basis) -> Transform3D:
		var blade := stick * _middle
		var top := skeleton.get_bone_global_pose(_top_arm[2])
		var after := blade + swing * (top.origin - blade)
		var height := blade_height(stick)
		stick = Transform3D(swing * stick.basis, blade + swing * (stick.origin - blade))
		var up := Vector3(0, height - blade_height(stick), 0)
		stick.origin += up
		BseLimb.move_end(skeleton, _top_arm, top, after + up - top.origin)
		# The stick stays in that hand.
		stick.origin += skeleton.get_bone_global_pose(_top_arm[2]).origin - after - up
		skeleton.set_bone_global_pose(_stick, stick)
		return stick

	## How far the wrist is from the shoulder when the fist is here on the shaft and the hand is turned towards the shaft.
	func _reach_to(place: Vector3, along: Vector3, shoulder: Vector3) -> float:
		var way := place - shoulder
		var down := way.dot(along)
		return Vector2(down, (way - along * down).length() - FIST).length()

	## The part of the shaft that a fist can get to, as distances from its end.
	func _within_reach(end: Vector3, along: Vector3, shoulder: Vector3, most: float) -> Vector2:
		var nearest := (shoulder - end).dot(along)
		var off := (end + along * nearest).distance_to(shoulder) - FIST
		var half := sqrt(maxf(most * most - off * off, 0.0))
		return Vector2(nearest - half, nearest + half)

	## Puts his lower fist back on the shaft after the stick or his shoulder was moved, `place` metres down from the end of the stick or as near
	## to that as his arm gets to. `share` is how firmly he holds it.
	func take_hold(skeleton: Skeleton3D, stick: Transform3D, place: float, share: float) -> void:
		var along := (stick * _blade[0] - stick.origin).normalized()
		var hand := skeleton.get_bone_global_pose(_arm[2])
		var shoulder := skeleton.get_bone_global_pose(_arm[0]).origin
		var elbow := skeleton.get_bone_global_pose(_arm[1]).origin
		var long := (shoulder.distance_to(elbow) + elbow.distance_to(hand.origin)) * 0.998
		# The wrist stays on its side of the shaft, so it is the wrist's own line that his arm has to get to.
		var line := stick.origin - hand.basis.y.normalized() * FIST
		var nearest := (shoulder - line).dot(along)
		var off := (line + along * nearest).distance_to(shoulder)
		var half := sqrt(maxf(long * long - off * off, 0.0))
		var top := (skeleton.get_bone_global_pose(_top_arm[2]) * Vector3(0, FIST, 0) - stick.origin).dot(along)
		place = clampf(place, maxf(nearest - half, top + CLOSEST), maxf(nearest + half, top + CLOSEST))
		BseLimb.move_end(skeleton, _arm, hand, (line + along * place - hand.origin) * share)

	## Closes a fist round the shaft. The hand turns round the shaft and the elbow round the line from the shoulder, a little
	## every frame, to where his wrist is as straight as it gets with the hand hanging over the shaft.
	func _line_up(skeleton: Skeleton3D, limb: PackedInt32Array, fist: Vector3, along: Vector3, share: float) -> void:
		var which := int(limb == _top_arm)
		if share <= 0.0:
			_holds[which] = false
			return
		var hand := skeleton.get_bone_global_pose(limb[2])
		var was := hand.basis.orthonormalized()
		var own := was.y - along * was.y.dot(along)
		if own.length_squared() < 0.0001:
			return
		own = own.normalized()
		var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
		var elbow := skeleton.get_bone_global_pose(limb[1]).origin
		var front := _front(skeleton)
		var aside := Vector3.UP.cross(front)
		aside *= signf(aside.dot(shoulder - skeleton.get_bone_global_pose(_chest).origin))
		var arm := Arm.new(shoulder, elbow, hand.origin, fist, along, front, aside)
		_arms[which] = arm
		arm.is_top = which == 1
		arm.hips = _hips
		arm.trunk = _body.y
		arm.above = (fist - skeleton.get_bone_global_pose(_stick).origin).dot(along)
		arm.room = Vector2(chest_size.x * girth.x + 0.01, chest_size.y * girth.y + 0.03)
		if not _holds[which]:
			# He takes over from the way the clip has his arm.
			_holds[which] = true
			_elbow_round[which] = 0.0
			_best[which] = Vector2(arm.within(0.0, 0.0, 0.0), 0.0)
			for i in ELBOW_PLACES:
				var swing := wrapf(TAU * i / ELBOW_PLACES, -PI, PI)
				var there := Vector2(arm.within(0.0, swing, 0.0), swing)
				if arm.cost(there.x, there.y) < arm.cost(_best[which].x, _best[which].y):
					_best[which] = there
			_turned[which] = _best[which].x
			_elbows[which] = _best[which].y
			_turned_speed[which] = 0.0
			_elbow_speed[which] = 0.0
		else:
			# His elbow is where it was, whatever its angle is measured from by now.
			var pointed := arm.swing_of(fist - arm.own.rotated(along, _turned[which]) * FIST, _body * _pointed[which])
			if is_finite(pointed):
				_best[which].y = wrapf(_best[which].y + pointed - _elbows[which], -PI, PI)
				_elbows[which] = pointed
		_waited[which] += _time
		_stays[which] = maxf(_stays[which] - _time, 0.0)
		var stuck := arm.through(_turned[which], _elbows[which]) > IN_THE_WAY
		if stuck:
			# His elbow has to get out of his own ribs at once, the shortest way round.
			var least := INF
			for i in ELBOW_PLACES:
				var by := wrapf(TAU * i / ELBOW_PLACES, -PI, PI)
				var there := Vector2(arm.within(_turned[which], by, 0.0), by)
				var price := arm.cost(there.x, there.y) + absf(angle_difference(_elbows[which], by)) + 4.0 * absf(angle_difference(_turned[which], there.x))
				if price < least:
					least = price
					_best[which] = there
		elif _waited[which] >= THINKS:
			_waited[which] = fmod(_waited[which], THINKS)
			_thought += 1
			var before := _best[which]
			_best[which] = _think(arm, before, _stays[which] <= 0.0)
			if absf(angle_difference(before.x, _best[which].x)) > 0.5 or absf(angle_difference(before.y, _best[which].y)) > 0.5:
				_stays[which] = STAYS_WITH
		var most := TURN_PACE * maxf(rate, 1.0) * _time
		var from := _turned[which]
		# His hand follows his forearm where his wrist would have to bend too far.
		var goes := arm.within(_best[which].x, _elbows[which], Arm.FURTHEST)
		var behind := absf(angle_difference(_turned[which], goes))
		var rolls := Broadcast._ease(0.0, _turned_speed[which], angle_difference(_turned[which], goes), HAND_IN, _time)
		_turned[which] = wrapf(_turned[which] + rolls[0], -PI, PI)
		_turned_speed[which] = rolls[1]
		var late := absf(angle_difference(_turned[which], goes)) - FURTHEST_BEHIND
		if late > 0.0:
			_turned[which] = rotate_toward(_turned[which], goes, minf(late, most))
		# Both together no faster than a hand turns.
		_turned[which] = wrapf(from + clampf(angle_difference(from, _turned[which]), -most, most), -PI, PI)
		# The elbow waits for a hand that is still rolling over.
		var goes_round := _way_round(arm, _turned[which], _elbows[which], _best[which].y) * (1.0 if stuck else 1.0 - smoothstep(0.3, 1.0, behind))
		var swings := Broadcast._ease(0.0, _elbow_speed[which], goes_round, ELBOW_OUT_IN if stuck else ELBOW_IN, _time)
		_elbows[which] = wrapf(_elbows[which] + clampf(swings[0], -most, most), -PI, PI)
		_elbow_speed[which] = swings[1]
		var out := arm.own.rotated(along, _turned[which])
		var joint := arm.elbow_at(fist - out * FIST, _elbows[which])
		_pointed[which] = _body.inverse() * arm.points(fist - out * FIST, _elbows[which])
		var fore := (fist - out * FIST - joint).normalized()
		# In the bone's own space y runs out along the hand and z towards the thumb.
		var side := out.cross(along).normalized()
		# The rest of the bend is taken up by a shaft that lies a little askew in the fist.
		var turned := Basis(side, clampf(out.signed_angle_to(fore, side), -ASKEW, ASKEW)) * Basis(side, out, along)
		var basis := Basis(was.get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), share))
		var wrist := fist - basis.y * FIST
		BseLimb.move_end(skeleton, limb, hand, wrist - hand.origin)
		hand = skeleton.get_bone_global_pose(limb[2])
		_swing_elbow(skeleton, limb, arm.elbow_at(hand.origin, _elbows[which]), share)
		hand.basis = basis
		skeleton.set_bone_global_pose(limb[2], hand)

	## How far an elbow has to go round to get there: the shorter way, but for one that goes through his body while the other
	## goes round the outside.
	func _way_round(arm: Arm, turn: float, from: float, to: float) -> float:
		var short := angle_difference(from, to)
		if absf(short) < 0.5:
			return short
		var long := short - TAU * signf(short)
		var wrist := arm.fist - arm.own.rotated(arm.along, turn) * FIST
		var hits := Vector2.ZERO
		for i in 4:
			var share := (i + 1) / 5.0
			for k in 2:
				var elbow := arm.elbow_at(wrist, from + (short if k == 0 else long) * share)
				hits[k] = maxf(hits[k], arm.inside(elbow) + arm.inside(elbow.lerp(wrist, 0.5)))
		return long if hits.x > IN_THE_WAY and hits.y < hits.x - 0.2 else short

	## Looks for a more comfortable way to bend an arm, starting from the one it has: a little to either side of it, and two
	## other places for the elbow.
	func _think(arm: Arm, now: Vector2, may_change := true) -> Vector2:
		var here := arm.cost(now.x, now.y)
		var to := now
		to.x += clampf(_downhill(arm.cost(now.x - PROBE, now.y), here, arm.cost(now.x + PROBE, now.y)), -0.3, 0.3)
		to.y += clampf(_downhill(arm.cost(now.x, now.y - PROBE), here, arm.cost(now.x, now.y + PROBE)), -0.3, 0.3)
		for i in 2 if may_change else 0:
			var swing := wrapf(TAU * ((_thought * 2 + i) % ELBOW_PLACES) / ELBOW_PLACES, -PI, PI)
			var turned := arm.within(now.x, swing, 0.0)
			var there := arm.cost(turned, swing)
			if there < here - WORTH_IT - ROLL * absf(angle_difference(now.x, turned)):
				here = there
				to = Vector2(turned, swing)
		return Vector2(wrapf(to.x, -PI, PI), wrapf(to.y, -PI, PI))

	## How far it is to the lowest point of a curve through three values that are PROBE apart, from the middle one.
	func _downhill(before: float, here: float, after: float) -> float:
		var curve := before - 2.0 * here + after
		if curve > 0.0001:
			return PROBE * 0.5 * (before - after) / curve
		return signf(before - after) * PROBE

	## Swings an elbow round the line from the shoulder to the wrist, which stays where it is.
	func _swing_elbow(skeleton: Skeleton3D, limb: PackedInt32Array, to: Vector3, share: float) -> void:
		var upper := skeleton.get_bone_global_pose(limb[0])
		var lower := skeleton.get_bone_global_pose(limb[1])
		var end := skeleton.get_bone_global_pose(limb[2])
		var line := (end.origin - upper.origin).normalized()
		var from := lower.origin - upper.origin
		var way := to - upper.origin
		from -= line * from.dot(line)
		way -= line * way.dot(line)
		if from.length_squared() < 0.000001 or way.length_squared() < 0.000001:
			return
		# Halfway between two places that are across from each other, the shorter way round could change from frame to frame.
		var which := int(limb == _top_arm)
		var by := from.signed_angle_to(way, line)
		if share < 1.0:
			var on_round := _elbow_round[which] + angle_difference(_elbow_round[which], by)
			# Never the long way round.
			if absf(on_round) < 4.5:
				by = on_round
		_elbow_round[which] = by
		var turned := Basis(line, by * share)
		upper.basis = turned * upper.basis
		lower = Transform3D(turned * lower.basis, upper.origin + turned * (lower.origin - upper.origin))
		skeleton.set_bone_global_pose(limb[0], upper)
		skeleton.set_bone_global_pose(limb[1], lower)
		skeleton.set_bone_global_pose(limb[2], end)

	## His blade stays behind the puck: it doesn't go through it, and to send it, it is on it.
	func _keep_side(skeleton: Skeleton3D, stick: Transform3D, delta: float, high: float) -> void:
		var wants := _off_puck(stick)
		if puck.is_finite() and not is_down:
			var goes := Broadcast._ease(kept, _kept_run, wants, SENDS_IN if sends and kept.distance_to(wants) < 0.25 else KEEPS_IN, delta)
			kept = goes[0]
			_kept_run = goes[1]
			# Still on the wrong side of it: over it, not through it.
			high = maxf(high, HOPS * smoothstep(0.02, 0.06, kept.distance_to(wants)))
		else:
			kept = Vector3.ZERO if kept.length() < 0.003 else kept * exp(-9.0 * delta)
			_kept_run = Vector3.ZERO
		if kept.length_squared() < 0.000001:
			return
		var from := stick * _middle
		for again in 2:
			var left := kept - (stick * _middle - from)
			left.y = 0.0
			if left.length_squared() > 0.000004:
				stick = _reach_out(skeleton, stick, left, high, 0.0)

	## Whatever he moved his stick for, and however quickly: if the puck would go through the blade, the blade goes over it.
	func _hop_over(skeleton: Skeleton3D, delta: float, holds: bool) -> void:
		_hopping = maxf(_hopping - delta, 0.0)
		if empty >= 1.0 or is_down or not puck.is_finite():
			_puck_was = Vector2.INF
			return
		var out := (face * Vector3(1, 0, 1)).normalized()
		var off := puck - middle
		var now := Vector2(off.dot(out), off.dot(Vector3.UP.cross(out)))
		var crossed := absf(now.x) + absf(_puck_was.x)
		if _puck_was.is_finite() and signf(now.x) != signf(_puck_was.x) and crossed > 0.03 and absf(lerpf(_puck_was.y, now.y, absf(_puck_was.x) / crossed)) < HALF_BLADE:
			_hopping = HOPS_FOR
		_puck_was = now
		var over := HOPS * smoothstep(0.0, HOPS_FOR * 0.6, _hopping)
		if blade_low >= over:
			return
		var was := skeleton.get_bone_global_pose(_stick)
		var stick := lay_stick(skeleton, over)
		if holds:
			var hand := skeleton.get_bone_global_pose(_arm[2])
			var grip := hand * Vector3(0, FIST, 0)
			BseLimb.move_end(skeleton, _arm, hand, stick * (was.affine_inverse() * grip) - grip)
		middle = stick * _middle
		blade_low = blade_height(stick)

	## How far the blade has to go to be where it should be against the puck.
	func _off_puck(stick: Transform3D) -> Vector3:
		if not puck.is_finite() or is_down:
			return Vector3.ZERO
		var at := stick * _middle
		var out := stick * _on_blade - at
		out.y = 0.0
		out = out.normalized()
		var off := puck - at
		off.y = 0.0
		var lies := lerpf((_on_blade - _middle).length(), -(_on_back - _middle).length(), back)
		var gap := off.dot(out) - lies
		var along := Vector3.UP.cross(out)
		var past := off.dot(along)
		past -= clampf(past, -ALONG_BLADE, ALONG_BLADE)
		var near := SOON_NEAR if soon or presses else NEAR_BLADE
		if absf(gap) > near or absf(past) > near:
			return Vector3.ZERO
		if not presses:
			# In front of his blade it may be as far off as it likes.
			if back <= 0.0:
				gap = minf(gap, 0.0)
			elif back >= 1.0:
				gap = maxf(gap, 0.0)
			if gap == 0.0:
				past = 0.0
		# Further off it is less and less of his business.
		return (out * gap + along * past) * smoothstep(near, near * 0.7, maxf(absf(gap), absf(past)))

	## How high the blade should be. Clips are mixed joint by joint, which lifts or sinks a blade that is on the ice in both of
	## them. The height the clips meant is mixed in a straight line (the bone "stick_target"), so it is still right.
	func _meant_height(skeleton: Skeleton3D, height: float) -> float:
		if _target < 0 or hold <= 0.0:
			return maxf(height, 0.0)
		var meant := skeleton.get_bone_pose_position(_target).y
		var share := smoothstep(MEANT_LOW, SURELY_LOW, meant) * hold
		return maxf(lerpf(height, meant, share), 0.0)

	## Turns and leans the upper body after the stick, a little behind the hands. His eyes stay where they were.
	func _go_along(skeleton: Skeleton3D, blade: Vector3) -> void:
		var from := blade - skeleton.get_bone_global_pose(_spine).origin
		from.y = 0.0
		var after := _same_way(from.signed_angle_to(from + _followed, Vector3.UP), _twists_by)
		var eased := Broadcast._ease(_twists_by, _twists_speed, clampf(after * ALONG, -MOST_ALONG, MOST_ALONG), REACH_IN, _time)
		_twists_by = eased[0]
		_twists_speed = eased[1]
		var twist := _twists_by
		var dip := Basis()
		if _followed.length_squared() > 0.0001:
			dip = Basis(Vector3.UP.cross(_followed).normalized(), minf(_followed.length() * DIP, MOST_DIP) * 0.5)
		var across := skeleton.get_bone_global_pose(_arm[0]).origin - skeleton.get_bone_global_pose(_top_arm[0]).origin
		twist = clampf(twist + _turns_now * across.cross(_front(skeleton)).normalized().y, -0.7, 0.7)
		for bone: int in [_spine, _chest]:
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = dip * Basis(Vector3.UP, twist * 0.5) * pose.basis
			skeleton.set_bone_global_pose(bone, pose)
		var neck := skeleton.get_bone_global_pose(_neck)
		neck.basis = Basis(Vector3.UP, -twist * 0.8) * neck.basis
		skeleton.set_bone_global_pose(_neck, neck)

	## An angle nearly half a circle round, taken the way he is going already: what is right behind him is as far round either way.
	func _same_way(angle: float, now: float) -> float:
		return angle - signf(angle) * TAU if absf(angle) > PI - 0.6 and angle * now < 0.0 else angle

	## Turns the stick round the top hand and brings that hand along, so that the blade gets to its place at the same slant.
	func _reach_out(skeleton: Skeleton3D, stick: Transform3D, by: Vector3, high: float, raised: float, reaches := false) -> Transform3D:
		var butt := stick.origin
		var from := stick * _middle - butt
		var to := from + by
		from.y = 0.0
		to.y = 0.0
		var most := lerpf(0.9, 1.4, _stretches)
		var round_by := from.signed_angle_to(to, Vector3.UP)
		if reaches:
			var goes := clampf(_same_way(round_by, _swings_by), -most, most)
			# With the puck on it his blade is not late: where that goes is smooth already.
			var eased := [goes, 0.0] if carrying else Broadcast._ease(_swings_by, _swings_speed, goes, REACH_IN, _time)
			_swings_by = eased[0]
			_swings_speed = eased[1]
			round_by = _swings_by
		var swing := Basis(Vector3.UP, clampf(round_by, -most, most))
		var moved := (to - swing * from).limit_length(lerpf(0.35, 0.75, _stretches)) + Vector3.UP * raised
		var top := skeleton.get_bone_global_pose(_top_arm[2])
		var after := butt + moved + swing * (top.origin - butt)
		BseLimb.move_end(skeleton, _top_arm, top, after - top.origin)
		# The stick stays in that hand, also when the arm isn't long enough.
		moved += skeleton.get_bone_global_pose(_top_arm[2]).origin - after
		stick = Transform3D(swing * stick.basis, butt + moved)
		skeleton.set_bone_global_pose(_stick, stick)
		var height := blade_height(stick)
		return lay_stick(skeleton, high) if absf(height - high) > 0.002 else stick

	func blade_height(stick: Transform3D) -> float:
		return _lowest(stick, _blade)

	## Tips the stick up or down from the top hand until the blade is this high.
	func lay_stick(skeleton: Skeleton3D, height: float) -> Transform3D:
		var stick := skeleton.get_bone_global_pose(_stick)
		var shaft := stick * _blade[0] - stick.origin
		var up := height - blade_height(stick)
		var tilt := asin(clampf((shaft.y + up) / shaft.length(), -1.0, 1.0)) - asin(shaft.y / shaft.length())
		stick.basis = Basis(shaft.cross(Vector3.UP).normalized(), tilt) * stick.basis
		skeleton.set_bone_global_pose(_stick, stick)
		return stick

	func _lowest(pose: Transform3D, points: PackedVector3Array) -> float:
		var low := INF
		for point in points:
			low = minf(low, (pose * point).y)
		return low

	## Where an elbow points by itself, on him: down his side, out and back. And how far round from there it can be turned.
	const ELBOW_EASY := Vector3(0.55, -1.0, -0.35)
	const ELBOW_TURNS := 1.3

	## An elbow points down his side, out or behind him, also when he lies on the ice. Never up past his own shoulder.
	func _point_elbow(skeleton: Skeleton3D, limb: PackedInt32Array) -> void:
		var off := elbow_off(skeleton, limb)
		if absf(off) > ELBOW_TURNS:
			BseLimb.turn_joint(skeleton, limb, clampf(off, -ELBOW_TURNS, ELBOW_TURNS) - off)

	## How far round from there it is, about the line from his shoulder to his hand.
	func elbow_off(skeleton: Skeleton3D, limb: PackedInt32Array) -> float:
		var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
		var line := (skeleton.get_bone_global_pose(limb[2]).origin - shoulder).normalized()
		var out := (skeleton.get_bone_global_pose(limb[1]).origin - shoulder).slide(line)
		var easy := _elbow_easy(skeleton, limb).slide(line)
		if out.length_squared() < 0.0025 or easy.length_squared() < 0.04:
			return 0.0
		return easy.signed_angle_to(out, line)

	func _elbow_easy(skeleton: Skeleton3D, limb: PackedInt32Array) -> Vector3:
		var chest := skeleton.get_bone_global_pose(_chest).basis.orthonormalized() * skeleton.get_bone_global_rest(_chest).basis.orthonormalized().inverse()
		return chest * (ELBOW_EASY * Vector3(signf(skeleton.get_bone_global_rest(limb[0]).origin.x), 1, 1)).normalized()

	## Falling and getting up, his arms swing to where they have to be. They don't jump there. The stick stays in his top hand.
	func _calm_arm(skeleton: Skeleton3D, which: int, delta: float) -> void:
		var limb := _arm if which == 0 else _top_arm
		var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
		var hand := skeleton.get_bone_global_pose(limb[2])
		var from := hand.origin - shoulder
		if _hand_was[which].is_finite():
			var to := _hand_was[which].move_toward(from, CALM_HAND * delta)
			var close := FOLDED - to.length()
			if close > 0.0:
				# Round the front of his shoulder, not through it.
				to = (to + _front(skeleton) * close * 1.5).normalized() * FOLDED
			if to != from:
				var stick := skeleton.get_bone_global_pose(_stick)
				BseLimb.move_end(skeleton, limb, hand, to - from)
				if which == 1:
					stick.origin += skeleton.get_bone_global_pose(limb[2]).origin - hand.origin
					skeleton.set_bone_global_pose(_stick, stick)
					if blade_height(stick) < 0.0:
						lay_stick(skeleton, 0.0)
			hand = skeleton.get_bone_global_pose(limb[2])
			var line := (hand.origin - shoulder).normalized()
			var out := (skeleton.get_bone_global_pose(limb[1]).origin - shoulder).slide(line)
			var was := _elbow_was[which].slide(line)
			if out.length_squared() > 0.0004 and was.length_squared() > 0.0004:
				var ahead := was.signed_angle_to(out, line)
				var most := KNEE_PACE * delta
				if absf(ahead) > most:
					BseLimb.turn_joint(skeleton, limb, clampf(ahead, -most, most) - ahead)
		_hand_was[which] = skeleton.get_bone_global_pose(limb[2]).origin - shoulder
		_elbow_was[which] = skeleton.get_bone_global_pose(limb[1]).origin - shoulder

	## How high the joint of a shoulder is that he lies on, in metres, and how far his back bends up for it at most, in radians.
	const SHOULDER_LIES := 0.14
	const BENDS_UP := 0.45

	## He lies on a shoulder, not with it in the ice: his back bends up as far as that takes. His hands and stick stay.
	func _on_shoulder(skeleton: Skeleton3D) -> void:
		var ends: Array[Transform3D] = [skeleton.get_bone_global_pose(_arm[2]), skeleton.get_bone_global_pose(_top_arm[2]), skeleton.get_bone_global_pose(_stick)]
		var left := BENDS_UP
		for again in 3:
			var low := skeleton.get_bone_global_pose(_arm[0]).origin
			var other := skeleton.get_bone_global_pose(_top_arm[0]).origin
			if other.y < low.y:
				low = other
			var to := low - skeleton.get_bone_global_pose(_spine).origin
			var axis := to.cross(Vector3.UP)
			if low.y > SHOULDER_LIES - 0.002 or axis.length_squared() < 0.0001 or left <= 0.0:
				break
			var by := minf(asin(clampf((to.y + SHOULDER_LIES - low.y) / to.length(), -1.0, 1.0)) - asin(to.y / to.length()), left)
			left -= by
			for bone: int in [_spine, _chest]:
				var pose := skeleton.get_bone_global_pose(bone)
				pose.basis = Basis(axis.normalized(), by * 0.5) * pose.basis
				skeleton.set_bone_global_pose(bone, pose)
		if left == BENDS_UP:
			return
		for i in 2:
			var limb := _arm if i == 0 else _top_arm
			var at := skeleton.get_bone_global_pose(limb[2]).origin
			BseLimb.move_end(skeleton, limb, Transform3D(ends[i].basis, at), ends[i].origin - at)
		skeleton.set_bone_global_pose(_stick, ends[2])

	## Down on the ice his hands and elbows lie on it, not in it.
	func _lie_on_ice(skeleton: Skeleton3D, delta: float) -> void:
		_on_shoulder(skeleton)
		for i in 2:
			var limb := _arm if i == 0 else _top_arm
			var end := skeleton.get_bone_global_pose(limb[2])
			if end.origin.y < END_LIES:
				BseLimb.move_end(skeleton, limb, end, Vector3(0, END_LIES - end.origin.y, 0))
			_swing_up(skeleton, limb, i, delta)

	## Whatever moved his hips and skates, his legs are legs: knees are hinges that point the way he faces, a little in or out,
	## and a skate turns only so far on its ankle. A knee that would be in the ice lifts his hips.
	func _true_legs(skeleton: Skeleton3D, delta: float) -> void:
		var pelvis := skeleton.get_bone_parent(legs[0][0])
		var feet: Array[Transform3D] = [skeleton.get_bone_global_pose(legs[0][2]), skeleton.get_bone_global_pose(legs[1][2])]
		# He is lifted no faster than a body rolls up onto its knees, and let down again the same way.
		_lifted = move_toward(_lifted, 0.0, LIFT_PACE * 0.4 * delta) if is_down and _legs_known else 0.0
		var most := _lifted + LIFT_PACE * delta if _legs_known else INF
		_lift(skeleton, pelvis, _lifted)
		for again in 3:
			var low := INF
			for i in 2:
				low = minf(low, _true_leg(skeleton, i, feet[i], delta if again == 0 else 0.0))
			if not is_down or low > JOINT_LIES - 0.005 or again == 2 or _lifted >= most:
				break
			var by := minf((JOINT_LIES - low) * 1.4, most - _lifted)
			_lifted += by
			_lift(skeleton, pelvis, by)
		_legs_known = true

	func _lift(skeleton: Skeleton3D, pelvis: int, by: float) -> void:
		if by <= 0.0:
			return
		var hips := skeleton.get_bone_global_pose(pelvis)
		hips.origin.y += by
		skeleton.set_bone_global_pose(pelvis, hips)

	## One leg from its hip to where its foot should be. Returns how high the knee is.
	func _true_leg(skeleton: Skeleton3D, which: int, foot: Transform3D, delta: float) -> float:
		var leg := legs[which]
		var pelvis := skeleton.get_bone_parent(leg[0])
		var thigh := skeleton.get_bone_global_pose(leg[0])
		var shin := skeleton.get_bone_global_pose(leg[1])
		var to_knee := skeleton.get_bone_pose_position(leg[1])
		var to_foot := skeleton.get_bone_pose_position(leg[2])
		var a := to_knee.length()
		var b := to_foot.length()
		var line := foot.origin - thigh.origin
		# No straighter than straight, and no further folded than a knee goes.
		var reach := clampf(line.length(), BseLimb.nearest(a, b, MOST_FOLD), (a + b) * 0.999)
		line = line.normalized()
		var turned := skeleton.get_bone_global_pose(pelvis).basis.orthonormalized() * skeleton.get_bone_global_rest(pelvis).basis.orthonormalized().inverse()
		var across := turned * Vector3.RIGHT
		var down := turned * Vector3.DOWN
		var front := turned * Vector3.BACK
		var swing := atan2(line.dot(front), line.dot(down))
		if is_down:
			# A leg swings past under him, not round by the side, where its knee would have to turn right over.
			if _legs_known:
				swing = _hip_swing[which] + clampf(angle_difference(_hip_swing[which], swing), -HIP_PACE * delta, HIP_PACE * delta)
			var wide := clampf(line.dot(across), -MOST_SPLIT, MOST_SPLIT)
			line = across * wide + (down * cos(swing) + front * sin(swing)) * sqrt(1.0 - wide * wide)
		_hip_swing[which] = swing
		var ahead := line.cross(across).normalized()
		var outside := signf(skeleton.get_bone_global_rest(leg[0]).origin.x) * across.slide(line).normalized()
		var bent := (shin.origin - thigh.origin).slide(line)
		var out := clampf(atan2(bent.dot(outside), bent.dot(ahead)), -KNEE_IN, KNEE_OUT) if bent.length_squared() > 0.0004 else 0.0
		if _legs_known:
			out = move_toward(_knees_out[which], out, KNEE_PACE * delta)
		var along := (a * a - b * b + reach * reach) / (2.0 * reach)
		if is_down:
			# A leg that is out to the side already can't have its knee out much as well.
			var aslant := sqrt(maxf(1.0 - along * along / (a * a), 0.0)) * outside.dot(signf(skeleton.get_bone_global_rest(leg[0]).origin.x) * across)
			var spread_by := signf(skeleton.get_bone_global_rest(leg[0]).origin.x) * line.dot(across) * along / a
			if aslant > 0.05:
				out = minf(out, asin(clampf((MOST_SPLIT - spread_by) / aslant, 0.0, 1.0)))
		_knees_out[which] = out
		var way := ahead * cos(out) + outside * sin(out)
		var knee := BseLimb.joint(thigh.origin, line, reach, a, b, way)
		var ankle := thigh.origin + line * reach
		var hinge := way.cross(line)
		thigh.basis = BseLimb.turned((knee - thigh.origin) / a, hinge, to_knee / a, skeleton.get_bone_rest(leg[1]).basis.x.normalized())
		shin.basis = BseLimb.turned((ankle - knee) / b, hinge, to_foot / b, Vector3.RIGHT)
		shin.origin = knee
		var rest := shin.basis * skeleton.get_bone_rest(leg[2]).basis.orthonormalized()
		var turns := (rest.inverse() * foot.basis.orthonormalized()).get_rotation_quaternion()
		var angle := turns.get_angle()
		angle = minf(angle, TAU - angle)
		if angle > MOST_ANKLE:
			foot.basis = rest * Basis(Quaternion.IDENTITY.slerp(turns, MOST_ANKLE / angle))
		foot.origin = ankle
		skeleton.set_bone_global_pose(leg[0], thigh)
		skeleton.set_bone_global_pose(leg[1], shin)
		skeleton.set_bone_global_pose(leg[2], foot)
		return knee.y

	## Turns a bent arm about the line from its top to its end so that its elbow is not in the ice. It goes on from
	## where it was drawn last, no faster than a joint can swing, and round over the top, never through the ice.
	func _swing_up(skeleton: Skeleton3D, limb: PackedInt32Array, which: int, delta: float) -> void:
		var top := skeleton.get_bone_global_pose(limb[0]).origin
		var joint := skeleton.get_bone_global_pose(limb[1]).origin
		var line := (skeleton.get_bone_global_pose(limb[2]).origin - top).normalized()
		var out := (joint - top).slide(line)
		var up := Vector3.UP.slide(line)
		if out.length_squared() < 0.0001 or up.length_squared() < 0.0001:
			return
		# How far round from straight up it is, and how far it may be.
		var now := up.signed_angle_to(out, line)
		var may := acos(clampf((JOINT_LIES - joint.y + out.y) / (out.length() * up.length()), -1.0, 1.0))
		var was := _bends[which].slide(line)
		var drawn := up.signed_angle_to(was, line) if was.length_squared() > 0.01 else now
		# The way it points by itself, and as near to that as the ice leaves it. His arm comes first: where the ice leaves no such
		# way at all it is the elbow's own limit that holds.
		var easy := _elbow_easy(skeleton, limb).slide(line)
		var wants := now
		if easy.length_squared() > 0.04:
			var best := up.signed_angle_to(easy, line)
			wants = wrapf(best + clampf(angle_difference(best, now), -ELBOW_TURNS, ELBOW_TURNS), -PI, PI)
			if absf(wants) > may:
				wants = clampf(best, -maxf(may, absf(best) - ELBOW_TURNS), maxf(may, absf(best) - ELBOW_TURNS))
		elif absf(now) > may:
			wants = may * (1.0 if drawn >= 0.0 else -1.0)
		# Deep in the ice it comes up faster.
		drawn = move_toward(drawn, wants, KNEE_PACE * delta * (1.0 + 1.5 * smoothstep(0.4, 0.8, absf(drawn) - may)))
		_bends[which] = up.rotated(line, drawn).normalized()
		if absf(drawn - now) > 0.001:
			BseLimb.turn_joint(skeleton, limb, drawn - now)
