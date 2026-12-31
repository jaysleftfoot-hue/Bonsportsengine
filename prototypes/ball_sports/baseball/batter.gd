class_name Batter
extends RefCounted
## Somebody who bats right: how he stands, how he swings, and what he has learnt about his own swing by practising it.

const STEP := 1.0 / 60
const AHEAD := 0.22

var man: Man
var bat := Bat.new()
var swings := -1.0
## How far the hands go from where they go in a swing at the middle of the zone.
var shift := Vector3.ZERO
## From practice: the time from the start of the swing to the ball, where the best part of the bat is then, and how fast.
var takes := 0.15
var meets := Vector3(0.4, 0.8, 0.1)
var fast := 30.0
var most := 40.0
var done := false
var swung := false


func _init(who: Man) -> void:
	man = who
	bat.man = man
	bat.wrists = 180.0 + man.rating("Power") * 1.2
	most = 78.0 + man.rating("Power") * 0.16


## Beside the plate, left shoulder to the pitcher.
func ready_up() -> void:
	man.pose = "ready"
	man.lean = 0.50
	man.low = 0.90
	man.stand_at(Vector3(-0.15, 0, -1.02), 0.0)
	man.face = -0.35
	stance()
	bat.place(man.hand_to[0], Vector3(-0.45, 0.80, -0.25).normalized())


func stance() -> void:
	man.face = -0.35
	var hands := man.chest() + Vector3(-0.17, 0.06, 0.33)
	bat.way = Vector3(-0.45, 0.80, -0.25).normalized()
	bat.turn = Vector3.ZERO
	_hands(hands, bat.dir())


func _hands(knob: Vector3, dir: Vector3) -> void:
	# Fingers go along with the turning handle: without that they would hold it back.
	var spins := bat.dir().cross(bat.v[1] - bat.v[0]) / (Bat.REACH + Bat.PAST)
	if spins.length() > 0.5:
		dir = dir.rotated(spins.normalized(), spins.length() * STEP * 0.8)
	var middle := knob + bat.dir() * Bat.GRIP
	bat.hands_go = (middle - bat.hands_at) / STEP if bat.hands_at.is_finite() else Vector3.ZERO
	if bat.hands_go.length() > 14.0:
		bat.hands_go = Vector3.ZERO
	bat.hands_at = bat.hands_at if bat.hands_at.is_finite() else middle
	man.grips = true
	for k in 2:
		if k == 1 and not bat.both:
			man.hand_to[k] = man.chest() + man.facing * Vector3(-0.15, -0.25, 0.30)
			continue
		man.hand_to[k] = knob + dir * Bat.GRIPS[k]


func swing(late := 0.0) -> void:
	swings = late
	swung = true


## Where he can hit it, as height and distance from the middle of the plate, and what he does with his hands for each.
const HIGH: Array[float] = [0.45, 0.68, 0.90, 1.12]
const WIDE: Array[float] = [-0.26, 0.0, 0.26]
var _knows: Array = []
## What it does to the swing when he starts between two ticks: the bat gets this far from where it does on a whole one, by quarters
## of a tick.
var _between: Array[Vector3] = []
## He starts this much after a tick, from 0 to just under one tick.
var part := 0.0


## Tries his swing before the game at every part of the zone, and corrects himself until the bat gets there.
func learn() -> void:
	_knows.clear()
	var from := Vector3.ZERO
	for y in HIGH:
		for z in WIDE:
			var with := from
			var best := {}
			var off := INF
			for round in 5:
				var made := practise(man, with)
				var miss: Vector3 = Vector3(0, y, z) - made["at"]
				miss.x = 0.0
				if miss.length() < off:
					off = miss.length()
					best = {"shift": with, "time": made["time"], "at": made["at"], "fast": made["fast"], "off": off}
				if off < 0.012:
					break
				with += miss * 1.25
				with.y = clampf(with.y, -0.5, 0.6)
				with.z = clampf(with.z, -0.5, 0.5)
			_knows.append(best)
	_between.clear()
	for quarter in 5:
		var sum := Vector3.ZERO
		for cell: int in [4, 7]:
			sum += (practise(man, _knows[cell]["shift"], quarter * STEP / 4.0)["at"] - _knows[cell]["at"]) * 0.5
		_between.append(sum)
	var middle: Dictionary = _knows[4]
	takes = middle["time"]
	meets = middle["at"]
	fast = middle["fast"]


## For a ball at this place: what he does, how long it takes, and how far in front he meets it.
func aim_at(place: Vector3) -> void:
	var quarter := clampf(part / STEP * 4.0, 0.0, 3.999)
	var drift := _between[int(quarter)].lerp(_between[int(quarter) + 1], quarter - int(quarter)) if not _between.is_empty() else Vector3.ZERO
	# Where practice didn't get him all the way he knows by how much, and goes that much further.
	var ask := place - drift
	for round in 6:
		_look_up(ask)
		ask += (place - drift - meets) * Vector3(0, 0.7, 0.7)
	meets += drift


func _look_up(place: Vector3) -> void:
	var i := clampf((place.y - HIGH[0]) / (HIGH[1] - HIGH[0]), 0.0, HIGH.size() - 1.001)
	var k := clampf((place.z - WIDE[0]) / (WIDE[1] - WIDE[0]), 0.0, WIDE.size() - 1.001)
	var low := int(i) * WIDE.size() + int(k)
	var all := {}
	for key: String in ["shift", "time", "at"]:
		var one: Variant = lerp(_knows[low][key], _knows[low + 1][key], k - int(k))
		var two: Variant = lerp(_knows[low + WIDE.size()][key], _knows[low + WIDE.size() + 1][key], k - int(k))
		all[key] = lerp(one, two, i - int(i))
	shift = all["shift"]
	takes = all["time"]
	meets = all["at"]


## Once a tick, before the bodies move.
func think() -> void:
	if not swung:
		stance()
		return
	swings += STEP
	bat.swinging = swings < 0.4
	bat.both = swings < takes + 0.035
	var t := maxf(swings, 0.0)
	# Hips and shoulders first, then the hands, then the bat.
	man.whips = 15.0
	man.face = 1.05
	man.want = Vector3(0.5, 0, 0) if t < 0.12 else Vector3.ZERO
	var goes := smoothstep(-0.02, 0.15, t)
	var from := Vector3(-0.17, 0.02, 0.33)
	var through := Vector3(0.10, -0.60, 0.26)
	var after := Vector3(0.12, 0.05, 0.05)
	var knob := from.lerp(through, goes) if t < 0.17 else through.lerp(after, smoothstep(0.17, 0.40, t))
	_hands(man.chest() + knob + shift * goes, bat.dir())
	# The plane of the swing: the barrel under the hands and a little upwards through the ball.
	var level := Vector3(0, -0.36, 0.93).normalized()
	var climbs := Vector3(cos(0.55), sin(0.55), 0)
	var axis := level.cross(climbs).normalized()
	var dir := bat.dir()
	var off := axis * dir.dot(axis)
	if t < 0.045:
		bat.way = Vector3(-0.85, 0.30, -0.2).normalized()
		bat.turn = Vector3.ZERO
	elif t < 0.30:
		bat.way = (dir - off).normalized()
		bat.turn = axis * most * smoothstep(0.03, 0.12, t)
	else:
		bat.way = Vector3(-0.55, 0.35, -0.55).normalized()
		bat.turn = axis * 4.0
	if t > 0.75:
		man.whips = 0.0
		done = true


## Swings on his own until he knows where and when the bat gets there.
static func practise(who: Man, with := Vector3.ZERO, after := 0.0) -> Dictionary:
	var crowd := Crowd.new()
	var one := Batter.new(crowd.add(Man.new(who.place, who.size * 1.93 / 0.0254, who.pounds(), who.ratings)))
	one.ready_up()
	one.bat.men = crowd.men
	crowd.things.append(one.bat)
	# Long enough to stand as he does in the game.
	for i in 80:
		one.think()
		crowd.tick(STEP)
	one.shift = with
	one.swing(-after)
	var made := {"time": 0.15, "at": Vector3.ZERO, "fast": 0.0, "top": 0.0}
	var before := one.bat.dir()
	for i in 24:
		var was := one.bat.spot(Bat.SWEET)
		one.think()
		crowd.tick(STEP)
		var now := one.bat.dir()
		made["top"] = maxf(made["top"], one.bat.spot_speed(Bat.SWEET).length())
		# A little past square to the pitch, so that the ball goes to the middle or to his own side.
		if before.x < AHEAD and now.x >= AHEAD and i > 3 and made["fast"] == 0.0:
			var share := (AHEAD - before.x) / (now.x - before.x)
			made["time"] = (i + share) * STEP - after
			made["at"] = was.lerp(one.bat.spot(Bat.SWEET), share)
			made["fast"] = one.bat.spot_speed(Bat.SWEET).length()
			made["climbs"] = rad_to_deg(asin(one.bat.spot_speed(Bat.SWEET).normalized().y))
			made["dir"] = now
		before = now
	made["fell"] = one.man.limp
	made["torn"] = one.bat.pull
	return made
