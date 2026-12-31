class_name Recruit
extends RefCounted
## Somebody who is choosing a school: a high school senior, or a player in the transfer portal.

var player: Player
## The school he leaves, or "" for a high school player.
var from := ""
## How much he cares about each of Team.TOPICS. They add up to 1.
var cares := {}
## How much he likes each school that has talked to him, by team id.
var interest := {}
## The ids of the teams that offered a scholarship.
var offers: Array = []
var committed := ""
## How much interest it takes before he decides.
var bar := 70.0
## His place among all recruits, from 1, by what people say.
var place := 0
## What the user does about him: weekly points, what he is told about, and the day he visits (-1 for none).
var points := 0
var pitch := ""
var visit_day := -1
var visited := false
## How many of the things he cares about the user has found out.
var known := 0


func is_open() -> bool:
	return committed == ""


## The topics he cares about, the most important first.
func topics() -> Array:
	var order := cares.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return cares[a] > cares[b])
	return order


## The schools he likes most, best first, as ids.
func leaders(count := 5) -> Array:
	var order := interest.keys().filter(func(id: String) -> bool: return interest[id] > 4.0)
	order.sort_custom(func(a: String, b: String) -> bool: return interest[a] > interest[b])
	return order.slice(0, count)


func to_dict() -> Dictionary:
	var data := {"player": player.to_dict()}
	for key: String in ["from", "cares", "interest", "offers", "committed", "bar", "place", "points", "pitch", "visit_day", "visited", "known"]:
		data[key] = get(key)
	return data


static func from_dict(data: Dictionary) -> Recruit:
	var made := Recruit.new()
	for key: String in data:
		if key == "player":
			made.player = Player.from_dict(data[key])
		elif made.get(key) is int:
			made.set(key, int(data[key]))
		else:
			made.set(key, data[key])
	return made
