class_name SolidBodies
extends RefCounted
## Sticks, bodies, boards and nets are solid. Footing finds a way to hold a stick that goes round everybody. This is for what is
## left after that: a stick that is still in somebody, or would go through him from one picture to the next, swings round the
## top fist until it is clear, whatever it was reaching for. Bodies that got into each other, or into the boards, are moved
## apart. All of it is only drawn: where the game has everybody stays as it is.

## How deep a stick lies against clothes before it has to move, how thick it is and how near the ice its blade comes, in metres.
const GIVES := 0.012
const THICK := 0.013
## Which ways round the fist are tried, across and up, in radians.
const ACROSS: Array[float] = [0.0, 0.1, -0.1, 0.22, -0.22, 0.38, -0.38, 0.6, -0.6, 0.9, -0.9, 1.3, -1.3]
const UP: Array[float] = [0.0, 0.2, 0.5, 0.9]
## A stick swings no faster round the hand that holds it than this, in radians a second: usually, on the ice, and in a shot or a pass.
## Further round than that at once it goes the way in front of him, not through him.
const SWUNG := 12.0
const LAID := 8.0
const ON_ICE := 0.08
const SHOT := 45.0
const ROUND_FRONT := 1.7
## How quickly it comes back to where he wants it, in shares a second.
const COMES_BACK := 7.0
## The thighs and shins at the top and the bottom, without the give of what he wears, in metres.
const THIGH := Vector2(0.10, 0.080)
const SHIN := Vector2(0.080, 0.06)
## The bodies of others are taken this much thinner than their clothes.
const FIRM := 0.85
## It starts to move this far from somebody, in metres, and swings no faster than this, in radians a second. It is quicker the
## deeper it would be.
const SEES := 0.035
const SWINGS := 6.0
const DEEPER := 200.0
## The nets are this high for a stick, in metres. Over the boards there is glass.
const NET_HIGH := 1.22
## As near as this it comes to the boards and the netting, and how far his hands pull in for them before it turns, in metres.
const OFF_WALL := 0.02
const PULLS_IN := 0.22
## And how fast, in metres a second.
const PULLS := 9.0

## A blade that comes this far in one picture is looked at on its way there too, in metres.
const FAST := 0.08
## It isn't held back by somebody for more pictures than this, and one lying there doesn't move it for a place that is still this deep.
const HELD_BACK := 15
const NO_BETTER := 0.06
## No stick gets further from his fist than this, with half of a leg, in metres.
const GETS_TO := 1.9
## Whatever is still in a leg or in somebody else once the pose is done is turned out of there, this far at most, in radians.
const LAST_OUT := 0.35
const LAST_TRIES := 6
## If it is still this deep in something then, in metres, so many ways round him and heights are tried.
const STUCK := 0.03
const WAYS := 16
const HEIGHTS := 6
const AT_ONCE := 0.35
## His own trunk for that, half as thick as it is at the hips and the ribs, in metres.
const TRUNK := Vector2(0.13, 0.125)

## Bodies this far apart don't touch: standing, and with one of them on the ice, in metres. How deep clothes give.
const STANDING := 1.25
const LYING := 2.3
const CLOTHES := 0.02
## How much of the way out bodies go in each picture, how quickly they come back, the furthest and the fastest they are moved.
const PARTS := 0.7
const SETTLES := 2.5
const MOST := 0.65
const PACE := 5.0

## How far down from his top fist the lower one is, about, and half as thick as it is, in metres.
const HANDS_APART := 0.38
const HAND := 0.045

## He has one hand on it.
var lone := false
var _aside := Vector2.ZERO
## The way his stick points sideways, on him, for one that stands on end and has no such way.
var _level := Vector3.ZERO
## Which way it pointed when he was drawn last, on him, and when that was.
var _pointed := Vector3.ZERO
var _drawn_at := -10
## The same before it was moved out of anybody's way, and for how many pictures somebody was in its way.
var _meant := Vector3.ZERO
var _waits := 0
## How high its blade was then.
var _high := 0.0
## How far his hands were pulled in for the boards.
var _pulled := Vector3.ZERO


func forget() -> void:
	_aside = Vector2.ZERO
	_level = Vector3.ZERO


## The stick of one player, clear of him and of everybody else, still in his top hand.
func clear_stick(skeleton: Skeleton3D, footing: SkaterFigure.Footing, stick: Transform3D, lies: bool, delta: float) -> Transform3D:
	var fist := skeleton.get_bone_global_pose(footing._top_arm[2]) * Vector3(0, SkaterFigure.Footing.FIST, 0)
	var held := stick.basis
	var high := footing.blade_height(stick)
	var busy := footing.sends or footing.raised > 0.0
	# What he means to do with it and what is added to get round somebody are kept apart, or the second would be added again and again.
	stick = _swing(footing, stick, fist, _meant, SHOT if busy else (LAID if lies else SWUNG), lies, delta)
	_meant = fist.direction_to(stick * footing._middle)
	var butt := stick.origin
	var heel := stick * footing._blade[0]
	var blade := stick * footing._middle
	footing._find_body(skeleton)
	var solid: Array[Array] = []
	for leg in footing.legs:
		var knee := skeleton.get_bone_global_pose(leg[1]).origin
		var hip := skeleton.get_bone_global_pose(leg[0]).origin
		solid.append([hip.lerp(knee, 0.12), knee, THIGH * footing.girth.z])
		solid.append([knee, skeleton.get_bone_global_pose(leg[2]).origin, SHIN * footing.girth.z])
	if lies:
		var head := skeleton.get_bone_global_pose(footing._head)
		solid.append([head * Vector3(0, 0.05, 0.01), head * Vector3(0, 0.12, 0.01), Vector2(0.11, 0.11)])
	for other in footing.others:
		if fist.distance_squared_to(((other[0] as Vector3) + other[1]) * 0.5) < GETS_TO * GETS_TO:
			solid.append([other[0], other[1], (other[2] as Vector2) * FIRM])
	var into := skeleton.global_transform
	var at_boards := false
	var root := into.origin
	if absf(root.z) < MatchDirector.HALF_WIDTH - 0.2 and not footing.goes_through:
		var far := into * blade
		at_boards = Vector2(root.x, root.z).distance_to(MatchDirector.inside_rink(Vector2(root.x, root.z), 2.0)) > 0.0 and Vector2(far.x, far.z).distance_to(MatchDirector.inside_rink(Vector2(far.x, far.z), 0.0)) < 1.5
	var ends: Array[Vector3] = [butt - fist, heel - fist, blade - fist]
	var at_net := absf(absf(root.x) - MatchDirector.GOAL_LINE - 0.5) < 2.6 and absf(root.z) < 3.0
	var before := _aside
	var level := (heel - fist).cross(Vector3.UP)
	if level.length() < 0.3 * (heel - fist).length() and _level != Vector3.ZERO:
		level = _level
	elif level.length_squared() < 0.0001:
		return _done(skeleton, footing, stick, fist, held)
	level = level.normalized()
	if _aside.y != 0.0 and level.dot(_level) < 0.0:
		# It went past upright. Up is still the same way, or it would jump over to the other side.
		level = -level
	_level = level
	# Back to where he wants it, unless it isn't clear there yet.
	_aside *= exp(-COMES_BACK * delta)
	if _aside.length_squared() < 0.0001:
		_aside = Vector2.ZERO
	var best := _aside
	var deep := _deep(footing, solid, fist, ends, _turned(_aside, level), into, at_boards, at_net)
	if deep > GIVES - SEES:
		var least := deep * 40.0 + absf(before.x) + absf(before.y) * 1.3
		for up in UP:
			for across in ACROSS:
				var tries := Vector2(before.x + across, before.y + up)
				var costs := absf(tries.x) + absf(tries.y) * 1.3 + absf(across) * 0.3 + up * 0.3
				if costs >= least:
					continue
				costs += maxf(_deep(footing, solid, fist, ends, _turned(tries, level), into, at_boards, at_net) - GIVES + SEES, 0.0) * 40.0
				if costs < least:
					least = costs
					best = tries
		if lies and best != before and _deep(footing, solid, fist, ends, _turned(best, level), into, at_boards, at_net) > NO_BETTER:
			# Nowhere to go with it: it stays where it is until there is, instead of trying one way after the other.
			best = before
		_aside = before.move_toward(best, minf(SWINGS + maxf(deep, 0.0) * DEEPER, LAID if lies else INF) * delta)
	if _aside == Vector2.ZERO and stick.basis == held:
		return _done(skeleton, footing, stick, fist, held)
	var turned := _turned(_aside, level)
	stick = Transform3D(turned * stick.basis, fist + turned * (butt - fist))
	stick = _stopped(footing, _swing(footing, stick, fist, _pointed, LAID * 1.5 if lies else SHOT, lies, delta), fist)
	skeleton.set_bone_global_pose(footing._stick, stick)
	if _aside == Vector2.ZERO and high < ON_ICE and _high < ON_ICE and not lies:
		# A blade that slides on the ice goes on doing that.
		stick = footing.lay_stick(skeleton, high)
	# Tipping it brings another corner of the blade down, so once is not always enough.
	for again in 2:
		if footing.blade_height(stick) < -0.002:
			stick = footing.lay_stick(skeleton, 0.0)
	return _done(skeleton, footing, stick, fist, held)


## The very last thing: a blow moves legs faster than arms get a stick out of the way. It goes the shortest way out, and the
## lower hand stays on it. Whether a hand was moved for it, and an elbow has to come along.
func last_out(skeleton: Skeleton3D, footing: SkaterFigure.Footing, holds: bool) -> bool:
	var stick := skeleton.get_bone_global_pose(footing._stick)
	var fist := skeleton.get_bone_global_pose(footing._top_arm[2]) * Vector3(0, SkaterFigure.Footing.FIST, 0)
	var solid: Array[Array] = []
	var into := skeleton.global_transform
	if not footing._is_goalie:
		for leg in footing.legs:
			var knee := skeleton.get_bone_global_pose(leg[1]).origin
			var hip := skeleton.get_bone_global_pose(leg[0]).origin
			solid.append([hip.lerp(knee, 0.12), knee, THIGH * footing.girth.z])
			solid.append([knee, skeleton.get_bone_global_pose(leg[2]).origin, SHIN * footing.girth.z])
		solid.append_array(footing.boots(skeleton))
		var head := skeleton.get_bone_global_pose(footing._head)
		solid.append([head * Vector3(0, 0.05, 0.01), head * Vector3(0, 0.12, 0.01), Vector2(0.10, 0.10)])
		footing._find_body(skeleton)
		solid.append([footing._hips, footing._ribs, TRUNK * footing.girth.y])
		solid.append([footing._ribs, footing._ribs.lerp(footing._collar, 0.8), TRUNK * footing.girth.y])
	for other in footing.others:
		if fist.distance_squared_to(((other[0] as Vector3) + other[1]) * 0.5) < GETS_TO * GETS_TO:
			solid.append([other[0], other[1], (other[2] as Vector2) * FIRM])
	var was := stick
	var pulled := Vector3.ZERO
	var turned := Basis.IDENTITY
	for again in LAST_TRIES:
		if not footing._is_goalie:
			# Off the boards and the netting: his hands come in with it, and what is left it turns along them.
			var off := _off_walls(footing, stick, fist, into)
			if off != Vector3.ZERO:
				var by := _pulled.move_toward((pulled + off).limit_length(PULLS_IN), PULLS * footing._time) - pulled
				pulled += by
				fist += by
				stick.origin += by
				var turn := _along_walls(footing, stick, fist, into)
				turned = turn * turned
				stick = Transform3D(turn * stick.basis, fist + turn * (stick.origin - fist))
		var by := _out_of(footing, solid, stick, fist)
		if by == Basis.IDENTITY:
			if pulled == Vector3.ZERO or again > 1:
				break
			continue
		turned = by * turned
		stick = Transform3D(by * stick.basis, fist + by * (stick.origin - fist))
	if not footing._is_goalie and not footing.is_down and _left_in(footing, solid, stick, fist, into) > STUCK:
		stick = _best_way(footing, solid, stick, fist, into)
		turned = stick.basis * was.basis.inverse()
	_pulled = pulled
	if turned == Basis.IDENTITY and pulled == Vector3.ZERO:
		return false
	skeleton.set_bone_global_pose(footing._stick, stick)
	if footing.blade_height(stick) < -0.002:
		stick = footing.lay_stick(skeleton, 0.0)
	if pulled != Vector3.ZERO:
		var hand := skeleton.get_bone_global_pose(footing._top_arm[2])
		BseLimb.move_end(skeleton, footing._top_arm, hand, fist - hand * Vector3(0, SkaterFigure.Footing.FIST, 0))
		# The stick hangs on that hand and went along with it, but it is where it should be already, as far as that arm got.
		stick.origin += skeleton.get_bone_global_pose(footing._top_arm[2]) * Vector3(0, SkaterFigure.Footing.FIST, 0) - fist
		skeleton.set_bone_global_pose(footing._stick, stick)
	if holds:
		var hand := skeleton.get_bone_global_pose(footing._arm[2])
		var grip := hand * Vector3(0, SkaterFigure.Footing.FIST, 0)
		BseLimb.move_end(skeleton, footing._arm, hand, stick * (was.affine_inverse() * grip) - grip)
	_pointed = fist.direction_to(stick * footing._middle)
	return holds or pulled != Vector3.ZERO


## How deep it still is in anything at all, in metres.
func _left_in(footing: SkaterFigure.Footing, solid: Array[Array], stick: Transform3D, fist: Vector3, into: Transform3D) -> float:
	var heel := stick * footing._blade[0]
	var blade := stick * _toe(footing)
	var deep := maxf(_off_walls(footing, stick, fist, into).length(), -footing.blade_height(stick))
	for part in solid:
		deep = _deeper(_deeper(deep, stick.origin, heel, part), heel, blade, part)
	return deep


## Between him, the others and the boards there may be only one way left to hold it, often upright in front of him: every way round
## his fist is tried, and the nearest to how it was drawn last is taken.
func _best_way(footing: SkaterFigure.Footing, solid: Array[Array], stick: Transform3D, fist: Vector3, into: Transform3D) -> Transform3D:
	var best := stick
	var least := INF
	var now := fist.direction_to(stick * footing._middle)
	var last := _pointed if _pointed != Vector3.ZERO else now
	for i in WAYS + 1:
		for high in (HEIGHTS if i < WAYS else 1):
			var goes := now
			if i < WAYS:
				var up := lerpf(-0.9, 1.3, float(high) / (HEIGHTS - 1))
				goes = Vector3(cos(up) * sin(TAU * i / WAYS), sin(up), cos(up) * cos(TAU * i / WAYS))
			var costs := last.angle_to(goes)
			if costs >= least:
				continue
			var turn := Basis(Quaternion(now, goes)) if now.dot(goes) > -0.999 else Basis(Vector3.UP, PI)
			var tries := Transform3D(turn * stick.basis, fist + turn * (stick.origin - fist))
			costs += maxf(_left_in(footing, solid, tries, fist, into) - GIVES, 0.0) * 40.0
			if costs < least:
				least = costs
				best = tries
	# Not all at once: a stick has weight. Drawn again with no time gone by it stays as it was.
	var most := AT_ONCE if footing._time > 0.0 else 0.0
	var goes := fist.direction_to(best * footing._middle)
	var off := last.angle_to(goes)
	if off <= most or last.cross(goes).length_squared() < 0.0001:
		return best
	var short := last.rotated(last.cross(goes).normalized(), most)
	var turn := Basis(Quaternion(goes, short))
	return Transform3D(turn * best.basis, fist + turn * (best.origin - fist))


## The end of his blade.
static func _toe(footing: SkaterFigure.Footing) -> Vector3:
	return footing._blade[0].lerp(footing._middle, 1.9)


## The turn round his fist that gets the stick out of whatever it is deepest in.
func _out_of(footing: SkaterFigure.Footing, solid: Array[Array], stick: Transform3D, fist: Vector3) -> Basis:
	var deepest := GIVES
	var by := Basis.IDENTITY
	var points: Array[Vector3] = [stick.origin, stick * footing._blade[0], stick * _toe(footing)]
	var low := footing.blade_height(stick) < ON_ICE
	for part in solid:
		for run in 2:
			var near := Geometry3D.get_closest_points_between_segments(points[run], points[run + 1], part[0], part[1])
			var thick: Vector2 = part[2]
			var apart := near[0].distance_to(near[1])
			if maxf(thick.x, thick.y) + THICK - apart <= deepest:
				# Nowhere near it, which is how it nearly always is.
				continue
			var deep := BseSolid.thickness(near[1], part[0], part[1], thick) + THICK - apart
			var arm := near[0] - fist
			if deep <= deepest or arm.length() < 0.15:
				continue
			var out := near[0] - near[1]
			if out.length() < 0.01:
				out = (points[run + 1] - points[run]).cross(part[1] - part[0])
			out = (out - arm * out.dot(arm) / arm.length_squared()).normalized()
			if out.y < 0.0 and low:
				# Not into the ice.
				out = Vector3(out.x, 0.0, out.z).normalized()
			if out.length_squared() < 0.5:
				continue
			deepest = deep
			by = Basis(arm.cross(out).normalized(), minf((deep - GIVES * 0.5) / arm.length(), LAST_OUT))
	return by


## How far the stick is through the boards, the glass or the netting, and which way back, on him.
func _off_walls(footing: SkaterFigure.Footing, stick: Transform3D, fist: Vector3, into: Transform3D) -> Vector3:
	var most := Vector2.ZERO
	var from := into * fist
	var hands := Vector2(from.x, from.z)
	if footing.goes_through or hands.distance_to(MatchDirector.inside_rink(hands, 0.0)) > 0.05:
		# He is on his way over the boards.
		return Vector3.ZERO
	for place: Vector3 in [stick * footing._blade[0], stick * _toe(footing), stick.origin]:
		var off := _off_wall(from, into * place)
		if off.length_squared() > most.length_squared():
			most = off
	if most.length_squared() < 0.000025:
		return Vector3.ZERO
	return into.basis.inverse() * Vector3(most.x, 0, most.y)


static func _off_wall(from: Vector3, there: Vector3) -> Vector2:
	var flat := Vector2(there.x, there.z)
	var free := MatchDirector.inside_rink(flat, OFF_WALL)
	if there.y < NET_HIGH and absf(absf(there.x) - MatchDirector.GOAL_LINE - 0.5) < 1.6:
		free = StickRoom.off_net(Vector2(from.x, from.z), free, OFF_WALL)
	return free - flat


## The turn round an upright through his fist that lays the stick along the wall it is still in, on the side it is on.
func _along_walls(footing: SkaterFigure.Footing, stick: Transform3D, fist: Vector3, into: Transform3D) -> Basis:
	var from := into * fist
	var turn := 0.0
	for place: Vector3 in [stick * footing._blade[0], stick * _toe(footing), stick.origin]:
		var there := into * place
		var off := _off_wall(from, there)
		var arm := Vector2(there.x - from.x, there.z - from.z)
		if off.length() < 0.005 or arm.length() < 0.1:
			continue
		var wall := -off.normalized()
		var now := clampf(arm.dot(wall) / arm.length(), -1.0, 1.0)
		var goes := clampf(now - off.length() / arm.length(), -1.0, 1.0)
		var by := (acos(goes) - acos(now)) * (1.0 if wall.angle_to(arm) >= 0.0 else -1.0)
		if absf(by) > absf(turn):
			turn = by
	return Basis(Vector3.UP, -turn)


func _done(skeleton: Skeleton3D, footing: SkaterFigure.Footing, stick: Transform3D, fist: Vector3, held: Basis) -> Transform3D:
	# The hand that holds it turns with it, as far as a wrist goes. See TrueArms.
	var turned := (stick.basis * held.inverse()).orthonormalized()
	if not turned.is_equal_approx(Basis.IDENTITY):
		var hand := skeleton.get_bone_global_pose(footing._top_arm[2])
		hand.basis = turned * hand.basis
		hand.origin = fist - hand.basis.y * SkaterFigure.Footing.FIST
		skeleton.set_bone_global_pose(footing._top_arm[2], hand)
	_pointed = fist.direction_to(stick * footing._middle)
	_drawn_at = Engine.get_process_frames()
	_high = footing.blade_height(stick)
	skeleton.set_bone_global_pose(footing._stick, stick)
	return stick


## Whatever his arms want with it all of a sudden, it gets there as fast as a stick can be swung.
func _swing(footing: SkaterFigure.Footing, stick: Transform3D, fist: Vector3, was: Vector3, pace: float, lies: bool, delta: float) -> Transform3D:
	if was == Vector3.ZERO or Engine.get_process_frames() - _drawn_at > 3:
		return stick
	var to := fist.direction_to(stick * footing._middle)
	var most := pace * delta
	var off := was.angle_to(to)
	if off <= most:
		return stick
	var by := was.cross(to)
	if not lies and off > ROUND_FRONT and was.z < 0.8:
		by = was.cross(Vector3(0, -0.4, 1.0))
	if by.length_squared() < 0.0001:
		return stick
	var goes := was.rotated(by.normalized(), most)
	var turn := Basis(Quaternion(to, goes)) if to.dot(goes) > -0.999 else Basis.IDENTITY
	return Transform3D(turn * stick.basis, fist + turn * (stick.origin - fist))


## From one picture to the next it doesn't jump over somebody else either: it stops at him.
func _stopped(footing: SkaterFigure.Footing, stick: Transform3D, fist: Vector3) -> Transform3D:
	if footing.others.is_empty() or _pointed == Vector3.ZERO or Engine.get_process_frames() - _drawn_at > 3:
		return stick
	var blade := stick * footing._middle - fist
	var long := blade.length()
	if _pointed.angle_to(blade) * long < FAST:
		return stick
	var was := _pointed * long
	for other in footing.others:
		var firm: Array = [other[0], other[1], (other[2] as Vector2) * FIRM]
		for share: float in [1.0, 0.75, 0.5]:
			if _in_part(fist + was * share, fist + blade * share, firm) > GIVES and _in_part(fist, fist + was, firm) <= GIVES:
				_waits += 1
				if _waits > HELD_BACK:
					return stick
				var turn := Basis(Quaternion(blade.normalized(), _pointed))
				return Transform3D(turn * stick.basis, fist + turn * (stick.origin - fist))
	_waits = 0
	return stick


func _turned(by: Vector2, level: Vector3) -> Basis:
	return Basis(Vector3.UP, by.x) * Basis(level, by.y)


## How deep the stick is in anything, turned like this, in metres.
func _deep(footing: SkaterFigure.Footing, solid: Array[Array], fist: Vector3, ends: Array[Vector3], turned: Basis, into: Transform3D, at_boards: bool, at_net: bool) -> float:
	var butt := fist + turned * ends[0]
	var heel := fist + turned * ends[1]
	var blade := fist + turned * ends[2]
	var deep := -SEES
	for part in solid:
		deep = _deeper(_deeper(deep, butt, heel, part), heel, blade, part)
	for i in 6:
		deep = maxf(deep, _in_trunk(footing, butt.lerp(heel, i * 0.14), THICK))
	if not lone:
		# With his lower hand on it, that has to fit in between as well.
		deep = maxf(deep, _in_trunk(footing, fist + (heel - butt).normalized() * HANDS_APART, HAND))
	if at_boards:
		for place: Vector3 in [heel, blade, butt]:
			var there := into * place
			var flat := Vector2(there.x, there.z)
			deep = maxf(deep, flat.distance_to(MatchDirector.inside_rink(flat, 0.03)))
	if at_net:
		# Through the mouth of the goal it may go in, through the netting it may not.
		var from := into * fist
		for place: Vector3 in [heel, blade]:
			var there := into * place
			if there.y < NET_HIGH:
				var flat := Vector2(there.x, there.z)
				deep = maxf(deep, flat.distance_to(StickRoom.off_net(Vector2(from.x, from.z), flat, 0.03)))
	return deep


## The deeper of this and how deep that line is in a part. Most parts are too far off for more than one look.
static func _deeper(deep: float, from: Vector3, to: Vector3, part: Array) -> float:
	var near := Geometry3D.get_closest_points_between_segments(from, to, part[0], part[1])
	var thick: Vector2 = part[2]
	var apart := near[0].distance_to(near[1])
	if maxf(thick.x, thick.y) + THICK - apart <= deep:
		return deep
	return maxf(deep, BseSolid.thickness(near[1], part[0], part[1], thick) + THICK - apart)


static func _in_part(from: Vector3, to: Vector3, part: Array) -> float:
	return BseSolid.deep_in_part(from, to, part[0], part[1], part[2], THICK)


func _in_trunk(footing: SkaterFigure.Footing, place: Vector3, room: float) -> float:
	var line := footing._ribs - footing._hips
	var from := footing._hips
	var up := (place - from).dot(line) / line.length_squared()
	if up < -0.25:
		return -SEES
	if up > 1.0:
		from = footing._ribs
		line = footing._collar - from
		up = (place - from).dot(line) / line.length_squared()
		if up > 1.0:
			return -SEES
	var off := place - from - line * up
	var size := TrueArms.TRUNK * (1.0 if from == footing._hips else lerpf(1.0, 0.75, up))
	var way := Vector2(off.dot(footing._body.x) / (size.x * footing.girth.x + room), off.dot(footing._body.z) / (size.y * footing.girth.y + room))
	var share := way.length()
	return off.length() * (1.0 / share - 1.0) if share < 1.0 and share > 0.01 else (size.y if share <= 0.01 else -SEES)


## Moves whoever is in somebody else, or in the boards, out of there. They are the figures on the ice, after they were drawn.
static func apart(figures: Array, time: float) -> void:
	var pushed := {}
	for figure: SkaterFigure in figures:
		pushed[figure] = Vector2.ZERO
	for i in figures.size():
		var one: SkaterFigure = figures[i]
		for j in range(i + 1, figures.size()):
			var two: SkaterFigure = figures[j]
			var gap := two.position - one.position
			gap.y = 0.0
			var lies := one._footing.is_down or two._footing.is_down
			if gap.length_squared() > (LYING * LYING if lies else STANDING * STANDING):
				continue
			var out := _between(one, two, gap)
			if out == Vector2.ZERO:
				continue
			# A goalie stands his ground, and so does somebody in a door. Otherwise both of them give way.
			var share := 1.0 if _stands(two) else (0.0 if _stands(one) else 0.5)
			pushed[one] -= out * share
			pushed[two] += out * (1.0 - share)
	for figure: SkaterFigure in figures:
		if figure._is_goalie:
			continue
		if _stands(figure):
			figure._shoved = figure._shoved.move_toward(Vector2.ZERO, PACE * time)
			continue
		if figure.stays_inside:
			pushed[figure] += _off_boards(figure)
		var wants: Vector2 = (figure._shoved * exp(-SETTLES * time) + pushed[figure] * PARTS).limit_length(MOST)
		figure._shoved = figure._shoved.move_toward(wants, PACE * time)


static func _stands(figure: SkaterFigure) -> bool:
	return figure._is_goalie or figure.gate != Vector2.INF


## How far two bodies have to come apart, along the ice from the first to the second.
static func _between(one: SkaterFigure, two: SkaterFigure, gap: Vector3) -> Vector2:
	var most := 0.0
	var out := Vector3.ZERO
	var here := one._skeleton.global_transform
	var there := two._skeleton.global_transform
	var parts: Array[Array] = []
	for part: Array in two._outline:
		parts.append([there * (part[0] as Vector3), there * (part[1] as Vector3), part[2]])
	for part: Array in one._outline:
		var from: Vector3 = here * (part[0] as Vector3)
		var to: Vector3 = here * (part[1] as Vector3)
		var thick: Vector2 = part[2]
		for other in parts:
			var near := Geometry3D.get_closest_points_between_segments(from, to, other[0], other[1])
			var way := near[1] - near[0]
			var deep := (BseSolid.thickness(near[0], from, to, thick) + BseSolid.thickness(near[1], other[0], other[1], other[2])) * FIRM - CLOTHES - way.length()
			if deep > most:
				most = deep
				way.y = 0.0
				# The way they stand to each other counts, or two arms that cross would pull them together.
				out = (way.normalized() + gap.normalized()).normalized() if way.dot(gap) > 0.0 else gap.normalized()
	return Vector2(out.x, out.z) * most


static func _off_boards(figure: SkaterFigure) -> Vector2:
	var here := figure._skeleton.global_transform
	var root := Vector2(figure.position.x, figure.position.z)
	if root == MatchDirector.inside_rink(root, 1.6):
		return _off_net(figure, here)
	var most := Vector2.ZERO
	for part: Array in figure._outline:
		for end in 2:
			var at: Vector3 = here * (part[end] as Vector3)
			var spot := Vector2(at.x, at.z)
			var off := MatchDirector.inside_rink(spot, minf((part[2] as Vector2)[end] * FIRM, 0.2)) - spot
			if off.length_squared() > most.length_squared():
				most = off
	return most + _off_net(figure, here)


## Out of the back and the sides of a net, for somebody lying or leaning there.
static func _off_net(figure: SkaterFigure, here: Transform3D) -> Vector2:
	if absf(absf(figure.position.x) - MatchDirector.GOAL_LINE - 0.5) > 2.0 or absf(figure.position.z) > 2.6:
		return Vector2.ZERO
	var most := Vector2.ZERO
	var end_of := signf(figure.position.x)
	for part: Array in figure._outline:
		for end in 2:
			var at: Vector3 = here * (part[end] as Vector3)
			if at.y > 1.2:
				continue
			var thick: float = (part[2] as Vector2)[end] * FIRM
			var in_front := absf(at.x) - MatchDirector.GOAL_LINE - 0.1 + thick
			var behind := 1.05 + thick - absf(at.x) + MatchDirector.GOAL_LINE
			var beside := 0.92 + thick - absf(at.z)
			if in_front <= 0.0 or behind <= 0.0 or beside <= 0.0:
				continue
			# Back out on the side he stands on, all of him the same way.
			var off := Vector2(0, signf(figure.position.z) * (0.92 + thick - at.z * signf(figure.position.z)))
			if absf(figure.position.x) < MatchDirector.GOAL_LINE and in_front < beside:
				off = Vector2(-end_of * in_front, 0)
			elif absf(figure.position.x) > MatchDirector.GOAL_LINE + 1.0:
				off = Vector2(end_of * behind, 0)
			if off.length_squared() > most.length_squared():
				most = off
	return most
