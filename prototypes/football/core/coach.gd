class_name Coach
extends RefCounted
## A head coach. His ratings go from 25 to 99 and move a little with his results.

const RATINGS := {"offense": "Offense", "defense": "Defense", "teaching": "Teaching", "recruiting": "Recruiting"}

var name := ""
var age := 48
var offense := 60
var defense := 60
var teaching := 60
var recruiting := 60
## The plan he likes, see Tactics.
var style := {}
var wins := 0
var losses := 0
var titles := 0


func overall() -> int:
	return roundi((offense + defense + teaching + recruiting) / 4.0)


func to_dict() -> Dictionary:
	var data := {}
	for key: String in ["name", "age", "offense", "defense", "teaching", "recruiting", "style", "wins", "losses", "titles"]:
		data[key] = get(key)
	return data


static func from_dict(data: Dictionary) -> Coach:
	var coach := Coach.new()
	for key: String in data:
		coach.set(key, int(data[key]) if coach.get(key) is int else (Player._whole(data[key]) if data[key] is Dictionary else data[key]))
	return coach
