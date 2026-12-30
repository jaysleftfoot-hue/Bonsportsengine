extends SceneTree
## Finds out which of a player's stored fields the watched game really uses. The same game is played again with one field
## changed for everybody who has it, on copies in memory, and with the same men in the same places. Where nothing at all
## differs, the field doesn't reach the game. Results go to <workspace>/ratings/reach_<game>.json.
##   -- <workspace> <part> <parts> [seed] [seconds] [only these fields, with commas between]
## A rating that only moves a chance can go unnoticed in a few minutes. Those are tried again for whole games with other seeds.

const SHIFT := 25

var game_name := ""
var seconds := 480.0
var number := 5


func reader() -> BseReader:
	return null


func step_length() -> float:
	return 0.05


## Every field that can be tried: "ratings.skating", "tendencies.shoot", "looks.weight", "age"...
func fields() -> Array[String]:
	return []


## A new game with this field changed for everybody, or none for "".
func new_game(_field: String) -> Object:
	return null


func one_step(_game: Object) -> bool:
	return false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 3:
		number = int(args[3])
		seconds = float(args[4])
	var all := fields()
	if args.size() > 5:
		all.assign(args[5].split(","))
	all.sort()
	var usual := BseRecorder.new(reader(), true)
	_play(new_game(""), usual, null)
	var found := {}
	for i in all.size():
		if int(args[2]) > 1 and i % int(args[2]) != int(args[1]):
			continue
		var tried := BseRecorder.new(reader(), true)
		_play(new_game(all[i]), tried, usual)
		var parts := BseRecorder.parting(usual, tried) if tried.prints[-1] != usual.prints[tried.prints.size() - 1] else {}
		found[all[i]] = {"reaches": not parts.is_empty(), "after": parts.get("tick", -1) * step_length(), "what": parts.get("what", "")}
		print("%-36s %s" % [all[i], "after %.2f s: %s" % [found[all[i]]["after"], parts["what"]] if not parts.is_empty() else "no difference in %d s" % seconds])
	FileAccess.open(args[0].path_join("ratings/reach_%s_%s.json" % [game_name, args[1] if args.size() < 4 else "%s_%s" % [args[1], number]]), FileAccess.WRITE).store_string(JSON.stringify(found, "\t", true))
	quit()


func _play(game: Object, recorder: BseRecorder, other: BseRecorder) -> void:
	recorder.note(game)
	for i in roundi(seconds / step_length()):
		if other and recorder.prints[-1] != other.prints[recorder.prints.size() - 1]:
			return
		if not one_step(game):
			return
		recorder.note(game)


## A number moved well away from where it was, inside its scale.
static func moved(value: float, low: float, high: float) -> float:
	return value - SHIFT if value - SHIFT >= low else minf(value + SHIFT, high)
