class_name Sponsors
## The companies that advertise in a league. Each is a set of named values:
##   name    what the ad says in big letters
##   kind    what they sell, such as "electronics"
##   lines   slogans; every game shows one of them
##   jabs    slogans that make fun of their rival, only used when the rival advertises too
##   rival   the name of the company they can't stand
##   color, ink, accent   the background, the name and the slogan
##   country, or a list in countries   only advertises in arenas there, by the codes in world/countries.json
## Only the name is needed. A plain text is a company with just a name.

const COLORS: Array[String] = ["0b3d6e", "f4f4f4", "a3161f", "16181d", "f2b01e", "0f6b4f", "f4f4f4", "4a2a7a"]
const COLOR_KEYS: Array[String] = ["color", "ink", "accent"]
const LIST_KEYS: Array[String] = ["lines", "jabs"]
## The two spots either side of centre ice that the TV camera sees most. Rivals get these.
const RIVAL_SPOTS: Array[int] = [2, 3]
## How many ads fit on the far boards, the near boards and behind the goals. The Bowl puts them up in this order.
const FAR_PLACES := 6
const NEAR_PLACES := 7
const END_PLACES := 2
## How many companies of its own country an arena has. With the four that are everywhere, all fit where the TV camera looks.
const LOCAL_ADS := 4
## One arena in this many has two rivals from its country.
const RIVALS_EVERY := 4


## What is wrong with a list from a league file, or "" if nothing is.
static func problem(list: Variant) -> String:
	if not list is Array:
		return "\"sponsors\" must be a list."
	for i in (list as Array).size():
		var entry: Variant = list[i]
		var where := "Sponsor %d" % (i + 1)
		if entry is String:
			continue
		if not entry is Dictionary:
			return "%s must be a name or a set of named values." % where
		if str((entry as Dictionary).get("name", "")).strip_edges() == "":
			return "%s needs a \"name\"." % where
		for key in LIST_KEYS:
			if not (entry as Dictionary).get(key, []) is Array:
				return "%s: \"%s\" must be a list of texts." % [where, key]
		for key in COLOR_KEYS:
			if entry.has(key) and not Color.html_is_valid(str(entry[key])):
				return "%s: \"%s\" must be a color like \"#0b3d6e\"." % [where, key]
	return ""


## What is wrong with the countries of the teams and sponsors in a league file, or "" if nothing is.
static func country_problem(data: Dictionary, table: Dictionary) -> String:
	for team: Dictionary in data["teams"]:
		if team.has("country") and not table.has(str(team["country"])):
			return "Team %s: the country \"%s\" isn't in countries.json." % [team["id"], team["country"]]
	var list: Array = data.get("sponsors", [])
	for i in list.size():
		if not list[i] is Dictionary:
			continue
		if not (list[i] as Dictionary).get("countries", []) is Array:
			return "Sponsor %d: \"countries\" must be a list of country codes." % (i + 1)
		for code: Variant in _countries(list[i]):
			if not table.has(str(code)):
				return "Sponsor %d: the country \"%s\" isn't in countries.json." % [i + 1, code]
	return ""


## Fills in whatever a list from a league file or a save leaves out.
static func complete(list: Array) -> Array[Dictionary]:
	var done: Array[Dictionary] = []
	for i in list.size():
		var sponsor: Dictionary = (list[i] as Dictionary).duplicate(true) if list[i] is Dictionary else {"name": str(list[i])}
		if not sponsor.has("color"):
			sponsor["color"] = COLORS[i % COLORS.size()]
		if not sponsor.has("ink"):
			sponsor["ink"] = "14305c" if Color(str(sponsor["color"])).get_luminance() > 0.5 else "ffffff"
		if not sponsor.has("accent"):
			sponsor["accent"] = sponsor["ink"]
		done.append(sponsor)
	return done


static func find(sponsors: Array[Dictionary], name: String) -> Dictionary:
	for sponsor in sponsors:
		if str(sponsor["name"]).to_lower() == name.to_lower():
			return sponsor
	return {}


## The company's rival if both advertise in this league, or else an empty set.
static func rival_of(sponsors: Array[Dictionary], sponsor: Dictionary) -> Dictionary:
	return find(sponsors, str(sponsor.get("rival", "")))


static func _countries(sponsor: Dictionary) -> Array:
	return sponsor.get("countries", [sponsor["country"]] if sponsor.has("country") else [])


static func _is_everywhere(sponsor: Dictionary) -> bool:
	return _countries(sponsor).is_empty()


## The companies in a team's arena: all those without a country, and a few from the team's own country.
## The same teams and companies always give the same answer, so an arena keeps its sponsors.
static func for_arena(sponsors: Array[Dictionary], home: Team, teams: Array[Team]) -> Array[Dictionary]:
	var here := sponsors.filter(_is_everywhere)
	var locals := sponsors.filter(func(sponsor: Dictionary) -> bool: return home.country in _countries(sponsor))
	if not locals.is_empty():
		var arenas: Array[String] = []
		for team in teams:
			if team.country == home.country:
				arenas.append(team.id)
		arenas.sort()
		for i: int in _deal(locals, arenas.size())[arenas.find(home.id)]:
			here.append(locals[i])
	return here if not here.is_empty() else sponsors


## Shares a country's companies out over its arenas, as places in the list. Those with the fewest arenas so far
## go first, so everyone gets about as many.
static func _deal(companies: Array[Dictionary], arenas: int) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var rivals: Array[Array] = []
	for i in companies.size():
		var other := companies.find(rival_of(companies, companies[i]))
		if other >= 0 and other != i and not [other, i] in rivals:
			rivals.append([i, other])
	var size := mini(maxi(LOCAL_ADS, ceili(companies.size() / float(arenas))), companies.size())
	var used: Array[int] = []
	used.resize(companies.size())
	used.fill(0)
	var deals: Array[Array] = []
	for arena in arenas:
		var chosen: Array = []
		# Tries again when another arena already has the same ones, with more luck each time once everyone has had a turn.
		for attempt in 20:
			chosen = rivals[arena / RIVALS_EVERY % rivals.size()].duplicate() if arena % RIVALS_EVERY == 0 and not rivals.is_empty() else []
			var luck := 1.0 if 0 in used else 1.0 + attempt * 0.2
			var turns := used.map(func(count: int) -> float: return count + rng.randf() * luck)
			var order := range(companies.size())
			order.sort_custom(func(a: int, b: int) -> bool: return turns[a] < turns[b])
			for i: int in order:
				if chosen.size() < size and not i in chosen:
					chosen.append(i)
			chosen.sort()
			if not chosen in deals:
				break
		for i: int in chosen:
			used[i] += 1
		deals.append(chosen)
	return deals


## Gives a save from before arenas had their own sponsors the ones in its league pack.
## A save with companies that are not in the pack keeps its own list.
static func add_to_old_league(league: League) -> void:
	var loader := LeagueLoader.new()
	var data := loader.read_pack(league.pack)
	if data.is_empty() or not loader._validate(data) or country_problem(data, league.names.get("table", {})) != "":
		return
	var listed := complete(data.get("sponsors", []))
	if league.sponsors.any(func(sponsor: Dictionary) -> bool: return find(listed, str(sponsor["name"])).is_empty()):
		return
	league.sponsors = listed
	for entry: Dictionary in data["teams"]:
		var team := league.team_by_id(str(entry["id"]))
		if team:
			team.country = str(entry.get("country", ""))


## One game's ads in the order they go around the rink, each with a "line" to show.
## The ones with something to say come first, where the TV camera looks, and two rivals face off
## beside centre ice. The rest move around from game to game.
static func for_game(sponsors: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var ads: Array[Dictionary] = []
	for sponsor in sponsors:
		var ad := sponsor.duplicate(true)
		var lines: Array = sponsor.get("lines", []).duplicate()
		if not rival_of(sponsors, sponsor).is_empty():
			lines.append_array(sponsor.get("jabs", []))
		ad["line"] = str(lines[rng.randi() % lines.size()]) if lines else ""
		ads.append(ad)
	for i in range(ads.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var moved := ads[i]
		ads[i] = ads[other]
		ads[other] = moved
	var talkers := ads.filter(func(ad: Dictionary) -> bool: return ad["line"] != "")
	var others := ads.filter(func(ad: Dictionary) -> bool: return ad["line"] == "")
	ads.assign(talkers + others)
	if ads.size() <= RIVAL_SPOTS[1]:
		return ads
	# Rivals that are in every arena go before those from one country.
	for ad: Dictionary in ads.filter(_is_everywhere) + ads:
		var rival := rival_of(ads, ad)
		if not rival.is_empty() and rival != ad:
			ads.erase(ad)
			ads.erase(rival)
			ads.insert(RIVAL_SPOTS[0], ad)
			ads.insert(RIVAL_SPOTS[1], rival)
			break
	return ads if ads.all(_is_everywhere) else _by_place(ads)


## An ad for every place on the boards. After the far side, the next ones go behind the goals, which the TV camera sees
## when the play is there, and the rest on the near side.
static func _by_place(ads: Array[Dictionary]) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	for i in FAR_PLACES:
		placed.append(ads[i % ads.size()])
	for i in NEAR_PLACES:
		placed.append(ads[(FAR_PLACES + END_PLACES + i) % ads.size()])
	for i in END_PLACES:
		placed.append(ads[(FAR_PLACES + i) % ads.size()])
	return placed


## Splits a slogan into two lines: after a sentence if it has two, or else near the middle.
static func two_lines(text: String) -> PackedStringArray:
	var best := -1
	for i in text.length():
		if text[i] != " ":
			continue
		if i > 0 and text[i - 1] in [".", "?", "!"]:
			best = i
			break
		if best < 0 or absi(i * 2 - text.length()) < absi(best * 2 - text.length()):
			best = i
	return PackedStringArray([text]) if best < 0 else PackedStringArray([text.left(best), text.substr(best + 1)])
