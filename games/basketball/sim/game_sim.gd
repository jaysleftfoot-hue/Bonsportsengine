class_name GameSim
extends RefCounted
## Plays a game possession by possession, in a few milliseconds. It only reads the teams, so many games can run at once on
## different threads. Decision making decides the most: it moves shot quality, turnovers, fouls and team defense.
##
## The numbers are tuned to the average of ten real college seasons, 2016 to 2025. See PORTING.md for them.

## Minutes for each place in the order, for a game of 40.
const MINUTES: Array[float] = [32.5, 31.5, 30.0, 28.5, 26.5, 18.5, 14.5, 10.5, 5.5, 2.0, 0.5, 0.0, 0.0, 0.0, 0.0]

## What an average player on the floor has, so that average against average gives the usual numbers.
const MID := {"calm": 71.0, "three": 61.0, "middle": 60.0, "inside": 62.0, "iq": 64.0, "handle": 55.0, "pass": 57.0, "guard": 58.0, "post": 56.0, "steal": 58.0, "block": 50.0, "orb": 54.0, "drb": 60.0, "speed": 63.0}
const MAKE_THREE := 0.318
const MAKE_MIDDLE := 0.342
const MAKE_RIM := 0.533
## What each way to finish is worth on top of that, how often it draws a foul and how often it is blocked, in the order of
## Styles.FINISHES: layup on the drive, dunk on the drive, close shot, post move, dunk from standing.
const FINISH_EXTRA: Array[float] = [0.0, 0.29, 0.015, -0.075, 0.30]
const FINISH_FOUL: Array[float] = [1.15, 0.9, 0.8, 1.1, 0.75]
const FINISH_BLOCK: Array[float] = [1.2, 0.5, 1.1, 1.0, 0.45]
const FINISH_WORDS: Array[Array] = [["lays it in", "drives and finishes", "gets to the rim and scores"], ["throws it down on the drive", "takes off and dunks it"], ["scores from close range", "drops in the floater", "finishes inside"], ["scores with a hook shot", "backs him down and scores", "spins in the post and scores"], ["dunks it", "slams it home"]]
const TURNOVER := 0.176
const FOUL := 0.134
const HOLD := 17.2
## What the home crowd is worth on every shot, for the home team and against the other.
const HOME := 0.0138
const QUICK_BY_PACE: Array[float] = [1.13, 1.06, 1.0, 0.94, 0.87]


class Man:
	var player: Player
	var index := 0
	var side := 0
	var kind := 0
	var want := 0.0
	var on := false
	var energy := 1.0
	var tired_by := 0.0
	var played := 0.0
	var started := false
	var night := 0.0
	var use := 1.0
	var three_share := 0.3
	var middle_share := 0.25
	var three := 0.0
	var middle := 0.0
	## For each way to finish: how often, and how much better than usual.
	var ways: Array[float] = []
	var rim: Array[float] = []
	var drive := 0.0
	var power := 0.0
	var quick := 0.0
	var free := 0.7
	var iq := 0.0
	var defense_iq := 0.0
	var calm := 0.0
	var handle := 0.0
	var passing := 0.0
	var guard := 0.0
	var post := 0.0
	var steal := 0.0
	var block := 0.0
	var orb := 0.0
	var drb := 0.0
	var speed := 0.0
	var pts := 0
	var fgm := 0
	var fga := 0
	var tpm := 0
	var tpa := 0
	var ftm := 0
	var fta := 0
	var got_orb := 0
	var got_drb := 0
	var ast := 0
	var stl := 0
	var blk := 0
	var tov := 0
	var pf := 0
	## Points of his team while he was out there, less those of the others.
	var pm := 0


class Squad:
	var team: Team
	var men: Array[Man] = []
	var five: Array[Man] = []
	var points := 0
	var fouls := 0
	var possessions := 0
	var timeouts := 4
	## Fouls in the last two minutes of a period.
	var late_fouls := 0
	## Points the other team scored without an answer.
	var against := 0
	var plan := {}
	var night := 0.0
	var edge := 0.0
	# The five on the floor together, compared with an average five.
	var iq := 0.0
	var defense_iq := 0.0
	var calm := 0.0
	var handle := 0.0
	var passing := 0.0
	var steal := 0.0
	var block := 0.0
	var orb := 0.0
	var drb := 0.0
	var speed := 0.0


const MEDIA_BREAK := "Media timeout"

## College unless somebody brings others.
var rules := GameRules.new()
var rng := RandomNumberGenerator.new()
## Whether to write down what happens.
var records := false
var _sides: Array[Squad] = []
var _period := 0
var _left := 0.0
var _elapsed := 0.0
var _last_change := 0.0
var _break := false
var _media_done := 0
var _log: Array = []
var _big := ""


## How good a scorer somebody is, for deciding who shoots.
static func scoring(player: Player) -> float:
	var shots := Styles.shots(player)
	return shots.x * player.rating("three_point") + shots.y * player.rating("mid_range") + shots.z * Styles.finishing(player) + 0.35 * (player.rating("offensive_iq") - 62) + 0.15 * (player.rating("ball_handle") - 55)


static func play(home: Team, away: Team, neutral: bool, game_seed: int, record := false) -> GameResult:
	var sim := GameSim.new()
	sim.rng.seed = game_seed
	sim.records = record
	return sim._run(home, away, neutral)


func _run(home: Team, away: Team, neutral: bool) -> GameResult:
	var result := GameResult.new()
	for team: Team in [home, away]:
		_sides.append(_side(team, _sides.size()))
	if not neutral:
		_sides[0].edge = HOME
		_sides[1].edge = -HOME
	var ball := rng.randi() % 2
	var first := ball
	_left = rules.length
	_say(ball, "%s win the tip" % _sides[ball].team.name)
	while _period < rules.periods or _sides[0].points == _sides[1].points:
		var before := [_sides[0].points, _sides[1].points]
		_left = rules.length_of(_period + 1)
		if _period < rules.periods:
			_sides[0].fouls = 0
			_sides[1].fouls = 0
		_media_done = 0
		if _period > 0:
			for side in _sides:
				side.timeouts = rules.timeouts_at(_period + 1, side.timeouts)
			ball = rules.starts(_period + 1, first) if _period < rules.periods else rng.randi() % 2
		_period += 1
		_choose_fives(true)
		_break = false
		_play_on(ball)
		result.periods.append([_sides[0].points - before[0], _sides[1].points - before[1]])
		_left = 0.0
		_say(-1, "End of the %s" % rules.name_of(_period))
	result.score = [_sides[0].points, _sides[1].points]
	_write_box(result)
	result.log = _log
	return result


## Until the clock of this period has run out.
func _play_on(ball: int) -> void:
	while _left > 0.4:
		_possession(ball)
		ball = 1 - ball
		if not _media_break():
			_maybe_timeout(ball)
		if _elapsed - _last_change > 70.0:
			_choose_fives(false)


# --- Getting ready ---

func _side(team: Team, index: int) -> Squad:
	var side := Squad.new()
	side.team = team
	side.plan = team.plan
	side.timeouts = rules.timeouts
	side.night = rng.randfn(0.0, 0.012) + team.edge
	var players := team.rotation()
	# A quick team, or one that presses, needs its bench more.
	var deep := (int(side.plan["pace"]) - 2) * 0.35 + (0.7 if int(side.plan["defense"]) == 3 else 0.0)
	var scores: Array[float] = []
	for i in players.size():
		var man := _man(players[i], i, index)
		var minutes: float = MINUTES[i] if i < MINUTES.size() else 0.0
		if i < 5:
			minutes += (players[i].rating("stamina") - 70) * 0.09 - deep * 1.6
		elif i < 10:
			minutes += deep * 1.6
		minutes = rules.minutes.get(players[i].id, minutes)
		man.want = maxf(minutes, 0.0) * 60.0
		side.men.append(man)
		scores.append(scoring(players[i]))
	var top := scores.slice(0, 8)
	var usual := 0.0
	for score: float in top:
		usual += score / maxf(top.size(), 1.0)
	var steep: float = [0.022, 0.034, 0.052][int(side.plan["star"])]
	for i in side.men.size():
		side.men[i].use = clampf(exp((scores[i] - usual) * steep), 0.4, 2.2)
	return side


func _man(player: Player, index: int, side: int) -> Man:
	var man := Man.new()
	man.player = player
	man.index = index
	man.side = side
	man.kind = 0 if player.position in ["PG", "SG"] else (1 if player.position == "SF" else 2)
	man.night = rng.randfn(0.0, 0.022)
	man.tired_by = 0.00042 * (1.4 - player.rating("stamina") / 175.0)
	var shots := Styles.shots(player)
	man.three_share = shots.x
	man.middle_share = shots.y
	man.three = (player.rating("three_point") - float(MID["three"])) * 0.0040
	man.middle = (player.rating("mid_range") - float(MID["middle"])) * 0.0036
	man.ways = Styles.finishes(player)
	for key: String in Styles.FINISHES:
		man.rim.append((player.rating(key) - float(MID["inside"])) * (0.0034 if "dunk" in key else 0.0042) + (player.rating("vertical") - 62) * 0.0006)
	man.drive = player.rating("speed_with_ball") * 0.6 + player.rating("agility") * 0.4 - 59.0
	man.quick = player.rating("agility") - 61.0
	man.power = player.rating("strength") - 60.0
	man.free = clampf(0.705 + (player.rating("free_throw") - 65) * 0.0066, 0.3, 0.95)
	man.iq = player.rating("offensive_iq") - float(MID["iq"])
	man.defense_iq = player.rating("defensive_iq") - float(MID["iq"])
	man.calm = player.rating(Player.DISCIPLINE) - float(MID["calm"])
	man.handle = player.rating("ball_handle") * 0.7 + player.rating("speed_with_ball") * 0.3 - float(MID["handle"])
	man.passing = player.rating("pass_accuracy") - float(MID["pass"])
	man.guard = player.rating("perimeter_defense") - float(MID["guard"])
	man.post = player.rating("interior_defense") - float(MID["post"])
	man.steal = player.rating("steal") - float(MID["steal"])
	man.block = player.rating("block") - float(MID["block"])
	man.orb = player.rating("offensive_rebound") + (player.rating("strength") - 60) * 0.15
	man.drb = player.rating("defensive_rebound") + (player.rating("strength") - 60) * 0.15
	man.speed = player.rating("speed") * 0.7 + player.rating("agility") * 0.3 - float(MID["speed"])
	return man


# --- Who is on the floor ---

func _choose_fives(all_new: bool) -> void:
	_last_change = _elapsed
	var length := maxf(_elapsed + _left + rules.length * maxi(rules.periods - _period, 0), rules.whole())
	var gap := absi(_sides[0].points - _sides[1].points)
	var closing := rules.is_late(_period) and _left < 280.0 and gap <= 12
	var over := _period == rules.periods and _left < 400.0 and gap > 14 + _left / 40.0
	for side in _sides:
		var rated: Array = []
		for man in side.men:
			if man.pf >= rules.foul_limit:
				man.on = false
				continue
			var need := man.want * (_elapsed + 75.0) / length - man.played + (man.energy - 1.0) * 240.0
			if man.on and not all_new:
				need += 40.0
			if closing:
				need = 500.0 - man.index * 60.0 + (man.energy - 1.0) * 200.0
			elif over:
				need = man.index * 60.0 if man.index < 12 else 0.0
			elif rules.in_trouble(_period, man.pf, _left):
				need -= 320.0
			rated.append([need, man])
			man.on = false
		rated.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		side.five.clear()
		var bigs := 0
		var guards := 0
		for entry: Array in rated:
			var man: Man = entry[1]
			var spots := 5 - side.five.size()
			if spots == 0:
				break
			if (man.kind == 2 and bigs >= 3) or (man.kind == 0 and guards >= 4):
				continue
			if spots == 1 and ((bigs == 0 and man.kind != 2) or (guards == 0 and man.kind != 0)):
				continue
			bigs += int(man.kind == 2)
			guards += int(man.kind == 0)
			side.five.append(man)
		for entry: Array in rated:
			if side.five.size() >= 5:
				break
			if not entry[1] in side.five:
				side.five.append(entry[1])
		side.five.sort_custom(func(a: Man, b: Man) -> bool: return a.player.height < b.player.height)
		side.iq = 0.0
		side.defense_iq = 0.0
		side.calm = 0.0
		side.handle = 0.0
		side.passing = 0.0
		side.steal = 0.0
		side.block = 0.0
		side.orb = 0.0
		side.drb = 0.0
		side.speed = 0.0
		var share := 1.0 / maxf(side.five.size(), 1.0)
		for man in side.five:
			man.on = true
			if _elapsed == 0.0:
				man.started = true
			side.iq += man.iq * share
			side.defense_iq += man.defense_iq * share
			side.calm += man.calm * share
			# The ball is mostly in the hands of those who handle it best.
			side.handle += man.handle * share * (1.6 if man.kind == 0 else (1.0 if man.kind == 1 else 0.4))
			side.passing += man.passing * share
			side.steal += man.steal * share
			side.block += maxf(man.block, -8.0) * share
			side.orb += man.orb * share
			side.drb += man.drb * share
			side.speed += man.speed * share


# --- A possession ---

func _spend(seconds: float) -> void:
	seconds = minf(seconds, _left)
	_left -= seconds
	_elapsed += seconds
	for side in _sides:
		var hard := 1.0 + (int(side.plan["pace"]) - 2) * 0.08 + (0.3 if int(side.plan["defense"]) == 3 else 0.0)
		for man in side.men:
			if man.on:
				man.played += seconds
				man.energy = maxf(man.energy - man.tired_by * seconds * hard, 0.3)
			elif man.energy < 1.0:
				man.energy = minf(man.energy + 0.0011 * seconds, 1.0)


func _possession(at: int) -> void:
	var us := _sides[at]
	var them := _sides[1 - at]
	us.possessions += 1
	var lead := us.points - them.points
	var late := rules.is_late(_period) and _left < 45.0
	# Behind with little time left, the defense has to stop the clock.
	if late and lead > 0 and lead <= 9 and _left > 2.0 and (lead > 2 or _left < 30.0):
		_spend(rng.randf_range(2.0, 6.0))
		var shooter := _pick_shooter(us)
		var fouler := them.five[rng.randi() % them.five.size()]
		_foul(them, fouler)
		_say(at, "%s is fouled to stop the clock" % shooter.player.short_name())
		_bonus(at, shooter, them)
		return
	var hold: float = HOLD * (QUICK_BY_PACE[int(us.plan["pace"])] * 0.62 + QUICK_BY_PACE[int(them.plan["pace"])] * 0.38) - us.speed * 0.03
	var fast := _break
	_break = false
	if fast:
		hold = 6.5
	elif rules.is_late(_period) and _left < 120.0 and lead < 0:
		hold *= 0.55
	elif rules.is_late(_period) and _left < 150.0 and lead > 0:
		hold *= 1.45
	if int(them.plan["defense"]) == 3 and not fast:
		hold *= 0.94
	if rules.is_pro:
		hold *= 0.84
	var second := false
	while true:
		var seconds := clampf(rng.randfn(hold, hold * 0.33), 2.0, rules.shot_clock)
		var last_shot := seconds >= _left
		_spend(seconds)
		# Losing the ball.
		var press := int(them.plan["defense"])
		var lose: float = TURNOVER * exp(-0.0125 * us.handle - 0.0085 * us.iq + 0.0105 * them.steal + 0.006 * them.defense_iq - 0.003 * us.calm) * [1.0, 0.93, 1.03, 1.2][press]
		if int(us.plan["pace"]) != 2:
			lose *= 1.0 + (int(us.plan["pace"]) - 2) * 0.025
		if second:
			lose *= 0.35
		if rng.randf() < lose:
			_turnover(at)
			return
		if last_shot and rng.randf() < 0.25:
			return
		# A foul away from the shot.
		var rough: float = FOUL * exp(-0.012 * them.defense_iq - 0.010 * them.calm + 0.004 * us.speed) * [1.0, 0.95, 0.86, 1.12][press]
		if not second and not last_shot and rng.randf() < rough:
			var fouler := _pick_defender(them)
			_foul(them, fouler)
			if them.fouls >= rules.bonus:
				var victim := _pick_shooter(us)
				_say(at, "Foul on %s, %s to the line" % [fouler.player.short_name(), victim.player.short_name()])
				if _bonus(at, victim, them):
					second = true
					hold = 6.0
					continue
				return
			_say(1 - at, "Foul on %s" % fouler.player.short_name())
			hold = 9.0
			continue
		if _shot(at, fast and not second, last_shot):
			second = true
			fast = false
			hold = 6.5
			if _left <= 0.4:
				return
			continue
		return


func _count_run(at: int, points: int) -> void:
	_sides[1 - at].against += points
	_sides[at].against = 0
	for side in 2:
		for man in _sides[side].five:
			man.pm += points if side == at else -points


## A coach stops the game when the other team has run away with it for a while. It gives everyone some breath.
## The breaks for television: the first stop under 16, 12, 8 and 4 minutes of a half. Later a watched game shows ads here.
func _media_break() -> bool:
	if _period > rules.periods or _media_done >= rules.media_marks.size() or _left > rules.media_marks[_media_done] or _left <= 0.4 or _break:
		return false
	while _media_done < rules.media_marks.size() and _left <= rules.media_marks[_media_done]:
		_media_done += 1
	_rest()
	_say(-1, MEDIA_BREAK)
	return true


## Everybody catches his breath, and a run is forgotten.
func _rest() -> void:
	for squad in _sides:
		squad.against = 0
		for man in squad.men:
			man.energy = minf(man.energy + 0.03, 1.0)


func _maybe_timeout(at: int) -> void:
	var side := _sides[at]
	if side.against < 9 or side.timeouts <= 0 or _left < 30.0:
		return
	side.timeouts -= 1
	_break = false
	_rest()
	_say(at, "Timeout, %s" % side.team.school)


func _turnover(at: int) -> void:
	var us := _sides[at]
	var them := _sides[1 - at]
	var total := 0.0
	var weights: Array[float] = []
	for man in us.five:
		var weight := (man.use * 0.6 + (0.7 if man.kind == 0 else 0.25)) * exp(-0.02 * man.handle - 0.012 * man.iq - 0.008 * man.calm)
		weights.append(weight)
		total += weight
	var loser := us.five[_draw(weights, total)]
	loser.tov += 1
	var luck := rng.randf()
	if luck < 0.55:
		total = 0.0
		weights.clear()
		for man in them.five:
			var weight := exp(0.038 * man.steal)
			weights.append(weight)
			total += weight
		var thief := them.five[_draw(weights, total)]
		thief.stl += 1
		_break = true
		_say(1 - at, "%s steals it from %s" % [thief.player.short_name(), loser.player.short_name()])
	elif luck < 0.66:
		_foul(us, loser)
		_say(at, "Offensive foul on %s" % loser.player.short_name())
	elif luck < 0.74:
		# About one a team a game, like in the live engine. Poor hands and heads lose more balls, so they travel more too.
		_say(at, "Traveling on %s" % loser.player.short_name())
	else:
		_say(at, "%s loses the ball" % loser.player.short_name())


## A shot and what comes of it. True when the shooting team has the ball again.
func _shot(at: int, fast: bool, last_shot: bool) -> bool:
	var us := _sides[at]
	var them := _sides[1 - at]
	var man := _pick_shooter(us)
	var place := us.five.find(man)
	var guard: Man = them.five[mini(place, them.five.size() - 1)]
	var lead := us.points - them.points
	var three_share := man.three_share
	var middle_share := man.middle_share
	var press := int(them.plan["defense"])
	match int(us.plan["shots"]):
		0:
			three_share *= 0.72
		2:
			three_share *= 1.3
			middle_share *= 0.7
	three_share *= [1.0, 1.13, 1.09, 0.93][press]
	if fast:
		three_share *= 0.6
		middle_share *= 0.35
	# Whoever keeps firing gets chased off the line.
	three_share *= exp(-0.16 * maxf(man.tpa - 5, 0.0))
	if _period >= 2 and _left < 90.0 and lead <= -3:
		three_share = minf(three_share * 1.9 + 0.1, 0.9)
	var luck := rng.randf()
	var kind := 3 if luck < three_share else (2 if luck < three_share + middle_share else 1)
	# What everything around the shot is worth.
	var chance := 0.0022 * us.iq + 0.0010 * man.iq + 0.0010 * us.passing - 0.0034 * them.defense_iq
	# The quicker team gets there first.
	chance += 0.0015 * (us.speed - them.speed)
	chance += man.night + us.night + us.edge - 0.075 * (1.0 - man.energy) + 0.03 * (1.0 - guard.energy)
	# A big lead makes one team ease off and the other try harder.
	chance -= clampf(lead, -24, 24) * 0.0014
	# Shots are harder for somebody who takes many.
	chance -= (man.use - 1.0) * 0.012
	if last_shot:
		chance -= 0.1
	var foul := 0.0
	var block := 0.0
	var way := 0
	match kind:
		3:
			chance += MAKE_THREE + man.three - 0.0013 * guard.guard - ((0.31 if us.plan["shots"] == 2 else 0.0) * 0.03)
			chance += [0.0, 0.008, 0.004, 0.012][press]
			foul = 0.016
			block = 0.012
		2:
			chance += MAKE_MIDDLE + man.middle - 0.0014 * guard.guard
			foul = 0.05
			block = 0.042
		_:
			way = _draw(man.ways, 1.0)
			if fast and way > 1:
				way = 0
			chance += MAKE_RIM + man.rim[way] + FINISH_EXTRA[way] - 0.0016 * them.block
			if way <= 1:
				# Past his own man first, and then the help.
				chance += 0.0009 * (man.drive - guard.quick) - 0.0007 * guard.guard - 0.0007 * guard.post
			else:
				chance += 0.0006 * (man.power - guard.power) - 0.0013 * guard.post
			chance += [0.0, -0.022, -0.012, 0.03][press] + (0.09 if fast else 0.0)
			foul = 0.228 * FINISH_FOUL[way]
			block = 0.098 * FINISH_BLOCK[way] * (0.4 if fast else 1.0)
	foul *= exp(-0.010 * them.defense_iq - 0.013 * guard.calm) * [1.0, 0.95, 0.85, 1.06][press]
	block *= exp(0.032 * them.block)
	if rng.randf() < foul:
		_foul(them, guard)
		var made := rng.randf() < chance * 0.42
		if made:
			_score(at, man, 3 if kind == 3 else 2, kind, way)
			_assist(at, man, kind)
			_big = "and one"
			_say(at, "And one! Foul on %s" % guard.player.short_name())
			return _free_throws(at, man, 1)
		_say(at, "%s is fouled on the shot by %s" % [man.player.short_name(), guard.player.short_name()])
		return _free_throws(at, man, 3 if kind == 3 else 2)
	man.fga += 1
	if kind == 3:
		man.tpa += 1
	if rng.randf() < block:
		var total := 0.0
		var weights: Array[float] = []
		for other in them.five:
			var weight := exp(0.088 * other.block)
			weights.append(weight)
			total += weight
		var blocker := them.five[_draw(weights, total)]
		blocker.blk += 1
		_say(1 - at, "%s blocks %s" % [blocker.player.short_name(), man.player.short_name()])
		return _rebound(at, 0.13)
	# A block already took some of the misses.
	if rng.randf() < clampf(chance / (1.0 - block), 0.04, 0.95):
		man.fga -= 1
		if kind == 3:
			man.tpa -= 1
		_score(at, man, 3 if kind == 3 else 2, kind, way)
		_assist(at, man, kind)
		return false
	_say(at, "%s misses %s" % [man.player.short_name(), ["", "at the rim", "a jumper", "a three"][kind]])
	if _left <= 0.4:
		return false
	return _rebound(at, 0.0)


func _score(at: int, man: Man, points: int, kind: int, way: int) -> void:
	man.fgm += 1
	man.fga += 1
	man.pts += points
	if points == 3:
		man.tpm += 1
		man.tpa += 1
	_sides[at].points += points
	_count_run(at, points)
	_big = "three" if points == 3 else ("dunk" if kind == 1 and way in [1, 2, 3] and "dunk" in str(Styles.FINISHES[way]) else "")
	var words: Array = FINISH_WORDS[way] if kind == 1 else ([["hits a jumper", "scores from mid-range", "knocks down the pull-up"], ["hits a three", "drills a three", "buries it from deep"]][kind - 2])
	_say(at, "%s %s" % [man.player.short_name(), words[rng.randi() % words.size()]])


func _assist(at: int, man: Man, kind: int) -> void:
	var us := _sides[at]
	if rng.randf() > [0.0, 0.43, 0.28, 0.77][kind] * exp(0.012 * us.passing + 0.004 * us.iq):
		return
	var total := 0.0
	var weights: Array[float] = []
	for other in us.five:
		var weight := 0.0 if other == man else exp(0.060 * other.passing) * (1.35 if other.kind == 0 else 1.0)
		weights.append(weight)
		total += weight
	var helper := us.five[_draw(weights, total)]
	helper.ast += 1
	if records:
		_log[-1][3] += ", from %s" % helper.player.short_name()


## Free throws in the bonus. True when the shooting team has the ball again.
func _bonus(at: int, man: Man, them: Squad) -> bool:
	if them.fouls < rules.bonus:
		return false
	if them.fouls < rules.double_bonus:
		if _throw(at, man):
			return _free_throws(at, man, 1)
		return _rebound(at, -0.14)
	return _free_throws(at, man, 2)


func _throw(at: int, man: Man) -> bool:
	man.fta += 1
	if rng.randf() < man.free - (1.0 - man.energy) * 0.04:
		man.ftm += 1
		man.pts += 1
		_sides[at].points += 1
		_count_run(at, 1)
		_say(at, "%s makes the free throw" % man.player.short_name())
		return true
	_say(at, "%s misses the free throw" % man.player.short_name())
	return false


func _free_throws(at: int, man: Man, count: int) -> bool:
	for i in count:
		if not _throw(at, man) and i == count - 1:
			return _rebound(at, -0.14)
	return false


## True when the shooting team gets it.
func _rebound(at: int, extra: float) -> bool:
	var us := _sides[at]
	var them := _sides[1 - at]
	var go := int(us.plan["boards"])
	var chance: float = 0.287 + (us.orb - them.drb + 6.0) * 0.0062 + [-0.045, 0.0, 0.042][go] + extra
	if int(them.plan["defense"]) == 2:
		chance += 0.028
	var ours := rng.randf() < clampf(chance, 0.04, 0.6)
	var side := us if ours else them
	var total := 0.0
	var weights: Array[float] = []
	for man in side.five:
		var weight := exp(0.042 * ((man.orb if ours else man.drb) - 58.0))
		weights.append(weight)
		total += weight
	var man := side.five[_draw(weights, total)]
	if ours:
		man.got_orb += 1
		_say(at, "%s gets the offensive rebound" % man.player.short_name())
	else:
		man.got_drb += 1
		# Crashing the boards leaves nobody at home.
		_break = rng.randf() < [0.05, 0.1, 0.19][go] * (1.0 + (int(them.plan["pace"]) - 2) * 0.25)
	return ours


func _foul(side: Squad, man: Man) -> void:
	side.fouls += 1
	man.pf += 1
	if man.pf >= rules.foul_limit:
		_say(man.side, "%s has fouled out" % man.player.short_name())
		_choose_fives(false)


func _pick_shooter(side: Squad) -> Man:
	var total := 0.0
	var weights: Array[float] = []
	for man in side.five:
		var weight := man.use * (0.6 + 0.4 * man.energy)
		weights.append(weight)
		total += weight
	return side.five[_draw(weights, total)]


func _pick_defender(side: Squad) -> Man:
	var total := 0.0
	var weights: Array[float] = []
	for man in side.five:
		var weight := exp(-0.022 * man.defense_iq - 0.020 * man.calm) * (1.25 if man.kind == 2 else 1.0)
		weights.append(weight)
		total += weight
	return side.five[_draw(weights, total)]


func _draw(weights: Array[float], total: float) -> int:
	var at := rng.randf() * total
	for i in weights.size():
		at -= weights[i]
		if at <= 0.0:
			return i
	return weights.size() - 1


func _say(side: int, text: String) -> void:
	if records:
		_log.append([maxi(_period, 1), ceili(_left), side, text, _sides[0].points, _sides[1].points, _sides[0].fouls, _sides[1].fouls, _sides[0].timeouts, _sides[1].timeouts, _big])
		_big = ""


func _write_box(result: GameResult) -> void:
	for index in 2:
		var side := _sides[index]
		var total := {"poss": side.possessions}
		for man in side.men:
			if man.played <= 0.0:
				continue
			var line := {"side": index, "name": man.player.short_name(), "pos": Team.SPOTS[man.index] if man.started and man.index < 5 else man.player.position, "gp": 1, "gs": int(man.started), "sec": roundi(man.played), "pts": man.pts, "fgm": man.fgm, "fga": man.fga, "tpm": man.tpm, "tpa": man.tpa, "ftm": man.ftm, "fta": man.fta, "orb": man.got_orb, "drb": man.got_drb, "ast": man.ast, "stl": man.stl, "blk": man.blk, "tov": man.tov, "pf": man.pf}
			result.box[str(man.player.id)] = line
			for key in Player.STATS:
				total[key] = int(total.get(key, 0)) + int(line[key])
		result.totals[index] = total
