class_name FranchiseReader
extends BseReader
## Lets the Bon Sports Engine look at a franchise that is being played, one day or week at a time. It only reads.
## There are thousands of players, so each club's are put together into one number. If that differs, somebody in it does.

const PHASES: Array[String] = ["season", "playoffs", "awards", "contracts", "market", "draft", "signing", "camp"]

## Leaves out what a player is and keeps only what he did, for finding out whether a rating reaches the games.
var only_results := false
var _log: Array[Dictionary] = []
var _front: Variant = null


func head() -> PackedStringArray:
	return ["year", "day", "phase", "games played", "pick", "market day", "round", "free agents", "prospects", "recruits", "portal", "dice high", "dice low"]


func body() -> PackedStringArray:
	return ["club", "won", "lost", "won in group", "scored", "allowed", "overall", "budget", "players", "farm"]


func read(game: Object) -> PackedFloat64Array:
	var w := game as World
	var dice := halves(w.rng.state)
	var all := PackedFloat64Array([w.year, w.today, PHASES.find(w.phase), w.cursor, w.pick, w.market_day, w.bracket.size(), _people(w.free_agents), _people(w.prospects), _people(w.recruits), _people(w.portal), dice[0], dice[1]])
	for i in w.clubs.size():
		var club := w.clubs[i]
		all.append_array([i, club.won, club.lost, club.group_won, club.scored, club.allowed, 0 if only_results else club.overall, club.budget, _people(club.men), _people(club.pool)])
	return all


func _people(men: Array[Man]) -> int:
	var all: Array = []
	for man in men:
		all.append_array([man.id, man.raw, man.weeks_out, man.last_day])
		if not only_results:
			all.append_array([man.place, man.ratings, man.overall, man.ceiling, man.doubt, man.age, man.year, man.mood, man.pay, man.years, man.number, man.scouted, man.effort, man.wanted, man.badge])
			for one in man.interest:
				all.append_array([(one["club"] as Club).id, one["share"]])
	return hash(all)


## The news are newest first, and old ones are thrown away. Kept here is everything that came in while somebody looked.
func event_count(game: Object) -> int:
	var w := game as World
	var new: Array[Dictionary] = []
	for one: Array in w.news:
		if is_same(one, _front):
			break
		new.push_front({"what": "news", "side": -1, "text": str(one[1])})
	if not w.news.is_empty():
		_front = w.news[0]
	_log.append_array(new)
	return _log.size()


func events(_game: Object, from: int) -> Array[Dictionary]:
	return _log.slice(from)


func limits() -> Dictionary:
	return {"year": 2200, "day": 400, "won": 162, "lost": 162, "scored": 1800, "allowed": 1800, "overall": 99}


func name_of(snapshot: PackedFloat64Array, index: int) -> String:
	return super(snapshot, index).replace("of player", "of club number")
