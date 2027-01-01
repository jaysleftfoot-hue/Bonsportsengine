class_name BseNetworks
extends RefCounted
## The TV networks that show a league's games, and which of them shows which game. Every sport uses this.
## They come from a file, networks.json. Each is a set of named values:
##   id, name, short, slogan
##   role      "regional", "prime_time" or "playoffs"
##   design    the score graphic, one of DESIGNS. A playoff network can have a list, from the first round to the final
##   mark      the logo, one of MARKS, or nothing for the short name. A picture can replace it, see BseNetworkMark
##   colors    main (behind the mark), dark, accent and ink
##   lower_third   the graphic with names near the bottom, also one of DESIGNS or a list. Without it, the one of the score graphic
##   lower_third_colors   colors for it that differ from the others
##   event, final   what a playoff network calls the playoffs and the last round
## A regional network can also list whose games it shows, such as "teams" or "conferences". Those that nobody lists are
## shared out evenly. Nothing here uses a league's luck or changes a league.

const FILE := "networks.json"
const ROLES: Array[String] = ["regional", "prime_time", "playoffs"]
const DESIGNS: Array[String] = ["wedge", "pill", "tiles", "ribbon", "stack", "ring", "bsn_slate", "bsn_rail", "bsn_crest", "bsn_crown"]
const MARKS: Array[String] = ["faux", "xyz", "csb", "nbd", "yapn", "boom", "bsn"]
const COLORS := {"main": "#1c2a44", "dark": "#0d1420", "accent": "#ffc629", "ink": "#ffffff"}
const WEEK := 7


# --- Reading the file ---

## What is wrong with the file at a path, or "". No file is fine. `groups` is the name of the list of a regional network,
## such as "teams", and `ids` are those that exist.
static func problem_in(path: String, groups: String, ids: Array) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return "%s, line %d: %s" % [FILE, json.get_error_line() + 1, json.get_error_message()]
	return problem(json.data, groups, ids)


## What is wrong with the contents of the file, or "". Without `ids`, any is accepted.
static func problem(data: Variant, groups: String, known: Array = []) -> String:
	if not data is Dictionary or not (data as Dictionary).get("networks", []) is Array:
		return "networks.json needs a \"networks\" list."
	var weekly: Variant = data.get("prime_time_per_week", 0)
	if not (weekly is float or weekly is int) or weekly < 0 or weekly > 50:
		return "networks.json: \"prime_time_per_week\" must be a number from 0 to 50."
	var one := groups.trim_suffix("s")
	var ids := {}
	var shown := {}
	var list: Array = data.get("networks", [])
	for i in list.size():
		if not list[i] is Dictionary:
			return "networks.json: network %d must be a set of named values." % (i + 1)
		var network: Dictionary = list[i]
		var id := str(network.get("id", ""))
		if not id.is_valid_filename():
			return "networks.json: network %d needs an \"id\" of plain letters." % (i + 1)
		var where := "networks.json, \"%s\": " % id
		if ids.has(id):
			return where + "two networks share this id."
		ids[id] = true
		var wrong := _entry_problem(network, groups)
		if wrong != "":
			return where + wrong
		for entry: Variant in network.get(groups, []):
			if not known.is_empty() and not str(entry) in known:
				return where + "no %s has the id \"%s\"." % [one, entry]
			if shown.has(str(entry)):
				return where + "%s is already on \"%s\"." % [entry, shown[str(entry)]]
			shown[str(entry)] = id
	return ""


static func _entry_problem(network: Dictionary, groups: String) -> String:
	if str(network.get("name", "")).strip_edges() == "":
		return "it needs a \"name\"."
	if not str(network.get("role", "")) in ROLES:
		return "\"role\" must be regional, prime_time or playoffs."
	var designs: Array = _listed(network.get("design", "pill"))
	if designs.is_empty():
		return "\"design\" can't be an empty list."
	for design: Variant in designs:
		if not str(design) in DESIGNS:
			return "there is no design called \"%s\". Use one of: %s." % [design, ", ".join(DESIGNS)]
	if network.has("mark") and not str(network["mark"]) in MARKS:
		return "there is no mark called \"%s\". Use one of: %s, or leave it out." % [network["mark"], ", ".join(MARKS)]
	for design: Variant in _listed(network.get("lower_third", [])):
		if not str(design) in DESIGNS:
			return "there is no lower third called \"%s\". Use one of: %s." % [design, ", ".join(DESIGNS)]
	for colors: String in ["colors", "lower_third_colors"]:
		if not network.get(colors, {}) is Dictionary:
			return "\"%s\" must be a set of named colors." % colors
		for key: Variant in network.get(colors, {}):
			if not COLORS.has(key):
				return "\"%s\" can have main, dark, accent and ink, not \"%s\"." % [colors, key]
			if not network[colors][key] is String or not Color.html_is_valid(network[colors][key]):
				return "color \"%s\" must be like \"#0b3d6e\"." % key
	if not network.get(groups, []) is Array:
		return "\"%s\" must be a list of %s ids." % [groups, groups.trim_suffix("s")]
	return ""


static func _listed(value: Variant) -> Array:
	return value if value is Array else [value]


## Fills in what a network leaves out, and turns its colors into Colors.
static func complete(network: Dictionary, groups: String) -> Dictionary:
	var done := network.duplicate(true)
	done["short"] = str(network.get("short", str(network["name"]).left(5))).to_upper()
	done["slogan"] = str(network.get("slogan", ""))
	done["mark"] = str(network.get("mark", ""))
	done["design"] = _listed(network.get("design", "pill"))
	done[groups] = network.get(groups, [])
	done["event"] = str(network.get("event", "Playoffs"))
	done["final"] = str(network.get("final", "Final"))
	done["pictures"] = []
	done["lower_third"] = _listed(network.get("lower_third", []))
	for colors: String in ["colors", "lower_third_colors"]:
		var own: Dictionary = network.get(colors, {})
		done[colors] = {}
		for key: String in COLORS:
			if colors == "colors" or own.has(key):
				done[colors][key] = Color(str(own.get(key, COLORS[key])))
	return done


## The networks by role, with the number of prime time games: { regional, prime_time, playoffs, per_week }. `sources` are the
## contents of files, the most important first. A role that the first leaves out comes from the next. `pictures` are the
## folders that can hold a logo.
static func gather(sources: Array, groups: String, per_week: int, pictures: Array) -> Dictionary:
	var found := {"regional": [], "prime_time": [], "playoffs": [], "per_week": per_week}
	var counted := false
	for data: Variant in sources:
		var wrong := problem(data, groups)
		if wrong != "":
			push_warning("%s The game's own networks are used." % wrong)
			continue
		if not counted:
			found["per_week"] = int(data.get("prime_time_per_week", per_week))
			counted = true
		for role in ROLES:
			if (found[role] as Array).is_empty():
				for entry: Dictionary in data.get("networks", []):
					if entry["role"] == role:
						var network := complete(entry, groups)
						network["pictures"] = pictures
						found[role].append(network)
	return found


## The contents of the files in some folders, for gather(). Folders without one are left out.
static func files(folders: Array) -> Array:
	var all := []
	for folder: String in folders:
		var path := folder.path_join(FILE)
		if FileAccess.file_exists(path):
			all.append(JSON.parse_string(FileAccess.get_file_as_string(path)))
	return all


# --- Who shows what ---

## The final always has the last design. With fewer rounds than designs the first ones are left out, and with more the first
## one is repeated.
static func design_for_round(designs: Array, index: int, rounds: int) -> String:
	return designs[clampi(designs.size() - rounds + index, 0, designs.size() - 1)]


## The network of every team or conference, by id. Those that no network asks for go to the ones with the fewest, in the
## order they come in.
static func share_out(ids: Array, networks: Array, groups: String) -> Dictionary:
	var shown := {}
	if networks.is_empty():
		return shown
	var counts: Array[int] = []
	for network: Dictionary in networks:
		counts.append(0)
		for id: Variant in network[groups]:
			shown[str(id)] = network
	for id: Variant in ids:
		if shown.has(id):
			counts[networks.find(shown[id])] += 1
	for id: Variant in ids:
		if not shown.has(id):
			var least := counts.find(counts.min())
			shown[id] = networks[least]
			counts[least] += 1
	return shown


## A week's prime time games: game -> network. `choices` are [appeal, number in the schedule, game, day, home, away]. No
## team is on twice, and no network has two games on a day.
static func pick(choices: Array[Array], stations: Array, per_week: int) -> Dictionary:
	var picked := {}
	if stations.is_empty() or per_week <= 0:
		return picked
	choices.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var busy := {}
	var nights := {}
	var counts: Array[int] = []
	counts.resize(stations.size())
	for choice in choices:
		var tonight: Array = nights.get_or_add(choice[3], [])
		if busy.has(choice[4]) or busy.has(choice[5]) or tonight.size() == stations.size():
			continue
		var station := -1
		for i in stations.size():
			if not i in tonight and (station < 0 or counts[i] < counts[station]):
				station = i
		tonight.append(station)
		counts[station] += 1
		busy[choice[4]] = true
		busy[choice[5]] = true
		picked[choice[2]] = stations[station]
		if picked.size() == per_week:
			break
	return picked


## How good a game is for prime time: strong teams that are close, a little extra, and a bit of chance that is always the
## same for the same name. `home` and `away` are from 0 to 1.
static func appeal(home: float, away: float, extra: float, name: String, chance: float) -> float:
	return home + away - absf(home - away) * 0.8 + extra + (hash(name) & 0xffff) / 65535.0 * chance


# --- Words ---

## Such as "PHI leads 2-1", "Series tied 1-1" or "PHI wins 4-2". `winner` is who has just won this game, if it is over.
static func series_text(shown: Dictionary, winner: Object = null) -> String:
	if not shown.has("wins") or int(shown["best_of"]) < 2:
		return ""
	var wins: Array = (shown["wins"] as Array).duplicate()
	if winner:
		wins[(shown["teams"] as Array).find(winner)] += 1
	if wins[0] == wins[1]:
		return "Series tied %d-%d" % wins if wins[0] > 0 else "Best of %d" % shown["best_of"]
	var ahead: Object = shown["teams"][0 if wins[0] > wins[1] else 1]
	return "%s %s %d-%d" % [ahead.id, "wins" if wins.max() > int(shown["best_of"]) / 2 else "leads", wins.max(), wins.min()]


## What the round is called on TV. The last one has the name the playoff network gives it.
static func round_text(shown: Dictionary) -> String:
	if not shown.has("round"):
		return ""
	return shown["network"]["final"] if shown["is_final"] and shown["network"]["role"] == "playoffs" else shown["round"]
