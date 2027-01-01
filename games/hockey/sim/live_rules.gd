class_name LiveRules
extends RefCounted
## The rulebook of a game played live: how it goes on when it is tied, icing, shootouts, the goalie who comes off for a
## sixth skater, and when it is over. LiveGame asks it at a few marked places and knows nothing about it otherwise.
##
## Rules and choices are the older engine's (GameSim, SimMath, Lines, Tactics). What comes of them is up to the ice.

enum Stage {REGULATION, OVERTIME, SHOOTOUT, OVER}

const STEP := LiveGame.STEP
const BLUE := LiveGame.BLUE
const GOAL_LINE := LiveGame.GOAL_LINE
## The faceoff dots an icing is decided at.
const DOT := MatchDirector.END_DOT
## The crease, from the middle of the goal line: half as wide as it is, and how far out, in metres.
const CREASE := Vector2(1.22, 1.83)
## A defender this near a puck this slow, for this long, could have played it, in metres, m/s and seconds.
const PLAYABLE := 1.5
const PLAYABLE_SPEED := 13.0
const PLAYABLE_FOR := 0.15
## With this much of a lead to the dot a defender takes it easy, and with this much behind an attacker lets it go, in seconds.
const EASY := 0.9
const HOPELESS := 0.6
## A shift with three on the ice, in seconds.
const SHORT_SHIFT := 36.0
## How long before the end the goalie comes off, by how many goals they are behind, and what the plan changes about it.
## The same as in GameSim.
const PULLS: Array[float] = [0.0, 105.0, 165.0, 120.0]
const PLANS := {"normal": 0.0, "early": 60.0, "late": -55.0}
## How long an attempt in a shootout may take, and the wait between two.
const ATTEMPT_TIME := 14.0
const NEXT_SHOOTER := 6.0
const ROUNDS := 3
## The wait before a period, in seconds. Long enough to read a summary of the last one.
const BREAK := 9.0
## How long they celebrate before it is over.
const PARTY := 7.0
## What a shootout doesn't count towards.
const COUNTED: Array[String] = ["shots", "missed", "blocked", "attempts", "passes", "passes_made", "takeaways", "hits", "faceoffs", "offsides"]

var stage := Stage.REGULATION
var decided_in := "REG"
## The side whose puck is on its way to an icing, or -1.
var icing := -1
## Whether the last whistle was for icing, and the side that may not change because of it, or -1.
var was_icing := false
var kept := -1
var icings: Array[int] = [0, 0]
## Whose goalie is off for a sixth skater because they are behind.
var goalie_out: Array[bool] = [false, false]
## The shootout: how it went for each side, whose turn it is and who goes.
var results: Array = [[], []]
var turn := 0
var shooter: LiveGame.Man
## What happened, for whoever measures: waved off and why, regroups and so on.
var counts := {}

var game: LiveGame:
	get:
		return _game.get_ref() if _game else null

var _game: WeakRef
var _rules := {}
var _extra := 0
var _men: Array[Dictionary] = [{}, {}]
var _own_role := {}
var _threes: Array = [[], []]
var _three: Array[int] = [0, 0]
var _scorers: Array = [[], []]
var _order: Array = [[], []]
var _plans: Array[String] = ["normal", "normal"]
var _next_look := 0.0

## Who last touched the puck and where, as the linesman remembers it.
var _by: LiveGame.Man
var _from := 0.0
var _crossed := false
var _first := -1
var _near := 0.0
var _judged := false
var _look_again := 0.0

var _regroup_until := -1.0
var _regroup_by: LiveGame.Man
var _asked_at := -1.0
var _pace := 1.0

var _live_attempt := false
var _began := 0.0
var _shot_at := -1.0
var _lost_for := 0.0
var _events_from := 0
var _move := {}
var _frozen := {}
var _passes_through := false
var _hero: LiveGame.Man
var _end_why := ""
var _winner := -1
var _ended := 0
var _on_break := false
## Fouls and the box, when the build has them (LivePenalties). Null otherwise.
var _pens: Object


func setup(of: LiveGame, rules: Dictionary) -> void:
	_game = weakref(of)
	_rules = rules
	_pens = of.get("pens")


## Tells it who is dressed. Call it for each side before anyone goes on.
func dress(side: int, lineup: Dictionary) -> void:
	var squad := game.sides[side]
	for unit: Array in squad.lines + squad.pairs:
		for man: LiveGame.Man in unit:
			_men[side][man.player.id] = man
			_own_role[man] = man.role
	var units := Lines.special_units(squad.team, lineup)
	for unit: Array in units["threes"]:
		var three := _men_of(side, unit)
		if three.size() == 3:
			_threes[side].append(three)
	for unit: Array in units["power"]:
		_scorers[side].append_array(_men_of(side, unit))
	_order[side] = _men_of(side, SimMath.shootout_order(lineup, PuckBattle.scale(_rules) > 0.0))
	# Every skater has to go before anybody goes again: the defensemen come after the forwards.
	var back: Array = []
	for unit: Array in squad.pairs:
		back.append_array(unit)
	back.sort_custom(func(one: LiveGame.Man, two: LiveGame.Man) -> bool: return one.player.rating("shooting") > two.player.rating("shooting"))
	for man: LiveGame.Man in back:
		if not man in _order[side]:
			_order[side].append(man)
	if side == 1:
		for i in 2:
			_plans[i] = str(Tactics.plan_for(game.sides[i].team, game.sides[1 - i].team).get("pull_goalie", "normal"))


func _men_of(side: int, players: Array) -> Array:
	return players.filter(func(player: Player) -> bool: return player != null and _men[side].has(player.id)).map(func(player: Player) -> LiveGame.Man: return _men[side][player.id])


# --- What others may ask ---

func is_threes() -> bool:
	return stage == Stage.OVERTIME and int(_rules.get("overtime_skaters", 5)) < 5


func in_shootout() -> bool:
	return stage == Stage.SHOOTOUT


## Nobody in the net: off for a sixth skater, whoever took him off.
func net_empty(side: int) -> bool:
	return not game.sides[side].goalie in game.sides[side].on


## Whether this side plays with fewer because of a penalty. Even strength as long as nobody calls any.
func is_short_handed(side: int) -> bool:
	return _pens != null and bool(_pens.is_killing(side))


func _is_barred(man: LiveGame.Man) -> bool:
	return man.hurt or (_pens != null and bool(_pens.is_barred(man)))


## Whether this side has somebody on for the goalie for the rest of the game, and not for a delayed call.
func pulls_goalie(side: int) -> bool:
	return goalie_out[side]


## Whether penalties have a say in who is on the ice now.
func has_fouls() -> bool:
	return stage == Stage.REGULATION or stage == Stage.OVERTIME


## Nobody sits in the box any more: a shootout or the end.
func _empty_box() -> void:
	if _pens == null:
		return
	for side in 2:
		_order[side] = _order[side].filter(func(man: LiveGame.Man) -> bool: return not _is_barred(man))
		_pens.goalie_off[side] = false
	_pens.box.clear()
	_pens.pending.clear()
	_pens.called.clear()


## Whether a period has just ended, for the first moments of the wait before the next one. The scoreboard still shows the old one.
func is_break() -> bool:
	return _on_break and game.phase == LiveGame.Phase.WAIT and game._wait > 3.0


func period_shown() -> int:
	return _ended if is_break() else game.period


## "EV", "PP" or "SH" for a goal by this side now. Goalies and whoever plays instead of one don't count.
func strength_of_goal(side: int) -> String:
	if is_short_handed(1 - side) and not is_short_handed(side):
		return "PP"
	return "SH" if is_short_handed(side) and not is_short_handed(1 - side) else "EV"


func period_text() -> String:
	if stage == Stage.SHOOTOUT or decided_in == "SO":
		return "SO"
	var extra := period_shown() - game.periods
	if extra <= 0:
		return "P%d" % period_shown()
	return "OT" if extra == 1 else "%dOT" % extra


## Everything the graphics may want to know. Plain data.
func facts() -> Dictionary:
	var goals: Array = game.stats["goals"]
	return {
		"stage": ["regulation", "overtime", "shootout", "over"][stage], "period_text": period_text(), "clock_runs": game.phase == LiveGame.Phase.PLAY and not in_shootout(),
		"icing": icing, "goalie_out": [net_empty(0), net_empty(1)], "skaters": [_skaters(0), _skaters(1)], "decided_in": decided_in,
		"winner": (0 if goals[0] > goals[1] else 1) if stage == Stage.OVER and goals[0] != goals[1] else -1,
		"shootout": {"round": results[turn].size() + 1, "side": turn, "shooter": shooter.player.id if shooter else 0, "results": results.duplicate(true)} if stage == Stage.SHOOTOUT or decided_in == "SO" else {},
	}


func _skaters(side: int) -> int:
	return game.sides[side].on.filter(func(man: LiveGame.Man) -> bool: return man.role != "G").size()


# --- Periods ---

func end_period() -> void:
	if stage == Stage.SHOOTOUT or stage == Stage.OVER:
		return
	_settle_flying_shot()
	icing = -1
	_ended = game.period
	_on_break = true
	game._note("period_end", -1, null)
	if game.period < game.periods:
		_begin_period(game.period + 1, game.period_length, BREAK)
		return
	var goals: Array = game.stats["goals"]
	if goals[0] != goals[1]:
		_win(0 if goals[0] > goals[1] else 1, game.sides[0 if goals[0] > goals[1] else 1].goalie)
		return
	var minutes := float(_rules.get("overtime_minutes", 0))
	if minutes > 0.0 and (_extra == 0 or bool(_rules.get("endless_overtime", false))):
		_extra += 1
		stage = Stage.OVERTIME
		for i in 2:
			goalie_out[i] = false
		if _pens:
			# With three on, a penalty gives the others a man more.
			_pens.full = 3 if is_threes() else 5
		_begin_period(game.periods + _extra, minutes * 60.0, BREAK)
		game._note("overtime", -1, null, {"number": _extra, "skaters": int(_rules.get("overtime_skaters", 5))})
	elif bool(_rules.get("shootout", false)) and not _order[0].is_empty() and not _order[1].is_empty():
		_begin_shootout()
	else:
		_win(-1, null)


## A shot that was past the goalie when the horn went never got there.
func _settle_flying_shot() -> void:
	if game._shot.get("in", false):
		game.stats["shots"][(game._shot["by"] as LiveGame.Man).side] -= 1
		game._shot = {}


func _begin_period(number: int, seconds: float, wait: float) -> void:
	game.period = number
	game.period_length = seconds
	game.played = 0.0
	game._slides = true
	game.coach.new_period()
	game._set_faceoff(Vector2.ZERO, wait)


## A goal has just gone in, and the book has it. Returns true when that was the end of it.
func scored(side: int, by: LiveGame.Man) -> bool:
	icing = -1
	if stage != Stage.OVERTIME:
		return false
	decided_in = "OT"
	_win(side, by if by and by.side == side else game.sides[side].goalie)
	return true


## It is decided. They celebrate for a moment, and then it is over.
func _win(side: int, hero: LiveGame.Man) -> void:
	# The last attempt of a shootout goes past the box score like the others.
	game.book.read(false)
	stage = Stage.OVER
	_empty_box()
	icing = -1
	_hero = hero
	_winner = side
	goalie_out = [false, false]
	game._note("won", side, hero if side >= 0 else null, {"decided_in": decided_in})
	var there := game.puck_at()
	game._slides = not game.puck.in_net
	_passes_through = true
	game._set_faceoff(there, PARTY, game.puck.in_net)
	_passes_through = false
	game._patience = 0.0


## While play is stopped: true when they have something else to do than line up for a faceoff.
func lines_up() -> bool:
	if stage != Stage.OVER:
		return false
	for man in game.men:
		if man.leaving:
			continue
		man.look = Vector2.ZERO
		if _hero == null or man.side != _hero.side:
			# They have lost. They drift towards their bench.
			game._go(man, game._bench_spot(man) + Vector2(0, 2.5 + 1.2 * float(man.player.id % 4)), 2.6)
		elif man == _hero:
			if man.role == "G":
				game._go(man, game.net_of(man.side) + Vector2(game.dir(man.side) * 3.0, 0), 2.0)
			else:
				# Off to the side with his arms up, and the others after him.
				var way := signf(man.pos.y) if absf(man.pos.y) > 0.5 else 1.0
				game._go(man, Vector2(clampf(man.pos.x, -22.0, 22.0) - game.dir(man.side) * 0.5, way * 9.5), 4.5)
		else:
			var ring := Vector2.from_angle(float(man.player.id * 7 % 12) / 12.0 * TAU) * 1.25
			game._go(man, _hero.pos + ring, 6.5)
			man.look = _hero.pos - man.pos
	return true


## The wait is over. True when it isn't a faceoff that follows.
func drops() -> bool:
	was_icing = false
	kept = -1
	_on_break = false
	forget_touches()
	if stage == Stage.OVER:
		game.phase = LiveGame.Phase.OVER
		var goals: Array = game.stats["goals"]
		game._note("final", -1, null, {"decided_in": decided_in, "winner": -1 if goals[0] == goals[1] else (0 if goals[0] > goals[1] else 1)})
		return true
	if stage == Stage.SHOOTOUT:
		_start_attempt()
		return true
	return false


# --- Who goes on ---

## The next faceoff is about to be set up there.
func at_stop(spot: Vector2) -> void:
	icing = -1
	for i in 2:
		var start := _pull_time(i)
		if goalie_out[i] and (start <= 0.0 or _left() >= start or (spot.x * game.dir(i) < BLUE and _left() > 8.0)):
			# Behind no longer, or a faceoff that isn't in the other end: he goes back in until they have the puck again.
			_change_goalie(i, false)
		elif not goalie_out[i] and start > 0.0 and _left() < start and spot.x * game.dir(i) > BLUE and stage == Stage.REGULATION:
			_change_goalie(i, true)


## Whether a side may put fresh legs on at this whistle.
func may_change(side: int) -> bool:
	return side != kept


## Everybody who goes on for this side, or nothing for the usual line and pair with the goalie.
func on_ice(side: int, now: Array[LiveGame.Man]) -> Array[LiveGame.Man]:
	var all: Array[LiveGame.Man] = []
	var squad := game.sides[side]
	for man: LiveGame.Man in _own_role:
		if man.side == side:
			man.role = _own_role[man]
	if stage == Stage.OVER:
		# Whoever is out there stays, and when it took more than sixty minutes the winners' bench joins them.
		all.assign(now)
		if side == _winner and decided_in != "REG":
			for man: LiveGame.Man in (squad.lines[squad.line] as Array) + (squad.pairs[squad.pair] as Array):
				if not man in all:
					all.append(man)
	elif stage == Stage.SHOOTOUT:
		if side == turn and shooter:
			shooter.role = "LW"
			all.append(shooter)
		all.append(squad.goalie)
	elif is_threes() and not _threes[side].is_empty():
		var unit: Array = _threes[side][_three[side] % _threes[side].size()]
		for man: LiveGame.Man in unit:
			all.append(man if not _is_barred(man) else _stand_in(side, unit, all))
		# Nobody goes off with the puck on his stick, as when a penalty runs out and they are three again.
		var keeps := game.owner if game.phase == LiveGame.Phase.PLAY else null
		if keeps and keeps in now and keeps.role != "G" and not keeps in all and not _is_barred(keeps):
			all[2 if _own_role[keeps] in ["LD", "RD"] else 1] = keeps
		unit = all.duplicate()
		var centre: LiveGame.Man = unit[0]
		for man: LiveGame.Man in unit:
			if man.role in ["C", "LW", "RW"] and man.player.rating("faceoffs") > centre.player.rating("faceoffs"):
				centre = man
		# Someone always stays back: with a forward standing in for a defender in the box, the third man may be the centre.
		var back: LiveGame.Man = unit[2] if centre != unit[2] else unit[1]
		for man: LiveGame.Man in unit:
			man.role = "C" if man == centre else ("LD" if man == back else "LW")
		all.append(squad.goalie)
	elif goalie_out[side]:
		for man: LiveGame.Man in game.coach.healthy(side, game.coach.five(side)):
			all.append(man)
		var sixth := sixth_skater(side, all)
		if sixth:
			sixth.role = "X"
			all.append(sixth)
	return all


## For one who sits in the box: the best of his kind who is in neither.
func _stand_in(side: int, unit: Array, taken: Array[LiveGame.Man]) -> LiveGame.Man:
	var squad := game.sides[side]
	for group: Array in [_scorers[side], _order[side]] + squad.pairs + squad.lines:
		for man: LiveGame.Man in group:
			if not man in unit and not man in taken and not _is_barred(man):
				return man
	return unit[0]


## Whoever goes on for the goalie: the best scorer who isn't out there already.
func sixth_skater(side: int, others: Array[LiveGame.Man]) -> LiveGame.Man:
	for man: LiveGame.Man in _scorers[side] + _order[side]:
		if not man in others and not _is_barred(man) and _own_role[man] in ["C", "LW", "RW"]:
			return man
	return null


## Fresh legs at a whistle with three on the ice. False when lines and pairs change as usual.
func next_shift(side: int) -> bool:
	if not is_threes() or _threes[side].is_empty():
		return stage == Stage.SHOOTOUT or stage == Stage.OVER
	if (_threes[side][_three[side]][0] as LiveGame.Man).shift > SHORT_SHIFT * 0.5:
		_three[side] = (_three[side] + 1) % _threes[side].size()
	return true


## On the fly. True when it has been dealt with here.
func changes() -> bool:
	if stage == Stage.SHOOTOUT:
		return true
	if not is_threes():
		return false
	for i in 2:
		if _pens and _pens.changes(game, i):
			continue
		if _threes[i].size() < 2 or game.owner == null or game.owner.side != i or game.owner.doing != "" or game.puck_at().x * game.dir(i) < -4.0:
			continue
		var unit: Array = _threes[i][_three[i]]
		if game.sticks.plays_on(game, unit, SHORT_SHIFT):
			continue
		if (unit[0] as LiveGame.Man).shift > SHORT_SHIFT and (not game.owner in unit or game.owner.role == "G"):
			_three[i] = (_three[i] + 1) % _threes[i].size()
			game._change_over(game.sides[i])
		elif (unit[0] as LiveGame.Man).shift > SHORT_SHIFT and game.puck_at().x * game.dir(i) < BLUE and game._room(game.owner) > 5.0:
			# With three on, the one with the puck is always one of them: he keeps it, and the others go.
			_swap_two(i, unit)
	return true


## The two without the puck change for the next unit's, and the one with it joins that one.
func _swap_two(side: int, unit: Array) -> void:
	var next: int = (_three[side] + 1) % _threes[side].size()
	var fresh: Array = _threes[side][next]
	var stays := game.owner
	var place := unit.find(stays)
	var other: LiveGame.Man = fresh[place]
	# The units swap one man, for good: he plays on with them, and his man there goes with the others next time.
	fresh[place] = stays
	unit[place] = other
	_three[side] = next
	# Not nought: he has been out there, so nobody counts him as a man too many.
	stays.shift = 4.0
	game._put_on(game.sides[side])


# --- The goalie comes off ---

func _left() -> float:
	return game.period_length - game.played


func _pull_time(side: int) -> float:
	if stage != Stage.REGULATION or game.period < game.periods:
		return 0.0
	var behind := int(game.stats["goals"][1 - side]) - int(game.stats["goals"][side])
	return 0.0 if behind < 1 or behind >= PULLS.size() else PULLS[behind] + float(PLANS.get(_plans[side], 0.0))


func _change_goalie(side: int, out: bool) -> void:
	goalie_out[side] = out
	game._note("goalie_pulled" if out else "goalie_back", side, game.sides[side].goalie)
	if out:
		game._note("tell", side, null, {"text": "%s PULL THEIR GOALIE" % game.sides[side].team.id})


func _think_about_goalies() -> void:
	if stage != Stage.REGULATION or game.period < game.periods or game.clock < _next_look:
		return
	_next_look = game.clock + 0.25
	for i in 2:
		var start := _pull_time(i)
		if goalie_out[i]:
			if start <= 0.0 or _left() >= start:
				_change_goalie(i, false)
				game._put_on(game.sides[i])
		elif start > 0.0 and _left() < start and game.owner and game.owner.side == i and game.owner.role != "G" and game.puck_at().x * game.dir(i) > -BLUE and not is_short_handed(i):
			_change_goalie(i, true)
			game._put_on(game.sides[i])


## A shot at a net with nobody in it. False when somebody is, and he has to deal with it.
func empty_net_shot(at: Vector2, speed: Vector2) -> bool:
	var shot := game._shot
	var by: LiveGame.Man = shot["by"]
	if not net_empty(1 - by.side):
		return false
	var towards := game.dir(by.side)
	if shot["settled"]:
		if not shot.get("in", false) and (speed.length() < 6.0 or absf(at.x) > GOAL_LINE + 0.4) or game.clock - float(shot["time"]) > 6.0:
			if shot.get("in", false):
				# It never got there after all.
				game.stats["shots"][by.side] -= 1
				game.stats["missed"][by.side] += 1
			game._shot = {}
		return true
	var gap := (game.net_of(1 - by.side).x - at.x) * towards
	if speed.x * towards < 2.0 or gap < 0.0:
		game.stats["missed"][by.side] += 1
		shot["settled"] = true
	elif gap / (speed.x * towards) < 0.12:
		var time := gap / (speed.x * towards)
		shot["settled"] = true
		shot["beaten"] = true
		if absf(at.y + speed.y * time) < PuckMotion.GOAL_HALF_WIDTH and game.puck.pos.y + game.puck.vel.y * time < PuckMotion.GOAL_HEIGHT:
			shot["in"] = true
			game.stats["shots"][by.side] += 1
		else:
			shot["wide"] = true
			game.stats["missed"][by.side] += 1
	return true


# --- Icing ---

## Once a step while the puck is in play, after everything else has happened.
func watch() -> void:
	if game.phase != LiveGame.Phase.PLAY:
		return
	if stage == Stage.SHOOTOUT:
		_watch_attempt()
		return
	_think_about_goalies()
	_watch_icing()


func forget_touches() -> void:
	_by = null
	icing = -1
	_judged = false


## A penalty takes the place of an icing: both teams may change.
func forget_icing() -> void:
	kept = -1
	was_icing = false


func _watch_icing() -> void:
	var by := _toucher()
	if by:
		_by = by
		_from = game.puck.pos.x
		if icing >= 0:
			_wave_off("played")
		_judged = false
		return
	if _by == null or _judged or game.puck.in_net:
		return
	var side := _by.side
	var ahead := game.dir(side)
	var x := game.puck.pos.x * ahead
	if icing < 0:
		if _from * ahead >= 0.0 or x < 0.0 or game.clock < _look_again:
			return
		# Over the red line, from his own side of it. Is it going all the way?
		_look_again = game.clock + 0.2
		if is_short_handed(side) or not _gets_there(ahead):
			return
		icing = side
		_crossed = false
		_first = -1
		_near = 0.0
		counts["possible"] = int(counts.get("possible", 0)) + 1
	var at := game.puck_at()
	if not _crossed:
		if x > GOAL_LINE - CREASE.y and absf(at.y) < CREASE.x:
			_wave_off("crease")
			return
		if game.puck_speed().x * ahead < 0.5 and x < GOAL_LINE:
			# It has died, or come back off something.
			_wave_off("short")
			return
		var near := false
		for man in game.sides[1 - side].on:
			if man.role != "G" and man.down <= 0.0 and man.busy_until <= game.clock and man.pos.distance_to(at) < PLAYABLE \
					and game.puck_speed().length() < PLAYABLE_SPEED and game.puck.pos.y < 0.5:
				near = true
		_near = _near + STEP if near else 0.0
		if _near >= PLAYABLE_FOR:
			_wave_off("playable")
			return
		_crossed = x > GOAL_LINE
	if _first < 0:
		# The race is to the dots. The one who has to get there for the icing wins a tie.
		for i: int in [side, 1 - side]:
			for man in game.sides[i].on:
				if man.role != "G" and man.down <= 0.0 and man.pos.x * ahead >= DOT.x:
					_first = i
	if _crossed and _first == side:
		_wave_off("beaten")
	elif _crossed and _first == 1 - side:
		_call_icing(side)


func _wave_off(why: String) -> void:
	counts["waved_" + why] = int(counts.get("waved_" + why, 0)) + 1
	if why != "played" or _crossed:
		game._note("icing_waved_off", icing, _by, {"why": why})
	icing = -1
	_judged = true


func _call_icing(side: int) -> void:
	icings[side] += 1
	was_icing = true
	kept = side
	game._note("icing", side, _by)
	game._slides = true
	# In their own end. The other side picks the dot: the one its centre likes better.
	var across := 1.0
	for man in game.sides[1 - side].on:
		if man.role == "C":
			across = man.hand * game.dir(man.side)
	game._set_faceoff(Vector2(-game.dir(side) * DOT.x, across * DOT.y), 6.5)


## Whoever touched the puck in this step, or null.
func _toucher() -> LiveGame.Man:
	if game.owner:
		return game.owner
	match game._why:
		"poke":
			return game._stripped_by
		"block":
			return _man_of(game.events[-1])
		"goalie", "save":
			return game.sides[0 if game.puck.pos.x * game.dir(0) < 0.0 else 1].goalie
	for man in game.men:
		if man.role != "G" and (man.tried_at == game.clock or man.kicked_at == game.clock):
			return man
	return null


func _man_of(event: Dictionary) -> LiveGame.Man:
	var side := int(event["side"])
	return _men[side].get(int(event["player"]), game.sides[side].goalie) if side >= 0 else null


## Whether the puck will get over the far goal line if nobody touches it.
func _gets_there(ahead: float) -> bool:
	for spot in PuckMotion.foresee(game.puck.pos, game.puck.vel, 5.0):
		if spot.x * ahead > GOAL_LINE:
			return true
	return false


## The race on a possible icing. True when he has been told where to go.
func races(man: LiveGame.Man) -> bool:
	if icing < 0 or _judged:
		return false
	var ahead := game.dir(icing)
	var line := Vector2((DOT.x + 1.0) * ahead, clampf(game.puck.pos.z, -9.0, 9.0) * 0.8)
	var mine := maxf((DOT.x - man.pos.x * ahead), 0.0) / maxf(man.top() * 0.75 + man.vel.x * ahead * 0.35, 2.0)
	var theirs := INF
	for other in game.sides[1 - man.side].on:
		if other.role != "G" and other.down <= 0.0:
			theirs = minf(theirs, maxf((DOT.x - other.pos.x * ahead), 0.0) / maxf(other.top() * 0.75 + other.vel.x * ahead * 0.35, 2.0))
	if _first >= 0 and _first != man.side and man.side == icing:
		game._go(man, line, man.top() * 0.4)
	elif man.side == icing:
		# Is there anything in it for him? If not, he saves his legs.
		game._go(man, line, man.top() * (0.45 if mine > theirs + HOPELESS + 0.3 * man.player.tendency("physical") else 1.0), false)
	elif mine <= 0.0:
		return false
	else:
		game._go(man, line, man.top() * (0.7 if mine < theirs - EASY else 1.0), false)
	man.look = game.puck_at() - man.pos if man.vel.length() < 3.0 else Vector2.ZERO
	return true


## About to send it down the ice with nobody to give it to: whether this is the moment. Everybody knows where the red line is.
func may_dump(man: LiveGame.Man) -> bool:
	var ahead := man.pos.x * game.dir(man.side)
	if is_threes():
		# Nobody gives it away with this much room. Only in real trouble in his own end.
		if ahead < -BLUE and game._room(man) < 1.4:
			return true
		_regroup(man)
		return false
	if ahead > -9.0 and ahead < 0.3 and not is_short_handed(man.side) and game._room(man) > 1.3 and man.vel.x * game.dir(man.side) > 2.0:
		# A few strides more and it is no icing.
		man.think_at = game.clock + 0.1
		counts["gains_line"] = int(counts.get("gains_line", 0)) + 1
		return false
	return true


## How he sends it down the ice: { way, speed, height }. Nothing means the usual way, from past the red line.
func dump_way(man: LiveGame.Man) -> Dictionary:
	var forward := game.dir(man.side)
	var ahead := game.puck.pos.x * forward
	var wall := signf(man.pos.y) if absf(man.pos.y) > 1.0 else (1.0 if game._rng.randf() < 0.5 else -1.0)
	if ahead >= 0.0:
		return {}
	if is_short_handed(man.side):
		# Killing a penalty: as far as it goes.
		return {"way": Vector2(forward, wall * game._rng.randf_range(0.05, 0.3)), "speed": game._rng.randf_range(22.0, 28.0)}
	# He wants it out and no farther than it has to go. In trouble, or without a head for it, he just gets rid of it.
	var trouble := clampf((2.2 - game._room(man)) / 2.2, 0.0, 1.0)
	if game._rng.randf() < clampf(0.16 + 0.34 * trouble - 0.12 * man.decides, 0.04, 0.6):
		counts["just_out"] = int(counts.get("just_out", 0)) + 1
		return {"way": Vector2(forward, wall * game._rng.randf_range(0.05, 0.45)), "speed": game._rng.randf_range(17.0, 24.0)}
	# Off the boards or the glass, to die in the neutral zone or short of their net.
	var far := game._rng.randf_range(4.0, 20.0) - ahead
	return {"way": Vector2(forward, wall * game._rng.randf_range(0.2, 0.55)), "speed": clampf(PuckMotion.slide_speed(far, far / 7.0) if far < 40.0 else 14.0, 8.0, 15.0)}


# --- With room to skate, and with nobody in the net ---

## Where somebody without the puck goes, or INF for the usual place.
func open_spot(man: LiveGame.Man, inside: bool) -> Vector2:
	var forward := game.dir(man.side)
	var at := game.puck_at()
	var strong := signf(at.y) if absf(at.y) > 0.5 else 1.0
	if man.role == "X":
		# The sixth skater goes to the net.
		return Vector2((GOAL_LINE - 1.9) * forward, strong * 1.4) if inside else Vector2(clampf(at.x * forward + 7.0, -GOAL_LINE + 4.0, GOAL_LINE - 5.0) * forward, -strong * 4.0)
	if not is_threes():
		return Vector2.INF
	# Two of them, wherever they play: one stays high for the way back, the other goes where the room is.
	var mate: LiveGame.Man
	for other in game.sides[man.side].on:
		if other != man and other != game.owner and other.role != "G":
			mate = other
	var high := mate == null or man.role == "LD" or (mate.role != "LD" and man.pos.x * forward < mate.pos.x * forward)
	var sway := sin(game.clock * 0.55 + float(man.player.id % 7))
	if inside:
		return Vector2((BLUE + 4.5 + sway) * forward, -strong * (3.5 + 2.0 * sway)) if high else Vector2((GOAL_LINE - 6.5 + 2.5 * sway) * forward, -strong * 4.5)
	if game.clock < _regroup_until:
		return Vector2((at.x * forward - 5.0) * forward, -strong * 5.0) if high else Vector2(minf(at.x * forward + 3.0, BLUE - 3.0) * forward, -strong * 9.0)
	return Vector2((at.x * forward - 5.0) * forward, -strong * 4.0) if high else Vector2((at.x * forward + 6.0) * forward, -strong * 8.0)


## Where he skates with the puck when the game is a special one, or INF. The speed for it is in pace().
func carry_way(man: LiveGame.Man) -> Vector2:
	if stage == Stage.SHOOTOUT:
		return _attempt_way(man)
	if man == _regroup_by and game.clock < _regroup_until:
		_pace = 0.8
		var forward := game.dir(man.side)
		# Back towards his own end in a wide turn, to come again with speed.
		return Vector2(-10.0 * forward, (signf(man.pos.y) if absf(man.pos.y) > 0.5 else man.hand) * -4.0)
	return Vector2.INF


func pace() -> float:
	return _pace


func _regroup(man: LiveGame.Man) -> void:
	if game.clock < _regroup_until or man.pos.x * game.dir(man.side) > BLUE - 1.0 or man.pos.x * game.dir(man.side) < -BLUE:
		return
	_regroup_by = man
	_regroup_until = game.clock + game._rng.randf_range(1.6, 2.6)
	counts["regroups"] = int(counts.get("regroups", 0)) + 1


## He looks up and makes up his mind. True when he has, and needn't think any further.
func decides(man: LiveGame.Man) -> bool:
	if stage == Stage.SHOOTOUT:
		_decide_attempt(man)
		return true
	var forward := game.dir(man.side)
	var ahead := man.pos.x * forward
	if net_empty(1 - man.side) and ahead > -GOAL_LINE + 5.0:
		var lane := game._shot_lane(game.puck_at(), man.side)
		var far := game.puck_at().distance_to(game.net_of(1 - man.side))
		# From past the red line nothing can go wrong. From farther back a miss is an icing, and a smart one waits.
		var eager := 0.2 if ahead > 0.0 else clampf(0.05 - 0.04 * man.decides, 0.0, 0.12)
		if far < 14.0:
			eager = 0.95
		if absf(game.puck_at().y) < maxf(far, 3.0) and ahead < GOAL_LINE - 1.0 and game._rng.randf() < eager * lane:
			game._set_to(man, "shoot", null, 0.35)
			counts["empty_net_tries"] = int(counts.get("empty_net_tries", 0)) + 1
			return true
	if is_threes() and ahead > -5.0 and ahead < BLUE - 2.0 and game.clock > _regroup_until + 1.5 and man.got_at != _asked_at:
		# Two or more waiting for him at the line: rather than throw it away he turns back and they come again.
		_asked_at = man.got_at
		var waiting := 0
		for other in game.sides[1 - man.side].on:
			if other.role != "G" and (other.pos.x - man.pos.x) * forward > 0.0:
				waiting += 1
		if waiting >= 2 and game._rng.randf() < 0.35 + 0.1 * man.decides - 0.15 * man.player.tendency("risk"):
			_regroup(man)
			return true
	return false


## How much he feels like shooting compared with five on five: with three on a poor shot only gives it away.
func shot_appetite(odds: float) -> float:
	return smoothstep(0.02, 0.08, odds) if is_threes() else 1.0


# --- The shootout ---

func _begin_shootout() -> void:
	# Whatever happened right at the horn still counts.
	game.book.read(false)
	stage = Stage.SHOOTOUT
	_empty_box()
	goalie_out = [false, false]
	game.book.result.decided_in = "SO"
	for key in COUNTED:
		_frozen[key] = (game.stats[key] as Array).duplicate()
	game.period = game.periods + _extra + 1
	# There is no clock.
	game.period_length = 0.001
	game.played = 0.0
	turn = 0
	shooter = _order[0][0]
	game._note("shootout", -1, null)
	game._slides = true
	_line_up_next(BREAK, false)


func _line_up_next(wait: float, puck_stays: bool) -> void:
	_live_attempt = false
	_passes_through = true
	game._set_faceoff(Vector2.ZERO, wait, puck_stays)
	_passes_through = false


## Where somebody waits for the next faceoff in a special game, or INF.
func place(man: LiveGame.Man) -> Vector2:
	if man.role == "G":
		return Vector2.INF
	var back := -game.dir(man.side)
	if stage == Stage.SHOOTOUT:
		return Vector2(back * 6.0, 1.5 * man.hand)
	if man.role == "X":
		return game._spot + Vector2(back * 2.6, -signf(game._spot.y if game._spot.y != 0.0 else 1.0) * 2.4)
	return Vector2.INF


func _start_attempt() -> void:
	game.phase = LiveGame.Phase.PLAY
	game.played = 0.0
	game.owner = null
	game._free_for = 0.0
	game._dropped_at = game.clock
	game.puck.launch(Vector3(0, 0, 0), Vector3.ZERO)
	game.puck.trail = PackedVector3Array([game.puck.pos, game.puck.pos])
	_live_attempt = true
	_began = game.clock
	_shot_at = -1.0
	_lost_for = 0.0
	_events_from = game.events.size()
	shooter.shift = 0.0
	shooter.busy_until = game.clock
	shooter.think_at = game.clock
	# He knows what he is going to do. The goalie doesn't.
	var rng := game._rng
	var dekes := PuckBattle.scale(_rules) > 0.0 and PuckBattle.dekes_in_shootout(shooter.player)
	if rng.randf() < 0.2:
		dekes = not dekes
	_move = {
		"dekes": dekes, "wide": rng.randf_range(1.5, 5.0) * (1.0 if rng.randf() < 0.5 else -1.0), "from": rng.randf_range(3.5, 7.0),
		"cut": rng.randf_range(4.6, 6.0), "aside": rng.randf_range(0.6, 2.2) * (1.0 if rng.randf() < 0.5 else -1.0), "slow": rng.randf_range(0.46, 0.58) if dekes else rng.randf_range(0.55, 0.78),
	}
	game._note("shootout_attempt", turn, shooter, {"round": results[turn].size() + 1, "dekes": dekes})


## His way in: out to one side, back to the middle, and then a shot or across in front of the goalie.
func _attempt_way(man: LiveGame.Man) -> Vector2:
	var forward := game.dir(man.side)
	var net := game.net_of(1 - man.side)
	var gap := net.x * forward - man.pos.x * forward
	if gap > 15.0:
		_pace = 0.85
		return Vector2(net.x - forward * 12.0, float(_move["wide"]))
	_pace = float(_move["slow"])
	if bool(_move["dekes"]):
		# Slowly towards one post, and then hard across to the other.
		var post := signf(float(_move["wide"]))
		if gap > float(_move["cut"]):
			return Vector2(net.x - forward * 3.0, post * 1.5)
		return Vector2(net.x - forward * 1.4, -post * 2.6)
	return Vector2(net.x - forward * 3.0, float(_move["aside"]))


func _decide_attempt(man: LiveGame.Man) -> void:
	man.think_at = game.clock + 0.05
	var forward := game.dir(man.side)
	var net := game.net_of(1 - man.side)
	var gap := (net.x - game.puck.pos.x) * forward
	# It takes him a moment to get it away, and he is moving all the while.
	var soon := game.puck.pos.z + man.vel.y * 0.4
	var closer := gap - absf(man.vel.x) * 0.6
	if bool(_move["dekes"]):
		if closer < 3.0 and soon * signf(float(_move["wide"])) < -0.1 or gap < 2.2:
			game._set_to(man, "shoot", null, 0.24)
	elif closer < float(_move["from"]):
		game._set_to(man, "shoot", null, 0.35)


## In on the goalie he has it on his blade all the time, instead of pushing it ahead and going after it.
func keeps_it_close(man: LiveGame.Man) -> bool:
	return stage == Stage.SHOOTOUT and absf(man.pos.x) > GOAL_LINE - 18.0


## Where the goalie thinks the puck is going to be. All alone with him, a shooter sells him one side and goes to the other, so he
## is a moment behind: longer against good hands, shorter for one who reads it well.
func goalie_sees(man: LiveGame.Man, at: Vector2) -> Vector2:
	if stage != Stage.SHOOTOUT or not _live_attempt or man.side == turn or game.owner != shooter:
		return at
	var late := clampf(0.55 + (shooter.hands - man.player.rating("positioning")) * 0.008, 0.25, 0.85)
	return Vector2(at.x, at.y - clampf(game.puck_speed().y * late, -1.6, 1.6))


## How far out of his net a goalie comes for one who is all alone: out to meet him, and back in with him.
func challenge(man: LiveGame.Man, out: float) -> float:
	if stage != Stage.SHOOTOUT or man.side == turn or not _live_attempt:
		return out
	var gap := game.puck_at().distance_to(game.net_of(man.side))
	return clampf(gap * 0.17, out * 0.7, 2.6 + 0.4 * man.player.tendency("challenge"))


func _watch_attempt() -> void:
	for key in COUNTED:
		for i in 2:
			game.stats[key][i] = _frozen[key][i]
	if not _live_attempt:
		return
	var forward := game.dir(turn)
	var saved := false
	for i in range(_events_from, game.events.size()):
		if game.events[i]["what"] == "shot" and _shot_at < 0.0:
			_shot_at = game.clock
		saved = saved or game.events[i]["what"] == "save"
	_events_from = game.events.size()
	var over := saved or game.clock - _began > ATTEMPT_TIME or (game.owner != null and game.owner.role == "G") or game.puck.pos.x * forward > GOAL_LINE + 0.1
	if _shot_at >= 0.0:
		# One shot is all he gets.
		over = over or game.clock - _shot_at > 2.5 or (game._shot.is_empty() and game.clock - _shot_at > 0.3) or game.owner != null
	else:
		_lost_for = _lost_for + STEP if game.owner == null and game.clock - _began > 3.5 else 0.0
		over = over or _lost_for > 1.2
	if over:
		_end_why = "save" if saved else ("time" if game.clock - _began > ATTEMPT_TIME else ("goalie" if game.owner and game.owner.role == "G" else ("past" if game.puck.pos.x * forward > GOAL_LINE + 0.1 else ("lost" if _shot_at < 0.0 else "after"))))
		_attempt_over(false)


## Everything that would stop play in a game ends the attempt here. True when it did.
func stops_attempt() -> bool:
	if stage != Stage.SHOOTOUT or _passes_through:
		return false
	if _live_attempt:
		_end_why = "whistle"
		_attempt_over(false)
	return true


## It is in, and only counts for the shootout. True when that was so.
func shootout_goal() -> bool:
	if stage != Stage.SHOOTOUT:
		return false
	if _live_attempt:
		_attempt_over(true)
	return true


func _attempt_over(is_in: bool) -> void:
	results[turn].append(is_in)
	var went := shooter
	game._note("shootout_goal" if is_in else "shootout_miss", turn, shooter, {"round": results[turn].size()})
	for key in COUNTED:
		for i in 2:
			game.stats[key][i] = _frozen[key][i]
	var winner := shootout_winner(results[0], results[1])
	if winner >= 0:
		decided_in = "SO"
		game.stats["goals"][winner] += 1
		_live_attempt = false
		_win(winner, went if is_in and went.side == winner else game.sides[winner].goalie)
		return
	turn = 1 - turn
	shooter = _order[turn][results[turn].size() % _order[turn].size()]
	game._slides = not is_in
	_line_up_next(NEXT_SHOOTER, is_in)


## Who has won it, or -1 while it goes on: three rounds, less when it can't be caught up, and then one round at a time.
static func shootout_winner(home: Array, away: Array) -> int:
	var one := home.count(true)
	var two := away.count(true)
	if home.size() <= ROUNDS and away.size() <= ROUNDS and not (home.size() == ROUNDS and away.size() == ROUNDS):
		if one > two + ROUNDS - away.size():
			return 0
		return 1 if two > one + ROUNDS - home.size() else -1
	if home.size() != away.size() or one == two:
		return -1
	return 0 if one > two else 1
