class_name BseRecall
extends RefCounted
## What one player remembers of what the others have shown him, and what he expects because of it. He never knows what is coming:
## he has only what he saw himself, what a teammate told him, and what he studied before. Numbers stand for what a game wants to
## tell apart: a cue is what he sees before the play (a formation, a situation), a kind is what then came.
##
## Before the play: expects(). Then leans() says how far he goes on it, and decides() whether he jumps at it. After it: watches().

enum {NOTHING, NOTICES, ANTICIPATES, LEANS, JUMPS}
const STAGES: Array[String] = ["Reads it as it comes", "Notices a pattern", "Expects it", "Leans that way", "Ready to jump it"]

enum {STEADY, GENERAL, GAMBLER, TECHNICIAN, INSTINCTIVE, OVERTHINKER, RAW, VETERAN}
const MANNERS: Array[String] = ["Steady", "Field general", "Gambler", "Technician", "Instinctive playmaker", "Overthinker", "Raw athlete", "Veteran"]
const ABOUT: Array[String] = ["Plays what he sees", "Sees what they like to do and tells the others", "Jumps plays, and bites on fakes", "Sees it coming and still does his own job first",
	"Reacts at once to what develops", "Hesitates when things don't fit together", "Lives off his body and reacts late", "Knows the same idea from any formation"]

## Everything there is to balance. A game may hand over a changed copy.
const TUNING := {
	# So many repeats until he is half sure, for the slowest and the sharpest head.
	"slow": 5.4, "sharp": 3.35,
	# How likely he takes in what he saw, for both.
	"misses": 0.70, "takes_in": 0.97,
	# From how sure on each stage begins.
	"stages": [0.0, 0.22, 0.40, 0.55, 0.65],
	# The last plays he still has before his eyes, and how much they count next to the whole game.
	"short": 8, "fresh": 0.40,
	# What is left of older things with every new one of the same cue, 1.0 for all of it.
	"fades": 1.0,
	# How much a teammate's word is worth next to having seen it, and how much film is.
	"told": 0.35,
	# How often a man who is ready to jump does it, for the most disciplined and the wildest.
	"holds": 0.12, "gambles": 0.75,
}

var tuning: Dictionary = TUNING
## All 0 to 1.
var wit := 0.5
var discipline := 0.5
var experience := 0.3
var manner := STEADY

## The last answer of expects().
var what := -1
var sure := 0.0

var _kinds := 0
var _seen := PackedFloat32Array()
var _all := PackedFloat32Array()
## Shared by everybody who watched it, for the first cues only, and never changed here.
var _film := PackedFloat32Array()
var _film_all := PackedFloat32Array()
var _film_worth := 0.0
## How much he looks out for every kind, by what his place has to do. Empty for all the same.
var cares := PackedFloat32Array()
## The newest first: cue * kinds + kind. He keeps a few more than he uses.
var _last := PackedInt32Array()
var _half := 4.0
var _eye := 0.8


func _init(cues: int, kinds: int, his_wit: float, his_discipline: float, his_experience: float, his_manner := STEADY, changed: Dictionary = TUNING) -> void:
	tuning = changed
	_kinds = kinds
	_seen.resize(cues * kinds)
	_all.resize(cues)
	wit = clampf(his_wit, 0.0, 1.0)
	discipline = clampf(his_discipline, 0.0, 1.0)
	experience = clampf(his_experience, 0.0, 1.0)
	manner = his_manner
	_half = lerpf(tuning["slow"], tuning["sharp"], wit) * (1.0 - 0.12 * experience)
	_eye = lerpf(tuning["misses"], tuning["takes_in"], wit)
	match manner:
		GENERAL: _half *= 0.92
		RAW: _half *= 1.20
		OVERTHINKER: _half *= 0.95


## What kind of head somebody is. The same man always gets the same answer; luck is a number of his own from 0 to 1.
static func manner_of(his_wit: float, his_discipline: float, his_experience: float, luck: float) -> int:
	if his_wit < 0.34:
		return RAW if luck < 0.7 else INSTINCTIVE
	if his_experience > 0.72 and his_wit > 0.5 and luck < 0.75:
		return VETERAN
	if his_wit > 0.74 and his_discipline > 0.55:
		return GENERAL if luck < 0.6 else TECHNICIAN
	if his_discipline < 0.36:
		return GAMBLER if luck < 0.75 else INSTINCTIVE
	if his_discipline > 0.68:
		return TECHNICIAN if luck < 0.7 else STEADY
	if luck < 0.16:
		return OVERTHINKER
	return INSTINCTIVE if luck > 0.84 else STEADY


## He saw this kind come from this cue. `luck` is 0 to 1: not everybody takes everything in.
func watches(cue: int, kind: int, luck: float) -> bool:
	if luck > _eye:
		return false
	_adds(cue, kind, 1.0)
	_last.insert(0, cue * _kinds + kind)
	if _last.size() > int(tuning["short"]):
		_last.resize(int(tuning["short"]))
	return true


## The same, put under a wider cue as well.
func watches_also(cue: int, kind: int) -> void:
	_adds(cue, kind, 1.0)


## A teammate says what he has seen.
func hears(cue: int, kind: int) -> void:
	_adds(cue, kind, tuning["told"])


## What he studied before the game: how often each kind came, for the first cues, all kinds of the first cue, then the next. `all` has the
## sum for every cue, and `worth` says what one of them is worth next to having seen it himself.
func studies(shown: PackedFloat32Array, all: PackedFloat32Array, worth: float) -> void:
	_film = shown
	_film_all = all
	_film_worth = worth


func _adds(cue: int, kind: int, much: float) -> void:
	var fades: float = tuning["fades"]
	if fades < 1.0:
		for i in range(cue * _kinds, (cue + 1) * _kinds):
			_seen[i] *= fades
	_seen[cue * _kinds + kind] += much
	_all[cue] = _all[cue] * fades + much


## Which kind comes more often than usual, and how sure he is of it: sets `what` (-1 for none) and `sure`, 0 to 1. `cue` is exactly what
## he sees now, `like` a wider one of the same family, which tells an experienced man more; -1 for none. `usual` has the ordinary share of each kind.
func expects(cue: int, like: int, usual: PackedFloat32Array) -> float:
	what = -1
	sure = 0.0
	var filmed := like >= 0 and like < _film_all.size() and _film_worth > 0.0
	if _last.is_empty() and not filmed:
		return 0.0
	var most := 0.0
	var fresh: float = tuning["fresh"]
	var wider := 0.28 + 0.27 * experience + (0.25 if manner == VETERAN else 0.0)
	var recent := PackedFloat32Array()
	recent.resize(_kinds)
	var lately := 0.0
	for one in _last:
		var much := 1.0 if one / _kinds == cue else (wider if like >= 0 else 0.0)
		recent[one % _kinds] += much
		lately += much
	var picky := not cares.is_empty()
	for kind in _kinds:
		if picky and cares[kind] <= 0.0:
			continue
		var normal := usual[kind]
		var more := _seen[cue * _kinds + kind] - normal * _all[cue]
		if like >= 0:
			more += wider * (_seen[like * _kinds + kind] - normal * _all[like])
		if filmed:
			more += _film_worth * (_film[like * _kinds + kind] - normal * _film_all[like])
		more = (more * (1.0 - fresh) + (recent[kind] - normal * lately) * fresh) / maxf(1.0 - normal, 0.3)
		if more > most:
			most = more
			what = kind
	sure = most * most / (most * most + _half * _half)
	return sure


func stage() -> int:
	var from: Array = tuning["stages"]
	for i in range(JUMPS, NOTHING, -1):
		if sure >= float(from[i]):
			return i
	return NOTHING


## Does he go before he has seen it? Who is disciplined mostly stays home however sure he is, a gambler goes on less.
func decides(luck: float) -> bool:
	var need: float = tuning["stages"][JUMPS] - (0.14 if manner == GAMBLER else 0.0)
	if sure < need:
		return false
	return luck < lerpf(tuning["gambles"], tuning["holds"], discipline) * (1.35 if manner == GAMBLER else 1.0) * smoothstep(need - 0.12, 0.95, sure) * 1.6


## How much earlier he moves when it is what he expected, 0 to 1, without having jumped.
func early() -> float:
	return sure * (1.15 if manner == INSTINCTIVE else 1.0)


## How long a wrong guess holds him up, 0 to 1, when he hasn't jumped either.
func fooled() -> float:
	return sure * (1.0 - 0.75 * discipline) * (1.5 if manner == OVERTHINKER else 1.0) * (0.7 if manner == INSTINCTIVE else 1.0)


## How often he has seen exactly this, all added up.
func times(cue: int, kind: int) -> float:
	return _seen[cue * _kinds + kind]
