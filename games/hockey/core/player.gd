class_name Player
extends RefCounted
## One hockey player: identity, ratings (1-99), contract and season stats.

const POSITIONS: Array[String] = ["C", "LW", "RW", "D", "G"]
## What is kept for a skater: the parts of his main ratings. See Skills, which also says what they mean.
const SKATER_RATINGS: Array[String] = Skills.PARTS
const GOALIE_RATINGS: Array[String] = ["reflexes", "positioning", "rebounds", "goalie_iq", "butterfly", "stand_up", Skills.DURABILITY]
## How well a goalie reads the game, and how good he is down on his pads and on his feet. Goalies from before these were
## ratings get them from the others, see fill_craft. Goaltending says what they do.
const GOALIE_CRAFT: Array[String] = ["goalie_iq", "butterfly", "stand_up"]
## A part of agility that is worked out instead of kept. See Stamina.
const STAMINA := "stamina"

## How well he thinks the game: with the puck on his team's stick, and without it. See Sense for what they do.
const IQ_RATINGS: Array[String] = ["offensive_iq", "defensive_iq"]

## How much each rating counts towards a player's overall, by position.
const OVERALL_WEIGHTS := {
	"C": {"offensive_iq": 5, "defensive_iq": 3, "playmaking": 4, "shooting": 2, "agility": 2, "physical": 1, "defending": 1.5, "faceoffs": 1.5},
	"LW": {"offensive_iq": 5, "defensive_iq": 3, "playmaking": 3.5, "shooting": 3, "agility": 2.5, "physical": 1, "defending": 2},
	"RW": {"offensive_iq": 5, "defensive_iq": 3, "playmaking": 3.5, "shooting": 3, "agility": 2.5, "physical": 1, "defending": 2},
	"D": {"offensive_iq": 3, "defensive_iq": 5, "playmaking": 3, "shooting": 1, "agility": 2, "physical": 2, "defending": 4},
	"G": {"goalie_iq": 6, "reflexes": 4, "positioning": 4, "butterfly": 4, "rebounds": 3, "stand_up": 2},
}
## What a skater's overall was made of before his ratings had parts.
const OLD_WEIGHTS := {
	"C": {"skating": 1, "acceleration": 1, "shooting": 2, "passing": 3, "puck_handling": 2, "checking": 1, "defense": 1, "faceoffs": 2, "offensive_iq": 4, "defensive_iq": 3},
	"LW": {"skating": 1, "acceleration": 1, "shooting": 3, "passing": 2, "puck_handling": 2, "checking": 1, "defense": 1, "offensive_iq": 4, "defensive_iq": 3},
	"RW": {"skating": 1, "acceleration": 1, "shooting": 3, "passing": 2, "puck_handling": 2, "checking": 1, "defense": 1, "offensive_iq": 4, "defensive_iq": 3},
	"D": {"skating": 1, "acceleration": 1, "shooting": 1, "passing": 2, "puck_handling": 1, "checking": 2, "defense": 4, "offensive_iq": 3, "defensive_iq": 5},
}
## What a goalie's overall was made of before he had an IQ and a style.
const OLD_GOALIE_WEIGHTS := {"reflexes": 5, "positioning": 5, "rebounds": 2}

## How far his form has to be from normal to be worth a mention. True for about one player in six.
const HOT := 3.0

## The share of players who are "L", see `shoots`. Overall about 62% of skaters shoot left.
const LEFT_SHARE := {"C": 0.7, "LW": 0.8, "RW": 0.35, "D": 0.62, "G": 0.1}

var id := 0
var first_name := ""
var last_name := ""
var age := 18
var position := "C"
var number := 0
## A defenseman's own side, "LD" or "RD", and the other positions a player knows. See Positions, which fills them in.
var side := ""
var others: Array[String] = []
var knows_others := false
## "L" or "R": the side of the body he holds the stick on, so an "R" skater shoots right.
## For goalies it is the hand that holds the stick. The glove is on the other hand, so the usual
## goalie, who "catches left", is "R" here. Screens and roster files show catches(), as listings do.
var shoots := "L"
## What he looks like and wears in the 3D match. See PlayerRandomizer.LOOKS and GEAR.
var looks := {}
var gear := {}
## How he likes to play, from 0 to 100 each. See Tendencies.
var tendencies := {}
## His own habits in what he sees and decides, from 20 to 99 each. The rest of it comes from his IQ ratings. See Sense.
var sense := {}
## How much better he is at each sub-skill than his ratings say, and his traits, see SubSkills.
var skills := {}
## How hot (above 0) or cold he is, in points added to his ratings. It fades by itself over a few games.
var form := 0.0
## For a goalie: how many of his team's games he has started without a night off.
var starts_in_row := 0
## What kind of man he is, from 0 to 100 each. Never shown as numbers. See Personality.
var personality := {}
## The team he is with and his first full season there: { team, year }. Empty when he was there from the start. See Negotiation.
var since := {}
## The id of the veteran the user chose to look after him, or Mentors.AUTOMATIC or NOBODY, and what he picked up this season.
var mentor := 0
var lessons := {}
## What he gave up a year on his contract because of his character. See Negotiation.favour().
var favour := 0
## 0 means not decided yet, here and for the contract. PlayerGenerator.complete() fills them in.
var potential := 0
var salary := 0
var contract_years := 0
## Change these with set_rating(), so that overall() notices.
var ratings := {}
## The stamina someone gave him, and how old he was then. 0 leaves it to Stamina, which always finds the same.
var stamina_given := 0
var stamina_age := 0
## Season totals: gp, g, a, s, toi (seconds); goalies also use sv, ga and w.
var stats := {}
## The same totals for this year's playoffs.
var playoff_stats := {}
## One entry per finished season: { year, team, age, overall, stats, playoffs }
var career: Array[Dictionary] = []
## Where he was drafted: { year, round, number, team }. Empty for players who never were.
var drafted := {}
## A new deal that starts when this contract ends: { salary, years }. Usually empty.
var extension := {}
var injury := ""
var injury_days := 0
## How far off the scouts are about his potential, and how unsure they say they are.
var scout_error := 0
var scout_range := 0
## The points the user's scouts have spent on him, and "gem" or "bust" if that is what they found. See Scouting.
var scouted := 0
var verdict := ""
## The share of the lasting doubt about him that good scouts and a private workout have taken away. See AmateurScouts.
var sure := 0.0
## Free agents lower their price the longer they wait: 1.0 is the full price.
var price_factor := 1.0
## The season he last signed as a free agent. He can't be traded until the next one.
var signed_year := 0
## How much his overall changed at the last training camp.
var change := 0
## The code of the country he is from, see world/countries.json, and the town he grew up in.
var nationality := ""
var hometown := ""
## This season's totals outside the main league, and one short row per earlier season there. See World.
var club_stats := {}
var path: Array = []
## Where his team has sent him, usually empty. See Loans.
var loan := {}

var _overall := -1


func full_name() -> String:
	return first_name + " " + last_name


func is_goalie() -> bool:
	return position == "G"


func rating(key: String) -> float:
	if key == STAMINA:
		return Stamina.of(self)
	if key == Skills.DISCIPLINE:
		return roundf(72.0 + 27.0 * tendency(key))
	var value: Variant = ratings.get(key)
	if value != null:
		return float(value)
	if Skills.GROUPS.has(key):
		return Skills.average(self, key)
	# A player whose data has only the old ratings, see Skills.settle.
	return float(ratings.get(Skills.FALLBACK.get(key, ""), Skills.USUAL_DURABILITY if key == Skills.DURABILITY else 50.0))


## His skating as a whole: how fast he gets, and how quickly he gets there.
func legs() -> float:
	return (rating("skating") + rating("acceleration")) / 2.0


## Setting a main rating, or an old one, moves all its parts by as much.
func set_rating(key: String, value: int) -> void:
	if Skills.GROUPS.has(key) and Skills.is_split(self):
		Skills.set_average(ratings, (Skills.GROUPS[key] as Array).filter(func(part: String) -> bool: return part != STAMINA), value)
	else:
		ratings[key] = value
	_overall = -1


## What a rating is called on screen.
static func rating_title(key: String) -> String:
	if Skills.MAIN.has(key) or Skills.ABOUT.has(key):
		return Skills.title(key)
	return {"stand_up": "Stand-up"}.get(key, key.capitalize().replace("Iq", "IQ"))


## The same for a sentence, where "Positioning" alone would not say which.
static func full_title(key: String) -> String:
	var title := rating_title(key)
	if key in ["offensive_positioning", "offensive_stick"]:
		return "Offensive " + title.to_lower()
	return "Defensive " + title.to_lower() if key in ["defensive_positioning", "defensive_stick", "defensive_pass_vision"] else title


## Works out the IQ of a skater whose data is from before there was one, or leaves it out. They come out so that his
## overall stays what it was. `seed_text` gives the same player the same ones every time.
func fill_iq(seed_text: String) -> void:
	if is_goalie():
		fill_craft(seed_text)
		return
	if ratings.has("offensive_iq") and ratings.has("defensive_iq") or Skills.is_split(self):
		return
	var weights: Dictionary = OLD_WEIGHTS[position]
	var total := 0.0
	var weight_sum := 0.0
	for key: String in weights:
		if key in IQ_RATINGS:
			continue
		# Acceleration stands in for itself when it is missing (see rating), so it doesn't hold it up.
		if not ratings.has(key) and key != "acceleration":
			return
		total += rating(key) * float(weights[key])
		weight_sum += float(weights[key])
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from(seed_text + "/iq")
	# How much better he is with the puck than without it.
	var gap := (-9.0 if position == "D" else 4.0) + rng.randfn(0.0, 8.0)
	var one := float(weights["offensive_iq"])
	var two := float(weights["defensive_iq"])
	var made := {"offensive_iq": total / weight_sum + gap * two / (one + two), "defensive_iq": total / weight_sum - gap * one / (one + two)}
	for key: String in made:
		if not ratings.has(key):
			set_rating(key, clampi(roundi(made[key]), 20, 99))


## The same for a goalie's IQ, butterfly and stand-up game. His overall stays what it was too. Whoever likes to come out of his
## net is more often the one who stays on his feet.
func fill_craft(seed_text: String) -> void:
	if ratings.has_all(GOALIE_CRAFT) or not ratings.has_all(OLD_GOALIE_WEIGHTS.keys()):
		return
	var weights: Dictionary = OVERALL_WEIGHTS["G"]
	var before := 0.0
	var old_sum := 0.0
	for key: String in OLD_GOALIE_WEIGHTS:
		before += rating(key) * float(OLD_GOALIE_WEIGHTS[key])
		old_sum += float(OLD_GOALIE_WEIGHTS[key])
	# What the new ones have to be on average.
	var left := 0.0
	var share := 0.0
	for key: String in weights:
		left += before / old_sum * float(weights[key])
		if key in GOALIE_CRAFT:
			share += float(weights[key])
		else:
			left -= rating(key) * float(weights[key])
	var usual := left / share
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from(seed_text + "/craft")
	var clever := rng.randfn(0.0, 4.5)
	var iq := float(weights["goalie_iq"])
	var down := float(weights["butterfly"])
	var up := float(weights["stand_up"])
	# How much better he is on his pads than on his feet.
	var gap := rng.randfn(0.0, 10.0) - 14.0 * tendency("challenge")
	var rest := usual - clever * iq / (down + up)
	var made := {"goalie_iq": usual + clever, "butterfly": rest + gap * up / (down + up), "stand_up": rest - gap * down / (down + up)}
	for key: String in made:
		if not ratings.has(key):
			set_rating(key, clampi(roundi(made[key]), 20, 99))


func overall() -> int:
	if _overall >= 0:
		return _overall
	var total := 0.0
	var weight_sum := 0.0
	var weights: Dictionary = (OVERALL_WEIGHTS if is_goalie() or Skills.is_split(self) else OLD_WEIGHTS)[position]
	for key: String in weights:
		total += rating(key) * float(weights[key])
		weight_sum += float(weights[key])
	_overall = roundi(total / weight_sum)
	return _overall


## The ratings that are worth showing.
func shown_ratings() -> Array[String]:
	return GOALIE_RATINGS if is_goalie() else SKATER_RATINGS + [STAMINA, Skills.DISCIPLINE] as Array[String]


## How far a tendency is from the middle, from -1 to 1. 0 for one that his position does not have.
func tendency(key: String) -> float:
	return (float(tendencies.get(key, 50)) - 50.0) / 50.0


## His style of play, such as "Sniper".
func style() -> String:
	return Tendencies.style(self)


## "Hot", "Cold" or "" for the usual.
func form_text() -> String:
	if absf(form) < HOT:
		return ""
	return "Hot" if form > 0.0 else "Cold"


## "F", "D" or "G"
func group() -> String:
	return position if position in ["D", "G"] else "F"


## The hand a goalie wears his glove on.
func catches() -> String:
	return "L" if shoots == "R" else "R"


## What listings show: the shot of a skater, the glove hand of a goalie.
func hand() -> String:
	return catches() if is_goalie() else shoots


## Turns a chance roll from 0 to 1 into a hand that is usual for the position.
static func usual_hand(for_position: String, roll: float) -> String:
	return "L" if roll < float(LEFT_SHARE[for_position]) else "R"


func is_healthy() -> bool:
	return injury_days <= 0


## What everybody believes. Other teams decide based on this.
func scouted_potential() -> int:
	return clampi(potential + scout_error, overall(), 99)


## What the user's own scouts believe. The user only ever sees it as a grade, and it is never quite the truth.
func seen_potential() -> int:
	return clampi(roundi(potential + Scouting.own_error(self)), overall(), 99)


## The grade the user sees, such as "B+", with a question mark while the scouts are not sure yet.
func potential_text() -> String:
	return PotentialGrade.of(seen_potential()) + ("?" if Scouting.is_unsure(self) else "")


## A number for the grade, for colors, gauges and sorting. It is the same for everyone with the grade, so it gives nothing away.
func potential_level() -> int:
	return maxi(PotentialGrade.level(seen_potential()), 0)


func attack() -> float:
	return (rating("shooting") + rating("passing") + rating("puck_handling") + legs()) * 0.17 + rating("offensive_iq") * 0.32


func defend() -> float:
	return rating("defense") * 0.28 + rating("defensive_iq") * 0.56 + (rating("checking") + legs()) * 0.08


func stat(key: String) -> int:
	return int(stats.get(key, 0))


func points() -> int:
	return stat("g") + stat("a")


static func save_percentage(totals: Dictionary) -> float:
	var faced := float(totals.get("sv", 0)) + float(totals.get("ga", 0))
	return float(totals.get("sv", 0)) / faced if faced > 0.0 else 0.0


func add_stats(line: Dictionary, playoffs := false) -> void:
	add_totals(playoff_stats if playoffs else stats, line)


static func add_totals(totals: Dictionary, line: Dictionary) -> void:
	for key: String in line:
		totals[key] = float(totals.get(key, 0)) + float(line[key])


## Regular season totals over his whole career, including this season.
func career_totals() -> Dictionary:
	var totals := stats.duplicate()
	for season in career:
		add_totals(totals, season["stats"])
	return totals


func to_dict() -> Dictionary:
	var data := {
		"id": id, "first_name": first_name, "last_name": last_name, "age": age,
		"position": position, "number": number, "shoots": shoots,
		"looks": looks.duplicate(), "gear": gear.duplicate(), "tendencies": tendencies.duplicate(), "sense": sense.duplicate(), "skills": skills.duplicate(), "form": form, "starts_in_row": starts_in_row, "potential": potential,
		"salary": salary, "contract_years": contract_years,
		"ratings": ratings.duplicate(), "stats": stats.duplicate(), "playoff_stats": playoff_stats.duplicate(),
		"career": career.duplicate(true), "drafted": drafted, "extension": extension,
		"injury": injury, "injury_days": injury_days, "scout_error": scout_error, "scout_range": scout_range, "scouted": scouted, "verdict": verdict, "sure": sure,
		"price_factor": price_factor, "signed_year": signed_year, "change": change,
		"nationality": nationality, "hometown": hometown, "club_stats": club_stats.duplicate(), "path": path.duplicate(),
		"personality": personality.duplicate(), "since": since.duplicate(), "mentor": mentor, "lessons": lessons.duplicate(), "favour": favour,
	}
	if position == "D":
		data["side"] = Positions.natural(self)
	data["others"] = Positions.seconds(self).duplicate()
	if not loan.is_empty():
		data["loan"] = loan.duplicate()
	if stamina_given > 0:
		data["stamina"] = stamina_given
		data["stamina_age"] = stamina_age
	return data


## `odds` are for whatever the data leaves out, see PlayerRandomizer.
static func from_dict(data: Dictionary, odds := PlayerRandomizer.usual()) -> Player:
	var player := Player.new()
	player.id = int(data.get("id", 0))
	player.first_name = str(data.get("first_name", ""))
	player.last_name = str(data.get("last_name", ""))
	player.age = int(data.get("age", 25))
	var place := Positions.read(str(data.get("position", "C")))
	player.position = str(place.get("position", "C"))
	player.side = str(data.get("side", place.get("side", "")))
	if not player.side in Team.DEFENSE_SLOTS or player.position != "D":
		player.side = ""
	if data.get("others") is Array or not (place.get("others", []) as Array).is_empty():
		player.knows_others = true
		for slot: Variant in data["others"] if data.get("others") is Array else place["others"]:
			if str(slot) in Positions.SLOTS and str(slot) != "G" and player.position != "G" and not str(slot) in [player.position, player.side] + player.others:
				player.others.append(str(slot))
	player.number = int(data.get("number", 0))
	player.shoots = str(data.get("shoots", ""))
	# Older data has no hand, looks, gear, tendencies, sense or sub-skills. This gives the same player the same ones every time.
	var key := "%s/%s/%d" % [player.full_name(), player.position, player.id]
	if not player.shoots in ["L", "R"]:
		player.shoots = usual_hand(player.position, (key.md5_text().left(6).hex_to_int() % 1000) / 1000.0)
	player.potential = int(data.get("potential", 0))
	player.salary = int(data.get("salary", 0))
	player.contract_years = int(data.get("contract_years", 0))
	player.ratings = (data.get("ratings", {}) as Dictionary).duplicate()
	player.stamina_given = int(data.get("stamina", 0))
	player.stamina_age = int(data.get("stamina_age", player.age))
	for section in PlayerRandomizer.SECTIONS:
		PlayerRandomizer.section_of(player, section).merge(PlayerRandomizer.clean(section, player.position, data.get(section)))
	if player.is_goalie():
		# Now that it is known whether he likes to come out.
		player.fill_craft(key)
	player.personality = Personality.clean(data.get("personality"))
	player.since = data.get("since", {})
	player.mentor = int(data.get("mentor", 0))
	player.favour = int(data.get("favour", 0))
	player.lessons = (data.get("lessons", {}) as Dictionary).duplicate()
	PlayerRandomizer.fill(player, key, odds)
	player.form = float(data.get("form", 0.0))
	player.starts_in_row = int(data.get("starts_in_row", 0))
	player.stats = (data.get("stats", {}) as Dictionary).duplicate()
	player.playoff_stats = (data.get("playoff_stats", {}) as Dictionary).duplicate()
	player.career.assign(data.get("career", []))
	player.drafted = data.get("drafted", {})
	player.extension = data.get("extension", {})
	player.injury = str(data.get("injury", ""))
	player.injury_days = int(data.get("injury_days", 0))
	player.scout_error = int(data.get("scout_error", 0))
	player.scout_range = int(data.get("scout_range", 0))
	player.scouted = int(data.get("scouted", 0))
	player.verdict = str(data.get("verdict", ""))
	player.sure = float(data.get("sure", 0.0))
	player.price_factor = float(data.get("price_factor", 1.0))
	player.signed_year = int(data.get("signed_year", 0))
	player.change = int(data.get("change", 0))
	player.nationality = str(data.get("nationality", ""))
	player.hometown = str(data.get("hometown", ""))
	player.club_stats = (data.get("club_stats", {}) as Dictionary).duplicate()
	player.path = data.get("path", [])
	player.loan = (data.get("loan", {}) as Dictionary).duplicate()
	Positions.fill(player)
	return player
