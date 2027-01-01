class_name Drive
extends RefCounted
## Several plays of the same two teams, one after the other. Every defender keeps a memory of his own (BseRecall) of what came out of which
## formation, and brings it to the next snap. The offense can show him something all drive long and then take advantage of it.

## What he looks out for, by his place: inside run, outside run, pass, play action.
const CARES := {"MLB": [1.0, 1.0, 0.7, 1.0], "LOLB": [0.9, 1.0, 0.7, 1.0], "ROLB": [0.9, 1.0, 0.7, 1.0], "SS": [0.8, 0.9, 1.0, 1.0], "FS": [0.5, 0.5, 1.0, 1.0], "CB": [0.0, 0.5, 1.0, 0.8]}

## On the field it takes about three plays until somebody notices and five or six until he goes on it, sooner with a good head.
static var TUNING := _tuned()

var number := 1
var minds := {}
## What the blockers have seen of the rushers so far.
var moves := {}
var plays := 0
var _luck: BseStreams


static func _tuned() -> Dictionary:
	var own := BseRecall.TUNING.duplicate(true)
	own["slow"] = 4.4
	own["sharp"] = 2.7
	return own


func _init(seed_used: int) -> void:
	number = seed_used
	_luck = BseStreams.new(seed_used)


## The next play. `call` may hold "formation", "strong" and "gap"; the players stay the same.
func snap(kind: String, call := {}) -> Snap:
	plays += 1
	var own := call.duplicate()
	own["teams"] = number
	own["moves_seen"] = moves
	var next := Snap.new(number * 100 + plays, kind, own)
	if minds.is_empty():
		_meet(next)
	next.remember(minds)
	return next


func _meet(first: Snap) -> void:
	var dice := _luck.of("heads")
	for man in first.crowd.men:
		if man.team != 1 or not CARES.has(man.place):
			continue
		var iq := man.rating("Defensive IQ")
		var wit := clampf((iq * 0.6 + man.rating("Play recognition", iq) * 0.4 - 50.0) / 49.0, 0.0, 1.0)
		var discipline := dice.randf()
		var experience := dice.randf()
		var mind := BseRecall.new(Snap.FORMATIONS.size(), 4, wit, discipline, experience, BseRecall.manner_of(wit, discipline, experience, dice.randf()), TUNING)
		mind.cares = PackedFloat32Array(CARES[man.place])
		minds[man.id] = mind


## Everybody takes in what he has just seen, or doesn't.
func watched(done: Snap) -> void:
	moves = done.rush.seen
	var tells := false
	var missed: Array[BseRecall] = []
	for id: int in minds:
		var mind: BseRecall = minds[id]
		if mind.watches(done.cue(), done.came(), _luck.of("watches").randf()):
			tells = tells or mind.manner == BseRecall.GENERAL
		else:
			missed.append(mind)
	# Who leads the defense tells the others what they missed.
	if tells:
		for mind in missed:
			mind.hears(done.cue(), done.came())
