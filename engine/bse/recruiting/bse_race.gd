class_name BseRace
extends RefCounted
## One recruit and everybody who wants him.

enum { OPEN, TOP_8, TOP_5, TOP_3, COMMITTED, SIGNED }

const STAGES: Array[String] = ["Listening to everybody", "Down to eight", "Down to five", "Final three", "Committed", "Signed"]
const FIELDS: Array[String] = ["id", "place", "stars", "position", "region", "from", "cares", "breaker", "breaker_least", "manner", "asks", "friend", "decides", "stage", "sides", "school", "firm", "wavers", "next_week", "effort", "scouting", "listed", "pitch", "story", "told", "fits"]

var id := 0
## Among all recruits, from 1, by what people say.
var place := 0
var stars := 3
var position := ""
var region := ""
## The school he leaves, or "".
var from := ""
## How much he cares about each topic. They add up to 1.
var cares := {}
## A school this bad at one topic has no chance, whatever else it does. "" for none.
var breaker := ""
var breaker_least := 0.0
## How he decides, one of BseRecruiting.MANNERS.
var manner := "steady"
## Thousands of sponsor money a year he thinks he is worth.
var asks := 0.0
## Somebody he would like to play with, by id, or 0.
var friend := 0
## When in the year he wants to be done, 0 to 1.
var decides := 0.7
var stage := OPEN
## Everybody who is after him, by school: { like, trust, offer, money, promise, visit, visited, home, out }.
var sides := {}
## Where he said yes, and how sure he is of it, 0 to 100.
var school := ""
var firm := 0.0
var wavers := false
var next_week := false
## What the user does every week: one of BseRecruiting.LEVELS, one of BseRecruiting.SCOUTING, and what he is told about.
var effort := 0
var scouting := 0
## On the user's board before the season, when there is nothing to do for him but scout.
var listed := false
var pitch := ""
## What has happened so far, the newest last: [week, words].
var story: Array = []
## What BseRecruiting has worked out lately, by school. It is saved, so that a loaded game goes on the same way.
var fits := {}
## Somebody has told him about something this week.
var told := false


func is_open() -> bool:
	return stage < COMMITTED


func side(of: String) -> Dictionary:
	if not sides.has(of):
		sides[of] = {"like": 0.0, "trust": 0.0, "offer": false, "money": 0.0, "promise": false, "visit": -1, "visited": false, "home": false, "out": false}
	return sides[of]


## Whether a school can still get him.
func is_in(of: String) -> bool:
	return sides.has(of) and not sides[of]["out"]


## The topics he cares about, the most important first.
func order() -> Array:
	var all := cares.keys()
	all.sort_custom(func(a: String, b: String) -> bool: return cares[a] > cares[b])
	return all


func to_dict() -> Dictionary:
	var data := {}
	for key in FIELDS:
		data[key] = get(key)
	return data


static func from_dict(data: Dictionary) -> BseRace:
	var made := BseRace.new()
	for key: String in data:
		if made.get(key) is int:
			made.set(key, int(data[key]))
		else:
			made.set(key, data[key])
	for of: String in made.sides:
		made.sides[of]["visit"] = int(made.sides[of]["visit"])
	for of: String in made.fits:
		made.fits[of][0] = int(made.fits[of][0])
	for line: Array in made.story:
		line[0] = int(line[0])
	return made
