class_name Skills
extends RefCounted
## What a skater is rated on: eight main ratings, each the average of its parts. Only the parts are kept in player.ratings.
## The overall comes from the main ratings, see Player.OVERALL_WEIGHTS, and SkillEffects says what the parts do in a game.
##
## Before this there were fewer ratings. Data with those still works: settle() splits them into the parts, the same way every
## time and without changing the overall. The old names stay as groups of parts, because much of the game asks about "passing" or
## "checking" as a whole.

## In the order they are shown. Faceoffs have no parts. Durability is shown with the physical ones but is not in the average.
const MAIN := {
	"offensive_iq": {"title": "Offensive IQ", "parts": ["pass_vision", "shot_vision", "shot_decisions", "offensive_positioning", "offensive_stick"],
		"about": "How well he thinks the game when his team has the puck."},
	"defensive_iq": {"title": "Defensive IQ", "parts": ["takeaways", "defensive_stick", "defensive_pass_vision", "defensive_positioning", "gap_control", "discipline"],
		"about": "How well he thinks the game without the puck. Discipline is not in it."},
	"shooting": {"title": "Shooting", "parts": ["wrist_power", "wrist_accuracy", "slap_power", "slap_accuracy", "quick_release"],
		"about": "How well and how hard he shoots."},
	"playmaking": {"title": "Playmaking", "parts": ["pass_accuracy", "pass_power", "deking", "puck_control", "puck_protection"],
		"about": "What he does with the puck on his stick."},
	"agility": {"title": "Agility", "parts": ["skating", "acceleration", "stamina", "edge_work"], "about": "How well he skates, and for how long."},
	"physical": {"title": "Physical", "parts": ["strength", "toughness", "balance", "durability"], "about": "How strong and hard to knock over he is. Durability is not in it."},
	"defending": {"title": "Defense", "parts": ["checking_accuracy", "checking_power", "stick_checking", "shot_blocking"], "about": "How well he takes the puck away and stops shots."},
	"faceoffs": {"title": "Faceoffs", "parts": [], "about": "How often he wins the draw."},
}
## Every part: what it is called and what it means.
const ABOUT := {
	"pass_vision": ["Pass vision", "Sees the open man. His team creates more."],
	"shot_vision": ["Shot vision", "Sees where the goalie leaves room. His chances are better."],
	"shot_decisions": ["Shot decisions", "Knows when to shoot and when to wait. Fewer shots into a defender, fewer pucks given away."],
	"offensive_positioning": ["Positioning", "Finds the open ice in front of the net, and is there for a pass."],
	"offensive_stick": ["Stick positioning", "Has his stick where the puck will be. Better on chances in close."],
	"takeaways": ["Takeaways", "Reads the play and steps in to take the puck."],
	"defensive_stick": ["Stick positioning", "Keeps his stick in the passing lane."],
	"defensive_pass_vision": ["Pass vision", "Sees the pass before it is made, so less gets through."],
	"defensive_positioning": ["Positioning", "Stands between his man and the net."],
	"discipline": ["Discipline", "How seldom he makes mistakes: penalties, and pucks given away. A player without it is harder to get past. It doesn't count towards his overall."],
	"gap_control": ["Gap control", "Stays close to the one who carries the puck in. Fewer get past him, and there are fewer rushes."],
	"wrist_power": ["Wrist power", "How hard his wrist shot is."],
	"wrist_accuracy": ["Wrist accuracy", "How well he picks his spots with a wrist shot."],
	"slap_power": ["Slap power", "How hard his slap shot is. Matters most from the point."],
	"slap_accuracy": ["Slap accuracy", "How often his slap shot goes where he wants it. Matters most from the point."],
	"quick_release": ["Quick release", "Gets the shot away before a defender or the goalie is ready."],
	"pass_accuracy": ["Pass accuracy", "Puts his passes on the stick."],
	"pass_power": ["Pass power", "Passes hard enough to get through, up the ice and across."],
	"deking": ["Deking", "Beats a defender one against one."],
	"puck_control": ["Puck control", "Catches hard passes and seldom fumbles."],
	"puck_protection": ["Puck protection", "Keeps his body between the puck and the defender, and draws penalties."],
	"skating": ["Speed", "How fast he gets."],
	"acceleration": ["Acceleration", "How quickly he gets up to speed."],
	"stamina": ["Stamina", "How slowly he tires, how fast he recovers on the bench and how long his shifts can be."],
	"edge_work": ["Edge work", "Turns, cuts and stops. Harder to catch with the puck and to lose without it."],
	"strength": ["Strength", "Wins battles along the boards and holds his place in front of the net."],
	"toughness": ["Toughness", "Plays through hits and small injuries, and drops the gloves more often."],
	"balance": ["Balance", "Stays on his feet and keeps the puck when he is hit."],
	"durability": ["Durability", "How seldom he gets hurt and how soon he is back. It doesn't count towards his overall."],
	"checking_accuracy": ["Checking accuracy", "Hits cleanly: more hits that land and fewer penalties."],
	"checking_power": ["Checking power", "Hits that win the puck back."],
	"stick_checking": ["Stick checking", "Takes the puck off a carrier with his stick."],
	"shot_blocking": ["Shot blocking", "Gets in the lane when the shot comes."],
	"faceoffs": ["Faceoffs", "How often he wins the draw."],
}
## Every rating a skater has, in the order rows in saves are read. New ones go at the end.
const PARTS: Array[String] = [
	"pass_vision", "shot_vision", "shot_decisions", "offensive_positioning", "offensive_stick",
	"takeaways", "defensive_stick", "defensive_pass_vision", "defensive_positioning", "gap_control",
	"wrist_power", "wrist_accuracy", "slap_power", "slap_accuracy", "quick_release",
	"pass_accuracy", "pass_power", "deking", "puck_control", "puck_protection",
	"skating", "acceleration", "edge_work", "strength", "toughness", "balance", "durability",
	"checking_accuracy", "checking_power", "stick_checking", "shot_blocking", "faceoffs",
]
## What older data has, in the order of its rows.
const OLD: Array[String] = [
	"skating", "shooting", "passing", "puck_handling", "checking", "defense", "faceoffs", "offensive_iq", "defensive_iq", "stick_checking",
	"acceleration", "wrist_power", "slap_power",
]
const DURABILITY := "durability"
## Shown with the defensive ones, but not in their average. It is his tendency of that name, as a rating: from 45 to 99, usually 72.
const DISCIPLINE := "discipline"
const HEAD: Array[String] = ["offensive_iq", "defensive_iq"]
## The old ratings that are averages now.
const OLD_GROUPS: Array[String] = ["shooting", "passing", "puck_handling", "checking", "defense", "offensive_iq", "defensive_iq"]
## Every name for several parts together, main ratings and old ones.
const GROUPS := {
	"offensive_iq": ["pass_vision", "shot_vision", "shot_decisions", "offensive_positioning", "offensive_stick"],
	"defensive_iq": ["takeaways", "defensive_stick", "defensive_pass_vision", "defensive_positioning", "gap_control"],
	"shooting": ["wrist_power", "wrist_accuracy", "slap_power", "slap_accuracy", "quick_release"],
	"passing": ["pass_accuracy", "pass_power"],
	"puck_handling": ["deking", "puck_control", "puck_protection"],
	"checking": ["checking_accuracy", "checking_power", "strength"],
	"defense": ["stick_checking", "shot_blocking"],
	"playmaking": ["pass_accuracy", "pass_power", "deking", "puck_control", "puck_protection"],
	"agility": ["skating", "acceleration", "stamina", "edge_work"],
	"physical": ["strength", "toughness", "balance"],
	"defending": ["checking_accuracy", "checking_power", "stick_checking", "shot_blocking"],
}
## What stands in for a part in data that has only the old ratings.
const FALLBACK := {
	"pass_vision": "offensive_iq", "shot_vision": "offensive_iq", "shot_decisions": "offensive_iq", "offensive_positioning": "offensive_iq", "offensive_stick": "offensive_iq",
	"takeaways": "defensive_iq", "defensive_stick": "defensive_iq", "defensive_pass_vision": "defensive_iq", "defensive_positioning": "defensive_iq", "gap_control": "defensive_iq",
	"wrist_power": "shooting", "wrist_accuracy": "shooting", "slap_power": "shooting", "slap_accuracy": "shooting", "quick_release": "shooting",
	"pass_accuracy": "passing", "pass_power": "passing", "deking": "puck_handling", "puck_control": "puck_handling", "puck_protection": "puck_handling",
	"checking_accuracy": "checking", "checking_power": "checking", "strength": "checking", "toughness": "checking", "balance": "checking",
	"stick_checking": "defense", "shot_blocking": "defense", "acceleration": "skating", "edge_work": "skating",
}
## How players with the same old rating differ in its parts: points for each point another rating stands out, for a tendency at 100
## instead of 50, for each point of an old habit of hockey sense above the usual, and the luck.
const FROM := {
	"pass_vision": {"ratings": {"passing": 0.35}}, "shot_vision": {"ratings": {"shooting": 0.35}},
	"shot_decisions": {"style": {"risk": -4.0, "discipline": 2.0}, "sense": "decisions"},
	"offensive_positioning": {"style": {"net": 2.0}}, "offensive_stick": {"ratings": {"puck_handling": 0.2}, "style": {"net": 4.0}},
	"takeaways": {"ratings": {"puck_handling": 0.15}, "style": {"physical": -3.0, "forecheck": 2.0}, "sense": "anticipation"},
	"defensive_stick": {"ratings": {"defense": 0.15}}, "defensive_pass_vision": {"sense": "anticipation"},
	"defensive_positioning": {"ratings": {"defense": 0.2}, "style": {"join": -3.0}},
	"gap_control": {"ratings": {"skating": 0.4, "checking": -0.1}, "style": {"block": -3.0, "discipline": 2.0}},
	"wrist_power": {}, "wrist_accuracy": {}, "slap_power": {}, "slap_accuracy": {}, "quick_release": {"ratings": {"skating": 0.2}, "style": {"shoot": 4.0}},
	"pass_accuracy": {"style": {"discipline": 3.0}}, "pass_power": {"ratings": {"shooting": 0.2}},
	"deking": {"ratings": {"skating": 0.2}, "style": {"risk": 6.0}}, "puck_control": {"style": {"risk": -3.0}},
	"puck_protection": {"ratings": {"checking": 0.35, "skating": -0.1}, "style": {"physical": 4.0, "net": 4.0}},
	"checking_accuracy": {"ratings": {"skating": 0.15}, "style": {"discipline": 4.0}}, "checking_power": {"ratings": {"checking": 0.2}, "style": {"physical": 5.0}},
	"strength": {"ratings": {"checking": 0.2, "skating": -0.15}, "style": {"net": 3.0}},
	"stick_checking": {}, "shot_blocking": {"ratings": {"skating": -0.2}, "style": {"block": 9.0}},
}
const LUCK := 6.0
const LOWEST := 20
const HIGHEST := 99
const USUAL_DURABILITY := 70.0
const DURABILITY_SPREAD := 10.0


## Whether he has the parts, instead of only the old ratings.
static func is_split(player: Player) -> bool:
	return player.ratings.has("edge_work") and not player.ratings.has("shooting")


## A main rating or an old one, from its parts.
static func average(player: Player, group: String) -> float:
	var total := 0.0
	var parts: Array = GROUPS[group]
	for key: String in parts:
		total += player.rating(key)
	return total / parts.size()


## The main rating a rating belongs to, itself for a main one, and for a goalie's.
static func main_of(key: String) -> String:
	if MAIN.has(key):
		return key
	for main: String in MAIN:
		if key in MAIN[main]["parts"]:
			return main
	return str({"passing": "playmaking", "puck_handling": "playmaking", "checking": "defending", "defense": "defending"}.get(key, key))


static func title(key: String) -> String:
	return str(MAIN[key]["title"]) if MAIN.has(key) else str(ABOUT[key][0])


## Moves the parts by the same amount until their average is `wanted`. Whoever can't move any more leaves it to the others.
static func set_average(ratings: Dictionary, parts: Array, wanted: float) -> void:
	var left := roundi(wanted * parts.size())
	for key: String in parts:
		left -= int(ratings[key])
	while left != 0:
		var way := signi(left)
		var free := parts.filter(func(key: String) -> bool: return int(ratings[key]) < HIGHEST if way > 0 else int(ratings[key]) > LOWEST)
		if free.is_empty():
			return
		var step := maxi(absi(left) / free.size(), 1)
		for key: String in free:
			if left == 0:
				return
			var before := int(ratings[key])
			ratings[key] = clampi(before + way * step, LOWEST, HIGHEST)
			left -= int(ratings[key]) - before


## Everything but durability moves by this much.
static func shift(player: Player, by: int) -> void:
	for key: String in player.ratings:
		if key != DURABILITY:
			player.set_rating(key, clampi(int(player.ratings[key]) + by, LOWEST, HIGHEST))


## Splits old ratings into the parts, and fills in what is missing. `key` is who he is: the same one always gives the same, and none
## of the game's own luck is used. Parts that are given stay, and so does the overall of whoever only has old ratings. It does
## nothing as long as too little is known about him.
static func settle(player: Player, key: String) -> void:
	var ratings := player.ratings
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from(key + "/durability")
	if not ratings.has(DURABILITY) and not ratings.is_empty():
		ratings[DURABILITY] = clampi(roundi(rng.randfn(USUAL_DURABILITY, DURABILITY_SPREAD)), 25, HIGHEST)
	if player.is_goalie() or is_split(player):
		return
	# The stick is worked out from how good he is, not from how it is.
	var given := PARTS.filter(func(part: String) -> bool: return ratings.has(part) and part != "stick_checking")
	if given.size() < PARTS.size() - 1 or not ratings.has("stick_checking"):
		_spread_main(ratings)
		for group in OLD_GROUPS:
			if not ratings.has(group):
				var some := (GROUPS[group] as Array).filter(func(part: String) -> bool: return ratings.has(part))
				if some.is_empty() and not group in HEAD:
					return
				if not some.is_empty():
					var sum := 0.0
					for part: String in some:
						sum += float(ratings[part])
					ratings[group] = roundi(sum / some.size())
		if not ratings.has("skating") or not ratings.has("faceoffs"):
			return
		if not ratings.has("acceleration"):
			ratings["acceleration"] = int(ratings["skating"])
		player.fill_iq(key)
		StickSkill.fill(player, key)
		var is_old := given.all(func(part: String) -> bool: return part in OLD or part == DURABILITY)
		player.set_rating("skating", int(ratings["skating"]))
		var wanted := player.overall()
		_split(player, key, given, float(wanted))
		if is_old:
			# Every point on all of them is almost one on the overall.
			for step in 90:
				if player.overall() == wanted:
					break
				shift(player, signi(wanted - player.overall()))
	for group in OLD_GROUPS:
		ratings.erase(group)
	for skill: String in player.skills.keys():
		if not SubSkills.TRAITS.has(skill):
			player.skills.erase(skill)
	player.set_rating("skating", int(ratings["skating"]))


## A file can give the main ratings that didn't exist before. Whatever else it says about their parts counts more.
static func _spread_main(ratings: Dictionary) -> void:
	var parts := {"playmaking": ["passing", "puck_handling"], "agility": ["skating", "acceleration", "edge_work"], "physical": ["strength", "toughness", "balance"],
		"defending": ["checking", "defense"]}
	for main: String in parts:
		if ratings.has(main):
			for key: String in parts[main]:
				if not ratings.has(key):
					ratings[key] = int(ratings[main])
			ratings.erase(main)


static func _split(player: Player, key: String, given: Array, level: float) -> void:
	var known := Tendencies.stand_out(player)
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from(key + "/skills")
	var ratings := player.ratings
	var checking := float(ratings["checking"])
	var made := {}
	for group in OLD_GROUPS:
		var free: Array = []
		var middle := float(ratings[group])
		for part: String in GROUPS[group]:
			var luck := rng.randfn(0.0, LUCK)
			if part in given:
				made[part] = int(ratings[part])
				continue
			if player.skills.has(part):
				# Kept as how much better than his rating he was, where 70 was no better.
				made[part] = clampi(roundi(middle + float(player.skills[part]) - 70.0), LOWEST, HIGHEST)
				free.append(part)
				continue
			var about: Dictionary = FROM[part]
			var value := (float(ratings[part]) if part == "stick_checking" else middle + luck)
			for skill: String in about.get("ratings", {}):
				value += float(about["ratings"][skill]) * float(known[skill])
			for habit: String in about.get("style", {}):
				value += float(about["style"][habit]) * player.tendency(habit)
			if about.has("sense") and player.sense.has(about["sense"]):
				value += 0.5 * (float(player.sense[about["sense"]]) - Sense.USUAL)
			made[part] = clampi(roundi(value), LOWEST, HIGHEST)
			free.append(part)
		if not free.is_empty():
			# Those that are given stay, so the others make up for them.
			var want := middle * (GROUPS[group] as Array).size()
			for part: String in GROUPS[group]:
				if not part in free:
					want -= float(made[part])
			set_average(made, free, want / free.size())
	var others := {
		"edge_work": player.legs() + rng.randfn(0.0, LUCK),
		"balance": checking * 0.5 + player.legs() * 0.5 + rng.randfn(0.0, LUCK),
		"toughness": checking * 0.4 + level * 0.6 + 6.0 * player.tendency("physical") + 4.0 * player.tendency("fight") + rng.randfn(0.0, LUCK),
	}
	for part: String in others:
		if not part in given:
			made[part] = clampi(roundi(others[part]), LOWEST, HIGHEST)
	for group in OLD_GROUPS:
		ratings.erase(group)
	for part: String in made:
		player.set_rating(part, made[part])


# --- Growing older ---

## Everything moves by `amount`, and each part a little on its own. The legs go first and the head last.
static func change(player: Player, amount: float, spread: float, declining := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("skills/%d/%d/%d" % [player.id, player.age, roundi(amount * 100.0)])
	for key in PARTS:
		if key == DURABILITY:
			continue
		var by := amount + (rng.randfn(0.0, spread) if spread > 0.0 else 0.0)
		if declining:
			if key in ["skating", "acceleration", "edge_work"]:
				by -= 0.7
			elif FALLBACK.get(key, "") in HEAD:
				by += 0.5
			elif key != "strength":
				by -= 0.2
		# Rounding up or down at random keeps small changes from disappearing.
		player.set_rating(key, clampi(floori(float(player.ratings[key]) + by + rng.randf()), LOWEST, HIGHEST))
	if spread > 0.0:
		wear(player, declining)


## Bodies hold up a little less every year once they are past their best.
static func wear(player: Player, declining: bool) -> void:
	if not player.ratings.has(DURABILITY):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("wear/%d/%d" % [player.id, player.age])
	player.ratings[DURABILITY] = clampi(roundi(float(player.ratings[DURABILITY]) + rng.randfn(-0.9 if declining else 0.0, 0.8)), LOWEST, HIGHEST)
