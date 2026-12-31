class_name BseRosterMatch
extends RefCounted
## Which team in a file is which team in the league. What can't be found is left out until somebody says which it is.

const SKIP := ""

var file: BseRosterFile
## [id, place, name] of the teams that can get players.
var teams: Array = []
## Team as written in the file -> id, or SKIP.
var mapping := {}


func _init(new_file: BseRosterFile, new_teams: Array) -> void:
	file = new_file
	teams = new_teams
	for label: String in file.squads:
		mapping[label] = _find(label)


## By id, name, both, or by the place when only one team is there.
func _find(label: String) -> String:
	var wanted := BseRosterForm.simplify(label)
	if wanted == "":
		return SKIP
	for team: Array in teams:
		if BseRosterForm.simplify(team[0]) == wanted or BseRosterForm.simplify(str(team[1]) + str(team[2])) == wanted:
			return team[0]
	for part: int in [2, 1]:
		var there := teams.filter(func(team: Array) -> bool: return BseRosterForm.simplify(team[part]) == wanted)
		if there.size() == 1:
			return there[0][0]
	return SKIP


func unknown() -> Array:
	return mapping.keys().filter(func(label: String) -> bool: return mapping[label] == SKIP)


## Team id -> { players, reserves }, with the teams that were left out missing.
func by_id() -> Dictionary:
	var found := {}
	for label: String in mapping:
		if mapping[label] == SKIP:
			continue
		var squad: Dictionary = found.get_or_add(mapping[label], {"players": [], "reserves": []})
		for list: String in ["players", "reserves"]:
			(squad[list] as Array).append_array(file.squads[label][list])
	return found
