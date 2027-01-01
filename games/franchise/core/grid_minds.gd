class_name GridMinds
extends RefCounted
## What is in the heads of a football game: every defender and the men of the offense who read it remember what they have seen
## (BseRecall), expect something before the snap and go on it or stay home. What comes of it is what moves the yards in GridSim.
## Nobody here is ever asked what was called before it has happened: expects() only gets the formation and the situation.

const KINDS := 9
const SITUATIONS := 3
## The families of formations in every situation come first, then every single formation.
const LIKE := 24
enum {INSIDE, OUTSIDE, OPTION, KEEPER, QUICK, MIDDLE, DEEP, SCREEN, ACTION}

## What the league ordinarily calls: early or ordinary downs, short ones, long ones.
const USUAL := {false: [[0.27, 0.13, 0.02, 0.02, 0.17, 0.18, 0.06, 0.05, 0.10], [0.36, 0.06, 0.02, 0.04, 0.21, 0.14, 0.04, 0.06, 0.07], [0.14, 0.07, 0.01, 0.01, 0.19, 0.35, 0.09, 0.07, 0.07]],
	true: [[0.25, 0.15, 0.08, 0.04, 0.13, 0.13, 0.07, 0.05, 0.10], [0.33, 0.07, 0.07, 0.06, 0.16, 0.11, 0.05, 0.07, 0.08], [0.15, 0.09, 0.05, 0.02, 0.16, 0.29, 0.10, 0.07, 0.07]]}

## What every place has to look out for, and how much hangs on him there: the kinds in the order above.
const LOOKS := {
	"DT": [0.16, 0.03, 0.05, 0.10, 0.0, 0.0, 0.0, 0.03, 0.02], "LE": [0.06, 0.09, 0.20, 0.14, 0.0, 0.0, 0.0, 0.12, 0.10], "RE": [0.06, 0.09, 0.20, 0.14, 0.0, 0.0, 0.0, 0.12, 0.10],
	"MLB": [0.32, 0.20, 0.14, 0.24, 0.10, 0.22, 0.04, 0.12, 0.28], "LOLB": [0.10, 0.18, 0.15, 0.12, 0.14, 0.07, 0.0, 0.16, 0.13], "ROLB": [0.10, 0.18, 0.15, 0.12, 0.14, 0.07, 0.0, 0.16, 0.13],
	"CB": [0.0, 0.03, 0.0, 0.0, 0.20, 0.17, 0.14, 0.08, 0.02], "FS": [0.02, 0.05, 0.03, 0.02, 0.06, 0.16, 0.27, 0.03, 0.08], "SS": [0.10, 0.12, 0.08, 0.10, 0.10, 0.14, 0.18, 0.06, 0.16]}
const STARTS := {"DT": 2, "LE": 1, "RE": 1, "MLB": 1, "LOLB": 1, "ROLB": 1, "CB": 2, "FS": 1, "SS": 1}

## How a pass rusher comes.
enum {SPEED, POWER, INSIDE_MOVE}
const RUSHES := [0.45, 0.35, 0.20]
## Coverage alone or in zones, and with or without a blitz.
const SHOWS := [0.33, 0.33, 0.17, 0.17]

## What one good or bad guess of everybody is worth.
const RUN_YARDS := 3.0
const CAUGHT := 0.15
const LONGER := 0.95


class Head:
	var man: Man
	var recall: BseRecall
	var hangs: Array = []
	var went := false


var college := false
## By side: the heads on defense, and those who read the defense: {"QB", "C", "WR", "TE", "LT", "RT"}.
var guards: Array = [[], []]
var eyes: Array = [{}, {}]
var usual: Array = []
var counts: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var rng := RandomNumberGenerator.new()

## What comes of the heads on this play: how far the defense was on the right way and how far on the wrong one.
var right := 0.0
var wrong := 0.0
## The man who jumped it or was fooled the most.
var hero: Head
var victim: Head
var _hero := 0.0
var _victim := 0.0

## For the user's games: what each man did with his head, by man.
var told := {}


static func wit_of(man: Man) -> float:
	var aware := float(man.ratings.get("Awareness", man.overall))
	return (float(man.ratings.get("Play recognition", aware)) * 0.6 + aware * 0.4 - 50.0) / 49.0


static func _luck(man: Man, what: String) -> float:
	return float(absi(hash("%d%s%s%s" % [man.id, man.first, man.last, what])) % 1000) / 1000.0


## How well he keeps to his job, 0 to 1. It is a part of his character and no rating.
static func discipline_of(man: Man) -> float:
	return clampf(0.5 + (float(man.ratings.get("Awareness", 70)) - 75.0) * 0.010 + (_luck(man, "calm") - 0.5) * 0.95, 0.02, 0.98)


static func experience_of(man: Man, in_college: bool) -> float:
	return clampf(man.year * 0.17, 0.0, 0.6) if in_college else clampf((man.age - 21) / 12.0, 0.0, 1.0)


static func manner_of(man: Man, in_college: bool) -> int:
	return BseRecall.manner_of(wit_of(man), discipline_of(man), experience_of(man, in_college), _luck(man, "manner"))


static func _head(man: Man, cues: int, kinds: int, in_college: bool) -> Head:
	var one := Head.new()
	one.man = man
	one.recall = BseRecall.new(cues, kinds, wit_of(man), discipline_of(man), experience_of(man, in_college), manner_of(man, in_college))
	return one


func _init(w: World, clubs: Array[Club], men: Array[Dictionary], luck: int) -> void:
	college = w.college
	rng.seed = luck
	for row: Array in USUAL[college]:
		usual.append(PackedFloat32Array(row))
	var cues: int = LIKE + Playbook.data["formations"].size()
	for side in 2:
		counts[side].resize(LIKE * KINDS)
		# Film of the others: what they have shown in their last games, worth more to who prepares well and who has met them lately.
		var other := clubs[1 - side]
		var shown: PackedFloat32Array = other.shown
		var all := PackedFloat32Array()
		if not shown.is_empty():
			all.resize(LIKE)
			for i in shown.size():
				all[i / KINDS] += shown[i]
		var worth := 0.05 * (1.0 + Coaches.gives(clubs[side], "prep")) + 0.02 * mini(int(clubs[side].met.get(other.id, 0)), 3)
		for place: String in STARTS:
			for i in mini(STARTS[place], men[side][place].size()):
				var one := _head(men[side][place][i], cues, KINDS, college)
				one.hangs = LOOKS[place]
				one.recall.cares = PackedFloat32Array(LOOKS[place])
				if not all.is_empty():
					one.recall.studies(shown, all, worth * (0.6 + 0.8 * one.recall.wit))
				guards[side].append(one)
		for place: String in ["QB", "C", "WR", "TE"]:
			if not men[side][place].is_empty():
				eyes[side][place] = _head(men[side][place][0], SITUATIONS, SHOWS.size(), college)
		for place: String in ["LT", "RT", "LE", "RE"]:
			if not men[side][place].is_empty():
				eyes[side][place] = _head(men[side][place][0], 1, RUSHES.size(), college)


static func situation(down: int, need: int) -> int:
	return 1 if need <= 2 else (2 if need >= 7 and down >= 2 else 0)


## Before the snap they look at the formation, remember and expect; after it some are right, some are fooled. `card` is only used for
## what everybody sees, its formation, until they have made up their minds.
func meet(side: int, card: Dictionary, at: int) -> void:
	right = 0.0
	wrong = 0.0
	hero = null
	victim = null
	_hero = 0.0
	_victim = 0.0
	var cue: int = LIKE + card["cue"]
	var like: int = card["group"] * SITUATIONS + at
	for one: Head in guards[1 - side]:
		one.recall.expects(cue, like, usual[at])
		one.went = one.recall.what >= 0 and one.recall.decides(rng.randf())
	# The ball is snapped. Now it shows who was right.
	var comes: int = card["sort"]
	var ran := comes <= KEEPER
	for one: Head in guards[1 - side]:
		var recall := one.recall
		if recall.what < 0 or recall.sure < 0.05:
			continue
		var hangs: float = one.hangs[comes]
		var good := 0.0
		var bad := 0.0
		if recall.what == comes:
			good = hangs * (recall.sure * 1.7 if one.went else recall.early() * 0.8)
			if card["fake"] and comes != ACTION:
				# He goes where it seems to go first.
				bad = hangs * (recall.sure * 2.3 if one.went else recall.fooled() * 0.9)
				good = 0.0
		elif (recall.what <= KEEPER) == ran:
			good = hangs * recall.early() * 0.25
			if one.went:
				good = 0.0
				bad = hangs * recall.sure * (1.9 if card["fake"] else 1.0)
		else:
			hangs = maxf(hangs, one.hangs[recall.what])
			bad = hangs * (recall.sure * 1.7 if one.went else recall.fooled() * 0.45) * (1.5 if card["fake"] else 0.75)
		right += good
		wrong += bad
		if good > _hero:
			_hero = good
			hero = one
		if bad > _victim:
			_victim = bad
			victim = one
	right = minf(right, 1.3)
	wrong = minf(wrong, 1.3)


## After the play everybody puts away what he saw, and a field general tells the man next to him.
func learn(side: int, card: Dictionary, at: int) -> void:
	var cue: int = LIKE + card["cue"]
	var like: int = card["group"] * SITUATIONS + at
	var comes: int = card["sort"]
	counts[side][like * KINDS + comes] += 1.0
	var tells := false
	for one: Head in guards[1 - side]:
		var saw := one.recall.watches(cue, comes, rng.randf())
		if saw:
			one.recall.watches_also(like, comes)
			tells = tells or one.recall.manner == BseRecall.GENERAL
		elif tells:
			one.recall.hears(cue, comes)


## How the passer and his center have read what the defense does in this situation: above 0 they saw it coming. The receivers see the coverage.
func reads_defense(side: int, at: int, alone: bool, comes: bool) -> Vector2:
	var shows := int(alone) + 2 * int(comes)
	var heat := 0.0
	var open := 0.0
	for place: String in ["QB", "C", "WR", "TE"]:
		var one: Head = eyes[side].get(place)
		if one == null:
			continue
		var sure := one.recall.expects(at, -1, PackedFloat32Array(SHOWS))
		var what := one.recall.what
		if what >= 0:
			if place in ["QB", "C"]:
				heat += (0.6 if place == "QB" else 0.4) * sure * ((1.0 if comes else 0.0) if what >= 2 else (-0.5 if comes else 0.0))
			if place != "C":
				open += sure * (0.4 if (what & 1) == int(alone) else -0.3)
		one.recall.watches(at, shows, rng.randf())
	return Vector2(heat, open)


## The tackles and the ends: who has seen the same move often enough sets for it, and who sees that goes the other way. Above 0 is good for the rush.
func rushes(side: int) -> float:
	var sum := 0.0
	for pair: Array in [["LT", "RE"], ["RT", "LE"]]:
		var blocker: Head = eyes[side].get(pair[0])
		var rusher: Head = eyes[1 - side].get(pair[1])
		if blocker == null or rusher == null:
			continue
		var usually := PackedFloat32Array(RUSHES)
		var sure := blocker.recall.expects(0, -1, usually)
		var sets_for := blocker.recall.what
		# What he likes: a quick one goes round him, a strong one through him.
		var quick := float(rusher.man.ratings.get("Finesse moves", 70)) - float(rusher.man.ratings.get("Power moves", 70))
		var roll := rng.randf()
		var move := SPEED if roll < clampf(0.45 + quick * 0.02, 0.1, 0.8) else (POWER if roll < 0.82 else INSIDE_MOVE)
		if sets_for == SPEED and sure > 0.4 and rng.randf() < 0.25 + 0.5 * rusher.recall.wit:
			# He sets wide and deep by now: inside is open.
			move = INSIDE_MOVE
		if sets_for >= 0:
			sum += sure * (-0.5 if move == sets_for else 0.35)
		blocker.recall.watches(0, move, rng.randf())
	return sum


## What the offense has shown so far, for who calls the plays: how much more it ran than usual, 0 to 1. Then a fake is worth it.
func shown(side: int) -> float:
	var ran := 0.0
	var all := 0.0
	for i in counts[side].size():
		if counts[side][i] > 0.0:
			all += counts[side][i]
			ran += counts[side][i] if i % KINDS <= KEEPER else 0.0
	return clampf((ran - all * (0.44 if not college else 0.5)) / 8.0, 0.0, 1.0)


## Into the report of the user's games: who jumped one and who was fooled, with the worst and the best of it.
func note(card: Dictionary, gain: int, quarter: int) -> void:
	var smart := hero != null and _hero > _victim and (hero.went or hero.recall.stage() >= BseRecall.LEANS) and gain <= 1
	var fooled := victim != null and _victim > _hero and (victim.went or victim.recall.stage() >= BseRecall.LEANS) and gain >= 10
	if not smart and not fooled:
		return
	var one := hero if smart else victim
	var row: Array = told.get_or_add(one.man, [0, 0, "", 0, 0, one.man.place])
	row[0 if smart else 1] += 1
	var worth := 12 if smart else gain
	if worth > int(row[3]):
		row[3] = worth
		row[4] = quarter
		var sees: String = Playbook.KIND_NAMES[(Playbook.RUNS + Playbook.PASSES)[one.recall.what]]
		row[2] = ("Saw it coming: %s for %d" % [card["play"], gain]) if smart else ("Looked for %s, %s went for %d" % [sees.to_lower(), card["play"], gain])


## Afterwards both clubs have film of this one.
func put_away(clubs: Array[Club]) -> void:
	for side in 2:
		var club := clubs[side]
		if club.shown.is_empty():
			club.shown.resize(LIKE * KINDS)
		for i in club.shown.size():
			club.shown[i] = club.shown[i] * 0.72 + counts[side][i]
		club.met[clubs[1 - side].id] = int(club.met.get(clubs[1 - side].id, 0)) + 1
