class_name Positions
extends RefCounted
## Where a player is at home. Defensemen are left or right ones, like in real hockey: mostly the side of their shot, though a
## fair number of left shots have made the right side their own. Many players know a second position, which costs them next to
## nothing. Anywhere else they are out of position, and the further from home the more it costs.
##
## Player.position stays "D" for both kinds of defensemen, because rosters, contracts and the draft count them together.

const SLOTS: Array[String] = ["C", "LW", "RW", "LD", "RD", "G"]
const NAMES := {"C": "Center", "LW": "Left wing", "RW": "Right wing", "LD": "Left defense", "RD": "Right defense", "G": "Goalie"}
## Rating points off everything he does in a second position, on the wrong side, at center when he is a wing (or the other
## way round), and as a forward on defense (or the other way round).
const SECOND := 1.5
const WRONG_SIDE := 4.0
const WING_TO_CENTER := 8.0
const CENTER_TO_WING := 5.0
const OTHER_END := 16.0
const GOALIE := 45.0
## How many know a second position.
const DEFENSE_BOTH := 0.36
const CENTER_WING := 0.5
const WING_BOTH := 0.4
const WING_CENTER := 0.16


## His own spot: "C", "LW", "RW", "LD", "RD" or "G".
static func natural(player: Player) -> String:
	if player.position != "D":
		return player.position
	if player.side == "":
		fill(player)
	return player.side


## The other positions he knows.
static func seconds(player: Player) -> Array[String]:
	if not player.knows_others:
		fill(player)
	return player.others


## Decides what nobody has said about him yet. The same player always comes out the same.
static func fill(player: Player) -> void:
	if player.knows_others and (player.position != "D" or player.side != ""):
		return
	var key := ("positions/%s/%s" % [player.full_name(), player.position]).md5_text()
	var first := (key.left(6).hex_to_int() % 1000) / 1000.0
	var second := (key.substr(6, 6).hex_to_int() % 1000) / 1000.0
	var third := (key.substr(12, 6).hex_to_int() % 1000) / 1000.0
	if player.position == "D" and player.side == "":
		var own := "LD" if player.shoots == "L" else "RD"
		player.side = _other_side(own) if first < (0.24 if own == "LD" else 0.05) else own
	if player.knows_others:
		return
	player.knows_others = true
	player.others = []
	match player.position:
		"D":
			# Whoever plays against his shot has nearly always played on the other side as well.
			var at_home := (player.side == "LD") == (player.shoots == "L")
			if second < (DEFENSE_BOTH if at_home else 0.8):
				player.others.append(_other_side(player.side))
		"C":
			if second < CENTER_WING:
				player.others.append("LW" if (player.shoots == "L") == (third < 0.8) else "RW")
		"LW", "RW":
			if second < WING_BOTH:
				player.others.append(_other_side(player.position))
			if third < WING_CENTER:
				player.others.append("C")


## Whether he has just the positions that fill() would give him.
static func is_usual(player: Player) -> bool:
	var other := Player.new()
	other.first_name = player.first_name
	other.last_name = player.last_name
	other.position = player.position
	other.shoots = player.shoots
	fill(other)
	return other.side == player.side and other.others == player.others


## Everyone of a team, before games that are played at the same time.
static func fill_team(team: Team) -> void:
	for player: Player in team.roster + team.reserves:
		fill(player)


static func _other_side(slot: String) -> String:
	return {"LD": "RD", "RD": "LD", "LW": "RW", "RW": "LW"}[slot]


## Rating points he loses in this slot. 0 at home.
static func cost(player: Player, slot: String) -> float:
	var home := natural(player)
	if slot == home:
		return 0.0
	if (slot == "G") != (home == "G"):
		return GOALIE
	if slot in seconds(player):
		return SECOND
	var is_back := slot in Team.DEFENSE_SLOTS
	if is_back != (player.position == "D"):
		return OTHER_END
	if slot == "C":
		return WING_TO_CENTER
	return CENTER_TO_WING if home == "C" else WRONG_SIDE


## The same for a game, where a league can make it count more, less (0 to 3) or not at all: the rule "out_of_position".
static func cost_in(player: Player, slot: String, rules: Dictionary) -> float:
	return cost(player, slot) * float(rules.get("out_of_position", 1.0))


## His overall in this slot.
static func rated(player: Player, slot: String) -> int:
	return maxi(roundi(player.overall() - cost(player, slot)), 1)


## Such as "LW/C": his own position and the others he knows.
static func text(player: Player) -> String:
	return "/".join([natural(player)] + seconds(player))


## Such as "Left wing, also center".
static func words(player: Player) -> String:
	var known: Array[String] = []
	for slot in seconds(player):
		known.append((NAMES[slot] as String).to_lower())
	return str(NAMES[natural(player)]) + (", also " + " and ".join(known) if not known.is_empty() else "")


## For the lines screen: what playing here does to him, or "" at home.
static func note(player: Player, slot: String) -> String:
	var lost := cost(player, slot)
	if lost <= 0.0:
		return ""
	if lost <= SECOND:
		return "Second position: he knows it, and loses only about %.1f points" % lost
	return "Out of position: his own is %s, so he loses about %d points" % [(NAMES[natural(player)] as String).to_lower(), roundi(lost)]


## Reads "LD", "LW/C" and the like: { position, side, others }, or {} if the first isn't a position.
static func read(written: String) -> Dictionary:
	var found := {}
	for part in written.to_upper().replace(",", "/").split("/", false):
		var slot := part.strip_edges()
		if slot != "D" and not slot in SLOTS:
			continue
		if found.is_empty():
			found = {"position": "D" if slot in ["LD", "RD"] else slot, "others": [] as Array[String]}
			if slot in ["LD", "RD"]:
				found["side"] = slot
		elif slot != "D" and slot != "G" and slot != found.get("side", found["position"]) and not slot in found["others"]:
			(found["others"] as Array[String]).append(slot)
	return found
