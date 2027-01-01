class_name Club
extends RefCounted
## A team or a school, with its players and its season so far.

var id := ""
var city := ""
var name := ""
## What a football team has shown in its last games, for who studies film of it (GridMinds), and how often it met whom.
var shown := PackedFloat32Array()
var met := {}
var group := 0
var division := ""
var state := ""
var primary := Color.WHITE
var secondary := Color.BLACK
## How good it is meant to be, 0 to 100. From the program's fame in college, made up in the pros.
var level := 70.0
## Which of the letter shapes its emblem has.
var badge := 0
## Its football playbook, and how well the players know it, 0 to 100.
var book := ""
var known := 90.0

var men: Array[Man] = []
## Players in the farm clubs below it (pro baseball).
var pool: Array[Man] = []
## Basketball: how many minutes the coach wants to give a man. Empty when he leaves it to his assistant.
var minutes := {}
var turn := 0
var titles := 0
var won := 0
var lost := 0
var group_won := 0
var group_lost := 0
var scored := 0
var allowed := 0
## The head coach and his two assistants (see BseCoachTree), and what they give next to the other staffs.
var staff: Array = []
var gives := {}
## True for a win, oldest first.
var results: Array[bool] = []
## Place in the top 25, or 0.
var rank := 0
var overall := 0
var offense := 0
var defense := 0
var budget := 0
## Still owed to players who were released this year.
var dead := 0.0
## Pro baseball: level to [won, lost, last series], and what is left to spend abroad.
var farms := {}
var bonus := 0.0


func full() -> String:
	return "%s %s" % [city, name]


## For the TV graphics, which every sport shares.
func full_name() -> String:
	return full()


func record_text() -> String:
	return record()


func record() -> String:
	return "%d-%d" % [won, lost]


func share() -> float:
	return won / maxf(won + lost, 1.0)


func percent() -> String:
	return ("%.3f" % share()).trim_prefix("0") if share() < 1.0 else "1.000"


func streak() -> String:
	if results.is_empty():
		return "-"
	var many := 0
	for i in range(results.size() - 1, -1, -1):
		if results[i] != results[-1]:
			break
		many += 1
	return ("W%d" if results[-1] else "L%d") % many


func last(count: int) -> String:
	var recent := results.slice(-count)
	var good := recent.count(true)
	return "%d-%d" % [good, recent.size() - good]


func at(place: String) -> Array[Man]:
	var found: Array[Man] = []
	for man in men:
		if man.place == place and man.listed == 0:
			found.append(man)
	found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	return found


func best() -> Man:
	var top := men[0]
	for man in men:
		if man.overall > top.overall:
			top = man
	return top


func payroll() -> float:
	var sum := dead
	for man in men:
		sum += man.pay
	for man in pool:
		# Somebody with a big contract is paid in the minors too.
		if man.service > 0 and man.pay > 0.8:
			sum += man.pay
	return sum


## The order the coach has them in at a position.
var _depth := {}
## Baseball's batting order: [player, where he plays].
var _lineup: Array = []


func depth(place: String) -> Array:
	if not _depth.has(place):
		_depth[place] = at(place)
	return _depth[place]


## The healthy ones, in the coach's order. Never empty while anybody at all can play.
func fit(place: String) -> Array:
	var found := depth(place).filter(func(man: Man) -> bool: return man.weeks_out <= 0)
	if found.is_empty():
		found = depth(place).duplicate()
	if found.is_empty():
		found = men.filter(func(man: Man) -> bool: return man.weeks_out <= 0 and Sport.kind(sport, man.place) == Sport.kind(sport, place))
		found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	if found.is_empty():
		found = [men[0]]
	return found


var sport := ""
## Where its own logo may be: the mod it comes from, and the league.
var pack := ""
var home := ""


func lineup() -> Array:
	if _lineup.is_empty():
		var used: Array = []
		for place: String in ["C", "SS", "CF", "2B", "3B", "1B", "LF", "RF", "DH"]:
			var man := _free(place, used)
			used.append(man)
			_lineup.append([man, place])
		# Men who get on base first, then the strongest hitters.
		_lineup.sort_custom(func(a: Array, b: Array) -> bool: return _bat(a[0]) > _bat(b[0]))
		var lead := 0
		for i in range(1, 5):
			if _legs(_lineup[i][0]) > _legs(_lineup[lead][0]):
				lead = i
		_lineup.push_front(_lineup.pop_at(lead))
	return _lineup


func _free(place: String, used: Array) -> Man:
	var best: Man = null
	var top := -99.0
	for man in men:
		if man in used or man.place in ["SP", "RP"] or man.listed > 0:
			continue
		var worth := Ballplayer.overall_at(man, place) - (60.0 if man.weeks_out > 0 else 0.0)
		if worth > top:
			top = worth
			best = man
	return best if best else men[0]


static func _near(one: String, two: String) -> bool:
	for group: Array in [["LF", "CF", "RF"], ["2B", "SS", "3B"], ["1B", "3B", "DH", "LF"]]:
		if one in group and two in group:
			return true
	return false


## Everybody who can take over a spot in the batting order, the best first: men who know it and aren't in the order already.
func for_spot(place: String, now: Man) -> Array:
	var busy := lineup().map(func(row: Array) -> Man: return row[0])
	var found := men.filter(func(man: Man) -> bool: return man == now or not man in busy and man.listed == 0 and not Ballplayer.pitches(man.place) and (place == "DH" or man.plays(place)))
	found.sort_custom(func(a: Man, b: Man) -> bool: return Ballplayer.overall_at(a, place) > Ballplayer.overall_at(b, place))
	return found


## Today's nine: the coach's order, with somebody else for a man who is hurt.
func ready_lineup() -> Array:
	var used := lineup().map(func(row: Array) -> Man: return row[0])
	var ready: Array = []
	for row: Array in _lineup:
		if (row[0] as Man).weeks_out > 0:
			var other := _free(row[1], used)
			used.append(other)
			ready.append([other, row[1]])
		else:
			ready.append(row)
	return ready


func next_starter(day: int) -> Man:
	var men_ready := fit("SP")
	for i in men_ready.size():
		var man: Man = men_ready[(turn + i) % men_ready.size()]
		if day - man.last_day >= 4:
			turn = (turn + i + 1) % men_ready.size()
			return man
	men_ready = men_ready.duplicate()
	men_ready.append_array(fit("RP"))
	men_ready.sort_custom(func(a: Man, b: Man) -> bool: return a.last_day < b.last_day)
	return men_ready[0]


func closer() -> Man:
	return fit("RP")[0]


func next_reliever(day: int, used: Array, last: bool) -> Man:
	var pen := fit("RP")
	if last and not pen[0] in used:
		return pen[0]
	var best: Man = null
	for i in range(pen.size() - 1, -1, -1):
		var man: Man = pen[i]
		if man in used or man.place != "RP" or i == 0 and pen.size() > 3:
			continue
		if best == null or man.last_day < best.last_day - 1 or man.last_day <= best.last_day and man.overall > best.overall:
			best = man
	return best if best else (pen[0] if not pen[0] in used else null)


func _bat(man: Man) -> int:
	return roundi(_both(man, "Contact") + _both(man, "Power") + 0.5 * float(man.ratings.get("Plate vision", 20)) + 0.5 * float(man.ratings.get("Plate discipline", 20)))


func _legs(man: Man) -> int:
	return roundi(0.6 * float(man.ratings.get("Speed", 20)) + 0.4 * float(man.ratings.get("Stealing", 20)) + _both(man, "Contact") + float(man.ratings.get("Plate discipline", 20)))


## Seven pitchers in ten throw with the right hand.
func _both(man: Man, what: String) -> float:
	return 0.7 * float(man.ratings.get(what + " vs R", 20)) + 0.3 * float(man.ratings.get(what + " vs L", 20))


func forget_orders() -> void:
	_depth.clear()
	_lineup.clear()
	minutes.clear()


## Somebody came or went: keeps the coach's order for everybody else.
func refresh() -> void:
	for man: Man in minutes.keys():
		if not man in men:
			minutes.erase(man)
	for place: String in _depth.keys():
		var order: Array = (_depth[place] as Array).filter(func(man: Man) -> bool: return man in men and man.listed == 0)
		for man in at(place):
			if not man in order:
				var spot := 0
				while spot < order.size() and (order[spot] as Man).overall >= man.overall:
					spot += 1
				order.insert(spot, man)
		_depth[place] = order
	for row: Array in _lineup:
		if not row[0] in men or (row[0] as Man).listed > 0:
			_lineup = []
			break
