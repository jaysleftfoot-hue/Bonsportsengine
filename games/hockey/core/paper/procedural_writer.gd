class_name ProceduralWriter
extends PaperWriter
## The newspaper's own writer, and the one every other writer falls back on. It needs no model and no network.
## It plans an article from the fact sheet (which story leads, which follow, how the goals are told), builds each
## sentence from the Phrasebook, and steers away from phrasings the desk remembers using lately, so that two games
## of the same kind do not read alike. Its luck is its own and comes from the fact sheet: the same sheet and the
## same memory always give the same article.

## Slots that may be empty without the phrase being wrong.
const MAY_BE_EMPTY: Array[String] = ["ot", "h_ot", "how", "help", "span", "place", "pp"]
const BODY_STORIES := 3
## Stories about one player's night. Only one of them is told per player.
const NIGHTS: Array[String] = ["hat_trick", "big_night", "rookie_night"]
const NOTE_STORIES := 3

static var _choice := RegEx.create_from_string("\\[([^\\[\\]]*)\\]")
static var _slot := RegEx.create_from_string("\\{([^{}]*)\\}")
static var _an := RegEx.create_from_string("\\b([Aa]) (8|11|18|eight|eleven|eighteen)")

## Null writes without memory, which tests use.
var desk: Newsroom
var _rng := RandomNumberGenerator.new()
var _facts := {}
var _sum := {}
var _common := {}
## Players already named in this article, who go by their last name from then on.
var _named := {}
var _used := {}
## The phrasings of the article being written, in order. Tests look at it.
var said: Array[int] = []
var _shared_last := {}
## The second writer's state: whose voice, what the paper knows, what has been said, how the article opened.
const WRITERS := {
	"wire": {"name": "Hal Dunmore", "role": "Staff writer"},
	"homer": {"name": "Rosie Calloway", "role": "Beat writer"},
	"numbers": {"name": "Ned Varga", "role": "Hockey analyst"},
}
const STYLES: Array[String] = ["wire", "homer", "numbers"]
## For tests: writes everything in one voice.
static var style_override := ""
var _style := "wire"
var _ctx := {}
var _told := {}
var _refs := {}
var _shape := "result"
## Which of the paper's articles this is (see Newsroom.written), the manner of the coach who is quoted (1 short,
## 2 warm, 3 exact; 0 when nobody is), and the goals that got a scorer and a time of their own.
var _serial := 0
var _manner := 0
var _goals_told := {}


func _init(new_desk: Newsroom = null) -> void:
	desk = new_desk


func write(facts: Dictionary) -> Dictionary:
	_facts = facts
	_rng.seed = seed_of(facts)
	_named.clear()
	_used.clear()
	said.clear()
	_refs.clear()
	_told = {}
	_ctx = {}
	_shape = "result"
	_style = style_of(facts)
	_manner = 0
	_goals_told = {}
	_serial = 0
	if desk and facts.get("kind", "game") != "week" and not (facts.get("context", {}) as Dictionary).is_empty():
		desk.written += 1
		_serial = desk.written
	var text := _write_week() if facts.get("kind", "game") == "week" else _write_game()
	text["by"] = str(WRITERS[_style]["name"])
	text["role"] = str(WRITERS[_style]["role"])
	text["shape"] = _shape
	if desk and facts.get("kind", "game") != "week":
		# The desk remembers how the article opened and what led it, for the ones that follow.
		for angle: Dictionary in desk.angles:
			if int(angle["year"]) == int(facts["year"]) and int(angle["day"]) == int(facts["day"]):
				angle["shape"] = _shape
				angle["close"] = str(text.get("close", ""))
	return text


# --- Choosing and filling phrases ---

## One way of saying `key`, filled in. Prefers phrasings not used lately. "" if none of them can be filled.
func _say(key: String, slots := {}) -> String:
	var options: Array = Phrasebook.PHRASES.get(key, []) + PhrasebookTwo.PHRASES.get(key, []) + PhrasebookThree.PHRASES.get(key, [])
	var order: Array = []
	# What somebody said, and a look back at the paper's own pages, do not come back within Newsroom.QUIET articles.
	var guarded := desk != null and _serial > 0 and (key.begins_with("quote.") or key.begins_with("ctx.past."))
	for index in options.size():
		var option := str(options[index])
		var mine := 1
		# "h:" and the like: a phrasing only one voice uses. "1:" and the like: only one manner of coach.
		if option.length() > 2 and option[1] == ":":
			if option[0] in "123":
				if int(option[0]) != _manner:
					continue
				mine = 0
			elif option[0] != _style[0]:
				continue
			options[index] = option.substr(2)
		var id := hash("%s#%d" % [key, index])
		var age := -1
		# No phrasing twice in one article.
		if _used.has(id):
			continue
		elif (guarded or (mine == 0 and desk != null and _serial > 0)) and desk.spoken.has(id) and _serial - int(desk.spoken[id]) < Newsroom.QUIET:
			# The same holds for anything said in one coach's own manner, whatever it is.
			continue
		elif desk:
			age = desk.memory.rfind(id)
		# Fresh ones first, the coach's own way of talking ahead of the rest, in an order of the article's own; then
		# the ones used longest ago.
		order.append([age, mine, _rng.randi(), index, id])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else (a[1] < b[1] if a[1] != b[1] else a[2] < b[2]))
	for entry: Array in order:
		var named := _named.duplicate()
		var text := _fill(str(options[entry[3]]), slots)
		if text != "":
			_used[entry[4]] = true
			said.append(int(entry[4]))
			if desk:
				desk.remember(entry[4])
				if guarded or (int(entry[1]) == 0 and _serial > 0):
					desk.spoken[int(entry[4])] = _serial
			return text
		_named = named
	return ""


## Makes the choices in [a|b] and puts the facts in {slots}. "" when a slot has nothing to give.
func _fill(text: String, slots: Dictionary) -> String:
	var found := _choice.search(text)
	while found:
		var ways := found.get_string(1).split("|")
		text = text.left(found.get_start()) + ways[_rng.randi() % ways.size()] + text.substr(found.get_end())
		found = _choice.search(text)
	found = _slot.search(text)
	while found:
		var name := found.get_string(1)
		var value: Variant = slots.get(name, _common.get(name, null))
		if value is Callable:
			value = (value as Callable).call()
		if value == null or (str(value) == "" and not name in MAY_BE_EMPTY):
			return ""
		text = text.left(found.get_start()) + str(value) + text.substr(found.get_end())
		found = _slot.search(text, found.get_start() + str(value).length())
	# A phrase can hold two sentences, and the second may begin with a slot such as "the Royals".
	for mark: String in [". ", "? "]:
		var at := text.find(mark)
		while at >= 0 and at + 2 < text.length():
			text = text.left(at + 2) + text.substr(at + 2, 1).to_upper() + text.substr(at + 3)
			at = text.find(mark, at + 2)
	# "a 8-5 decision" and "a eight-game streak" are said "an".
	var wrong := _an.search(text)
	while wrong:
		text = text.left(wrong.get_start()) + wrong.get_string(1) + "n " + wrong.get_string(2) + text.substr(wrong.get_end())
		wrong = _an.search(text)
	return text


## A capital first and a full stop last.
static func _sentence(text: String) -> String:
	text = text.strip_edges()
	if text == "":
		return ""
	text = PaperText.capital(text)
	if text.right(1) == "\"" and text.length() > 1 and text.substr(text.length() - 2, 1) in [".", "!", "?"]:
		return text
	return text if text.right(1) in [".", "!", "?"] else text + "."


static func _join(sentences: Array) -> String:
	var kept: Array = []
	for text: String in sentences:
		if text.strip_edges() != "":
			kept.append(_sentence(text))
	return " ".join(kept)


# --- Names ---

func _player(key: String) -> Dictionary:
	return (_facts["players"] as Dictionary).get(key, {})


## A player's full name the first time, his last name after that.
func _who(key: String) -> String:
	var player := _player(key)
	if player.is_empty():
		return ""
	var full := ("%s %s" % [player["first"], player["last"]]).strip_edges()
	if _named.has(key) and not _shared_last.has(str(player["last"])) and str(player["last"]) != "":
		return str(player["last"])
	_named[key] = true
	return full


## For headlines, where there is no room for first names.
func _last(key: String) -> String:
	var player := _player(key)
	if player.is_empty():
		return ""
	if _shared_last.has(str(player["last"])) or str(player["last"]) == "":
		return ("%s %s" % [player["first"], player["last"]]).strip_edges()
	return str(player["last"])


static func _bare(team: Dictionary) -> String:
	return str(team["name"]) if str(team["name"]) != "" else str(team["city"])


static func _the(team: Dictionary) -> String:
	return "the " + str(team["name"]) if str(team["name"]) != "" else str(team["city"])


static func _city(team: Dictionary) -> String:
	return str(team["city"]) if str(team["city"]) != "" else _the(team)


## Team names take "were" and "are" even when they don't end in s. A bare city takes "was" and "is".
static func _with_verb(team: Dictionary, plural: String, singular: String) -> String:
	return "%s %s" % [_the(team), plural if str(team["name"]) != "" else singular]


## "a goal and two assists"
static func _line(goals: int, assists: int) -> String:
	var parts: Array = []
	if goals > 0:
		parts.append("a goal" if goals == 1 else PaperText.number(goals) + " goals")
	if assists > 0:
		parts.append("an assist" if assists == 1 else PaperText.number(assists) + " assists")
	return " and ".join(parts)


## "about two weeks" for an injury of so many days. Without `about` for time already missed.
static func _span(days: int, about := true) -> String:
	if days < 7:
		return "a few days"
	var text := "a week"
	if days >= 52:
		text = PaperText.number(maxi(int(round(days / 30.0)), 2)) + " months"
	elif days >= 38:
		text = "six weeks"
	elif days >= 25:
		text = "a month"
	elif days >= 11:
		text = PaperText.number(int(round(days / 7.0))) + " weeks"
	return ("about " if about else "") + text


static func _with_article(what: String) -> String:
	if what.ends_with("s"):
		return what
	return ("an " if what.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + what


static func _division(name: String) -> String:
	return name.replace(" Division", "").replace(" division", "")


static func _group(name: String) -> String:
	if name == "":
		return "league"
	return name if name.to_lower().contains("conference") else name + " Conference"


# --- The game article ---

func _write_game() -> Dictionary:
	_sum = Storylines.summary(_facts)
	var stories: Array = _facts.get("stories", [])
	if stories.is_empty():
		stories = Storylines.detect(_facts)
	_set_common()
	_ctx = _facts.get("context", {})
	var lead := {}
	var headline := ""
	var opening := ""
	for story: Dictionary in stories:
		var slots := _story_slots(story)
		var named := _named.duplicate()
		opening = _say(_key(story, "lead"), slots)
		headline = _say(_key(story, "h"), slots) if opening != "" else ""
		if opening != "" and headline != "":
			lead = story
			break
		_named = named
	# The angle: what else is known, and whether one of those things opens the article ahead of the result.
	var threads := _threads(lead)
	# The hook stands before the opening sentence, so whoever it names gets his full name there and his last name after.
	var named := _named
	_named = {}
	var hook := _hook(lead, threads)
	for key: String in _named:
		var player := _player(key)
		var full := ("%s %s" % [player["first"], player["last"]]).strip_edges()
		if named.has(key) and str(player["last"]) != "" and not _shared_last.has(str(player["last"])):
			opening = opening.replace(full, str(player["last"]))
	_named.merge(named)
	var first: Array = [hook, opening, _lead_follow(lead)]
	if hook == "":
		# A bare result gets company: the best thing the paper knows goes into the opening paragraph with it.
		first.append_array(_context(threads, 1, 40 if opening.length() > 120 else 0))
	# Each paragraph with what it is, so the order can be counted: see "order" in the answer.
	var parts: Array = [["open", _join(first)]]
	if lead.get("tag", "") == "champion":
		parts.append(["champion", _join(_champion())])
	# An article that opened on the standings stays with them for a paragraph before the game.
	if _shape == "table":
		parts.append(["context", _join(_context(threads, 2))])
	# The game in phases, and what the records say caused what.
	var plot := _plot(lead)
	var why := _why(lead)
	var quote := _quotes(lead, false, why)
	var body: Array = []
	var notes: Array = []
	var later: Array = []
	# One sentence about a player's night is enough, whichever story it comes from.
	var starred := {}
	if not lead.is_empty() and lead["tag"] in NIGHTS:
		starred[str(lead.get("player", ""))] = true
	for story: Dictionary in stories:
		# The state of a playoff series is told right after the opening sentence.
		if is_same(story, lead) or story["tag"] in ["result", "tie", "series_state"] or _covered(story, lead) or _told.has("tag:" + str(story["tag"])):
			continue
		# The run of play tells the goal that ended it, and that it took overtime or a shootout.
		if story["tag"] in ["overtime", "late_winner", "shootout"]:
			continue
		# The run of play has said how the deciding goal was scored.
		if story["tag"] == "special_teams" and str(story.get("how", "")) in ["short_handed", "power_play_winner"] and not lead.get("tag", "") in ["overtime", "late_winner"] and not _told.has("decider"):
			continue
		if body.size() >= BODY_STORIES and later.size() >= NOTE_STORIES:
			break
		if story["tag"] in NIGHTS:
			if starred.has(str(story.get("player", ""))):
				continue
			starred[str(story.get("player", ""))] = true
		if body.size() < BODY_STORIES and int(story["score"]) >= 24:
			var text := _say(_key(story, "body"), _story_slots(story))
			if text != "":
				body.append(text)
		elif later.size() < NOTE_STORIES:
			later.append(story)
	# The figures that explain something, and no more than two of them: the box score has the rest.
	var figures: Array = (_numbers(lead, stories, true) + _extra_stats()).filter(func(text: String) -> bool: return text != "")
	var because: Array = (why["sentences"] as Array) + figures.slice(0, 2 if _style == "numbers" else 1)
	# A cause the whole night hung on may come before the game itself; the background may too.
	var early := not (why["sentences"] as Array).is_empty() and str(why["rule"]) in EARLY_LINKS and _rng.randf() < 0.45
	var background := _join(_context(threads, 2, 16))
	var background_early := not early and _shape != "table" and background != "" and _rng.randf() < 0.3
	if early:
		parts.append(["why", _join(because)])
		for text: String in quote:
			parts.append(["quote", text])
	if background_early:
		parts.append(["context", background])
	for text: String in plot:
		parts.append(["phase", text])
	if not early:
		parts.append(["why", _join(because)])
		for text: String in quote:
			parts.append(["quote", text])
	parts.append(["body", _join(body)])
	if not background_early:
		parts.append(["context", background])
	var close := _close(lead)
	parts.append_array(close["parts"])
	parts = parts.filter(func(part: Array) -> bool: return part[1] != "")
	# Too little to go on, as for a game between two other teams: the plain figures and the standing fill it out.
	var words := 0
	for part: Array in parts:
		words += str(part[1]).split(" ", false).size()
	if words < 105:
		var at := parts.size() - (1 if str(parts[-1][0]) in ["close", "quote"] and parts.size() > 1 else 0)
		parts.insert(at, ["figures", _join(_numbers(lead, stories))])
		if close["kind"] in ["none", "quote"]:
			parts.append(["close", _join(_closing())])
		parts = parts.filter(func(part: Array) -> bool: return part[1] != "")
	# A lone short sentence joins the paragraph before it: the number sits with what it explains.
	var index := 2
	while index < parts.size():
		var kind := str(parts[index][0])
		var before := str(parts[index - 1][0])
		if kind in ["why", "body", "context", "figures"] and before in ["phase", "why", "body", "context"] and str(parts[index][1]).length() < 100 and str(parts[index - 1][1]).length() < 380:
			parts[index - 1][1] = "%s %s" % [parts[index - 1][1], parts[index][1]]
			parts.remove_at(index)
		else:
			index += 1
	var paragraphs: Array = parts.map(func(part: Array) -> String: return part[1])
	_vary(paragraphs)
	_introduce(paragraphs)
	_name_once(paragraphs)
	# The notebook is a box of its own, written last, so everyone in it gets his full name again.
	_named = {}
	for story: Dictionary in later:
		var text := _say(_key(story, "body"), _story_slots(story))
		if text != "":
			notes.append(_sentence(text))
	return {
		"headline": PaperText.capital(headline), "subhead": _deck(lead), "notes": notes, "lead": str(lead.get("tag", "")),
		"paragraphs": paragraphs, "order": parts.map(func(part: Array) -> String: return part[0]), "goals_told": str(_goals_told.size()), "close": str(close["kind"]),
		"links": why["rules"],
	}


## The phrase list for a story: its own kind if the book has one, or else the plain one.
func _key(story: Dictionary, part: String) -> String:
	var tag := str(story["tag"])
	var winner := int(_sum["winner"])
	var kinds: Array[String] = []
	match tag:
		"comeback":
			if bool(story.get("late", false)):
				kinds.append("late")
		"hat_trick", "big_night":
			if int(story["side"]) != winner:
				kinds.append("lost")
		"shutout":
			if str(story.get("player", "")) == "":
				kinds.append("team")
			elif bool(story.get("first", false)) and part == "body":
				kinds.append("first")
		"special_teams":
			kinds.append(str(story["how"]))
		"upset":
			if bool(story.get("early", false)):
				kinds.append("early")
		"milestone":
			kinds.append(str(story["what"]))
		"rookie_night":
			if story.has("saves"):
				kinds.append("goalie")
			elif int(story["side"]) != winner:
				kinds.append("lost")
		"series_won":
			if bool(story.get("sweep", false)):
				kinds.append("sweep")
		"series_state":
			if part == "h":
				kinds.append(str(story["state"]))
		"injury":
			if int(story["side"]) != winner and part == "h":
				return ""
	for kind in kinds:
		if Phrasebook.PHRASES.has("%s.%s.%s" % [tag, kind, part]):
			return "%s.%s.%s" % [tag, kind, part]
		# A kind with wording of its own must not borrow the plain story's when it would say something else.
		if kind in ["lost", "team", "goalie"] or tag in ["milestone", "special_teams"]:
			return ""
	return "%s.%s" % [tag, part]


## True when the lead already told this story's news.
func _covered(story: Dictionary, lead: Dictionary) -> bool:
	if lead.is_empty():
		return false
	var tag := str(story["tag"])
	var first := str(lead["tag"])
	if tag == first and str(story.get("player", "")) == str(lead.get("player", "")) and int(story["side"]) == int(lead["side"]):
		return true
	if str(story.get("player", "x")) == str(lead.get("player", "y")) and tag in ["hat_trick", "big_night", "rookie_night"] and first in ["hat_trick", "big_night", "rookie_night"]:
		return true
	return [first, tag] in [["champion", "series_won"], ["stolen", "shutout"], ["shutout", "stolen"], ["goalie_duel", "stolen"], ["stolen", "goalie_duel"]]


## The facts every sentence about this game can use.
func _set_common() -> void:
	var teams: Array = _facts["teams"]
	var goals: Array = _facts["goals"]
	var winner := int(_sum["winner"])
	var own := int(_facts.get("side", 0))
	var first := winner if winner >= 0 else 0
	var won: Dictionary = teams[first]
	var lost: Dictionary = teams[1 - first]
	var most := maxi(int(goals[0]), int(goals[1]))
	var least := mini(int(goals[0]), int(goals[1]))
	var decided := str(_facts["decided"])
	var day := PaperText.weekday(str(_facts["iso"]))
	var lasts := {}
	_shared_last.clear()
	for key: String in _facts["players"]:
		var last := str(_facts["players"][key]["last"])
		if lasts.has(last):
			_shared_last[last] = true
		lasts[last] = true
	var extra := _extra_name()
	_common = {
		"W": _bare(won), "L": _bare(lost), "theW": _the(won), "theL": _the(lost), "theW's": PaperText.possessive(_the(won)), "theL's": PaperText.possessive(_the(lost)),
		"Wcity": _city(won), "Lcity": _city(lost), "H": _bare(teams[0]), "A": _bare(teams[1]), "theH": _the(teams[0]), "theA": _the(teams[1]),
		"M": _bare(teams[own]), "theM": _the(teams[own]), "Mcity": _city(teams[own]),
		"score": "%d-%d" % [most, least], "tie_score": "%d-%d" % [least, least], "wg_word": PaperText.number(most), "lg_word": PaperText.number(least) if least > 0 else "none", "margin": PaperText.number(most - least),
		"ot": {"OT": " in " + extra, "SO": " in a shootout"}.get(decided, ""), "h_ot": {"OT": " in " + extra, "SO": " in shootout"}.get(decided, ""),
		"ot_name": extra, "last": PaperText.ordinal(int(_facts["periods"])),
		"when": func() -> String: return ["on " + day, day + " night", day][_rng.randi() % 3],
		"when_h": day, "games": str(int(_facts.get("season_games", 0))),
		"beat_L": func() -> String: return _beat(0), "beat_L_plain": func() -> String: return _beat(0, true), "to_beat_L": func() -> String: return "to " + _beat(1),
		"W_beat_L": func() -> String: return "%s %s" % [_the(won), _beat(0)], "fell_to_W": _fell,
		"a_win": func() -> String: return _a_win(), "a_win_over_L": func() -> String: return "%s over %s" % [_a_win(), _the(lost)],
		"result": _result,
		"theL_were": _with_verb(lost, "were", "was"), "theW_were": _with_verb(won, "were", "was"),
		"theO": _the(teams[1 - own]), "O": _bare(teams[1 - own]), "theM_have": _with_verb(teams[own], "have", "has"), "theM_are": _with_verb(teams[own], "are", "is"),
		"Day": day, "day": day,
	}
	var decider: Dictionary = _sum["decider"]
	var scorer := str(decider.get("scorer", ""))
	if scorer == "" and winner >= 0:
		# Without a deciding goal, the winner's best scorer of the night stands in.
		var best := 0
		for key: String in _facts["players"]:
			var player: Dictionary = _facts["players"][key]
			var worth := int(player["g"]) * 3 + int(player["a"]) * 2
			if int(player["side"]) == winner and worth > best:
				best = worth
				scorer = key
	_common["S"] = func() -> String: return _who(scorer)
	_common["Slast"] = _last(scorer)


## "overtime", "double overtime", or "the fourth overtime".
func _extra_name() -> String:
	var decider: Dictionary = _sum["decider"]
	var extra := int(decider.get("period", 0)) - int(_facts["periods"])
	return {2: "double overtime", 3: "triple overtime"}.get(extra, "overtime" if extra < 4 else "the %s overtime" % PaperText.ordinal(extra))


func _class() -> String:
	if str(_facts["decided"]) != "REG":
		return "long"
	var margin := absi(int(_facts["goals"][0]) - int(_facts["goals"][1]))
	return "close" if margin == 1 else ("big" if margin >= 4 else "clear")


## "beat the Royals 4-3 in overtime". `form` 0 is the past, 1 the plain verb.
## "beat the Breakers 4-3 in overtime". Without the overtime when `plain`, for a sentence that has said it.
func _beat(form: int, plain := false) -> String:
	var verbs: Array = Phrasebook.VERBS[_class()]
	return "%s %s %s%s" % [verbs[_rng.randi() % verbs.size()][form], _common["theL"], _common["score"], "" if plain else _common["ot"]]


## "fell 4-3 to the Breakers"
func _fell() -> String:
	var ways: Array = Phrasebook.LOSSES[_class()]
	var way := str(ways[_rng.randi() % ways.size()])
	var text := "%s %s" % [way.replace("{score}", str(_common["score"])).replace("{ot}", str(_common["ot"])), _common["theW"]]
	return text if way.contains("{score}") else "%s, %s%s" % [text, _common["score"], _common["ot"]]


## "a 4-3 overtime win"
func _a_win() -> String:
	var most := maxi(int(_facts["goals"][0]), int(_facts["goals"][1]))
	var kind: String = {"OT": " overtime", "SO": " shootout"}.get(str(_facts["decided"]), "")
	return "%s %s%s win" % [PaperText.article(most), _common["score"], kind]


## The result as a clause, more often with the paper's own team as its subject.
func _result() -> String:
	var winner := int(_sum["winner"])
	if winner < 0:
		return "%s and %s tied %s" % [_common["theH"], _common["theA"], _common["tie_score"]]
	var own_won := winner == int(_facts.get("side", 0))
	if own_won == (_rng.randf() < 0.75):
		return "%s %s" % [_common["theW"], _beat(0)]
	return "%s %s" % [_common["theL"], _fell()]


## The facts one story adds: its team, its player, its numbers.
func _story_slots(story: Dictionary) -> Dictionary:
	var teams: Array = _facts["teams"]
	var winner := int(_sum["winner"])
	var side := int(story["side"])
	if side < 0:
		side = winner if winner >= 0 else 0
	var team: Dictionary = teams[side]
	var other: Dictionary = teams[1 - side]
	var slots := {
		"T": _bare(team), "X": _bare(other), "theT": _the(team), "theX": _the(other), "theT's": PaperText.possessive(_the(team)), "theX's": PaperText.possessive(_the(other)),
		"Tcity": _city(team), "Xcity": _city(other), "theT_were": _with_verb(team, "were", "was"), "theT_are": _with_verb(team, "are", "is"),
		"record": str(team["record"]), "nth": PaperText.ordinal(int(team["place"])), "nth2": PaperText.ordinal(int(other["place"])),
		"nth_cap": PaperText.capital(PaperText.ordinal(int(team["place"]))), "title": str(_facts.get("title", "championship")),
	}
	var key := str(story.get("player", story.get("scorer", "")))
	if key != "":
		var player := _player(key)
		slots["P"] = func() -> String: return _who(key)
		slots["Plast"] = _last(key)
		slots["P's"] = func() -> String: return PaperText.possessive(_who(key))
		slots["G"] = slots["P"]
		slots["Glast"] = slots["Plast"]
		slots["G's"] = slots["P's"]
		if not player.is_empty():
			var points := int(player["g"]) + int(player["a"])
			slots["line"] = _line(int(player["g"]), int(player["a"]))
			slots["pts"] = PaperText.count(points, "point")
			slots["pts_cap"] = PaperText.capital(PaperText.count(points, "point"))
			slots["pts_n"] = PaperText.number(points)
			slots["gp_nth"] = PaperText.ordinal(int(player["career_gp"]))
			slots["so_nth"] = PaperText.ordinal(int(player.get("season_so", 0))) if int(player.get("season_so", 0)) > 0 else ""
			slots["faced"] = str(int(player.get("sv", 0)) + int(player.get("ga", 0)))
			if story.has("saves") and story["tag"] == "rookie_night":
				slots["line"] = ""
	for name: String in ["games", "goals"]:
		if story.has(name) and story[name] is float or story.get(name) is int:
			var count := int(story[name])
			slots["n"] = PaperText.number(count)
			slots["n_word"] = PaperText.number(count)
			slots["n_cap"] = PaperText.capital(PaperText.number(count))
			slots["nth"] = PaperText.ordinal(count)
			slots["nth_h"] = PaperText.ordinal(count)
			slots["n_plus"] = PaperText.number(count + 1)
			break
	if story.has("saves") and not story["saves"] is Array:
		slots["saves"] = PaperText.number(int(story["saves"]))
		slots["saves_cap"] = PaperText.capital(PaperText.number(int(story["saves"])))
		slots["article_saves"] = PaperText.article(int(story["saves"]))
	if story.has("number"):
		slots["number"] = str(int(story["number"]))
		slots["number_nth"] = PaperText.ordinal_digits(int(story["number"]))
		slots["a_number"] = "%s %d" % [PaperText.article(int(story["number"])), int(story["number"])]
	match str(story["tag"]):
		"comeback":
			var score: Array = story["at_score"]
			slots["deficit"] = "%s-goal" % PaperText.number(int(story["deficit"]))
			slots["def_score"] = "%d-%d" % [maxi(int(score[0]), int(score[1])), mini(int(score[0]), int(score[1]))]
			slots["def_period"] = _period_name(int(story["period"]))
			slots["run"] = _run_after(story)
		"hat_trick":
			slots["hat_at"] = _hat_time(key)
		"overtime":
			slots["ot_time"] = _time_into(int(story["time"]))
			slots["ot_clock"] = PaperText.clock(int(story["time"]))
		"late_winner":
			slots["left"] = _time_left(int(story["left"]))
			slots["left_h"] = PaperText.clock(int(story["left"]))
		"goalie_duel", "stolen", "shutout":
			_goalie_slots(story, slots)
		"special_teams":
			slots["ppg"] = str(int(story["goals"]))
			slots["ppg_word"] = PaperText.number(int(story["goals"]))
			slots["pp_word"] = PaperText.number(int(_facts["stats"][int(story["side"])]["pp"])) if _facts.has("stats") else ""
			slots["pp"] = str(int(story["chances"]))
			slots["faced"] = str(int(story["faced"]))
			slots["faced_word"] = PaperText.number(int(story["faced"]))
		"race":
			slots["nth"] = PaperText.ordinal(int(story["place"]))
			slots["group"] = _group(str(_facts["race"][int(story["side"])].get("group", "")))
			slots["gap_text"] = _gap_text(int(story["gap"]), int(story["place"]) <= int(story["spots"]))
		"rivalry":
			slots["division"] = _division(str(story["division"]))
			slots["a_division"] = _with_article(_division(str(story["division"])) + " Division")
			slots["h2h_text"] = _season_series(story["h2h"])
		"injury":
			slots["injury"] = str(story["what"])
			slots["an_injury"] = _with_article(str(story["what"]))
			slots["absence"] = _span(int(story["days"]))
		"return":
			slots["absence_past"] = _span(int(story["days"]), false)
		"champion", "series_won", "series_state":
			_series_slots(story, slots, side)
	return slots


func _period_name(period: int) -> String:
	var regular := int(_facts["periods"])
	if period <= regular:
		return PaperText.ordinal(period) + " period"
	return "overtime" if period == regular + 1 else PaperText.ordinal(period - regular) + " overtime"


## How many goals in a row the winner scored after it was furthest behind, as a word. "" if fewer than two.
func _run_after(story: Dictionary) -> String:
	var winner := int(_sum["winner"])
	var score: Array = story["at_score"]
	var count := 0
	var counting := false
	for goal: Dictionary in _facts["scoring"]:
		if counting:
			if int(goal["side"]) != winner:
				break
			count += 1
		elif int(goal["home"]) == int(score[0]) and int(goal["away"]) == int(score[1]):
			counting = true
	return PaperText.number(count) if count >= 2 else ""


## When he scored his third: "in the third period".
func _hat_time(key: String) -> String:
	var count := 0
	for goal: Dictionary in _facts["scoring"]:
		if str(goal["scorer"]) == key:
			count += 1
			if count == 3:
				return ("in the " if int(goal["period"]) <= int(_facts["periods"]) else "in ") + _period_name(int(goal["period"]))
	return ""


static func _time_into(seconds: int) -> String:
	if seconds < 60:
		return _seconds(seconds)
	return PaperText.clock(seconds)


static func _time_left(seconds: int) -> String:
	if seconds < 60:
		return "%s %s" % [PaperText.number(maxi(seconds, 1)), "second" if seconds <= 1 else "seconds"]
	return PaperText.clock(seconds)


func _goalie_slots(story: Dictionary, slots: Dictionary) -> void:
	var winner := int(_sum["winner"])
	var shots: Array = _facts["shots"]
	slots["shots_l"] = "%d-%d" % [int(shots[1 - winner]), int(shots[winner])]
	if story.has("players"):
		var keys: Array = story["players"]
		var saves: Array = story["saves"]
		var first := str(keys[winner])
		var second := str(keys[1 - winner])
		slots["G"] = func() -> String: return _who(first)
		slots["G2"] = func() -> String: return _who(second)
		slots["Glast"] = _last(first)
		slots["G2last"] = _last(second)
		slots["saves"] = PaperText.number(int(saves[winner]))
		slots["saves2"] = PaperText.number(int(saves[1 - winner]))
		slots["both"] = str(int(saves[0]) + int(saves[1]))


func _series_slots(story: Dictionary, slots: Dictionary, side: int) -> void:
	var wins: Array = story["wins"]
	var most := maxi(int(wins[0]), int(wins[1]))
	var least := mini(int(wins[0]), int(wins[1]))
	var teams: Array = _facts["teams"]
	var round_name := str(story["round"]).to_lower()
	slots["series_score"] = "%d-%d" % [most, least]
	slots["series_score_l"] = "%d-%d" % [most, least]
	slots["wins_word"] = PaperText.number(most)
	slots["game_n"] = "Game %d" % int(story["game"])
	slots["game_n_cap"] = "Game %d" % int(story["game"])
	slots["next_game_n"] = "Game %d" % (int(story["game"]) + 1)
	slots["round_l"] = round_name
	slots["round"] = str(story["round"])
	if most != least:
		var ahead: Dictionary = teams[0 if int(wins[0]) > int(wins[1]) else 1]
		slots["theLead"] = _the(ahead)
		slots["Lead"] = _bare(ahead)
	var own := int(wins[side])
	var theirs := int(wins[1 - side])
	var clause := ""
	match str(story.get("state", "")):
		"opener":
			clause = "took a 1-0 lead in the best-of-%s series" % PaperText.number(int(story["best_of"]))
		"lead":
			clause = ["took a %d-%d lead in the series", "lead the series %d-%d", "went up %d-%d in the series"][_rng.randi() % 3] % [own, theirs]
		"tied":
			clause = ["tied the series at %s games apiece" % PaperText.number(own), "evened the series %d-%d" % [own, theirs], "pulled level in the series at %d-%d" % [own, theirs]][_rng.randi() % 3]
		"brink":
			clause = ["moved within a win of %s" % ("the %s" % slots["title"] if round_name == "final" else "advancing"), "took a %d-%d lead and need one more win" % [own, theirs]][_rng.randi() % 2]
		"alive":
			clause = ["stayed alive, cutting the series deficit to %d-%d" % [theirs, own], "avoided elimination and trail the series %d-%d" % [theirs, own]][_rng.randi() % 2]
		"closer":
			clause = "cut the series deficit to %d-%d" % [theirs, own]
	slots["series_clause"] = clause


static func _gap_text(gap: int, is_in: bool) -> String:
	var points := "%s %s" % [PaperText.number(absi(gap)), "point" if absi(gap) == 1 else "points"]
	if is_in:
		return "level on points with the first team outside the playoff places" if gap == 0 else points + " ahead of the first team outside the playoff places"
	return "level on points with the last playoff place" if gap == 0 else points + " behind the last playoff place"


func _season_series(h2h: Array) -> String:
	var home := int(h2h[0])
	var away := int(h2h[1])
	var teams: Array = _facts["teams"]
	if home + away <= 1:
		return "It was their first meeting of the season"
	if home == away:
		return "The season series is tied %d-%d" % [home, away]
	var ahead: Dictionary = teams[0 if home > away else 1]
	return "%s lead the season series %d-%d" % [PaperText.capital(_the(ahead)), maxi(home, away), mini(home, away)]


## A second sentence for the opening paragraph when the lead leaves room for one.
func _lead_follow(lead: Dictionary) -> String:
	if lead.is_empty() or lead["tag"] in ["result", "opener", "tie"]:
		return ""
	var series: Dictionary = _facts.get("series", {})
	if not series.is_empty() and not lead["tag"] in ["champion", "series_won", "series_state"]:
		for story: Dictionary in _facts.get("stories", []):
			if story["tag"] in ["series_state", "series_won", "champion"]:
				return _say("%s.body" % story["tag"], _story_slots(story))
	return ""


# --- The run of play ---

## One or two paragraphs that walk through the goals.
func _dry(periods: Array[int]) -> String:
	if periods.size() == 1:
		return _say("flow.none", {"period": _period_name(periods[0])})
	return _say("flow.none.two", {"p1": PaperText.ordinal(periods[0]), "p2": PaperText.ordinal(periods[1])})


## One goal as a clause. `before` is the goal told just before it in the same period, or {}.
func _goal(goal: Dictionary, _index: int, before: Dictionary) -> String:
	var side := int(goal["side"])
	var teams: Array = _facts["teams"]
	var home := int(goal["home"])
	var away := int(goal["away"])
	var own := home if side == 0 else away
	var theirs := away if side == 0 else home
	var kind := "more"
	if bool(goal["empty"]):
		kind = "empty"
	elif own + theirs == 1:
		kind = "first"
	elif own == theirs:
		kind = "tie"
	elif own - 1 == theirs:
		kind = "winner" if is_same(goal, _sum["decider"]) and _rng.randf() < 0.6 else "ahead"
	elif own < theirs:
		kind = "cut"
	var helpers: Array = goal["assists"]
	var help := ""
	if not helpers.is_empty() and _rng.randf() < 0.55:
		var names := {"A": func() -> String: return _who(str(helpers[0]))}
		if helpers.size() > 1:
			names["B"] = func() -> String: return _who(str(helpers[1]))
		help = _say("help.two" if helpers.size() > 1 else "help.one", names)
	var keepers: Array = _facts.get("goalies", [[], []])[1 - side]
	var slots := {
		"S": func() -> String: return _who(str(goal["scorer"])),
		"theT": _the(teams[side]) if _rng.randf() < 0.7 else _city(teams[side]),
		"sc": "%d-%d" % [maxi(home, away), mini(home, away)], "gap": PaperText.number(absi(home - away)),
		"at": _at(goal, before), "how": {"PP": " on the power play", "SH": " while short-handed"}.get(str(goal["strength"]), ""), "help": help,
		"Gx": (func() -> String: return _who(str(keepers[0]))) if not keepers.is_empty() else "", "their": "their",
	}
	var text := _say("goal." + kind, slots)
	return text if text != "" else _say("goal.more", slots)


## When a goal was scored, in words that fit the moment.
func _at(goal: Dictionary, before: Dictionary) -> String:
	var time := int(goal["time"])
	var clock := PaperText.clock(time)
	var period := int(goal["period"])
	var length := int(_facts.get("period_seconds", 1200))
	if period > int(_facts["periods"]):
		return "%s into %s" % [_time_into(time), _period_name(period)]
	if not before.is_empty():
		var gap := time - int(before["time"])
		if gap < 60:
			return "%s later" % _seconds(gap)
		if gap < 150:
			return ["less than %s minutes later" % PaperText.number(gap / 60 + 1), "%s later" % PaperText.clock(gap)][_rng.randi() % 2]
		return ["at %s" % clock, "at the %s mark" % clock][_rng.randi() % 2] if length - time > 150 else "with %s left in the period" % _time_left(length - time)
	var name := _period_name(period)
	var ways: Array[String] = ["%s into the %s" % [clock, name], "at %s of the %s" % [clock, name]]
	if time < 60:
		ways = ["%s into the %s" % [_seconds(time), name]]
	elif time < length * 0.2:
		ways.append("early in the %s" % name)
	elif time > length * 0.4 and time < length * 0.6:
		ways.append("midway through the %s" % name)
	elif length - time < 150:
		ways = ["with %s left in the %s" % [_time_left(length - time), name]]
	elif time > length * 0.8:
		ways.append("late in the %s" % name)
	return ways[_rng.randi() % ways.size()]


## The scorers who got no sentence of their own.
func _others(told: Dictionary) -> String:
	var goals: Array = _facts["scoring"]
	var teams: Array = _facts["teams"]
	var sentences: Array = []
	for side in 2:
		var names: Array = []
		var seen := {}
		var any_told := false
		for index in goals.size():
			var goal: Dictionary = goals[index]
			if int(goal["side"]) != side:
				continue
			if told.has(index):
				any_told = true
				seen[str(goal["scorer"])] = true
		for index in goals.size():
			var goal: Dictionary = goals[index]
			var key := str(goal["scorer"])
			if int(goal["side"]) == side and not told.has(index) and not seen.has(key) and _player(key).size() > 0:
				seen[key] = true
				names.append(_who(key))
		if not names.is_empty():
			sentences.append(_say("goal.also" if any_told else "goal.rest", {"names": PaperText.list(names), "theT": _the(teams[side]),
				"other_goals": "the other goal" if names.size() == 1 else "the other goals", "the_goals": "their goal" if names.size() == 1 else "their goals"}))
	return _join(sentences).trim_suffix(".")


# --- Numbers and the way out ---

## The goalies, the shots and the power plays, as far as the stories have not told them.
func _numbers(lead: Dictionary, stories: Array, only_telling := false) -> Array:
	var sentences: Array = []
	var teams: Array = _facts["teams"]
	var goalies: Array = _facts.get("goalies", [[], []])
	var shots: Array = _facts["shots"]
	var winner := int(_sum["winner"])
	var first := winner if winner >= 0 else int(_facts.get("side", 0))
	var told := {}
	for fact: String in ["goalies", "shots", "power"]:
		if _told.has(fact):
			told[fact] = true
	for story: Dictionary in stories.slice(0, 5):
		if story["tag"] in ["shutout", "stolen", "goalie_duel"] and (is_same(story, lead) or int(story["score"]) >= 24):
			told["goalies"] = true
		if story["tag"] == "stolen":
			told["shots"] = true
		if story["tag"] == "special_teams":
			told["power"] = true
	if not told.has("goalies") and not (goalies[first] as Array).is_empty() and not (goalies[1 - first] as Array).is_empty():
		var one := _player(str(goalies[first][0]))
		var two := _player(str(goalies[1 - first][0]))
		# The box score has the saves; they are worth a sentence here when one of the two was busy.
		if (goalies[first] as Array).size() == 1 and (goalies[1 - first] as Array).size() == 1 and (not only_telling or maxi(int(one.get("sv", 0)), int(two.get("sv", 0))) >= 34):
			sentences.append(_say("net.both", {
				"G": func() -> String: return _who(str(goalies[first][0])), "G2": func() -> String: return _who(str(goalies[1 - first][0])),
				"saves": PaperText.number(int(one.get("sv", 0))), "saves2": PaperText.number(int(two.get("sv", 0))), "faced": str(int(one.get("sv", 0)) + int(one.get("ga", 0))),
				"theT": _the(teams[first]), "theX": _the(teams[1 - first])}))
	if not told.has("shots") and (not only_telling or absi(int(shots[0]) - int(shots[1])) >= (5 if _style == "numbers" else 10)):
		var more := 0 if int(shots[0]) >= int(shots[1]) else 1
		var gap := absi(int(shots[0]) - int(shots[1]))
		var slots := {"theT": _the(teams[more]), "theX": _the(teams[1 - more]), "shots": "%d-%d" % [int(shots[more]), int(shots[1 - more])], "n": str(int(shots[0]))}
		sentences.append(_say("shots.even" if gap == 0 else ("shots.far" if gap >= 8 else "shots.near"), slots))
	var stats: Array = _facts.get("stats", [])
	if not told.has("power") and stats.size() == 2 and int(stats[0]["pp"]) + int(stats[1]["pp"]) > 0 and int(stats[0]["pp"]) > 0 and int(stats[1]["pp"]) > 0 \
			and (not only_telling or maxi(int(stats[0]["ppg"]), int(stats[1]["ppg"])) >= 2):
		sentences.append(_say("power", {"theT": _the(teams[first]), "theX": _the(teams[1 - first]), "ppg": str(int(stats[first]["ppg"])), "pp": str(int(stats[first]["pp"])),
			"ppg2": str(int(stats[1 - first]["ppg"])), "pp2": str(int(stats[1 - first]["pp"]))}))
	return sentences


## Where the paper's team stands now and whom it plays next.
func _closing() -> Array:
	var sentences: Array = []
	var own := int(_facts.get("side", 0))
	var team: Dictionary = _facts["teams"][own]
	var winner := int(_sum["winner"])
	if not bool(_facts.get("playoff", false)):
		var slots := {"theT": _the(team), "Tcity": _city(team), "record": str(team["record"])}
		var text := _say("stand.tie" if winner < 0 else ("stand.win" if winner == own else "stand.loss"), slots)
		if int(team["gp"]) >= 10:
			text += _say("stand.place" if int(team["place"]) * 2 <= int(team.get("teams", 2)) else "stand.place.low", {"nth": PaperText.ordinal(int(team["place"])), "group": "league"})
		sentences.append(text)
	var next: Dictionary = _facts.get("next", {})
	if not next.is_empty():
		var other := {"name": next["name"], "city": next["city"]}
		var date := str(next["date"]).get_slice(",", 0) if int(next["days"]) < 7 else "%s, %s" % [str(next["date"]).get_slice(",", 0), str(next["date"]).get_slice(", ", 1)]
		sentences.append(_say("next.home" if bool(next["home"]) else "next.away", {"theT": _the(team), "theN": _the(other), "Ncity": _city(other), "date": date}))
	elif bool(_facts.get("last_game", false)):
		sentences.append(_say("next.none", {"theT": _the(team), "theT's": PaperText.possessive(_the(team))}))
	return sentences


## The line under the headline: two short facts the headline did not have room for.
func _deck(lead: Dictionary) -> String:
	var bits: Array = []
	var own := int(_facts.get("side", 0))
	var team: Dictionary = _facts["teams"][own]
	var winner := int(_sum["winner"])
	var subject := str(lead.get("player", ""))
	var best := ""
	var best_worth := 3
	for key: String in _facts["players"]:
		var player: Dictionary = _facts["players"][key]
		var worth := int(player["g"]) * 2 + int(player["a"])
		if worth > best_worth and key != subject and not player.has("sv"):
			best_worth = worth
			best = key
	if best != "":
		var player := _player(best)
		var goals := int(player["g"])
		bits.append(_say("deck.scorer", {"Slast": _last(best), "goals_word": {2: "twice", 3: "three times", 4: "four times"}.get(goals, ""), "goals_cap": PaperText.capital(PaperText.number(goals)) if goals > 1 else "",
			"points_word": PaperText.number(goals + int(player["a"])) if goals + int(player["a"]) > 2 else ""}))
	var goalies: Array = _facts.get("goalies", [[], []])
	if winner >= 0 and not (goalies[winner] as Array).is_empty() and str(goalies[winner][0]) != subject and not lead.has("players"):
		var keeper := _player(str(goalies[winner][0]))
		if int(keeper.get("sv", 0)) >= 25:
			bits.append(_say("deck.goalie", {"Glast": _last(str(goalies[winner][0])), "saves": str(int(keeper["sv"]))}))
	var series: Dictionary = _facts.get("series", {})
	if not series.is_empty() and not lead["tag"] in ["champion", "series_won", "series_state"] and not bool(series["over"]):
		var wins: Array = series["wins"]
		var slots := {"series_score": "%d-%d" % [maxi(int(wins[0]), int(wins[1])), mini(int(wins[0]), int(wins[1]))], "wins_word": PaperText.number(int(wins[0])),
			"Lead": _bare(_facts["teams"][0 if int(wins[0]) > int(wins[1]) else 1])}
		bits.append(_say("deck.series.tied" if int(wins[0]) == int(wins[1]) else "deck.series", slots))
	elif series.is_empty():
		bits.append(_say("deck.record" if winner == own or winner < 0 else "deck.record.loss", {"M": _bare(team), "Mcity": _city(team), "record": str(team["record"])}))
	var next: Dictionary = _facts.get("next", {})
	if not next.is_empty() and bits.size() < 2:
		bits.append(_say("deck.next", {"N": _bare({"name": next["name"], "city": next["city"]}), "day_next": str(next["date"]).get_slice(",", 0)}))
	bits = bits.filter(func(text: String) -> bool: return text != "").slice(0, 2)
	return "; ".join(bits.map(func(text: String) -> String: return PaperText.capital(text)))


# --- The weekly edition ---

func _write_week() -> Dictionary:
	_common = {
		"week": str(int(_facts["week"])), "league": str(_facts["league"]), "season": str(_facts["season"]), "games": str(int(_facts["games"])),
		"from_date": str(_facts["from_date"]), "to_date": str(_facts["to_date"]), "title": str(_facts.get("title", "championship")),
	}
	var stories: Array = _facts.get("stories", [])
	var lead := {}
	var headline := ""
	var opening := ""
	for story: Dictionary in stories:
		var slots := _week_slots(story)
		opening = _say(_week_key(story, "lead"), slots)
		headline = _say(_week_key(story, "h"), slots) if opening != "" else ""
		if opening != "" and headline != "":
			lead = story
			break
	var paragraphs: Array = [_sentence(opening)]
	var second: Array = []
	for story: Dictionary in stories:
		if is_same(story, lead) or second.size() >= 3:
			continue
		second.append(_say(_week_key(story, "body"), _week_slots(story)))
	second = second.filter(func(text: String) -> bool: return text != "")
	var rest: Array = [_join(_week_table()), _join(_week_own())].filter(func(text: String) -> bool: return text != "")
	# A quiet week, such as one late in the playoffs, still gets two paragraphs.
	var joined := 1 if second.size() + rest.size() >= 3 else 0
	if lead.get("tag", "") == "champion":
		# The champions' week: how they got there, the MVP of the final, and where the title stands for the club.
		rest.push_front(_join(_champion()))
	paragraphs[0] = _join([paragraphs[0]] + second.slice(0, joined))
	paragraphs.append(_join(second.slice(joined)))
	paragraphs.append_array(rest)
	if paragraphs.filter(func(text: String) -> bool: return text != "").size() < 2 and lead.get("tag", "") == "series":
		paragraphs.append(_sentence(_say("week.series.over" if bool(lead["series"]["over"]) else "week.series.need", _week_slots(lead))))
	if paragraphs.filter(func(text: String) -> bool: return text != "").size() < 2 and int(_facts["games"]) > 1:
		paragraphs.append(_sentence(_say("week.few", {})))
	var week := {
		"headline": PaperText.capital(headline), "subhead": _week_deck(lead), "paragraphs": paragraphs.filter(func(text: String) -> bool: return text != ""),
		"briefs": _briefs(), "lead": str(lead.get("tag", "")),
	}
	var column := _column()
	if not column.is_empty():
		week["column"] = column
	return week


func _week_key(story: Dictionary, part: String) -> String:
	var tag := str(story["tag"])
	var kind := ""
	if tag == "player_week" and bool(story["star"]["goalie"]):
		kind = "goalie."
	elif tag == "series" and int(story["series"]["wins"][0]) == int(story["series"]["wins"][1]):
		kind = "tied."
	elif tag == "clinch" and (_facts["clinched"] as Array).is_empty() and part == "h":
		return "week.clinch.h.out"
	return "week.%s.%s%s" % [tag, kind, part]


func _week_slots(story: Dictionary) -> Dictionary:
	var slots := {}
	var team: Dictionary = story.get("team", {})
	if not team.is_empty():
		slots.merge({"T": _bare(team), "theT": _the(team), "Tcity": _city(team)})
		if team.has("games"):
			slots.merge({"n_word": PaperText.number(int(team["games"])), "n_cap": PaperText.capital(PaperText.number(int(team["games"])))})
		if team.has("w"):
			slots.merge({"wl": "%d-%d-%d" % [int(team["w"]), int(team["l"]), int(team["o"])], "gf": str(int(team["gf"])), "ga": str(int(team["ga"]))})
	match str(story["tag"]):
		"new_leader":
			slots["was_nth"] = PaperText.ordinal(int(story["was"]))
			slots["points"] = str(int(story["points"]))
		"player_week":
			var star: Dictionary = story["star"]
			var club := {"name": star["team"], "city": star["city"]}
			var full := "%s %s" % [star["first"], star["last"]]
			slots.merge({"P": full.strip_edges(), "Plast": str(star["last"]) if str(star["last"]) != "" else full.strip_edges(), "T": _bare(club), "theT": _the(club), "Tcity": _city(club),
				"position": {"C": "center", "LW": "winger", "RW": "winger", "D": "defenseman"}.get(str(star["position"]), "forward")})
			if bool(star["goalie"]):
				var rate := float(star["sv"]) / maxf(float(star["shots"]), 1.0)
				slots.merge({"w": str(int(star["w"])), "w_word": PaperText.number(int(star["w"])), "gp": str(int(star["gp"])), "sv": str(int(star["sv"])), "shots": str(int(star["shots"])),
					"rate": PaperText.rate(rate), "article_rate": "a"})
			else:
				slots.merge({"line": _line(int(star["g"]), int(star["a"])), "pts": PaperText.count(int(star["g"]) + int(star["a"]), "point")})
		"champion", "series":
			var series: Dictionary = story["series"]
			var wins: Array = series["wins"]
			var high_leads := int(wins[0]) >= int(wins[1])
			var ahead := {"name": series["high" if high_leads else "low"], "city": series["high_city" if high_leads else "low_city"]}
			var behind := {"name": series["low" if high_leads else "high"], "city": series["low_city" if high_leads else "high_city"]}
			slots.merge({"T": _bare(ahead), "theT": _the(ahead), "theX": _the(behind), "Lead": _bare(ahead), "Trail": _bare(behind), "theLead": _the(ahead), "theTrail": _the(behind),
				"series_score": "%d-%d" % [maxi(int(wins[0]), int(wins[1])), mini(int(wins[0]), int(wins[1]))], "wins_word": PaperText.number(int(wins[0])),
				"round": str(series["round"]), "round_l": str(series["round"]).to_lower(), "best_of": PaperText.number(int(series["best_of"])), "need_word": PaperText.number(int(series["best_of"]) / 2 + 1)})
		"clinch":
			var into: Array = _facts["clinched"]
			var gone: Array = _facts["out"]
			var texts: Array = []
			if not into.is_empty():
				texts.append("%s clinched %s." % [PaperText.capital(PaperText.list(into.map(func(name: String) -> String: return "the " + name))), "a playoff spot" if into.size() == 1 else "playoff spots"])
			if not gone.is_empty():
				texts.append("%s %s eliminated." % [PaperText.capital(PaperText.list(gone.map(func(name: String) -> String: return "the " + name))), "were"])
			slots["in_text"] = " ".join(texts)
			slots["In"] = str(into[0]) if not into.is_empty() else ""
			slots["Out"] = str(gone[0]) if not gone.is_empty() else ""
	return slots


func _week_table() -> Array:
	var sentences: Array = []
	if not bool(_facts["playoff"]):
		var top: Dictionary = _facts["leader"]
		sentences.append(_say("week.top", {"theT": _the(top), "points": str(int(_facts["leader_points"]))}))
		for move: Dictionary in (_facts["up"] as Array).slice(0, 1 if int(_facts["week"]) >= 4 else 0):
			sentences.append(_say("week.up", {"theT": _the(move), "from_nth": PaperText.ordinal(int(move["from"])), "to_nth": PaperText.ordinal(int(move["to"]))}))
		for move: Dictionary in (_facts["down"] as Array).slice(0, 1 if int(_facts["week"]) >= 4 else 0):
			sentences.append(_say("week.down", {"theT": _the(move), "from_nth": PaperText.ordinal(int(move["from"])), "to_nth": PaperText.ordinal(int(move["to"]))}))
	if int(_facts["long"]) >= 2:
		sentences.append(_say("week.long", {"n": PaperText.number(int(_facts["long"]))}))
	if int(_facts["shutouts"]) >= 2:
		sentences.append(_say("week.shutouts", {"n_word": PaperText.number(int(_facts["shutouts"]))}))
	return sentences


func _week_own() -> Array:
	var own: Dictionary = _facts.get("own", {})
	if own.is_empty():
		return []
	var sentences: Array = []
	var results: Array = own["results"]
	var wins := results.filter(func(result: Dictionary) -> bool: return result["letter"] == "W").size()
	var slots := {"theT": _the(own), "Tcity": _city(own), "wl": str(own["week"]), "record": str(own["record"]), "nth": PaperText.ordinal(int(own["place"]))}
	if bool(_facts["playoff"]):
		if not results.is_empty():
			slots["wl"] = "%d-%d" % [wins, results.size() - wins]
			sentences.append(_say("week.own.playoff", slots))
	elif results.is_empty():
		sentences.append(_say("week.own.none", slots))
	else:
		sentences.append(_say("week.own.good" if wins * 2 >= results.size() else "week.own.bad", slots))
	var told: Array = []
	for result: Dictionary in results:
		var other := {"name": result["name"], "city": result["city"]}
		var extra: String = {"OT": " in overtime", "SO": " in a shootout"}.get(str(result["decided"]), "")
		var score := "%d-%d" % [maxi(int(result["for"]), int(result["against"])), mini(int(result["for"]), int(result["against"]))]
		var where := "" if bool(result["home"]) else " on the road"
		told.append("%s %s %s%s%s" % [{"W": "beat", "T": "tied"}.get(str(result["letter"]), "lost to"), _the(other), score, extra, where])
	if not told.is_empty():
		sentences.append("They %s" % PaperText.list(told))
	var next: Array = own["next"]
	if not next.is_empty():
		var games: Array = next.map(func(game: Dictionary) -> String:
			return "%s %s on %s" % ["home to" if bool(game["home"]) else "at", _the({"name": game["name"], "city": game["city"]}) if bool(game["home"]) else _city({"name": game["name"], "city": game["city"]}), str(game["day"])])
		sentences.append(_say("week.own.next", {"theT": _the(own), "Tcity": _city(own), "list": PaperText.list(games)}))
	return sentences


func _week_deck(lead: Dictionary) -> String:
	var bits: Array = []
	var stars: Array = _facts["stars"]
	if not stars.is_empty() and lead.get("tag", "") != "player_week":
		bits.append("Player of the week: %s, %s" % [("%s %s" % [stars[0]["first"], stars[0]["last"]]).strip_edges(), stars[0]["team"]])
	if not bool(_facts["playoff"]) and not lead.get("tag", "") in ["new_leader"]:
		bits.append("%s lead the league with %d points" % [_bare(_facts["leader"]), int(_facts["leader_points"])])
	var own: Dictionary = _facts.get("own", {})
	if not own.is_empty() and not (own["results"] as Array).is_empty() and bits.size() < 2 and not bool(_facts["playoff"]):
		bits.append("%s go %s" % [_bare(own), own["week"]])
	return "; ".join(bits.slice(0, 2))


## The short items for the weekly page's side columns, each a list of lines.
func _briefs() -> Dictionary:
	var around: Array = []
	for note: Dictionary in _facts["notes"]:
		match str(note["what"]):
			"hat_trick":
				around.append("%s scored %s goals for the %s against the %s." % [("%s %s" % [note["first"], note["last"]]).strip_edges(), PaperText.number(int(note["goals"])), note["team"], note["other"]])
			"blowout":
				around.append("The most lopsided score of the week: %s %d, %s %d." % [note["winner"], int(note["for"]), note["loser"], int(note["against"])])
			"wild":
				around.append("The highest-scoring game: %s %d, %s %d%s." % [note["winner"], int(note["for"]), note["loser"], int(note["against"]), {"OT": " in overtime", "SO": " in a shootout"}.get(str(note["decided"]), "")])
	var hot: Array = []
	for entry: Dictionary in _facts["hot"]:
		var who := ("%s %s" % [entry.get("first", ""), entry.get("last", "")]).strip_edges()
		match str(entry["what"]):
			"team":
				hot.append("%s: %s straight wins" % [entry["name"], PaperText.number(int(entry["games"]))])
			"goals":
				hot.append("%s, %s: goals in %s straight games" % [who, entry["team"], PaperText.number(int(entry["games"]))])
			"points":
				hot.append("%s, %s: points in %s straight games" % [who, entry["team"], PaperText.number(int(entry["games"]))])
			"goalie":
				hot.append("%s, %s: %s straight wins in goal" % [who, entry["team"], PaperText.number(int(entry["games"]))])
	var cold: Array = []
	for entry: Dictionary in _facts["cold"]:
		if entry["what"] == "team":
			cold.append("%s: %s straight losses" % [entry["name"], PaperText.number(int(entry["games"]))])
		else:
			cold.append("%s, %s: no points in %s games" % [("%s %s" % [entry["first"], entry["last"]]).strip_edges(), entry["team"], PaperText.number(int(entry["games"]))])
	var hurt: Array = []
	for entry: Dictionary in _facts["hurt"]:
		hurt.append("%s, %s: %s, out %s" % [entry["name"], entry["team"], entry["what"], _span(int(entry["days"]))])
	var ahead: Array = []
	for game: Dictionary in _facts["ahead"]:
		var why: String = {"top": " (%s vs. %s in the league)" % [PaperText.ordinal_digits(int(game["places"][1])), PaperText.ordinal_digits(int(game["places"][0]))], "division": " (division game)"}.get(str(game["why"]), "")
		ahead.append("%s: %s at %s%s" % [game["day"], game["away"], game["home"], why])
	var series: Array = []
	for entry: Dictionary in _facts.get("series", []):
		var wins: Array = entry["wins"]
		series.append("%s: %s %d, %s %d%s" % [entry["round"], entry["high"], int(wins[0]), entry["low"], int(wins[1]), " (series over)" if bool(entry["over"]) else ""])
	return {"around": around, "hot": hot, "cold": cold, "hurt": hurt, "moves": (_facts["moves"] as Array).duplicate(), "ahead": ahead, "series": series}


## "one second", "five seconds", "14 seconds"
static func _seconds(amount: int) -> String:
	return "one second" if amount <= 1 else "%s seconds" % PaperText.number(amount)


# --- The second writer: a voice, an angle, what the paper remembers, and what people said ---

## Which shape of opening each voice reaches for. "result" is the plain one: the story's own first sentence.
const SHAPE_WEIGHTS := {
	"wire": {"result": 40, "moment": 22, "table": 18, "number": 10, "player": 10},
	"homer": {"result": 14, "moment": 28, "player": 30, "table": 18, "number": 10},
	"numbers": {"result": 14, "moment": 12, "player": 18, "table": 24, "number": 32},
}
const SHAPES: Array[String] = ["result", "moment", "player", "table", "number"]
## How likely a first and a second quote are.
const QUOTE_CHANCE := {"wire": [0.45, 0.0], "homer": [0.9, 0.5], "numbers": [0.4, 0.12]}
const POSITIONS := {"C": "center", "LW": "winger", "RW": "winger", "D": "defenseman", "G": "goaltender"}
## What the paper calls a kind of story when it looks back on one.
const AGAIN := {
	"comeback": "comeback", "overtime": "overtime game", "shootout": "shootout", "shutout": "shutout", "blowout": "lopsided game", "hat_trick": "hat trick",
	"late_winner": "late winner", "goalie_duel": "goaltending duel",
}


## Whose voice an edition is in. A team's paper keeps its beat writer; the weekly page is the wire writer's.
static func style_of(facts: Dictionary) -> String:
	if style_override != "":
		return style_override
	if facts.get("kind", "game") == "week":
		return "wire"
	var team: Dictionary = facts["teams"][int(facts.get("side", 0))]
	return STYLES[hash(str(team.get("id", ""))) % STYLES.size()]


## Everything a writer following the league could add, each a fact with a way to open on it and a way to say it
## further down: { id, shape, open, ctx, score, slots }.
func _threads(lead: Dictionary) -> Array:
	var found: Array = []
	if _ctx.is_empty():
		return found
	var own := int(_facts.get("side", 0))
	var teams: Array = _facts["teams"]
	var winner := int(_sum["winner"])
	var own_won := winner == own
	var own_lost := winner >= 0 and winner != own
	var playoff := bool(_facts.get("playoff", false))
	var lead_tag := str(lead.get("tag", ""))
	var add := func(id: String, shape: String, open: String, ctx: String, score: int, slots: Dictionary) -> void:
		found.append({"id": id, "shape": shape, "open": open, "ctx": ctx, "score": score, "slots": slots})
	# The run the team is on, and the game before it began.
	var streak: Dictionary = (_ctx.get("streaks", [{}, {}]) as Array)[own]
	var run := int(streak.get("games", 0))
	if run >= 3 and not playoff:
		var won := str(streak["kind"]) == "W"
		var slots := {"n_word": PaperText.number(run), "N_cap": PaperText.capital(PaperText.number(run)), "nth": PaperText.ordinal(run)}
		var clean := streak.has("since") and (not won or str(streak["letter"]) in ["L", "O"])
		if clean:
			slots.merge({"since": str(streak["since"]), "since_score": str(streak["score"]), "theR": str(streak["rival"]),
				"since_where": "at home to" if bool(streak["home"]) else "on the road to", "since_where_w": "at home over" if bool(streak["home"]) else "on the road over"})
		var can_open := not lead_tag in ["win_streak", "losing_streak", "streak_ended", "streak_snapped"] and (won == own_won)
		add.call("streak", "table", ("open.table.streak_w" if won else "open.table.streak_l") if can_open else "", ("ctx.streak.since.w" if won else "ctx.streak.since.l") if clean else "", 38 + run * 4, slots)
	if not playoff and winner >= 0:
		var where := "home" if own == 0 else "road"
		var split: Dictionary = _ctx.get(where, {})
		var played := int(split.get("games", 0))
		if played >= 6:
			var share := float(int(split["wins"])) / played
			var open := ""
			if played >= 8 and share >= 0.65 and own_won:
				open = "open.table.%s.good" % where
			elif played >= 8 and share <= 0.35 and own_lost:
				open = "open.table.%s.bad" % where
			add.call(where, "table", open, "ctx.%s.%s" % [where, "win" if own_won else "loss"], 30 if open != "" else 14, {where + "_record": str(split["record"])})
		var month: Dictionary = _ctx.get("month", {})
		if int(month.get("games", 0)) >= 5:
			var share := float(int(month["wins"])) / int(month["games"])
			var open := "open.table.month.good" if share >= 0.7 and own_won else ("open.table.month.bad" if share <= 0.3 and own_lost else "")
			add.call("month", "table", open, "ctx.month", 28 if open != "" else 10, {"Month": str(month["name"]), "month_record": str(month["record"])})
		var last: Dictionary = _ctx.get("last10", {})
		if int(last.get("games", 0)) == 10 and int(last["wins"]) >= 1:
			var wins := int(last["wins"])
			var open := "open.table.last10.good" if wins >= 7 and own_won else ("open.table.last10.bad" if wins <= 3 and own_lost else "")
			add.call("last10", "table", open, "ctx.last10" if wins >= 7 or wins <= 3 else "", 26 if open != "" else 12, {"w10_word": PaperText.number(wins), "l10_record": str(last["record"])})
	# The earlier meetings.
	var series: Dictionary = _ctx.get("series", {})
	var meetings: Array = _ctx.get("meetings", [])
	if not series.is_empty() and winner >= 0:
		var no := int(series["no"])
		var slots := {"no_word": PaperText.number(no), "No_cap": PaperText.capital(PaperText.number(no))}
		if no >= 3 and int(series["wins"]) == no:
			add.call("h2h", "table", "open.table.h2h.all", "", 46, slots)
		elif no >= 3 and int(series["losses"]) == no:
			add.call("h2h", "table", "open.table.h2h.none", "", 46, slots)
		if not meetings.is_empty():
			var before: Dictionary = meetings[-1]
			var past := {"m_date": str(before["date"]), "m_score": "%d-%d" % [maxi(int(before["for"]), int(before["against"])), mini(int(before["for"]), int(before["against"]))]}
			if str(before["letter"]) == "W":
				add.call("last_meeting", "", "", "ctx.meet.again" if own_won else "ctx.meet.turned", 18 if own_won else 24, past)
			elif str(before["letter"]) in ["L", "O"]:
				add.call("last_meeting", "", "", "ctx.meet.revenge" if own_won else "ctx.meet.lost_again", 34 if own_won else 20, past)
		if int(series["blown"]) >= 2 and int(_ctx.get("led", 0)) >= 2 and not own_won:
			add.call("blown", "", "", "ctx.meet.blown", 62, {"blown_nth": PaperText.ordinal(int(series["blown"]))})
		if int(series["rallies"]) >= 2 and int(_ctx.get("trailed", 0)) >= 2 and own_won:
			add.call("rally", "", "", "ctx.meet.rally", 62, {"rally_nth": PaperText.ordinal(int(series["rallies"]))})
		var year: Array = _ctx.get("last_year", [])
		if no == 1 and year.size() == 3:
			add.call("last_year", "", "", "ctx.last_year", 16, {"ly_w": str(int(year[0])), "ly_l": str(int(year[1])), "ly_w_word": PaperText.number(int(year[0])), "ly_n_word": PaperText.number(int(year[2]))})
	# The people: the one the story is about, and the one who decided it.
	var subject := str(lead.get("player", ""))
	var keys: Array = [subject, str((_sum["decider"] as Dictionary).get("scorer", ""))]
	var people: Dictionary = _ctx.get("people", {})
	var done := {}
	for key: String in keys:
		var player := _player(key)
		if key == "" or done.has(key) or player.is_empty() or not people.has(key):
			continue
		done[key] = true
		var about: Dictionary = people[key]
		var side := int(player["side"])
		var good := winner == side and (key == subject or int(player["g"]) + int(player["a"]) >= 2)
		var shape := "player" if good and (key == subject or subject == "") else ""
		var base := {
			"P": func() -> String: return _who(key), "Plast": _last(key), "theT": _the(teams[side]), "theR": _the(teams[1 - side]), "age": str(int(player["age"])),
			"ref": func() -> String: return _ref(key),
		}
		var draft: Dictionary = about.get("draft", {})
		if not draft.is_empty() and int(draft["number"]) <= 30:
			var kind := ".own" if bool(draft["own"]) else ""
			add.call("draft:" + key, shape, "open.player.draft" + kind if shape != "" and int(draft["number"]) <= 15 else "", "ctx.draft" + kind, 36 if int(draft["number"]) <= 10 else 22,
				base.merged({"pick": PaperText.ordinal(int(draft["number"])), "pick_no": str(int(draft["number"])), "year": str(int(draft["year"]))}))
		var seasons := int(about.get("seasons", 1))
		if seasons >= 4:
			add.call("tenure:" + key, shape, "open.player.tenure" if shape != "" else "", "ctx.tenure", 20, base.merged({"nth": PaperText.ordinal(seasons), "nth_no": str(seasons), "n_word": PaperText.number(seasons)}))
		if shape != "" and (int(player["age"]) >= 34 or int(player["age"]) <= 20):
			add.call("age:" + key, shape, "open.player.old" if int(player["age"]) >= 34 else "open.player.young", "", 30, base)
		if about.has("from"):
			add.call("from:" + key, shape, "open.player.from" if shape != "" else "", "ctx.from", 26, base.merged({"theFrom": str(about["from"]), "From": str(about["from_bare"])}))
		if about.has("former"):
			add.call("former:" + key, shape, "open.player.former" if shape != "" else "", "ctx.former", 42, base.merged({"f_word": PaperText.number(int(about["former"]))}))
		if int(about.get("pace", 0)) >= 30 and int(player["g"]) >= 1 and int(player["season_g"]) >= 10:
			add.call("pace:" + key, shape, "open.player.pace" if shape != "" else "", "ctx.pace", 28,
				base.merged({"season_g": str(int(player["season_g"])), "season_gp": str(int(player["season_gp"])), "pace": str(int(about["pace"]))}))
	# Numbers worth opening on.
	var goalies: Array = _facts.get("goalies", [[], []])
	var shots: Array = _facts["shots"]
	if winner >= 0 and not (goalies[winner] as Array).is_empty() and not lead_tag in ["shutout", "stolen", "goalie_duel", "goalie_streak"]:
		var key := str(goalies[winner][0])
		var keeper := _player(key)
		if int(keeper.get("sv", 0)) >= 35 and (goalies[winner] as Array).size() == 1:
			add.call("goalies", "number", "open.number.saves", "", 30 + int(keeper["sv"]) - 35, {"G": func() -> String: return _who(key), "saves": str(int(keeper["sv"])),
				"faced": str(int(keeper["sv"]) + int(keeper.get("ga", 0))), "theT": _the(teams[winner])})
	for side in 2:
		if int(shots[side]) >= 42 and lead_tag != "stolen":
			add.call("shots", "number", "open.number.shots", "", 24, {"theT": _the(teams[side]), "theX": _the(teams[1 - side]), "shots": str(int(shots[side])), "shots_x": str(int(shots[1 - side]))})
			break
	if int(_ctx.get("total", 0)) >= 10:
		add.call("total", "number", "open.number.total", "", 34, {"total": str(int(_ctx["total"]))})
	var stats: Array = _facts.get("stats", [])
	if stats.size() == 2 and winner >= 0 and int(stats[winner]["ppg"]) >= 2 and lead_tag != "special_teams" and (int(stats[winner]["ppg"]) >= 3 or int(_sum["margin"]) <= 2):
		add.call("power", "number", "open.number.pp", "", 32, {"theT": _the(teams[winner]), "ppg_word": PaperText.number(int(stats[winner]["ppg"])), "ppg": str(int(stats[winner]["ppg"])), "pp": str(int(stats[winner]["pp"]))})
	# What this page itself has run.
	var past: Array = _ctx.get("past", [])
	if subject != "":
		for index in range(past.size() - 1, -1, -1):
			var angle: Dictionary = past[index]
			if str(angle.get("player", "")) == subject:
				add.call("past_player", "", "", "ctx.past.player", 32, {"Plast": _last(subject), "p_score": str(angle["score"]), "p_date": str(angle["date"]), "theP": str(angle["rival"]),
					"p_result": {"W": "win over", "T": "tie with"}.get(str(angle["letter"]), "loss to")})
				break
	var again: Dictionary = _ctx.get("again", {})
	if not again.is_empty() and AGAIN.has(str(again["tag"])) and str(again["tag"]) == lead_tag:
		var what := str(AGAIN[again["tag"]])
		add.call("again", "", "", "ctx.past.again", 30, {"again_nth": PaperText.ordinal(int(again["n"])), "again_what": what, "again_a_what": _with_article(what), "again_date": str(again["date"]), "again_nth_word": PaperText.number(int(again["n"]))})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]) if int(a["score"]) != int(b["score"]) else str(a["id"]) < str(b["id"]))
	return found


## The opening sentence that comes before the result, or "" for an article that opens on the result itself.
func _hook(lead: Dictionary, threads: Array) -> String:
	_shape = "result"
	var lead_tag := str(lead.get("tag", ""))
	if _ctx.is_empty() or lead_tag in ["champion", "series_won", "opener", "finale", "clinch", "eliminated"]:
		return ""
	var weights: Dictionary = (SHAPE_WEIGHTS[_style] as Dictionary).duplicate()
	var decider: Dictionary = _sum["decider"]
	var moment := {}
	if _ctx.has("tied") and str(_facts["decided"]) == "REG" and not decider.is_empty() and not lead_tag in ["late_winner", "overtime", "shootout"]:
		moment = {"tied": str(_ctx["tied"]), "at": _at(decider, {})}
	if moment.is_empty():
		weights.erase("moment")
	for shape: String in ["player", "table", "number"]:
		if not threads.any(func(thread: Dictionary) -> bool: return thread["shape"] == shape and thread["open"] != ""):
			weights.erase(shape)
	# Not the way the last article opened, and rather not the way the one before did.
	var recent := _recent_shapes()
	for shape: String in weights:
		if not recent.is_empty() and recent[-1] == shape:
			# Never three in a row when there is another way in.
			weights[shape] = 0.0 if recent.size() > 1 and recent[-2] == shape and weights.size() > 1 else float(weights[shape]) * 0.1
		elif recent.size() > 1 and recent[-2] == shape:
			weights[shape] = float(weights[shape]) * 0.5
	var total := 0.0
	for shape: String in SHAPES:
		total += float(weights.get(shape, 0.0))
	var roll := _rng.randf() * total
	var pick := "result"
	for shape: String in SHAPES:
		roll -= float(weights.get(shape, 0.0))
		if roll < 0.0:
			pick = shape
			break
	if pick == "moment":
		var text := _say("open.moment", moment)
		if text != "":
			_shape = pick
			_told["decider"] = true
		return text
	if pick == "result":
		return ""
	for thread: Dictionary in threads:
		if thread["shape"] != pick or thread["open"] == "":
			continue
		var text := _say(str(thread["open"]), thread["slots"])
		if text != "":
			_shape = pick
			_told[str(thread["id"])] = true
			if thread["id"] == "streak":
				_told["tag:win_streak"] = true
				_told["tag:losing_streak"] = true
			return text
	return ""


## How the paper's last articles opened, oldest first.
func _recent_shapes() -> Array:
	var shapes: Array = []
	if desk:
		for angle: Dictionary in desk.angles:
			if angle.has("shape") and (int(angle["year"]) < int(_facts["year"]) or (int(angle["year"]) == int(_facts["year"]) and int(angle["day"]) < int(_facts["day"]))):
				shapes.append(str(angle["shape"]))
	return shapes


## Up to `count` things the paper knows that have not been said, best first.
func _context(threads: Array, count: int, at_least := 0) -> Array:
	var sentences: Array = []
	for thread: Dictionary in threads:
		if sentences.size() >= count:
			break
		var id := str(thread["id"])
		var group := id.get_slice(":", 1) if id.contains(":") else id
		if thread["ctx"] == "" or int(thread["score"]) < at_least or _told.has(id) or _told.has("person:" + group):
			continue
		var text := _say(str(thread["ctx"]), thread["slots"])
		if text != "":
			_told[id] = true
			# One line of background per player is enough.
			if id.contains(":"):
				_told["person:" + group] = true
			sentences.append(text)
	return sentences


## A second way to refer to a player who has just been named: "the 22-year-old", "the Finnish winger".
func _ref(key: String) -> String:
	var player := _player(key)
	var about: Dictionary = (_ctx.get("people", {}) as Dictionary).get(key, {})
	var position := str(POSITIONS.get(str(player.get("position", "")), "forward"))
	var ways: Array = ["the %d-year-old" % int(player.get("age", 0))]
	if bool(player.get("rookie", false)):
		ways.append("the rookie")
	if about.has("nation"):
		ways.append("the %s %s" % [about["nation"], position])
	if int(player.get("age", 0)) >= 33:
		ways.append("the veteran %s" % position)
	var free: Array = ways.filter(func(way: String) -> bool: return not _refs.has(key + way))
	if free.is_empty():
		return str(ways[0])
	var way := str(free[_rng.randi() % free.size()])
	_refs[key + way] = true
	return way


## What was said afterwards: none, one or two short quotes from the paper's own team.
func _quotes(lead: Dictionary, second := false, why := {}, sure := false) -> Array:
	var quotes: Array = []
	if _ctx.is_empty():
		return quotes
	var own := int(_facts.get("side", 0))
	var winner := int(_sum["winner"])
	if winner < 0:
		return quotes
	var own_won := winner == own
	var margin := int(_sum["margin"])
	var kind := ""
	if str(lead.get("tag", "")) == "champion" and own_won:
		kind = "champion"
	elif str(_facts["decided"]) != "REG":
		kind = "ot.win" if own_won else "ot.loss"
	elif own_won:
		kind = "win.back" if int(_ctx.get("trailed", 0)) >= 2 else ("win.big" if margin >= 4 else ("win.close" if margin == 1 else "win.clear"))
	else:
		kind = "loss.blown" if int(_ctx.get("led", 0)) >= 2 else ("loss.big" if margin >= 4 else ("loss.close" if margin == 1 else "loss.clear"))
	var chance: Array = QUOTE_CHANCE[_style]
	var coach := str((_ctx.get("coach", ["", ""]) as Array)[own])
	var team: Dictionary = _facts["teams"][own]
	var coach_slots := {"C": coach, "Clast": coach.get_slice(" ", coach.get_slice_count(" ") - 1), "M": _bare(team)}
	var spoke := _told.has("coach")
	# A coach talks the way he talks: see the "1:", "2:" and "3:" phrasings.
	_manner = 1 + hash(coach) % 3 if coach != "" else 0
	if not second:
		# What he reacts to, when the night had a cause: the power play, the goalie, the penalties.
		var about := _reaction(why, own) if kind != "champion" else ""
		if coach != "" and _rng.randf() < float(chance[0]) + (0.3 if kind == "champion" else 0.0) + (0.1 if about != "" else 0.0):
			coach_slots["q"] = _say("quote." + about) if about != "" else ""
			if coach_slots["q"] == "":
				coach_slots["q"] = _say("quote." + kind)
			coach_slots["q2"] = func() -> String: return _say("quote." + kind)
			coach_slots["tail"] = func() -> String: return _say("quote.tail")
			if coach_slots["q"] != "":
				# A last few words in his own manner, now and then, unless he has just said as much.
				var text := _say("said.coach.tail", coach_slots) if _rng.randf() < 0.2 and not str(coach_slots["q"]).contains("That is") else ""
				quotes.append(text if text != "" else _say("said.coach", coach_slots))
				_told["coach"] = true
		return quotes.filter(func(text: String) -> bool: return text != "")
	if not sure and _rng.randf() >= float(chance[1]) + (0.25 if not spoke else 0.0):
		return quotes
	# The second voice: the player the night belonged to, or the coach on the run his team is on.
	var subject := str(lead.get("player", ""))
	var player := _player(subject)
	var streak: Dictionary = (_ctx.get("streaks", [{}, {}]) as Array)[own]
	if not player.is_empty() and int(player["side"]) == own and own_won and (player.has("sv") or int(player["g"]) >= 2):
		# A player talks the way he is, where the game knows what he is like.
		var coach_manner := _manner
		_manner = int((_ctx.get("people", {}) as Dictionary).get(subject, {}).get("manner", 0))
		var said := _say("quote.goalie" if player.has("sv") else "quote.scorer")
		_manner = coach_manner
		if said != "":
			quotes.append(_say("said.player", {"q": said, "P": func() -> String: return _who(subject), "ref": func() -> String: return _ref(subject)}))
	elif coach != "" and int(streak.get("games", 0)) >= 4 and (str(streak["kind"]) == "W") == own_won:
		coach_slots["q"] = _say("quote.streak.w" if own_won else "quote.streak.l")
		if coach_slots["q"] != "":
			quotes.append(_say("said.coach.again" if spoke else "said.coach", coach_slots))
	return quotes.filter(func(text: String) -> bool: return text != "")


## Numbers only the numbers man prints.
func _extra_stats() -> Array:
	var stats: Array = _facts.get("stats", [])
	var winner := int(_sum["winner"])
	if _style != "numbers" or stats.size() != 2 or winner < 0:
		return []
	var teams: Array = _facts["teams"]
	var sentences: Array = []
	var slots := {"theT": _the(teams[winner]), "theX": _the(teams[1 - winner]), "hits": str(int(stats[winner]["hits"])), "hits_x": str(int(stats[1 - winner]["hits"])),
		"blocks": str(int(stats[winner]["blocks"])), "shots": str(int(_facts["shots"][winner])), "goals_word": PaperText.number(int(_facts["goals"][winner]))}
	if int(stats[winner]["hits"]) > int(stats[1 - winner]["hits"]) + 4:
		sentences.append(_say("stat.hits", slots))
	elif int(stats[winner]["blocks"]) >= 14 and not _told.has("blocks"):
		sentences.append(_say("stat.blocks", slots))
	if not _told.has("shots") and int(_facts["goals"][winner]) >= 2 and str(_facts["decided"]) != "SO" and _rng.randf() < 0.5:
		sentences.append(_say("stat.shooting", slots))
	return sentences


## The champions' paragraph: the road there, the MVP of the final, and where the title stands in the club's records.
func _champion() -> Array:
	var cup: Dictionary = _facts.get("cup", {})
	if cup.is_empty():
		return []
	var slots := {"title": str(cup.get("title", _facts.get("title", "championship"))), "theT": _the(cup)}
	var sentences: Array = []
	var path: Array = cup.get("path", [])
	if path.size() >= 2:
		var steps: Array = []
		for index in path.size():
			steps.append("%s in %s%s" % [path[index]["rival"], PaperText.number(int(path[index]["games"])), " games" if index == 0 else ""])
		slots["path"] = PaperText.list(steps)
		sentences.append(_say("champ.path", slots))
	var mvp: Dictionary = cup.get("mvp", {})
	if not mvp.is_empty():
		var key := str(int(mvp.get("id", -1)))
		slots["MVP"] = _who(key) if _facts.get("kind", "game") != "week" and not _player(key).is_empty() else ("%s %s" % [mvp["first"], mvp["last"]]).strip_edges()
		slots["mvp_line"] = str(mvp["line"])
		sentences.append(_say("champ.mvp", slots))
	if cup.has("title_no"):
		slots["title_nth"] = PaperText.ordinal(int(cup["title_no"]))
		slots["title_count"] = PaperText.number(int(cup["title_no"]))
		slots["last_title"] = str(cup.get("last_title", ""))
		sentences.append(_say("champ.first" if int(cup["title_no"]) == 1 else ("champ.repeat" if bool(cup.get("repeat", false)) else "champ.again"), slots))
	return sentences


## The first time a team comes up in the article it gets its full name, "the Toronto Sentinels"; after that the
## nickname or the city alone is clear. A city that is only a place ("a trip to Toronto") does not count.
func _introduce(paragraphs: Array) -> void:
	for team: Dictionary in _facts["teams"]:
		var name := str(team["name"])
		var city := str(team["city"])
		if name == "" or city == "":
			continue
		var full := "%s %s" % [city, name]
		var done := false
		for index in paragraphs.size():
			var from := 0
			while not done:
				var text := str(paragraphs[index])
				var at_name := _find_word(text, name, from)
				var at_city := _find_word(text, city, from)
				if at_name < 0 and at_city < 0:
					break
				if at_city < 0 or (at_name >= 0 and at_name < at_city):
					paragraphs[index] = text.left(at_name) + full + text.substr(at_name + name.length())
					done = true
				elif text.substr(at_city, full.length()) == full:
					done = true
				else:
					var after := at_city + city.length()
					var before := text.left(at_city).strip_edges().get_slice(" ", text.left(at_city).strip_edges().get_slice_count(" ") - 1).to_lower()
					if before in ["to", "at", "in", "from", "visit", "visits", "visited"]:
						from = after
						continue
					var start := at_city == 0 or text.substr(at_city - 2, 2) == ". "
					var the := "The" if start else "the"
					if text.substr(after, 2) == "'s":
						paragraphs[index] = "%s%s %s'%s" % [text.left(at_city), the, full, text.substr(after + (2 if name.ends_with("s") else 1))]
					elif text.substr(after, 1) == " ":
						var verb := text.substr(after + 1).get_slice(" ", 0)
						var plural: String = {"is": "are", "has": "have", "was": "were"}.get(verb, verb)
						paragraphs[index] = "%s%s %s %s%s" % [text.left(at_city), the, full, plural, text.substr(after + 1 + verb.length())]
					else:
						paragraphs[index] = "%s%s %s%s" % [text.left(at_city), the, full, text.substr(after)]
					done = true
			if done:
				break


## Two sentences in a row that begin with the same team: the second says "They".
func _vary(paragraphs: Array) -> void:
	for team: Dictionary in _facts["teams"]:
		if str(team["name"]) == "":
			continue
		var start := "The %s " % team["name"]
		for index in paragraphs.size():
			var sentences := str(paragraphs[index]).split(". ")
			var changed := false
			for at in range(1, sentences.size()):
				var now := sentences[at]
				var other: Dictionary = _facts["teams"][1 - (_facts["teams"] as Array).find(team)]
				var clear := not sentences[at - 1].contains(str(other["name"])) and not sentences[at - 1].contains(str(other["city"]))
				if clear and now.begins_with(start) and sentences[at - 1].begins_with(start) and not now.begins_with(start + "and ") and not sentences[at - 1].contains("\""):
					sentences[at] = "They " + now.substr(start.length())
					changed = true
			if changed:
				paragraphs[index] = ". ".join(sentences)


## Where a name stands in a text as a word of its own, or -1.
static func _find_word(text: String, word: String, from := 0) -> int:
	var at := text.find(word, from)
	while at >= 0:
		var before := text.substr(at - 1, 1) if at > 0 else " "
		var after := text.substr(at + word.length(), 1)
		if not FactCheck._is_letter(before) and not FactCheck._is_letter(after):
			return at
		at = text.find(word, at + 1)
	return -1


## The weekly column: a ranking and a few opinions, each resting on a number of the fact sheet. {} when there is none.
func _column() -> Dictionary:
	var column: Dictionary = _facts.get("column", {})
	if column.is_empty():
		return {}
	var voice := _style
	_style = "numbers"
	var written := {}
	match str(column.get("format", "power")):
		"team":
			written = _column_team(column)
		"awards":
			written = _column_awards(column)
		"mail":
			written = _column_mail(column)
		"needs":
			written = _column_needs(column)
		"wrong":
			written = _column_wrong(column)
		_:
			written = _column_power(column)
	_style = voice
	if written.is_empty():
		return {}
	var paragraphs: Array = (written["paragraphs"] as Array).filter(func(text: String) -> bool: return text != "")
	if paragraphs.size() < 2 or str(written["headline"]) == "":
		return {}
	return {"headline": PaperText.capital(str(written["headline"])), "by": str(WRITERS["numbers"]["name"]), "role": "Columnist", "paragraphs": paragraphs, "format": str(column.get("format", "power"))}


## What a row of the column's table gives a sentence.
func _row_slots(row: Dictionary) -> Dictionary:
	var wins := int(row.get("w10", 0))
	return {
		"T": str(row["the"]), "T_cap": PaperText.capital(str(row["the"])), "record": str(row.get("record", "")), "nth": PaperText.ordinal(int(row["place"])), "nth_cap": PaperText.capital(PaperText.ordinal(int(row["place"]))),
		"roster_nth": PaperText.ordinal(int(row.get("roster", 0))) if int(row.get("roster", 0)) > 0 else "", "roster_nth_cap": PaperText.capital(PaperText.ordinal(int(row.get("roster", 0)))) if int(row.get("roster", 0)) > 0 else "",
		"w10_word": PaperText.number(wins) if int(row.get("last", 0)) == 10 else "", "w10_cap": PaperText.capital(PaperText.number(wins)) if int(row.get("last", 0)) == 10 else "",
		"diff": str(int(row.get("gap", 0))) if int(row.get("diff", 0)) > 0 else "", "minus": str(int(row.get("gap", 0))) if int(row.get("diff", 0)) < 0 else "",
		"gf_nth": PaperText.ordinal(int(row.get("gf", 0))), "ga_nth": PaperText.ordinal(int(row.get("ga", 0))),
	}


func _race_line(column: Dictionary, key: String) -> String:
	var leaders: Array = _facts.get("leaders", [])
	var award: Dictionary = column.get("award", {})
	if award.is_empty() or leaders.size() < 2:
		return ""
	return _say(key + ".tied" if int(award["gap"]) == 0 else key, {
		"P": ("%s %s" % [leaders[0]["first"], leaders[0]["last"]]).strip_edges(), "P2": ("%s %s" % [leaders[1]["first"], leaders[1]["last"]]).strip_edges(), "theT": "the %s" % leaders[0]["team"],
		"pts": str(int(award["points"])), "gap_word": PaperText.number(int(award["gap"]))})


func _column_power(column: Dictionary) -> Dictionary:
	var power: Array = column.get("power", [])
	if power.is_empty():
		return {}
	var headline := _say("col.h", {"top": str(power[0]["bare"])})
	var paragraphs: Array = [_say("col.open")]
	for index in power.size():
		var row: Dictionary = power[index]
		var wins := int(row["w10"])
		var slots := {"T": "%d. %s" % [index + 1, PaperText.capital(str(row["bare"]))], "record": str(row["record"]), "nth_cap": PaperText.capital(PaperText.ordinal(int(row["place"]))),
			"w10_word": PaperText.number(wins), "w10_cap": PaperText.capital(PaperText.number(wins)), "diff": str(int(row["diff"]))}
		var kinds: Array = []
		if int(row["last"]) == 10 and wins >= 7:
			kinds.append("col.rank.hot")
		if int(row["diff"]) >= 15:
			kinds.append("col.rank.diff")
		if int(row["last"]) == 10 and wins <= 4 and wins >= 1:
			kinds.push_front("col.rank.cool")
		kinds.append("col.rank.plain")
		for kind: String in kinds:
			var text := _say(kind, slots)
			if text != "":
				paragraphs.append(text)
				break
	var views: Array = []
	for what: String in ["over", "under"]:
		var row: Dictionary = column.get(what, {})
		if not row.is_empty():
			views.append(_say("col." + what, {"T": str(row["the"]), "roster_nth": PaperText.ordinal(int(row["roster"])), "nth": PaperText.ordinal(int(row["place"]))}))
	var worry: Dictionary = column.get("worry", {})
	if not worry.is_empty():
		views.append(_say("col.worry.diff" if worry.has("minus") else "col.worry", {"T": str(worry["the"]), "nth": PaperText.ordinal(int(worry["place"])), "w10_word": PaperText.number(int(worry["w10"])),
			"diff": str(int(worry.get("minus", 0)))}))
	paragraphs.append(_join(views))
	var last: Array = [_race_line(column, "col.award")]
	var own: Dictionary = column.get("own", {})
	if not own.is_empty():
		var lack := int(own["gf"]) - int(own["ga"])
		last.append(_say("col.need.goals" if lack >= 6 else ("col.need.defense" if lack <= -6 else "col.need.none"), {"theM": str(own["the"]), "gf_nth": PaperText.ordinal(int(own["gf"])), "ga_nth": PaperText.ordinal(int(own["ga"]))}))
	paragraphs.append(_join(last))
	return {"headline": headline, "paragraphs": paragraphs}


## One team, looked at properly: the user's.
func _column_team(column: Dictionary) -> Dictionary:
	var own: Dictionary = column.get("own", {})
	if own.is_empty() or not own.has("verdict"):
		return {}
	var slots := _row_slots(own)
	var gap := int(own["gap"])
	slots.merge({"theM": str(own["the"]), "theM_cap": PaperText.capital(str(own["the"])), "home": str(own["home"]), "road": str(own["road"]),
		"diff_text": "level in goal difference" if gap == 0 else "a goal difference of %s-%d" % ["plus" if int(own["diff"]) > 0 else "minus", gap],
		"P": str(own.get("scorer", "")), "pts": str(int(own.get("points", 0)))})
	return {"headline": _say("col.team.h", slots), "paragraphs": [
		_say("col.team.open", slots), _join([_say("col.team.goals", slots), _say("col.team.split", slots)]), _join([_say("col.team.form", slots), _say("col.team.scorer", slots)]),
		_say("col.team.verdict." + str(own["verdict"]), slots)]}


func _column_awards(column: Dictionary) -> Dictionary:
	var leaders: Array = _facts.get("leaders", [])
	if leaders.size() < 3:
		return {}
	var slots := {}
	for index in 3:
		var mark := "" if index == 0 else str(index + 1)
		slots["P" + mark] = ("%s %s" % [leaders[index]["first"], leaders[index]["last"]]).strip_edges()
		slots["T" + mark] = str(leaders[index]["team"])
		slots["pts" + mark] = str(int(leaders[index]["g"]) + int(leaders[index]["a"]))
	var paragraphs: Array = [_say("col.awards.open"), _say("col.awards.mvp", slots)]
	var goalie: Dictionary = column.get("goalie", {})
	if not goalie.is_empty():
		paragraphs.append(_say("col.awards.goalie", {"G": str(goalie["name"]), "T": str(goalie["team"]), "wins": str(int(goalie["wins"]))}))
	var rookie: Dictionary = column.get("rookie", {})
	if not rookie.is_empty():
		paragraphs.append(_say("col.awards.rookie", {"R": str(rookie["name"]), "T": str(rookie["team"]), "pts": str(int(rookie["points"]))}))
	return {"headline": _say("col.awards.h"), "paragraphs": paragraphs}


## Questions the column puts to itself, each answered from the table.
func _column_mail(column: Dictionary) -> Dictionary:
	var answers: Array = []
	var over: Dictionary = column.get("over", {})
	if not over.is_empty() and int(over["diff"]) != 0:
		answers.append(_say("col.mail.over.yes" if int(over["diff"]) > 0 else "col.mail.over.no", _row_slots(over)))
	var under: Dictionary = column.get("under", {})
	if not under.is_empty() and int(under["last"]) == 10:
		answers.append(_say("col.mail.under.fixed" if int(under["w10"]) >= 6 else "col.mail.under.not", _row_slots(under)))
	answers.append(_race_line(column, "col.mail.race"))
	var quiet: Dictionary = column.get("quiet", {})
	if not quiet.is_empty():
		answers.append(_say("col.mail.quiet", _row_slots(quiet)))
	answers = answers.filter(func(text: String) -> bool: return text != "")
	if answers.size() < 2:
		return _column_power(column)
	return {"headline": _say("col.mail.h"), "paragraphs": [_say("col.mail.open")] + answers}


func _column_needs(column: Dictionary) -> Dictionary:
	var paragraphs: Array = [_say("col.needs.open")]
	for row: Dictionary in column.get("needs", []):
		paragraphs.append(_say("col.needs." + str(row["need"]), _row_slots(row)))
	return {"headline": _say("col.needs.h"), "paragraphs": paragraphs}


## The column marks its own earlier calls against the table as it is now.
func _column_wrong(column: Dictionary) -> Dictionary:
	var paragraphs: Array = [_say("col.wrong.open")]
	for claim: Dictionary in column.get("checked", []):
		paragraphs.append(_say("col.wrong.%s.%s" % [claim["kind"], "right" if bool(claim["right"]) else "wrong"], {
			"week": str(int(claim["week"])), "T": str(claim["the"]), "then_nth": PaperText.ordinal(int(claim["then"])), "now_nth": PaperText.ordinal(int(claim["now"]))}))
	return {"headline": _say("col.wrong.h"), "paragraphs": paragraphs}


## The paragraphs are not written in the order they are printed, so this goes over the finished article: a player's
## first mention carries his first name, and the later ones do not. Left alone: a surname two people on the sheet
## share, or one that is also part of somebody else's name.
func _name_once(paragraphs: Array) -> void:
	var people: Array = []
	for key: String in _facts["players"]:
		people.append("%s %s" % [_facts["players"][key]["first"], _facts["players"][key]["last"]])
	for name in _ctx.get("coach", []):
		people.append(str(name))
	for team: Dictionary in _facts["teams"]:
		people.append("%s %s" % [team["city"], team["name"]])
	for key: String in _facts["players"]:
		var player: Dictionary = _facts["players"][key]
		var last := str(player["last"])
		var first := str(player["first"])
		if last == "" or first == "" or _shared_last.has(last) or people.filter(func(person: String) -> bool: return person.contains(last)).size() != 1:
			continue
		var met := false
		for index in paragraphs.size():
			var text := str(paragraphs[index])
			var from := 0
			while true:
				var at := _find_word(text, last, from)
				if at < 0:
					break
				var has_first := at >= first.length() + 1 and text.substr(at - first.length() - 1, first.length() + 1) == first + " "
				if not met and not has_first:
					text = text.insert(at, first + " ")
					at += first.length() + 1
				elif met and has_first:
					text = text.erase(at - first.length() - 1, first.length() + 1)
					at -= first.length() + 1
				met = true
				from = at + last.length()
			paragraphs[index] = text


# --- The third writer: the game in phases, what caused what, and more than one way out ---

## Causes strong enough to be told before the game itself.
const EARLY_LINKS: Array[String] = ["stolen", "power", "mismatch", "discipline", "pulled"]
## The order the causes are looked at in. At most two are printed.
const LINK_ORDER: Array[String] = ["stolen", "pulled", "mismatch", "power", "discipline", "tired", "missing", "blocks", "trip", "flattered"]
## Which causes a coach can be asked about, best first.
const REACT_ORDER: Array[String] = ["stolen", "pulled", "power", "discipline", "tired", "missing", "blocks"]


## The phases and the causes of this game: off the sheet, or worked out for a sheet from before they were kept.
func _story_data() -> Dictionary:
	if not _facts.has("story"):
		_facts["story"] = GameStory.story(_facts)
	return _facts["story"]


## The scorer of a goal, which from here on counts as told on its own.
func _tell(index: int) -> String:
	_goals_told[index] = true
	return _who(str(_facts["scoring"][index]["scorer"]))


## The run of play as two or three phases, a paragraph each when there is enough to say. See GameStory.phases.
func _plot(lead: Dictionary) -> Array:
	var goals: Array = _facts["scoring"]
	var regular := int(_facts["periods"])
	var decided := str(_facts["decided"])
	if goals.is_empty():
		if decided == "SO":
			return [_join([_say("flow.blank", {"n": PaperText.number(regular)}), "" if lead.get("tag", "") == "shootout" else _say("flow.shootout")])]
		return [_sentence("Neither team scored")]
	var story := _story_data()
	var teams: Array = _facts["teams"]
	var decider: Dictionary = _sum["decider"]
	var decider_at := goals.find(decider)
	var winner := int(_sum["winner"])
	var seal: Array = story["seal"]
	var opened_on_it: bool = (not lead.is_empty() and lead["tag"] in ["overtime", "late_winner"]) or _told.has("decider")
	if opened_on_it and decider_at >= 0:
		_goals_told[decider_at] = true
	var close_game := int(_sum["margin"]) - seal.size() <= 2 or decided != "REG"
	var groups: Array = []
	var period := 0
	for phase: Dictionary in story["phases"]:
		var from := int(phase["from"])
		var to := int(phase["to"])
		var sentences: Array = []
		var dry: Array[int] = []
		for quiet in range(period + 1, int(goals[from]["period"])):
			if quiet <= regular:
				dry.append(quiet)
		period = int(goals[to]["period"])
		var told := _phase_text(phase, opened_on_it, decider_at, groups.is_empty()).filter(func(text: String) -> bool: return text != "")
		if dry.size() == 1 and not told.is_empty() and _rng.randf() < 0.6 and (str(told[0]).begins_with("The ") or _after_comma(str(told[0])) == str(told[0])):
			# The scoreless period goes into the sentence that ends it.
			var ways: Array[String] = ["After a scoreless %s, %s", "After a %s with no goals, %s", "With the %s scoreless, %s"]
			told[0] = ways[_rng.randi() % ways.size()] % [_period_name(dry[0]), _after_comma(str(told[0]))]
		elif not dry.is_empty() and dry.size() <= 2:
			sentences.append(_dry(dry))
		sentences.append_array(told)
		# The goal that decided a close game is named, whatever else the phase left out.
		if close_game and winner >= 0 and decider_at >= from and decider_at <= to and not _goals_told.has(decider_at):
			# A winner scored against the club he used to play for is told as that.
			var scorer := str(decider["scorer"])
			var old: bool = (_ctx.get("people", {}) as Dictionary).get(scorer, {}).has("former") and not _told.has("former:" + scorer) and not _told.has("person:" + scorer)
			var text := _say("ph.decider.former", {"D": _tell.bind(decider_at), "atD": _at(decider, {}), "theR": _the(teams[1 - winner])}) if old else ""
			if text != "":
				_told["former:" + scorer] = true
				_told["person:" + scorer] = true
			sentences.append(text if text != "" else _say("ph.decider", {"D": _tell.bind(decider_at), "atD": _at(decider, {})}))
		sentences = sentences.filter(func(text: String) -> bool: return text != "")
		if not sentences.is_empty():
			groups.append(sentences)
	var tail: Array = []
	if seal.size() == 1:
		tail.append(_say("ph.seal.one", {"P": _tell.bind(int(seal[0])), "at": _at(goals[int(seal[0])], {})}))
	elif seal.size() >= 2:
		tail.append(_say("ph.seal.two", {"P": _tell.bind(int(seal[0])), "P2": _tell.bind(int(seal[1]))}))
	var late: Array[int] = []
	for quiet in range(int(goals[-1]["period"]) + 1, regular + 1):
		late.append(quiet)
	if late.size() == 1 and winner >= 0 and decided == "REG":
		tail.append(_say("ph.dry.held", {"period": _period_name(late[0]), "theW": _the(teams[winner])}))
	elif not late.is_empty() and late.size() <= 2 and late.size() < regular:
		tail.append(_dry(late))
	if decided == "SO" and lead.get("tag", "") != "shootout":
		tail.append(_say("flow.shootout"))
	# The home paper names its own scorers who got no line, when they are few.
	if _style == "homer":
		var names: Array = []
		var seen := {}
		var own := int(_facts.get("side", 0))
		for index in goals.size():
			var key := str(goals[index]["scorer"])
			if int(goals[index]["side"]) == own:
				if not _goals_told.has(index) and not seen.has(key) and not _player(key).is_empty():
					names.append(key)
				seen[key] = true
		if not names.is_empty() and names.size() <= 2 and _rng.randf() < 0.6:
			tail.append(_say("goal.also" if names.size() < seen.size() else "goal.rest", {"names": PaperText.list(names.map(func(key: String) -> String: return _who(key))), "theT": _the(teams[own]),
				"other_goals": "the other goal" if names.size() == 1 else "the other goals", "the_goals": "their goal" if names.size() == 1 else "their goals"}))
	tail = tail.filter(func(text: String) -> bool: return text != "")
	if not tail.is_empty():
		groups.append(tail)
	# A phase with little to say shares a paragraph with the one before.
	var paragraphs: Array = []
	for sentences: Array in groups:
		var text := _join(sentences)
		if not paragraphs.is_empty() and (text.length() < 120 or str(paragraphs[-1]).length() < 120) and str(paragraphs[-1]).length() + text.length() < 460:
			paragraphs[-1] = "%s %s" % [paragraphs[-1], text]
		else:
			paragraphs.append(text)
	return paragraphs


## "it was tied 2-2" or "the Royals led 3-1", for the score after a phase.
func _state(after: Array) -> String:
	var teams: Array = _facts["teams"]
	var sc := "%d-%d" % [maxi(int(after[0]), int(after[1])), mini(int(after[0]), int(after[1]))]
	if int(after[0]) == int(after[1]):
		return _say("ph.state.tie", {"sc": sc})
	return _say("ph.state.lead", {"sc": sc, "theL": _the(teams[0 if int(after[0]) > int(after[1]) else 1])})


## One phase in a sentence or two. A goal gets its scorer and its time only when it mattered to the phase.
func _phase_text(phase: Dictionary, opened_on_it: bool, decider_at: int, first: bool) -> Array:
	var goals: Array = _facts["scoring"]
	var teams: Array = _facts["teams"]
	var regular := int(_facts["periods"])
	var from := int(phase["from"])
	var to := int(phase["to"])
	var n := int(phase["n"])
	var side := int(phase["side"])
	var one: Dictionary = goals[from]
	var two: Dictionary = goals[to]
	var after: Array = phase["after"]
	var before: Array = phase["before"]
	var sc := "%d-%d" % [maxi(int(after[0]), int(after[1])), mini(int(after[0]), int(after[1]))]
	var kind := str(phase["kind"])
	var effect := str(phase["effect"])
	var sentences: Array = []
	if kind == "single":
		if opened_on_it and from == decider_at:
			# The goal the article opened with: pointed back to at its place in the game, once something else has been told.
			if not first:
				sentences.append(_say("flow.bridge.told", {"sc": sc, "D": _who(str(one["scorer"]))}))
			return sentences
		var matters := effect in ["open", "turn"] or from == decider_at or (effect in ["level", "ahead"] and int(one["period"]) >= regular)
		if matters:
			_goals_told[from] = true
			sentences.append(_goal(one, from, {}))
		else:
			sentences.append(_say("ph.single." + effect, {"theS": _the(teams[side]), "sc": sc, "at": _at(one, {}), "gap_word": PaperText.number(absi(int(after[0]) - int(after[1])))}))
		return sentences
	if (kind == "trade" or kind == "stretch") and n == 2:
		# Two goals that answered each other are two small phases.
		for index in [from, to]:
			sentences.append_array(_phase_text(GameStory._phase(goals, "single", index, index), opened_on_it, decider_at, first and sentences.is_empty()))
		if sentences.size() == 2 and str(sentences[0]).length() + str(sentences[1]).length() < 170 and not str(sentences[0]).contains(", and "):
			sentences = ["%s, and %s" % [sentences[0], _after_comma(str(sentences[1]))]]
		return sentences
	var same := str(one["scorer"]) == str(two["scorer"])
	var burst := int(two["time"]) - int(one["time"]) if int(one["period"]) == int(two["period"]) else -1
	var scored: Array = phase["goals"]
	var slots := {
		"theS": _the(teams[side]), "theX": _the(teams[1 - side]), "n_word": PaperText.number(n), "n_cap": PaperText.capital(PaperText.number(n)), "less_word": PaperText.number(n - 1),
		"sc": sc, "sc0": "%d-%d" % [maxi(int(before[0]), int(before[1])), mini(int(before[0]), int(before[1]))], "gap_word": PaperText.number(absi(int(after[0]) - int(after[1]))),
		"state": func() -> String: return _state(after), "P1": _tell.bind(from), "at1": _at(one, {}), "P2": _tell.bind(to), "at2": _at(two, {}),
		"span": " in a span of %s" % PaperText.clock(burst) if burst >= 0 and burst < 300 and n >= 3 else "",
		"a_word": PaperText.number(int(scored[side])), "b_word": PaperText.number(int(scored[1 - side])),
	}
	var key := ""
	if kind == "run":
		key = "ph." + (("open.run2" if n == 2 else "open.run") if effect == "open" else effect)
		if n == 2 and same:
			key = "ph.same"
		elif effect == "open" and int(_facts["goals"][1 - side]) == 0:
			# The other team never scored, so nothing happened "before" it did.
			key = "ph.open.only"
	elif kind == "trade":
		key = "ph.trade.open" if first else "ph.trade"
	else:
		key = ("ph.stretch.even" if int(scored[0]) == int(scored[1]) else "ph.stretch") + (".open" if first else "")
	# "1:04 later" only where the sentence has just given the time of the first goal.
	if n == 2 and burst >= 0 and key in ["ph.open.run2", "ph.same", "ph.open.only"]:
		slots["at2"] = _at(two, one)
	# How many of a run came on the power play rides along in the same sentence.
	if kind == "run" and int(phase["power"]) >= 2 and not _told.has("power"):
		slots["pp"] = _say("ph.pp.all" if n == 2 else "ph.pp", {"k_word": PaperText.number(int(phase["power"]))})
	var main := _say(key, slots)
	if main != "" and key == "ph.same":
		_goals_told[from] = true
		_goals_told[to] = true
	sentences.append(main + (str(slots.get("pp", "")) if not main.contains(". ") else "") if main != "" else "")
	var star := str(phase["star"])
	# Not when the next sentence is about the same man's winning goal.
	var his_winner := decider_at >= from and decider_at <= to and str(goals[decider_at]["scorer"]) == star and not _goals_told.has(decider_at)
	if star != "" and n >= 3 and not his_winner and not _player(star).is_empty() and not _told.has("star:" + star):
		_told["star:" + star] = true
		sentences.append(_say("ph.star", {"Pstar": func() -> String: return _who(star), "k_word": PaperText.number(int(phase["star_goals"])), "k_cap": PaperText.capital(PaperText.number(int(phase["star_goals"]))),
			"n_word": PaperText.number(n)}))
	return sentences


## A sentence made ready to follow a comma: its first letter goes small unless it begins with a name.
func _after_comma(text: String) -> String:
	var word := text.get_slice(" ", 0)
	for key: String in _facts["players"]:
		if word == str(_facts["players"][key]["first"]) or word == str(_facts["players"][key]["last"]):
			return text
	for team: Dictionary in _facts["teams"]:
		if str(team["city"]).begins_with(word) or str(team["name"]).begins_with(word):
			return text
	return text.substr(0, 1).to_lower() + text.substr(1)


static func _times(count: int) -> String:
	return "once" if count == 1 else ("twice" if count == 2 else "%s times" % PaperText.number(count))


## What the records say caused the result, in at most two sentences. { sentences, rule and side (of the first one a
## coach could be asked about), rules (all that were printed) }.
func _why(lead: Dictionary) -> Dictionary:
	var found := {"sentences": [], "rule": "", "side": -1, "rules": []}
	var winner := int(_sum["winner"])
	if winner < 0:
		return found
	var links: Array = _story_data()["links"]
	var teams: Array = _facts["teams"]
	var shots: Array = _facts["shots"]
	var goals: Array = _facts["goals"]
	var lead_tag := str(lead.get("tag", ""))
	for rule in REACT_ORDER:
		for link: Dictionary in links:
			if str(link["rule"]) == rule and found["rule"] == "" and _reaction({"rule": rule, "side": int(link["side"])}, int(_facts.get("side", 0))) != "":
				found["rule"] = rule
				found["side"] = int(link["side"])
	var special := false
	for rule in LINK_ORDER:
		for link: Dictionary in links:
			if str(link["rule"]) != rule or (found["sentences"] as Array).size() >= 2:
				continue
			var side := int(link["side"])
			# Not what the opening has already said.
			if rule == "stolen" and (lead_tag in ["stolen", "shutout", "goalie_duel"] or _told.has("goalies")):
				continue
			if rule in ["power", "mismatch", "discipline"] and (lead_tag == "special_teams" or _told.has("power") or special):
				continue
			if rule == "blocks" and (found["rules"] as Array).has("stolen"):
				continue
			# That the empty net widened the score is worth saying when nothing better is, and not every time.
			if rule == "flattered" and (not (found["rules"] as Array).is_empty() or _rng.randf() < 0.5):
				continue
			var slots := {"theW": _the(teams[winner]), "theW_bare": _bare(teams[winner]), "theL": _the(teams[1 - winner]), "theT": _the(teams[side]), "theX": _the(teams[1 - side])}
			match rule:
				"stolen":
					slots.merge({"shots": "%d-%d" % [int(shots[1 - winner]), int(shots[winner])], "G": func() -> String: return _who(str(link["goalie"])), "saves": str(int(link["saves"]))})
				"power":
					slots.merge({"ppg": str(int(link["ppg"])), "pp": str(int(link["pp"]))})
				"discipline":
					slots.merge({"pim": str(int(link["pim"])), "times": _times(int(link["ppg"]))})
				"mismatch":
					slots.merge({"pp_nth": PaperText.ordinal(int(link["pp_rank"])), "pk_nth": PaperText.ordinal(int(link["pk_rank"])), "times": _times(int(link["ppg"]))})
				"tired":
					slots["late_word"] = PaperText.number(int(link["late"]))
				"trip":
					slots.merge({"games_nth": PaperText.ordinal(int(link["games"])), "games_word": PaperText.number(int(link["games"]))})
				"pulled":
					var minutes := int(_player(str(link["goalie"])).get("minutes", 0))
					slots.merge({"G": func() -> String: return _who(str(link["goalie"])), "allowed_word": PaperText.number(int(link["allowed"])), "minutes": str(minutes) if minutes >= 2 else ""})
				"blocks":
					slots["blocks"] = str(int(link["blocks"]))
				"missing":
					slots.merge({"name": str(link["name"]), "date": str(link["date"]), "goals_text": "one goal" if int(goals[side]) == 1 else "nothing"})
				"flattered":
					slots["score"] = "%d-%d" % [int(goals[winner]), int(goals[1 - winner])]
			var text := _say("link." + rule, slots)
			if text == "":
				continue
			(found["sentences"] as Array).append(text)
			(found["rules"] as Array).append(rule)
			if rule == "stolen":
				_told["shots"] = true
				_told["goalies"] = true
				_told["tag:stolen"] = true
			if rule in ["power", "mismatch", "discipline"]:
				_told["power"] = true
				_told["tag:special_teams"] = true
				special = true
			if rule == "blocks":
				_told["blocks"] = true
	return found


## What the coach of the paper's team would be asked about, as the key of a quote, or "".
func _reaction(why: Dictionary, own: int) -> String:
	var mine := int(why.get("side", -1)) == own
	match str(why.get("rule", "")):
		"stolen":
			return "re.stolen.for" if mine else "re.stolen.against"
		"power":
			return "re.power.for" if mine else "re.power.against"
		"discipline":
			return "re.discipline" if mine else ""
		"tired", "blocks", "pulled", "missing":
			return "re.%s" % why["rule"] if mine else ""
	return ""


## How the paper's last articles ended, oldest first.
func _recent_closes() -> Array:
	var closes: Array = []
	if desk:
		for angle: Dictionary in desk.angles:
			if angle.has("close") and (int(angle["year"]) < int(_facts["year"]) or (int(angle["year"]) == int(_facts["year"]) and int(angle["day"]) < int(_facts["day"]))):
				closes.append(str(angle["close"]))
	return closes


## The way out, which is not the same every night: the next game and what the opponent brings, a streak on the line,
## a round number within reach, a last word from the room, the record, or nothing. { kind, parts }.
func _close(lead: Dictionary) -> Dictionary:
	var own := int(_facts.get("side", 0))
	var team: Dictionary = _facts["teams"][own]
	var winner := int(_sum["winner"])
	var next: Dictionary = _facts.get("next", {})
	var playoff := bool(_facts.get("playoff", false))
	# The playoffs, the last game of a season and a paper with nothing behind it keep the plain ending.
	if _ctx.is_empty() or playoff or next.is_empty() or bool(next.get("playoff", false)):
		return {"kind": "plain", "parts": [["close", _join(_closing())]]}
	var streak: Dictionary = (_ctx.get("streaks", [{}, {}]) as Array)[own]
	var reach: Dictionary = _ctx.get("reach", {})
	var weights := {"stakes": 3.0, "stand": 2.0, "quote": 1.2 if winner >= 0 else 0.0, "none": 0.8}
	if int(streak.get("games", 0)) >= 3 and winner >= 0 and (str(streak["kind"]) == "W") == (winner == own):
		weights["streak"] = 1.5 if _told.has("streak") else 4.0
	if not reach.is_empty() and not _player(str(reach["player"])).is_empty():
		weights["reach"] = 4.0
	var recent := _recent_closes()
	for kind: String in weights:
		if not recent.is_empty() and recent[-1] == kind:
			weights[kind] = float(weights[kind]) * 0.1
		elif recent.size() > 1 and recent[-2] == kind:
			weights[kind] = float(weights[kind]) * 0.4
	var other := {"name": next["name"], "city": next["city"]}
	var date := str(next["date"]).get_slice(",", 0) if int(next["days"]) < 7 else "%s, %s" % [str(next["date"]).get_slice(",", 0), str(next["date"]).get_slice(", ", 1)]
	var slots := {"theT": _the(team), "theN": _the(other), "Ncity": _city(other), "date": date, "record": str(next["record"])}
	var order: Array = ["streak", "reach", "stakes", "stand", "quote", "none"]
	# Whatever is drawn first that can be written is the ending; the rest stand in line behind it.
	for attempt in order.size():
		var total := 0.0
		for kind: String in order:
			total += float(weights.get(kind, 0.0))
		if total <= 0.0:
			break
		var roll := _rng.randf() * total
		var pick := ""
		for kind: String in order:
			roll -= float(weights.get(kind, 0.0))
			if roll < 0.0:
				pick = kind
				break
		if pick == "":
			break
		weights[pick] = 0.0
		var text := ""
		match pick:
			"stakes":
				text = _say("close.stakes.home" if bool(next["home"]) else "close.stakes.away", slots)
			"streak":
				text = _say("close.streak.w" if str(streak["kind"]) == "W" else "close.streak.l", slots.merged({"n_word": PaperText.number(int(streak["games"]))}))
			"reach":
				text = _say("close.reach", slots.merged({"P": func() -> String: return _who(str(reach["player"])), "need_word": PaperText.number(int(reach["need"])), "mark": str(int(reach["mark"]))}))
			"stand":
				var place := _say("close.stand.place", {"nth": PaperText.ordinal(int(team["place"]))}) if int(team["gp"]) >= 10 else ""
				text = _join([_say("close.stand", {"theT": _the(team), "record": str(team["record"]), "place": place}), _say("close.stakes.home" if bool(next["home"]) else "close.stakes.away", slots)])
			"quote":
				var last := _quotes(lead, true, {}, true)
				if not last.is_empty():
					return {"kind": "quote", "parts": [["quote", last[0]]]}
			"none":
				return {"kind": "none", "parts": []}
		if text != "":
			return {"kind": pick, "parts": [["close", _sentence(text)]]}
	return {"kind": "plain", "parts": [["close", _join(_closing())]]}
