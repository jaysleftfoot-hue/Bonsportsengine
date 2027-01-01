class_name DefenseBook
extends RefCounted
## What a defensive coordinator brings with him: which of the calls in GridCalls are in his book and how often he wants them. A book belongs
## to the coach. Nobody can change it, a club gets another one only with another coordinator.

## "fronts": what he lines up in, and how much. "man", "match", "zone", "blitz": how much he likes them. "habit": what that makes of the
## odds of a game, [man 0 to zone 2, blitz rarely 0 to often 2].
const STYLES := {
	"Single High": {"fronts": {"4-3 Over": 1.6, "4-3 Under": 1.3, "Nickel": 1.0, "Bear": 0.8}, "man": 1.1, "match": 1.2, "zone": 1.3, "blitz": 0.8, "habit": [1, 1], "about": "One safety deep and a full box. Hard to run on."},
	"Tampa Two": {"fronts": {"4-3 Over": 1.7, "4-3 Under": 0.8, "Nickel": 1.2}, "man": 0.4, "match": 0.8, "zone": 2.0, "blitz": 0.4, "habit": [2, 0], "about": "Two safeties deep and eyes on the ball. Gives up short throws, not long ones."},
	"Odd Pressure": {"fronts": {"3-4": 2.2, "Nickel": 0.9, "Rush": 1.4, "Bear": 0.7}, "man": 1.0, "match": 0.8, "zone": 1.0, "blitz": 2.0, "habit": [1, 2], "about": "Three linemen and a guess who else is coming."},
	"Two Gap": {"fronts": {"3-4": 2.4, "4-3 Under": 0.6, "Nickel": 0.8}, "man": 0.8, "match": 1.1, "zone": 1.5, "blitz": 0.6, "habit": [2, 1], "about": "Big men hold the line so that linebackers can run."},
	"Press Man": {"fronts": {"4-3 Under": 1.3, "Nickel": 1.5, "Dime": 1.1}, "man": 2.4, "match": 0.9, "zone": 0.4, "blitz": 0.9, "habit": [0, 1], "about": "Corners in their faces on every down. Needs corners who can run."},
	"Quarters": {"fronts": {"4-3 Over": 1.5, "Nickel": 1.3, "3-4": 0.5}, "man": 0.6, "match": 2.4, "zone": 1.3, "blitz": 0.5, "habit": [1, 0], "about": "Four across the back who pick up whoever comes deep."},
	"Zone Blitz": {"fronts": {"3-4": 1.7, "4-3 Under": 0.9, "Nickel": 1.2, "Rush": 0.8}, "man": 0.4, "match": 0.8, "zone": 1.5, "blitz": 2.2, "habit": [2, 2], "about": "Linemen drop, backs come. Quarterbacks throw it to the wrong color."},
	"Bear Front": {"fronts": {"Bear": 2.6, "4-3 Over": 1.2, "4-3 Under": 0.9, "Nickel": 0.7}, "man": 1.8, "match": 0.7, "zone": 0.7, "blitz": 1.6, "habit": [0, 2], "about": "Everybody near the line. Stops the run or gives up a long one."},
	"Wide Rush": {"fronts": {"Rush": 2.0, "4-3 Over": 1.4, "Nickel": 1.2}, "man": 1.0, "match": 1.1, "zone": 1.3, "blitz": 0.4, "habit": [1, 0], "about": "Ends stand wide and hunt the quarterback. Needs no blitz, needs rushers."},
	"Nickel Base": {"fronts": {"Nickel": 2.4, "Dime": 1.2, "4-3 Over": 0.5}, "man": 1.1, "match": 1.4, "zone": 1.1, "blitz": 0.9, "habit": [1, 1], "about": "Five backs on every down, for an age that throws."},
	"Sub Package": {"fronts": {"Dime": 2.2, "Dollar": 1.8, "Nickel": 1.5, "3-4": 0.5}, "man": 1.5, "match": 1.0, "zone": 1.0, "blitz": 1.0, "habit": [0, 0], "about": "A new group of men for every down. Six and seven backs when it is long."},
	"Multiple": {"fronts": {"4-3 Over": 1.0, "4-3 Under": 1.0, "3-4": 1.0, "Nickel": 1.0, "Dime": 0.8, "Bear": 0.8, "Rush": 0.8}, "man": 1.0, "match": 1.0, "zone": 1.0, "blitz": 1.2, "habit": [1, 2], "about": "A bit of everything, so that nobody knows what comes."}}
## [name, style]
const BOOKS := [["Porch Light", "Single High"], ["Full Box", "Single High"], ["Lone Ranger", "Single High"], ["Bay Breeze", "Tampa Two"], ["Umbrella", "Tampa Two"], ["Keep It Front", "Tampa Two"],
	["Curtain Rod", "Odd Pressure"], ["Who's Next", "Odd Pressure"], ["Doorbell", "Odd Pressure"], ["Brick Oven", "Two Gap"], ["Parked Trucks", "Two Gap"],
	["Handcuffs", "Press Man"], ["Island Life", "Press Man"], ["No Free Lunch", "Press Man"], ["Four Corners", "Quarters"], ["Loose Change", "Quarters"], ["Change Machine", "Quarters"],
	["Smoke Alarm", "Zone Blitz"], ["Fire Drill", "Zone Blitz"], ["Wrong Number", "Zone Blitz"], ["Hibernation", "Bear Front"], ["Kodiak", "Bear Front"], ["Ten Up", "Bear Front"],
	["Wide Load", "Wide Rush"], ["Fast Lane", "Wide Rush"], ["Five and Dime", "Nickel Base"], ["Pocket Change", "Nickel Base"], ["Small Ball", "Nickel Base"],
	["Revolving Door", "Sub Package"], ["Spare Parts", "Sub Package"], ["Kitchen Sink", "Multiple"], ["Shell Game", "Multiple"]]
## Of what fits his style he has about so much in his book, of the rest so much.
const OWN := 0.80
const ELSE := 0.22

static var _made := {}


static func ids() -> Array:
	return BOOKS.map(func(row: Array) -> String: return _id(row[0]))


static func _id(name: String) -> String:
	return "d_" + name.to_snake_case().replace(" ", "_").replace("'", "")


static func has(id: String) -> bool:
	return BOOKS.any(func(row: Array) -> bool: return _id(row[0]) == id)


## The book of a club's defensive coordinator. A club without one always gets the same.
static func of(club: Club) -> Dictionary:
	var id := str(club.staff[2].get("book", "")) if club.staff.size() > 2 else ""
	return book(id if has(id) else first(club.id))


static func first(club_id: String) -> String:
	return ids()[posmod(hash(club_id + "defense"), BOOKS.size())]


## {"id", "name", "style", "about", "habit", "calls": {call: how much he wants it}, "fronts": {front: share}, "zone", "blitz": shares}.
## Made the first time somebody asks, always the same.
static func book(id: String) -> Dictionary:
	if _made.has(id):
		return _made[id]
	var row: Array = BOOKS.filter(func(one: Array) -> bool: return _id(one[0]) == id)[0]
	var style: Dictionary = STYLES[row[1]]
	var calls := {}
	for call: String in GridCalls.CALLS:
		var much := _likes(style, call)
		if posmod(hash(id + call), 1000) / 1000.0 < (OWN if much >= 0.6 else ELSE):
			calls[call] = maxf(much, 0.15)
	# Nothing can surprise him: for every down he has man and zone, with and without a blitz, and what the goal line and the last seconds need.
	for where in 4:
		for kind in 4:
			var fits := func(call: String) -> bool:
				var its := GridCalls.idea(call)
				return (its["plays"] != "zone") == (kind % 2 == 1) and its.get("blitz", false) == (kind > 1) and GridCalls.often(call, where) > 0.0
			_sure(calls, style, fits, where, 1 if where < 3 else 2)
	_sure(calls, style, func(call: String) -> bool: return GridCalls.idea(call).has("late"), 2, 1)
	var made := {"id": id, "name": row[0], "style": row[1], "about": style["about"], "habit": style["habit"], "calls": calls, "fronts": {}, "zone": 0.0, "blitz": 0.0}
	var sum := 0.0
	for call: String in calls:
		var often: float = calls[call] * (GridCalls.often(call, 0) + GridCalls.often(call, 2))
		var its := GridCalls.idea(call)
		sum += often
		made["fronts"][GridCalls.CALLS[call]["front"]] = float(made["fronts"].get(GridCalls.CALLS[call]["front"], 0.0)) + often
		made["zone"] += often * float(its["plays"] == "zone")
		made["blitz"] += often * float(its.get("blitz", false))
	for front: String in made["fronts"]:
		made["fronts"][front] /= sum
	made["zone"] /= sum
	made["blitz"] /= sum
	# Games ask on several threads. Two may make the same book, and it is the same one.
	var all := _made.duplicate()
	all[id] = made
	_made = all
	return made


static func _likes(style: Dictionary, call: String) -> float:
	var its := GridCalls.idea(call)
	var front: String = GridCalls.CALLS[call]["front"]
	return (1.0 if front == "Goal Line" else float(style["fronts"].get(front, 0.2))) * float(style[its["plays"]]) * (float(style["blitz"]) if its.get("blitz", false) else 1.0)


static func _sure(calls: Dictionary, style: Dictionary, fits: Callable, where: int, least: int) -> void:
	var have := calls.keys().filter(fits).size()
	var others := GridCalls.CALLS.keys().filter(func(call: String) -> bool: return not calls.has(call) and fits.call(call))
	others.sort_custom(func(a: String, b: String) -> bool: return _likes(style, a) * GridCalls.often(a, where) > _likes(style, b) * GridCalls.often(b, where))
	for call: String in others.slice(0, maxi(least - have, 0)):
		calls[call] = maxf(_likes(style, call), 0.3)


## Every book, made before the games of a day ask for them on several threads.
static func warm() -> void:
	for id: String in ids():
		book(id)
