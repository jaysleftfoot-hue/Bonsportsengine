class_name Recruit
extends RefCounted
## Somebody who is choosing a school: a high school senior, or a player in the transfer portal. Who wants him and what he thinks
## of them is in his race, which the recruiting of the engine looks after.

var player: Player
var race: BseRace

## The school he leaves, or "" for a high school player.
var from: String:
	get:
		return race.from
## Where he said yes, or "".
var committed: String:
	get:
		return race.school
## His place among all recruits, from 1, by what people say.
var place: int:
	get:
		return race.place


static func make(who: Player, new_race: BseRace) -> Recruit:
	var made := Recruit.new()
	made.player = who
	made.race = new_race
	return made


func is_open() -> bool:
	return race.is_open()
