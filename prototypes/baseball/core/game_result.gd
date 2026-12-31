class_name GameResult
extends RefCounted
## How a game ended. Any engine can make one: today it is GameSim, later a 3D game that is played live. League.finish_game
## only needs this, so a watched game and a simmed one count in exactly the same way.

## Home first, everywhere.
var score: Array[int] = [0, 0]
## The points in each half and overtime: [[home, away], ...].
var periods: Array = []
## A line for every player who was in the game, by his id as a text: the names are those in Player.STATS, and "side", "name",
## "pos". Empty when nobody will read it any more.
var box := {}
## Team totals: two dictionaries with the names of Player.STATS and "poss".
var totals: Array = [{}, {}]
## What happened, one line each: [period, seconds left, side, text, home points, away points,
## home fouls, away fouls, home timeouts, away timeouts, big]. "big" is "three", "dunk", "and one" or "". Only when it was asked for.
var log: Array = []


## 0 for the home team, 1 for the other.
func winner() -> int:
	return 0 if score[0] > score[1] else 1


func overtimes() -> int:
	return maxi(periods.size() - 2, 0)


## "OT", "2OT" or "".
func overtime_text() -> String:
	return "" if overtimes() == 0 else ("OT" if overtimes() == 1 else "%dOT" % overtimes())


func to_dict() -> Dictionary:
	var data := {"score": score, "periods": periods}
	if not box.is_empty():
		data["box"] = box
		data["totals"] = totals
	if not log.is_empty():
		data["log"] = log
	return data


static func from_dict(data: Dictionary) -> GameResult:
	var result := GameResult.new()
	result.score = [int(data["score"][0]), int(data["score"][1])]
	for part: Array in data["periods"]:
		result.periods.append([int(part[0]), int(part[1])])
	for key: String in data.get("box", {}):
		result.box[key] = Player._whole(data["box"][key])
	if data.has("totals"):
		result.totals = [Player._whole(data["totals"][0]), Player._whole(data["totals"][1])]
	for line: Array in data.get("log", []):
		result.log.append([int(line[0]), int(line[1]), int(line[2]), str(line[3]), int(line[4]), int(line[5]), int(line[6]), int(line[7]), int(line[8]), int(line[9]), str(line[10])])
	return result
