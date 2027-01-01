class_name GridKick
extends GridPlay
## A punt, a field goal or an extra point, played live like every other snap: the long snap, the hold, the recorded movement of a real
## kicker on this man's body, and a ball that flies by its own weight, spin and drag. Nobody says beforehand whether it goes in. How
## straight a man kicks comes from the chance the odds give him from there, and the posts are as solid as everything else.

const YARD := 0.9144
static var SWING := BseClip.from_file("res://watch/gridiron/clips/kick.json")
static var BOOT := BseClip.from_file("res://watch/gridiron/clips/punt.json")
## Somebody who waits on his right knee, the left foot in front, and gets up again.
static var KNEEL := Kneel.new(BseClip.from_file("res://watch/gridiron/clips/kneel.json"))
## Where the ball is put down and where the punter stands, in yards behind the line.
const SPOT := 7.0
const DEEP_BACK := 14.0
## How much faster than the recorded men, who only kicked about, a kicker goes through it.
const QUICKER := 1.22
## He comes at it from the side, in radians.
const SLANT := 0.24
## How far behind the middle of the ball his ankle is when he hits it,
const BEHIND := 0.19
## The ball leaves a punter's hands so many seconds before his foot meets it.
const LETS_FALL := 0.34
const SNAPS_AT := {"goal": 15.5, "punt": 17.5}
## Crossbar and uprights, in metres.
const BAR := 3.048
const WIDE := 2.82
const TALL := 13.7
## Turns a second, end over end.
const TUMBLES := 4.2
## The net behind the posts: how far behind them, how far to each side and how high it goes.
const NET := Vector3(4.0, 15.5, 7.5)
## A holder on one knee: how low his hips are, how far he bends down over the ball from how he was recorded, where the ball lies from his
## hips (ahead of him, and to his left), and how far he looks up the field from square to the kicker.
const KNEELS := 0.44
const BOWS_OVER := 0.62
const BALL_FROM := Vector2(0.61, 0.11)
const OPENS_UP := 0.22
## The part of the recording in which he only waits, and when he is up again.
const RESTS_AT := Vector2(0.35, 0.75)
const IS_UP := 2.35
## Where he takes the snap, from the spot: in front of his chest and clear of the knee that is up.
const TAKES_IT := Vector3(0.17, 0.66, 0.17)
const HOLDER := 6
const KICKER := 7
const RETURNER := 21

const PLACES := {
	"goal": ["LT", "LG", "C", "RG", "RT", "TE", "QB", "HB", "TE", "TE", "TE", "LE", "DT", "DT", "RE", "MLB", "LOLB", "ROLB", "CB", "SS", "CB", "FS"],
	"punt": ["LT", "LG", "C", "RG", "RT", "TE", "QB", "HB", "WR", "TE", "WR", "LE", "DT", "DT", "RE", "MLB", "LOLB", "ROLB", "CB", "SS", "CB", "FS"]}
## Yards ahead of the ball and to the right of the offense.
const LINES := {
	"goal": [[[-1.16, -2.3], [-0.96, -1.15], [-0.65, 0.0], [-0.96, 1.15], [-1.16, 2.3], [-1.3, 3.45], [-SPOT, 0.0], [-9.4, -1.5], [-1.3, -3.45], [-2.3, -4.5], [-2.3, 4.5]],
		[[1.25, 3.9], [1.15, 0.6], [1.15, -0.6], [1.25, -3.9], [4.2, 0.3], [1.25, 2.1], [1.25, -2.1], [1.4, 5.5], [5.0, 3.4], [1.4, -5.5], [6.5, -3.0]]],
	"punt": [[[-1.2, -2.7], [-1.0, -1.35], [-0.65, 0.0], [-1.0, 1.35], [-1.2, 2.7], [-1.7, 4.2], [-DEEP_BACK, 0.0], [-5.5, 1.3], [-0.9, -19.5], [-1.7, -4.2], [-0.9, 19.5]],
		[[1.25, 3.7], [1.15, 0.7], [1.15, -0.7], [1.25, -3.7], [4.6, 0.2], [1.3, 5.6], [1.3, -5.6], [1.6, 19.3], [8.0, -2.0], [1.6, -19.3], [43.0, 0.0]]]}

## "goal" or "punt".
var kicks := "goal"
## Since when he has it in his hands, when he set off, and when his foot hit it.
var got_it := -1.0
var sets_off := -1.0
var kicked := -1.0
## On the ground under the holder's finger, or falling towards the punter's foot.
var placed := -1.0
var dropped := -1.0
var good := false
var fair := false
var touchback := false
var blocked := false
var hit_post := false
## How far from the ball his foot was when he kicked it, in metres.
var missed_by := 0.0
var _at_posts := 0.0
var _hits := Vector3.ZERO
## What he found out when he tried it alone: where his hips go from where he sets off, step by step, when his foot is best for the
## ball, and where his ankle is then.
var _track := PackedVector3Array()
var _best_at := 0.0
var _foot_at := Vector3.ZERO
var _foot_goes := Vector3.ZERO
var _begins := Vector3.ZERO
var _from := 0.0
var _way_to := PI / 2.0
var _thrown_back := false
var _tumbling := Vector3.ZERO
var _launch := Vector3.ZERO
var _lands := Vector3.ZERO
var _comes_down := 0.0
var _nets := false
var _past := false
var _decided := false
var _waves := -1.0


## Who comes on for a kick: [the kicking team's eleven, the others'], by the numbers of the bodies.
static func units(ours: Dictionary, theirs: Dictionary, what: String, foot: Man) -> Array[Man]:
	var men: Array[Man] = []
	for place: String in ["LT", "LG", "C", "RG", "RT"]:
		men.append(_some(ours, [place, "C", "RG", "LG", "RT", "LT"], 1, men)[0])
	men.append(_some(ours, ["TE", "FB", "MLB"], 1, men)[0])
	var holds: Man = foot
	if what == "goal":
		holds = _some(ours, ["P", "QB", "WR"], 1, [foot])[0]
	men.append(holds)
	if what == "goal":
		men.append(foot)
		for k in 3:
			men.append(_some(ours, ["TE", "FB", "LOLB", "ROLB", "MLB"], 1, men)[0])
	else:
		men.append(_some(ours, ["SS", "FS", "FB"], 1, men)[0])
		men.append(_some(ours, ["CB", "WR"], 1, men + [ours["CB"][0]])[0])
		men.append(_some(ours, ["TE", "FB", "LOLB", "ROLB", "MLB"], 1, men)[0])
		men.append(_some(ours, ["WR", "CB"], 1, men + ours["WR"].slice(0, 2))[0])
	for place: String in PLACES[what].slice(11, 21):
		men.append(_some(theirs, [place] + {"LE": ["RE", "DT"], "RE": ["LE", "DT"], "DT": ["LE", "RE"], "MLB": ["LOLB", "ROLB"], "LOLB": ["ROLB", "MLB"], "ROLB": ["LOLB", "MLB"], "CB": ["FS", "SS"], "SS": ["FS", "CB"], "FS": ["SS", "CB"]}[place], 1, men)[0])
	# The fastest of those who can be spared brings punts back.
	var best: Man
	for man: Man in theirs["WR"].slice(1) + theirs["CB"].slice(2) + theirs["HB"].slice(1) + theirs["FS"]:
		if not man in men and (best == null or float(man.ratings.get("Speed", 60)) > float(best.ratings.get("Speed", 60))):
			best = man
	men.append(best if best else _some(theirs, ["WR"], 1, men)[0])
	return men


## The call for a kick. `chance` is how often it goes in from there.
static func order(now: Dictionary, game: GridGame, chance := 1.0) -> Dictionary:
	var foot: Man = now["foot"]
	var what: String = "punt" if now["what"] == "punt" else "goal"
	return {"people": units(game.men[now["side"]], game.men[1 - int(now["side"])], what, foot), "kind": "pass", "formation": "doubles", "strong": 1.0, "kicks": what, "chance": chance,
		"power": float(foot.ratings.get("Kick power", 78)), "aim": float(foot.ratings.get("Kick accuracy", 75)), "foot": foot}


func _place_of(i: int) -> String:
	return PLACES[kicks][i]


func _init(seed_used: int, call: Dictionary, spot_now: int) -> void:
	kicks = call["kicks"]
	_all = OF_ALL + ([&"kicked", &"placed", &"dropped", &"got_it", &"good", &"fair"] as Array[StringName])
	super(seed_used, call, spot_now)
	var right := PI / 2.0
	if kicks == "goal":
		_hits = Vector3(-SPOT * YARD, 0, 0)
		var holder := _man(HOLDER)
		# On the right of the ball for a right foot, one knee down, looking at the ball and up the field.
		var looks := Basis(Vector3.UP, PI - OPENS_UP)
		var knee_at := _hits - (looks.z * BALL_FROM.x + looks.x * BALL_FROM.y) * holder.size
		_kneels(holder, 0.0)
		# Where his left foot stands, as it does in the recording: behind the ball, on the kicker's side.
		holder.plant[0] = knee_at + looks * (Vector3(0.10, 0, 0.17) * holder.size) + Vector3(0, 0.09, 0)
		holder.stand_at(knee_at, PI - OPENS_UP)
		var kicker := _man(KICKER)
		_way_to = right - SLANT
		_practise(KICKER, SWING)
		_begins = _flat(_hits - Vector3(BEHIND, 0, 0) - _foot_at)
		_stands_by(kicker)
		kicker.stand_at(_begins, _way_to)
		for row: Array in [[22, Vector3(-10.2, 0, 6.0), 0.9], [23, Vector3(-1.0, 0, -9.0), right], [26, Vector3(_posts() + 1.1, 0, 2.55), -right], [24, Vector3(_posts() + 1.1, 0, -2.55), -right]]:
			_man(row[0]).stand_at(row[1], row[2])
	else:
		var back_there := _man(RETURNER)
		back_there.pose = "ready"
		back_there.lean = 0.16
		back_there.low = 0.95
		var deep := minf(43.5 + (float(call["power"]) - 80.0) * 0.2, ahead - 9.0)
		back_there.stand_at(Vector3(deep * YARD, 0, dice.of("kick").randf_range(-2.0, 2.0)), -right)
		var box := _man(HOLDER)
		_practise(HOLDER, BOOT)
		_stands_by(box)
		box.stand_at(Vector3(-DEEP_BACK * YARD, 0, 0), right)
		_man(26).stand_at(Vector3(minf(deep + 9.0, ahead + 6.0) * YARD, 0, 5.5), -right)
	for man in crowd.men:
		_stood[man.id] = man.middle
	_from = time


var _waits := -1.0
## How far he is bent over the ball now, and where he is in getting up.
var _bow := 0.0
var _rises := -1.0


func _man(i: int) -> GridBody:
	return crowd.men[i]


## The line of both posts, in metres ahead of the ball.
func _posts() -> float:
	return (ahead + 10.0) * YARD


func line_of_posts() -> float:
	return _posts()


func _line_up() -> Array:
	formation = "doubles"
	front = "even"
	strong = 1.0
	var made := [[], []]
	for i in 22:
		var at: Array = LINES[kicks][int(i >= 11)][i % 11]
		made[int(i >= 11)].append([PLACES[kicks][i], at[0], at[1]])
	return made


func _assign() -> void:
	super()
	for i in [8, 9, 10]:
		_job.erase(i)
	var taken: Array = _job.values()
	for i: int in [8, 9, 10]:
		if _man(i).place != "TE":
			continue
		var best: GridBody
		for other in crowd.men:
			if other.team == 1 and not other in taken and other.id != RETURNER and absf(other.middle.z) < 7.0 and (best == null or other.middle.distance_to(_man(i).middle) < best.middle.distance_to(_man(i).middle)):
				best = other
		if best:
			_job[i] = best
			taken.append(best)


# --- Where his feet take him ---

## Before the play he goes through it once on an empty field, as every kicker does to mark off his steps.
func _practise(i: int, clip: BseClip) -> void:
	var like: Array = _call["men"][0][i]
	var alone := GridCrowd.new()
	var man := GridBody.new(_man(i).place, like[0], like[1], like[2])
	alone.add(man)
	_stands_by(man)
	man.stand_at(Vector3.ZERO, _way_to if clip == SWING else PI / 2.0)
	sets_off = -1.0
	for k in 24:
		if clip == BOOT:
			man.want = Vector3(0.6, 0, 0) if k > 15 else Vector3.ZERO
		alone.tick(STEP)
	var before := time
	time = 0.0
	sets_off = 0.0
	var from := _flat(man.hips())
	var most := 0.0
	while swing() < clip.ends():
		_goes_through(man, clip)
		alone.tick(STEP)
		time += STEP
		_track.append(_flat(man.hips()) - from)
		var t := swing()
		var fast := man.v[14].dot(Vector3(1.0, 0.0 if clip == SWING else 0.5, 0))
		if t > -0.14 and t < 0.08 and fast > most and (man.x[14].y < 0.21 if clip == SWING else man.x[14].y > 0.26 and man.x[14].y < 0.62):
			most = fast
			_best_at = t
			_foot_at = man.x[14] - from
			_foot_goes = man.v[14]
	time = before
	sets_off = -1.0


func _stands_by(man: GridBody) -> void:
	if kicks == "goal":
		man.pose = "split"
		man.front = 0
		man.splits = Vector2(0.06, 0.12)
		man.wider = 0.02
		man.lean = 0.24
		man.low = 0.97
		man.arms_wait = 0
	else:
		man.pose = "gun"
		man.lean = 0.22
		man.low = 0.94


## Where he is in the recorded movement; 0 is when his foot meets the ball.
func swing() -> float:
	return -9.0 if sets_off < 0.0 else (SWING if kicks == "goal" else BOOT).starts + (time - sets_off) * QUICKER


## Real footwork, steered so that he gets to where the ball is.
func _goes_through(man: GridBody, clip: BseClip, arms := true) -> void:
	var t := swing()
	if t > clip.ends() - 0.02:
		man.clip_ends()
		man.pose = "ready"
		man.lean = 0.10
		man.low = 0.97
		man.want = _flat(man.speed) * 0.8
		_watches(man)
		return
	man.pose = "ready"
	man.lean = 0.12
	man.low = 1.0
	man.plays(clip, t, _way_to, smoothstep(0.0, 0.12, t - clip.starts) * smoothstep(0.0, 0.15, clip.ends() - t), true)
	man.want *= QUICKER
	var k := roundi((time - sets_off) / STEP)
	if _begins != Vector3.ZERO and k < _track.size() and t < _best_at:
		man.want += (_begins + _track[k] - _flat(man.hips())) * 4.0
	if arms:
		man.clip_arm(0, man.clip_share)
		man.clip_arm(1, man.clip_share)
		if clip == SWING and kicked >= 0.0:
			# His right arm goes over the holder, not into him.
			man.hand_to[1] += Vector3(0, 0.20, -0.06) * smoothstep(0.05, 0.20, time - kicked) * smoothstep(0.60, 0.40, time - kicked)


# --- The ball ---

func _think() -> void:
	if snapped and not _in_snap and not _thrown_back:
		# A long snap goes back much harder than one to a quarterback.
		_thrown_back = true
		var to := _man(HOLDER).chest() + Vector3(0.38, -0.10, 0)
		if kicks == "goal":
			to = _hits + TAKES_IT
		_snap_goal = to
		var how := GridBall.aim(SNAP_FROM, to, SNAPS_AT[kicks])
		ball.throw_it(SNAP_FROM, how["with"], 420)
	super()


func _ball_step(h: float) -> void:
	if kicked < 0.0:
		if placed >= 0.0:
			_rests()
		elif dropped >= 0.0:
			_falls(h)
		else:
			super(h)
		return
	if ball.holder:
		super(h)
		return
	if _nets and ball.at.y > 30.0:
		return
	var parts := maxi(ceili(ball.speed.length() * h / 0.04), 1)
	for i in parts:
		ball.fly(h / parts)
		if _tumbling != Vector3.ZERO:
			# What the shared ball takes off a wobble would stop it from turning over.
			ball.turning = _tumbling
		if _closes:
			if _closed():
				_caught_it()
				return
			continue
		if kicks == "goal":
			_meets_posts()
			if _in_net():
				return
		var bounced := ball.bounces
		ball.ground()
		if ball.touched_ground:
			_tumbling = Vector3.ZERO
		if ball.bounces > bounced and kicks == "punt":
			_note("it bounces at %.0f" % (ball.at.x / YARD))
		if ball.at.y > 2.6:
			continue
		for man in crowd.men:
			if man.id == HOLDER or man.id == KICKER and kicks == "goal":
				continue
			if kicks == "punt" and _catch(man):
				return
			var before := ball.speed
			ball.meet(man, h)
			if not before.is_equal_approx(ball.speed):
				_tumbling = Vector3.ZERO
				if man.middle.x < 4.0 and time < kicked + 0.6:
					blocked = true


## Upright under one finger.
func _rests() -> void:
	var share := smoothstep(0.0, 0.10, time - placed)
	var stands := Basis(Quaternion(ball.turn.y, (Vector3.UP + Vector3(-0.06, 0, 0.08)).normalized())) * ball.turn
	# He turns the laces away from the foot, towards the posts.
	var spun := Basis(stands.y, (-stands.x).signed_angle_to(Vector3.RIGHT.slide(stands.y), stands.y)) * stands
	ball.turn = Basis(ball.turn.get_rotation_quaternion().slerp(spun.get_rotation_quaternion(), share)).orthonormalized()
	var low := ball.edge(Vector3.DOWN)
	ball.at = ball.at.lerp(Vector3(_hits.x, -low.y, _hits.z), share)
	ball.speed = Vector3.ZERO
	ball.turning = Vector3.ZERO


## Out of a punter's hands, down to his foot, with its nose a little down and in.
func _falls(h: float) -> void:
	ball.at += ball.speed * h
	ball.speed.y -= BseAthlete.G * h
	var nose := Vector3(1.0, -0.25, -0.18).normalized()
	if nose.dot(ball.turn.y) < 0.0:
		nose = -nose
	ball.turn = (Basis(Quaternion.IDENTITY.slerp(Quaternion(ball.turn.y, nose), minf(9.0 * h, 1.0))) * ball.turn).orthonormalized()


## Is his foot at the ball, or nearer to it now than it will be a step later?
func _is_there(man: GridBody) -> bool:
	if swing() < _best_at - 0.10:
		return false
	var way := _foot_goes.normalized()
	return (ball.at - man.x[14]).dot(way) - BEHIND <= man.v[14].dot(way) * STEP * 0.5 or swing() > _best_at + 0.06


func _kick() -> void:
	var foot: BseAthlete = _man(KICKER if kicks == "goal" else HOLDER)
	kicked = time
	missed_by = (ball.at - foot.x[14] - _foot_goes.normalized() * BEHIND).length()
	placed = -1.0
	dropped = -1.0
	if kicks == "goal":
		_aim_goal()
	else:
		_aim_punt()
	ball.touched_ground = false
	ball.bounces = 0
	_note("he kicks it")


## How far to the side of the middle he kicks it: the better his chance from there, the less.
func _aim_goal() -> void:
	var luck := dice.of("kick")
	var chance: float = clampf(_call["chance"], 0.03, 0.995)
	var aside := luck.randfn(0.0, (WIDE - 0.10) / _within(chance))
	var up := luck.randf_range(0.68, 0.76)
	var far := _posts() - ball.at.x
	var fast: float = 23.6 + float(_call["power"]) * 0.050 + luck.randfn(0.0, 0.4)
	# Nobody tries one he can't reach. From far out it clears the bar by little.
	for round in 24:
		if _flies_to(ball.at, _toward(up, 0.0, fast), far).y > BAR + 0.9 + luck.randf() * 0.5:
			break
		fast += 0.5
	var turned := aside / far
	for round in 2:
		turned += (aside - _flies_to(ball.at, _toward(up, turned, fast), far).z) / far
	_launch = _toward(up, turned, fast)
	ball.speed = _launch
	_tumbling = _end_over_end(_launch)
	ball.turning = _tumbling


static func _toward(up: float, aside: float, fast: float) -> Vector3:
	return Vector3(cos(up) * cos(aside), sin(up), cos(up) * sin(aside)) * fast


static func _end_over_end(way: Vector3) -> Vector3:
	return _flat_of(way).normalized().cross(Vector3.UP) * (TUMBLES * TAU * GridBall.TUMBLE)


static func _flat_of(way: Vector3) -> Vector3:
	return Vector3(way.x, 0, way.z)


## Where it is when it has come so far.
func _flies_to(from: Vector3, with: Vector3, far: float) -> Vector3:
	var tried := GridBall.new()
	tried.at = from
	tried.speed = with
	tried.turn = ball.turn
	var turns := _end_over_end(with)
	tried.turning = turns
	var t := 0.0
	while tried.at.x - from.x < far and t < 6.0 and tried.at.y > -1.0:
		tried.fly(1.0 / 120)
		tried.turning = turns
		t += 1.0 / 120
	return tried.at


## How many spreads of a bell curve hold that share of it.
static func _within(share: float) -> float:
	var low := 0.0
	var high := 4.0
	for round in 20:
		var z := (low + high) * 0.5
		var x := z / sqrt(2.0)
		var t := 1.0 / (1.0 + 0.3275911 * x)
		var in_it := 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-x * x)
		if in_it < share: low = z
		else: high = z
	return (low + high) * 0.5


## As high as he can and as far as it should go, to one side of the field. Near the goal line he takes something off it.
func _aim_punt() -> void:
	var luck := dice.of("kick")
	var gross := luck.randfn(45.5 + (float(_call["power"]) - 80.0) * 0.28, 7.6 - float(_call["aim"]) * 0.03)
	var short_of := maxf(luck.randfn(9.0, 5.0 - float(_call["aim"]) * 0.02), -4.0)
	gross = clampf(gross, 24.0, maxf(ahead - short_of, 20.0)) if gross > ahead - short_of - 4.0 else maxf(gross, 24.0)
	var hangs := clampf(4.40 * pow(gross / 45.0, 0.35) + (float(_call["power"]) - 80.0) * 0.008 + luck.randfn(0.0, 0.22), 3.6, 5.1)
	var aside := luck.randfn(0.0, 7.5) + (signf(luck.randf() - 0.5) * 5.0)
	aside = clampf(aside, -23.0, 23.0)
	# A punter who knows the game goes for the coffin corner from there: over the sideline just before the goal line, and it is placed
	# where it went out. How close he gets and whether it does go out is up to his accuracy. Anybody slices one now and then.
	if _call.has("foot") and GridGame.goes_for_corner(_call["foot"], roundi(ahead), luck.randf()):
		gross = clampf(ahead - GridGame.corner(_call["foot"], luck) + 1.0, 24.0, ahead + 4.0)
		aside = signf(aside) * (FIELD + luck.randfn(2.0, 3.4 - float(_call["aim"]) * 0.024))
		hangs = clampf(hangs - 0.35, 3.4, 4.6)
		_note("he goes for the corner")
	elif luck.randf() < 0.05:
		aside = signf(aside) * luck.randf_range(23.0, 29.0)
	var goal := Vector3(gross * YARD, 1.3, aside)
	var way := goal - ball.at
	_launch = Vector3(way.x / hangs * 1.15, hangs * 4.9 * 1.08, way.z / hangs * 1.15)
	var tried := GridBall.new()
	for round in 9:
		tried.throw_it(ball.at, _launch, 560)
		var t := 0.0
		while (tried.speed.y > 0.0 or tried.at.y > goal.y) and t < 7.0:
			tried.fly(1.0 / 120)
			t += 1.0 / 120
		_comes_down = t
		_lands = tried.at
		var off := goal - tried.at
		_launch += Vector3(off.x / t, (hangs - t) * 5.2, off.z / t)
	ball.throw_it(ball.at, _launch, 560)
	_note("it will hang for %.1f seconds and come down at %.0f" % [_comes_down, _lands.x / YARD])


## Bar and uprights are round and don't give way.
func _meets_posts() -> void:
	var line := _posts()
	if absf(ball.at.x - line) > 0.35 or ball.at.y < BAR - 0.3:
		return
	for part: Array in [[Vector3(line, BAR, -WIDE), Vector3(line, BAR, WIDE), 0.075], [Vector3(line, BAR, -WIDE), Vector3(line, TALL, -WIDE), 0.05], [Vector3(line, BAR, WIDE), Vector3(line, TALL, WIDE), 0.05]]:
		var a: Vector3 = part[0]
		var b: Vector3 = part[1]
		var from := a.lerp(b, clampf((ball.at - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0))
		var way := ball.at - from
		var far := way.length()
		if far < 0.0001 or far > GridBall.LONG + 0.1:
			continue
		way /= far
		var rim := ball.edge(-way)
		var deep: float = part[2] - (far + rim.dot(way))
		if deep > 0.0:
			ball.turning = _tumbling if _tumbling != Vector3.ZERO else ball.turning
			ball.bump(ball.at + rim, way, deep, Vector3.ZERO, 0.0, 0.55, 0.3)
			_tumbling = Vector3.ZERO
			if not hit_post:
				hit_post = true
				_note("off the post")


## The net that is pulled up behind the posts for kicks, and the seats behind it.
func _in_net() -> bool:
	var line := _posts() + NET.x
	if not _nets and ball.at.x > line - 0.1 and ball.at.x < line + 1.0 and absf(ball.at.z) < NET.z and ball.at.y < NET.y and ball.speed.x > 0.0:
		_nets = true
		_tumbling = Vector3.ZERO
		ball.at.x = line - 0.1
		ball.speed = Vector3(-0.7, ball.speed.y * 0.25, ball.speed.z * 0.1)
		ball.turning *= 0.2
	var behind := ball.at.x - (_posts() + 11.0)
	if behind > 0.0 and ball.at.y < 1.6 + behind * 0.43:
		# Somebody in the seats has it.
		ball.speed = Vector3.ZERO
		ball.turning = Vector3.ZERO
		_tumbling = Vector3.ZERO
		return true
	return false


## Whoever stands under a punt looks it into his arms.
func _catch(man: GridBody) -> bool:
	if kicked < 0.0:
		return super(man)
	if man.id != RETURNER or ball.touched_ground or man.limp or _tried.has(man.id):
		return false
	var near := maxf(ball.at.distance_to(man.x[7]), ball.at.distance_to(man.x[8]))
	var one := minf(ball.at.distance_to(man.x[7]), ball.at.distance_to(man.x[8]))
	if near > 0.34 and not (one < 0.28 and near < 0.60 and ball.at.distance_to(man.chest().lerp(man.hips(), 0.3)) < 0.42) or (ball.at - man.x[2]).dot(man.facing.z) < -0.05:
		return false
	_tried[man.id] = true
	_closes = man
	_closes_at = time
	_closes_far = 9.0
	if _closed():
		_caught_it()
		return true
	return false


func _caught_it() -> void:
	if kicked < 0.0:
		return
	recovered = -1
	_lane = PI


func _is_loose() -> bool:
	return false


# --- What everybody does ---

func _offense(man: GridBody, qb: GridBody, _hb: GridBody) -> void:
	if kicks == "goal":
		if man.id == HOLDER:
			_hold(man)
		elif man.id == KICKER:
			_place_kick(man)
		elif kicked >= 0.0 and time > kicked + 0.15:
			_watches(man)
		else:
			_protect(man)
		return
	if man == qb:
		_punt(man)
	elif man.place == "WR":
		_cover(man)
	elif kicked >= 0.0 and time > kicked + 0.05 * (man.id % 4):
		_cover(man)
	else:
		_protect(man)


func _protect(man: GridBody) -> void:
	var other: GridBody = _job.get(man.id)
	if man.id == KICKER or other == null or other.middle.x < man.middle.x - 0.6:
		other = _nearest(man, 1)
	if other == null or other.middle.distance_to(man.middle) > (4.0 if man.id != KICKER else 3.2):
		man.pose = "block"
		man.lean = 0.30
		man.low = 0.82
		man.want = _flat(_stood[man.id] - man.middle) * 2.0
		man.face = PI / 2.0
	else:
		_block(man, other)
		if kicks == "goal":
			# Nobody gives ground: shoulder to shoulder there is nowhere to go round.
			man.want.z = lerpf(man.want.z, (_stood[man.id].z - man.middle.z) * 3.0, 0.6)
	if _in_snap and man.place == "C":
		man.hand_to[1] = ball.at + Vector3(0, 0.07, 0)


## On his knee as it was recorded, `over` the ball by that much more. What his hands do comes on top of it.
func _kneels(man: GridBody, over_by: float) -> void:
	var at := RESTS_AT.x + RESTS_AT.y * sin((time + 1.0) * 0.9)
	if kicked >= 0.0 and time > kicked + 0.60:
		# He gets up the way he did then, from where he is in it.
		if _rises < 0.0:
			_rises = at
		_rises += STEP * (1.5 if _rises < 1.5 else 1.1)
		at = _rises
	var is_up := smoothstep(1.6, IS_UP, at)
	KNEEL.over = over_by
	man.pose = "ready"
	man.lean = lerpf(0.45, 0.10, is_up)
	man.low = lerpf(KNEELS, 0.97, is_up)
	man.plays(KNEEL, at, PI - OPENS_UP, 1.0, true)
	if at < 1.6:
		man.want = Vector3.ZERO


func _hold(man: GridBody) -> void:
	if kicked >= 0.0:
		# Hands off and up; he looks after it and gets to his feet.
		# He stays down until the kicker has gone past him.
		_bow = move_toward(_bow, 0.0, 1.6 * STEP * float(time > kicked + 0.40))
		_kneels(man, _bow)
		# Both hands stay open in front of him for a moment. Then the left one goes to his knee, and he pushes himself up.
		var gone := smoothstep(0.45, 0.90, time - kicked)
		if at_rest():
			man.hand_to[0] = (_finger(man) + Vector3(0, 0.09, 0) * smoothstep(0.0, 0.15, time - kicked)).lerp(_on_knee(man), gone)
			man.hand_to[1] = _open_hand(man).lerp(man.chest() - man.facing.x * 0.24 + man.facing.z * 0.20 - Vector3(0, 0.26, 0), gone)
		else:
			man.hand_to = [Vector3.INF, Vector3.INF]
		_watches(man, 0.7)
		return
	_bow = move_toward(_bow, BOWS_OVER if got_it >= 0.0 else 0.0, 2.6 * STEP)
	_kneels(man, _bow)
	# One finger of his left hand on the tip, the hand above and behind it. The right one goes back to his knee.
	if placed >= 0.0:
		man.hand_to[0] = _finger(man)
		man.hand_to[1] = man.x[8].lerp(_open_hand(man), smoothstep(0.0, 0.20, time - placed))
		return
	if ball.holder == man:
		if got_it < 0.0:
			got_it = time
			sets_off = time - 0.05 + dice.of("step").randf() * 0.10
		var share := smoothstep(0.0, 0.26, time - got_it)
		var to := (_snap_goal + Vector3(0, -0.02, 0)).lerp(Vector3(_hits.x, GridBall.LONG + 0.03, _hits.z), share)
		for i in 2:
			man.hand_to[i] = to + ball.place_of(i) - ball.at
		if share > 0.7 and ball.at.distance_to(Vector3(_hits.x, GridBall.LONG, _hits.z)) < 0.13 or time > got_it + 0.42:
			placed = time
			ball.holder = null
			_note("the ball is down")
		return
	var side := man.facing.x * 0.10
	var to := _snap_goal if _snap_goal != Vector3.ZERO and _thrown_back else _hits + TAKES_IT
	if _thrown_back and ball.at.distance_to(man.chest()) < 1.6:
		to = ball.at + ball.speed * 0.03
	man.hand_to[0] = to + side
	man.hand_to[1] = to - side


## His right hand when the ball stands: open beside it, a hand's breadth from it, as if it could fall over.
func _open_hand(man: GridBody) -> Vector3:
	return Vector3(_hits.x, GridBall.LONG * 2.0 - 0.01, _hits.z) - _flat(man.facing.x).normalized() * 0.24 - _flat(man.facing.z).normalized() * 0.12


## A hand on the knee that is up.
func _on_knee(man: GridBody) -> Vector3:
	return man.x[11].lerp(man.x[9], 0.22) + Vector3(0, 0.115, 0)


## Is the holder still on his knee?
func at_rest() -> bool:
	return _rises < 1.6


## Where his left hand is while its finger is on the tip.
func _finger(man: GridBody) -> Vector3:
	return Vector3(_hits.x, GridBall.LONG * 2.0 + 0.045, _hits.z) - _flat(man.facing.z).normalized() * 0.07


func _place_kick(man: GridBody) -> void:
	if sets_off < 0.0:
		man.pose = "split"
		man.lean = 0.24
		man.low = 0.97
		man.want = Vector3.ZERO
		man.face = _way_to
		return
	_goes_through(man, SWING)
	if kicked < 0.0 and _is_there(man):
		if placed < 0.0:
			void_ = true
			over = time
			return
		_kick()


func _punt(man: GridBody) -> void:
	if ball.holder == man and got_it < 0.0:
		got_it = time
	if got_it < 0.0:
		man.pose = "gun"
		man.lean = 0.22
		man.low = 0.94
		man.want = Vector3(0, 0, clampf(ball.at.z + ball.speed.z * 0.2 - man.middle.z, -1.0, 1.0)) if _thrown_back else Vector3.ZERO
		man.face = PI / 2.0
		if _thrown_back:
			var near := ball.at.distance_to(man.chest())
			var to := _snap_goal if near > 2.5 else ball.at + ball.speed * 0.03
			man.hand_to[0] = _in_front(man, to + man.facing.x * 0.10)
			man.hand_to[1] = _in_front(man, to - man.facing.x * 0.10)
		return
	if sets_off < 0.0:
		man.pose = "gun"
		man.want = Vector3(0.6, 0, 0)
		_offers_it(man, 0.0)
		if _waits < 0.0:
			_waits = dice.of("step").randf_range(0.10, 0.26)
		if time > got_it + _waits:
			sets_off = time
			_begins = _flat(man.hips())
		return
	_goes_through(man, BOOT, dropped >= 0.0 or kicked >= 0.0)
	if kicked >= 0.0:
		return
	var left := (_best_at - swing()) / QUICKER
	if dropped < 0.0:
		_offers_it(man, clampf(1.0 - (left - LETS_FALL) / 0.35, 0.0, 1.0))
		if left <= LETS_FALL:
			_drop(man, maxf(left, 0.05))
	elif _is_there(man):
		_kick()


## Out in front of him in both hands, lower as he steps into it.
func _offers_it(man: GridBody, share: float) -> void:
	if ball.holder != man:
		return
	var to := man.chest() + man.ahead() * lerpf(0.34, 0.50, share) + Vector3(0, lerpf(-0.16, -0.26, share), 0) - man.facing.x * 0.10 * share + _flat(man.speed) * STEP
	for i in 2:
		man.hand_to[i] = to + ball.place_of(i) - ball.at


func _drop(man: GridBody, left: float) -> void:
	dropped = time
	ball.holder = null
	# Where his instep will be: he has done it often enough to know.
	_hits = _begins + _foot_at + _foot_goes.normalized() * BEHIND + Vector3(0, 0.03, 0)
	ball.speed = (_hits - ball.at) / left
	ball.speed.y = (_hits.y - ball.at.y + 0.5 * BseAthlete.G * left * left) / left
	ball.turning = Vector3.ZERO
	_note("he drops it")


func _watches(man: GridBody, turns := 1.0) -> void:
	if man.pose != "split":
		man.pose = "ready"
		man.lean = 0.08
		man.low = 0.98
	man.want = _flat(man.speed) * 0.8 if man.speed.length() > 0.6 else Vector3.ZERO
	var see := _flat(ball.at - man.middle)
	if see.length() > 1.0:
		man.face = lerp_angle(man.face, atan2(see.x, see.z), turns)


## Down the field in his own lane. Nobody touches the one who waits for it before he has it.
func _cover(man: GridBody) -> void:
	man.pose = "run"
	man.lean = 0.30
	man.low = 0.94
	var back_there := _man(RETURNER)
	var goal := back_there.middle
	if kicked >= 0.0:
		goal = _lands
	if ball.touched_ground:
		# It lies there for whoever gets to it: he stops it before it rolls on.
		var near := _nearer(man)
		if near < 2:
			_go(man, ball.at + ball.speed * 0.25, 99.0, ball.at)
			var far := _flat(ball.at - man.middle).length()
			man.low = lerpf(0.62, 0.94, smoothstep(0.5, 2.0, far))
			man.lean = lerpf(1.10, 0.30, smoothstep(0.5, 2.0, far))
			if far < 1.4:
				man.hand_to[0] = ball.at + man.facing.x * 0.12 + Vector3(0, 0.05, 0)
				man.hand_to[1] = ball.at - man.facing.x * 0.12 + Vector3(0, 0.05, 0)
			return
		_go(man, ball.at + Vector3(-3.0, 0, signf(man.middle.z - ball.at.z) * 3.0), 5.0, ball.at)
		return
	var gunner := man.place == "WR"
	var aside := (_stood[man.id].z * (0.10 if gunner else 0.55))
	var to := Vector3(goal.x - (2.6 if gunner else 7.0 + (man.id % 3) * 1.5), 0, goal.z + clampf(aside, -12.0, 12.0) + (signf(aside) * 1.2 if gunner else 0.0))
	_go(man, to, 99.0)
	# He slows down where he can still go either way.
	var left := _flat(to - man.middle).length()
	if left < 5.0:
		man.want = man.want.limit_length(1.0 + left * 1.4)
		man.low = 0.88
	if left < 1.5:
		man.face = atan2(goal.x - man.middle.x, goal.z - man.middle.z)
	_keeps_off(man)


## Nobody runs into the man who waits for the ball, not his own blockers either: that is a foul, or the ball is lost. He slows down in
## time for it and goes round him.
func _keeps_off(man: GridBody) -> void:
	if kicked < 0.0 or ball.holder != null or ball.touched_ground:
		return
	var gap := _flat(_man(RETURNER).middle - man.middle)
	var far := gap.length()
	if far > 16.0 or far < 0.01:
		return
	gap /= far
	var room := 2.6 if _waves >= 0.0 else 1.8
	var in_to := man.want.dot(gap)
	# He counts on braking softly, for he comes at full speed.
	var may := sqrt(4.0 * maxf(far - room, 0.0)) if far > room else -(room - far) * 5.0
	if in_to > may:
		man.want += gap * (may - in_to)
		_stops(man)


## Who has to get rid of a lot of speed sets a foot out in front of him and sits into it, just as he does for a turn.
func _stops(man: GridBody) -> void:
	if man.limp or man.flies >= 0.0 or not plants or not all_plant:
		return
	var goes := _flat(man.speed)
	if goes.length() < 1.2:
		return
	var much := smoothstep(0.6, 2.0, goes.length() - man.want.dot(goes.normalized()))
	if much > _turns(man, man.want):
		_firm(man, much)
		_plant(man, much)


## The returner has it: the nearest go for him and the others keep their lanes, each in front of him and one on either side, so that one
## cut doesn't beat them all. The kicker and one more stay deep.
const LANES := 3.2


func _runs_down(man: GridBody, has: GridBody, line: bool) -> void:
	if kicks != "punt" or man.team != 0 or has.team != 1 or not plants or not all_plant:
		super(man, has, line)
		return
	var before: Array[GridBody] = []
	for other in crowd.men:
		if other.team == 0 and not other.limp and other.middle.x < has.middle.x + 1.0:
			before.append(other)
	before.sort_custom(func(a: GridBody, b: GridBody) -> bool: return _flat(a.middle - has.middle).length() < _flat(b.middle - has.middle).length())
	var turn := before.find(man)
	if turn < 0 or turn < 2 or _flat(has.middle - man.middle).length() < 3.0:
		super(man, has, line)
		if turn < 0 and man.flies < 0.0:
			# Behind him only the way he is running helps.
			_go(man, has.middle + _flat(has.speed) * 0.8)
		return
	man.pose = "run"
	man.lean = 0.30
	man.low = 0.92
	var deep := turn >= before.size() - 2 and before.size() > 4
	# The lanes go out from the middle: one to the left, one to the right, the next ones wider.
	var rest: Array[GridBody] = before.slice(2, before.size() - 2 if before.size() > 4 else before.size())
	rest.sort_custom(func(a: GridBody, b: GridBody) -> bool: return a.middle.z < b.middle.z)
	var lane := 0.0 if deep else (rest.find(man) - (rest.size() - 1) * 0.5) * LANES
	var ahead_of := (15.0 if turn == before.size() - 1 else 9.0) if deep else 3.5 + absf(lane) * 0.25
	var to := Vector3(has.middle.x - ahead_of + minf(has.speed.x, 0.0) * 0.5, 0, has.middle.z + has.speed.z * 0.5 + lane)
	to.z = clampf(to.z, -FIELD + 1.5, FIELD - 1.5)
	_go(man, to, 99.0, has.middle)
	if _flat(to - man.middle).length() > 4.0:
		man.face = atan2(man.want.x, man.want.z)


func _nearer(man: GridBody) -> int:
	var many := 0
	for other in crowd.men:
		if other.team == man.team and other != man and not other.limp and other.middle.distance_to(ball.at) < man.middle.distance_to(ball.at):
			many += 1
	return many


func _defense(man: GridBody, _qb: GridBody, _hb: GridBody) -> void:
	if kicks == "punt" and man.id == RETURNER:
		_brings_back(man)
		return
	if kicked >= 0.0 and time > kicked + 0.25:
		if kicks == "goal":
			_watches(man)
		else:
			_sets_up(man)
		return
	if man.place in ["MLB", "SS", "FS"]:
		man.pose = "ready"
		man.lean = 0.30
		man.low = 0.90
		man.want = Vector3.ZERO
		man.face = -PI / 2.0
		return
	if man.place == "CB" and kicks == "punt":
		_rides(man, _man(10) if man.middle.z > 0.0 else _man(8))
		return
	# They want to get there, and the line is in the way.
	var to := Vector3(-SPOT * YARD + 1.0 if kicks == "goal" else -7.0, 0, _stood[man.id].z * 0.6)
	man.pose = "run"
	man.lean = 0.50
	man.low = 0.86
	_go(man, to, 5.0)
	var by := _nearest(man, 0)
	if by and _flat(by.middle - man.middle).length() < 1.3 and by.middle.x < man.middle.x + 0.2:
		man.pose = "block"
		man.work(by, Vector3(-1.0, 0, 0), 1.9)
		_hands_on(man, by)
		man.want = man.want.limit_length(2.0)
	if kicks == "goal" and sets_off >= 0.0 and swing() > -0.35:
		# Hands up where it has to come over.
		for i in 2:
			man.hand_to[i] = man.x[3 + i] + Vector3(-0.12, 0.66, 0) * man.size
		man.lean = 0.10
		man.low = 0.99


## Runs with a gunner and stays between him and the returner.
func _rides(man: GridBody, other: GridBody) -> void:
	man.pose = "run"
	man.lean = 0.30
	man.low = 0.92
	var way := _flat(_man(RETURNER).middle - other.middle).normalized()
	_go(man, other.middle + _flat(other.speed) * 0.30 + way * 1.1, 99.0)
	_keeps_off(man)
	var gap := _flat(other.middle - man.middle)
	if gap.length() < 1.25 and gap.dot(man.ahead()) > 0.1:
		_hands_on(man, other)


## Back to where it comes down, and a man each.
func _sets_up(man: GridBody) -> void:
	man.pose = "run"
	man.lean = 0.30
	man.low = 0.92
	if man.place == "CB":
		_rides(man, _man(10) if _stood[man.id].z > 0.0 else _man(8))
		return
	var mine: GridBody
	for other in crowd.men:
		if other.team == 0 and not other.limp and other.id != HOLDER and other.id % 9 == man.id % 9:
			mine = other
	if mine == null:
		mine = _nearest(man, 0)
	var goal := _lands if kicked >= 0.0 else _man(RETURNER).middle
	_go(man, mine.middle + _flat(goal - mine.middle).limit_length(2.0) + _flat(mine.speed) * 0.4, 99.0)
	_keeps_off(man)
	if ball.touched_ground and _flat(ball.at - man.middle).length() < 4.0:
		# Once it has bounced he keeps well away: if it touches him anybody may have it.
		man.want = -_flat(ball.at - man.middle).normalized() * 3.5


## How far he still gets in a second and stands under the ball when it is there, in metres.
const GETS_UNDER := 4.2
var _leaves_it := false


func _brings_back(man: GridBody) -> void:
	man.pose = "ready"
	man.lean = 0.16
	man.low = 0.95
	man.face = -PI / 2.0
	if kicked < 0.0:
		man.want = Vector3.ZERO
		return
	if ball.touched_ground:
		man.want = (-_flat(ball.at - man.middle).normalized() * 3.0) if _flat(ball.at - man.middle).length() < 5.0 else Vector3.ZERO
		_watches(man)
		return
	var left := _comes_down - (time - kicked)
	# He sees from the foot that it will be long, and lets it go when it would be too close to his own goal line.
	if _lands.x / YARD > ahead - 6.0:
		_go(man, Vector3(minf(_lands.x, (ahead - 6.0) * YARD) - 3.0, 0, _lands.z - signf(_lands.z) * 4.5), 4.0, ball.at)
		return
	# One that comes down on the sideline goes out by itself, and one he can't get under in time he stays away from.
	var inside := FIELD - 1.0
	if absf(_lands.z) > inside + 0.3 or _leaves_it:
		_go(man, Vector3(_lands.x + 1.0, 0, clampf(_lands.z, -inside, inside) - signf(_lands.z) * 4.0), 4.0, ball.at)
		return
	if not _decided and left < 1.25:
		_decided = true
		var near := INF
		for other in crowd.men:
			if other.team == 0 and not other.limp:
				near = minf(near, _flat(other.middle + _flat(other.speed) * left * 0.6 - _lands).length())
		fair = near < 3.4 + dice.of("kick").randf_range(-1.6, 1.6)
		if _flat(_lands - man.middle).length() > left * GETS_UNDER + 0.5:
			fair = false
			_leaves_it = true
			_note("he lets it bounce")
			return
		if fair:
			_waves = time
			_note("he waves for a fair catch")
	if left > 1.0:
		# Under it in good time, a step behind it so that he comes forward onto it.
		var under := _lands + Vector3(0.45, 0, 0)
		var far := _flat(under - man.middle).length()
		under.z = clampf(under.z, -inside, inside)
		# As fast as he must, and never faster than he can still stop under it.
		var fast := clampf(far / maxf(left - 1.1, 0.25) * 1.3, minf(far * 2.5, 3.0), 99.0)
		_go(man, under, minf(fast, sqrt(5.0 * far) + 0.4), ball.at if far < 6.0 else null)
	else:
		_looks_it_in(man)
	_stops(man)
	if _waves >= 0.0 and time < _waves + 0.75:
		var sways := sin((time - _waves) * 14.0) * 0.20
		man.hand_to[1] = man.x[4] + (Vector3.UP * 0.60 - man.facing.x * sways) * man.size


## He has caught a thousand of them: he stands so that it drops into his arms in front of his stomach, hands side by side under it.
func _looks_it_in(man: GridBody) -> void:
	var falls := GridBall.new()
	falls.at = ball.at
	falls.speed = ball.speed
	falls.turn = ball.turn
	falls.turning = ball.turning
	var left := 0.0
	var high := 1.12 * man.size
	while falls.at.y > high and left < 2.0:
		falls.fly(STEP)
		left += STEP
	var front := _flat(man.facing.z).normalized()
	man.want = (_flat(falls.at - man.middle) - front * 0.45 * man.size) / maxf(left * 0.6, 0.10)
	man.want = man.want.limit_length(5.0 if left > 0.3 else 2.0)
	man.low = 0.90
	if left < 0.55:
		for i in 2:
			man.hand_to[i] = _in_front(man, falls.at + man.facing.x * (0.10 - 0.20 * i))
	nearest_hands = [minf(nearest_hands[0], maxf(ball.at.distance_to(man.x[7]), ball.at.distance_to(man.x[8]))), _flat(falls.at - man.middle).length(), ball.at.y]


# --- The officials ---

func _officiate(man: GridBody) -> void:
	if kicks == "goal":
		man.pose = "ready"
		man.lean = 0.08
		man.low = 0.98
		man.want = _flat(_stood[man.id] - man.middle) * 2.0 if man.middle.distance_to(_stood[man.id]) > 0.15 else Vector3.ZERO
		man.face = atan2(ball.at.x - man.middle.x, ball.at.z - man.middle.z)
		return
	super(man)
	var most := (ahead + 8.0) * YARD
	if man.middle.x > most - 1.5 and man.want.x > 0.0:
		man.want.x = minf(man.want.x, maxf(most - man.middle.x, 0.0) * 2.0)
	if man.place == "BJ" and absf(man.middle.z) < 3.0 and man.middle.x > _posts() - 6.0:
		man.want.z = 2.0


## Both arms straight up when it is good, and both swept across when it isn't.
func _after_play(man: GridBody, own: float) -> void:
	if kicks != "goal":
		super(man, own)
		return
	man.pose = "ready"
	man.want = Vector3.ZERO
	man.lean = 0.02
	man.low = 1.0
	if man.id != 24 and man.id != 26:
		return
	man.face = -PI / 2.0
	var since := time - over - 0.35 - own * 0.25
	if since < 0.0:
		return
	if good:
		for i in 2:
			man.hand_to[i] = man.x[3 + i] + Vector3.UP * 0.62 * man.size + man.facing.x * (0.03 - 0.06 * i) + man.facing.z * 0.04
	elif since < 2.2:
		var cross := sin(since * 5.0)
		for i in 2:
			var side := 1.0 - 2.0 * i
			man.hand_to[i] = man.chest() + man.facing.z * (0.42 + 0.05 * i) * man.size + man.facing.x * side * (0.30 - 0.34 * cross) * man.size - Vector3(0, 0.34 + 0.05 * i, 0) * man.size


func _after_whistle(man: GridBody) -> void:
	if kicks == "goal" and man.team < 2:
		if man.id == KICKER and swing() < SWING.ends():
			_goes_through(man, SWING)
			return
		if man.id == HOLDER and _rises < IS_UP:
			_hold(man)
			return
		if man.id in [HOLDER, KICKER] and good:
			_glad(man)
			return
	if man.clip:
		man.clip_ends()
	super(man)


## The two of them find each other.
func _glad(man: GridBody) -> void:
	var other := _man(HOLDER + KICKER - man.id)
	man.pose = "loose"
	man.lean = 0.04
	man.low = 1.0
	var gap := _flat(other.middle - man.middle)
	man.want = gap.normalized() * 1.4 if gap.length() > 0.95 else Vector3.ZERO
	man.face = atan2(gap.x, gap.z)
	if gap.length() < 1.25:
		man.hand_to[1] = other.chest() - gap.normalized() * 0.30 + Vector3(0, 0.34, 0) + man.facing.x * 0.02


# --- How it ends ---

func _after() -> void:
	if over >= 0.0:
		return
	if snapped:
		if kicks == "goal":
			_judge_goal()
		else:
			_judge_punt()
	if over < 0.0 and time > (9.0 if kicks == "goal" else 19.0):
		void_ = true
		over = time
	if over >= 0.0:
		_who_did_it()


func _judge_goal() -> void:
	if kicked < 0.0:
		if time > 3.5 or _man(HOLDER).limp or _man(KICKER).limp:
			void_ = true
			over = time
		return
	var line := _posts()
	if not _past and ball.at.x > line + 0.16:
		_past = true
		_at_posts = ball.at.z
		good = absf(ball.at.z) < WIDE and ball.at.y > BAR
		over = time
	elif ball.touched_ground or hit_post and ball.at.y < BAR - 0.4 and ball.at.x < line:
		over = time
	if over >= 0.0:
		spot = -SPOT
		result = "it is good" if good else "no good"
		_note(result)


func _judge_punt() -> void:
	if kicked < 0.0:
		if time > 4.0 or _man(HOLDER).limp:
			void_ = true
			over = time
		return
	if blocked:
		# The game has no blocked punts.
		void_ = true
		over = time
		return
	var along := ball.at.x / YARD
	if ball.holder:
		var man := ball.holder
		spot = along
		if fair:
			over = time
			_note("a fair catch at %.0f" % spot)
			result = "fair catch"
			return
		if spot * _way() > _furthest + 0.25 or crowd.held(man) == 0:
			_stuck = 0.0
		else:
			_stuck += STEP
		_furthest = maxf(_furthest, spot * _way())
		if man.limp or _on_ground(man) or _stuck > WHISTLE:
			if _stuck > WHISTLE:
				spot = _furthest * _way()
			over = time
			result = "returned"
		elif absf(ball.at.z) > FIELD:
			over = time
			result = "returned out of bounds"
		elif along <= -back:
			# The odds know no such thing.
			void_ = true
			over = time
		if over >= 0.0:
			touchback = spot >= ahead
			_note("%s at %.0f" % [result, spot])
		return
	if absf(ball.at.z) > FIELD:
		over = time
		spot = along
		touchback = spot >= ahead
		result = "out of bounds"
	elif ball.touched_ground:
		if along >= ahead:
			over = time
			spot = ahead
			touchback = true
			result = "touchback"
		else:
			var stopped := ball.speed.length() < 0.7
			for man in crowd.men:
				if man.team == 0 and not man.limp and ball.at.y < 0.7 and minf(ball.at.distance_to(man.x[7]), ball.at.distance_to(man.x[8])) < 0.24:
					stopped = true
			if stopped:
				over = time
				spot = along
				result = "downed"
	if over >= 0.0:
		_note("%s at %.0f" % [result, spot])


func ending() -> Dictionary:
	if kicks == "goal":
		return {"how": "good" if good else "wide", "to": 25 if good else clampi(int(ahead) + 7, 20, 99), "post": hit_post}
	var made := {"how": "punt", "to": 20 if touchback else clampi(roundi(ahead - spot), 1, 99), "ends": result, "touchback": touchback, "hangs": _comes_down,
		"gross": clampi(roundi((ahead if touchback else spot if result == "out of bounds" else minf(_lands.x / YARD if ball.bounces == 0 or _tried.has(RETURNER) else spot, ahead))), 0, 99), "returner": people[RETURNER]}
	made["back"] = maxi(roundi(_lands.x / YARD - spot), 0) if result.begins_with("returned") else 0
	if _brings_down:
		made["tackler"] = _brings_down
	return made


## A recorded kneel in which he can bend further down than the man who was recorded.
class Kneel extends BseClip:
	var over := 0.0

	func _init(from: BseClip) -> void:
		name = from.name
		rate = from.rate
		starts = from.starts
		_up = from._up
		_turns = from._turns
		_limbs = from._limbs
		_speed = from._speed
		_down = from._down

	func up(t: float) -> Vector3:
		return super(t).rotated(Vector3.RIGHT, over)
