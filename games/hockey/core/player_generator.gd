class_name PlayerGenerator
extends RefCounted
## Creates fictional players from a league's names.json.

const PROSPECT_AGE := 18
## The ways in which players differ from each other at the same overall, in points: shot or pass, attack or defense, speed or strength,
## clever at one end or the other, and head or hands.
const PULLS: Array[Dictionary] = [
	{"shooting": 7.0, "passing": -7.0},
	{"puck_handling": 6.0, "shooting": 2.5, "passing": 2.5, "defense": -7.0, "checking": -3.0},
	{"skating": 5.5, "checking": -6.5},
	{"offensive_iq": 5.0, "defensive_iq": -5.0},
	{"offensive_iq": 4.5, "defensive_iq": 4.5, "skating": -3.0, "shooting": -2.5, "puck_handling": -2.5, "checking": -2.5},
]
## How far a goalie's ratings are from each other. With six that count, this keeps goalies as far apart in overall as with three.
const GOALIE_SPREAD := 7.1
const GOALIE_PULLS: Array[Dictionary] = [{"reflexes": 5.5, "positioning": -5.5}, {"rebounds": 7.0, "reflexes": -1.5, "positioning": -1.5},
	{"butterfly": 3.5, "stand_up": -7.0}, {"goalie_iq": 4.0, "reflexes": -3.0, "butterfly": -2.0, "stand_up": -2.0}]

var _rng: RandomNumberGenerator
var _odds: Dictionary
## Seeds what sets the next player apart, without using any of the league's own luck.
var _key := ""
## Where the next players are from, or "" to leave it to chance. See People.
var country := ""
var _people: People


## `odds` say what the players look like, wear and do. See PlayerRandomizer.
func _init(names: Dictionary, rng: RandomNumberGenerator, odds := PlayerRandomizer.usual()) -> void:
	_rng = rng
	_odds = odds
	_people = People.of(names)


## depth is the player's place on the depth chart: 0 is the best at the position.
func create(position: String, depth: int) -> Player:
	var player := _new_player(position)
	player.age = clampi(roundi(_rng.randfn(26.5, 4.5)), 18, 40)
	var drop := 2.5 if position == "D" else 5.0
	_roll_ratings(player, 82.0 - depth * drop + _rng.randfn(0.0, 4.0))
	complete(player)
	return player


## An 18-year-old for the draft. He starts well below his potential, and the scouts are not sure of it.
func create_prospect(league: League, position: String, potential: float) -> Player:
	var player := _new_player(position)
	player.id = league.new_player_id()
	player.age = PROSPECT_AGE
	_roll_ratings(player, 50.0)
	player.potential = roundi(potential)
	Scouting.doubt(player, Draft.standard(league, player.group()), _rng)
	_shift_ratings(player, Scouting.seeming(player, potential) - _rng.randf_range(18.0, 33.0))
	player.potential = clampi(roundi(potential), player.overall(), 99)
	complete(player)
	player.contract_years = 0
	return player


## Someone from a lower league who can fill in at the minimum salary.
func create_replacement(league: League, position: String) -> Player:
	var player := _new_player(position)
	player.id = league.new_player_id()
	player.age = _rng.randi_range(23, 29)
	_roll_ratings(player, 50.0)
	_shift_ratings(player, float(league.market[player.group()]) - _rng.randf_range(1.0, 5.0))
	player.potential = player.overall()
	complete(player)
	player.salary = int(league.rules["minimum_salary"])
	player.contract_years = 1
	return player


## Fills in anything a custom player left out: missing ratings, potential, number and contract length.
## Looks, gear and tendencies are filled in too. Salaries are set later, when the whole league is known.
func complete(player: Player) -> void:
	var who := player.full_name() if _key == "" else _key
	if player.is_goalie():
		for key: String in ["reflexes", "positioning", "rebounds"]:
			if not player.ratings.has(key):
				player.set_rating(key, 60)
	elif not Skills.is_split(player):
		# Whatever is said about some of the parts goes for the others.
		for key in Skills.OLD:
			var parts: Array = Skills.GROUPS.get(key, [])
			if not player.ratings.has(key) and not key in Player.IQ_RATINGS and not key in [StickSkill.KEY, "acceleration", "wrist_power", "slap_power"] \
					and not parts.any(func(part: String) -> bool: return player.ratings.has(part)):
				player.set_rating(key, 60)
	player.fill_iq(who)
	var overall := player.overall()
	if player.potential <= 0:
		var growth := maxf(27.0 - player.age, 0.0) * _rng.randf_range(0.3, 2.2)
		player.potential = clampi(roundi(overall + growth), overall, 99)
	player.potential = maxi(player.potential, overall)
	if player.contract_years <= 0:
		player.contract_years = _rng.randi_range(1, clampi(38 - player.age, 1, 6))
	if player.number <= 0:
		player.number = _rng.randi_range(30, 39) if player.is_goalie() else _rng.randi_range(2, 98)
	if player.nationality == "" or player.hometown == "":
		_people.guess(player)
	PlayerRandomizer.fill(player, _key, _odds)
	Skills.settle(player, who)
	player.potential = maxi(player.potential, player.overall())


func _new_player(position: String) -> Player:
	_key = str(_rng.state)
	var player := Player.new()
	_people.place(player, _key, country)
	var names := _people.names_for(player)
	player.first_name = str(names[0][_rng.randi() % names[0].size()])
	player.last_name = str(names[1][_rng.randi() % names[1].size()])
	player.position = position
	player.shoots = Player.usual_hand(position, _rng.randf())
	Positions.fill(player)
	return player


func _roll_ratings(player: Player, base: float) -> void:
	# Luck of its own for his acceleration, so that everything else in a league comes out as it did before players had one.
	var own := RandomNumberGenerator.new()
	own.seed = PlayerRandomizer.seed_from(_key + "/acceleration")
	# And for how hard he shoots, for the same reason.
	var power := RandomNumberGenerator.new()
	power.seed = PlayerRandomizer.seed_from(_key + "/shot_power")
	# And for his IQ.
	var mind := RandomNumberGenerator.new()
	mind.seed = PlayerRandomizer.seed_from(_key + "/iq")
	# Skaters get the old ratings first. Skills.settle splits them when it is known what he turns out to be.
	for key in Player.GOALIE_RATINGS if player.is_goalie() else Skills.OLD:
		if key == StickSkill.KEY or key == Skills.DURABILITY:
			continue
		if key in ["wrist_power", "slap_power"]:
			# Near how well he shoots, but his own: some aim better than they fire, some the other way. Defenders have the big slap shots.
			var hard := player.rating("shooting") + power.randfn(0.0, 7.0) + (10.0 if player.position == "D" and key == "slap_power" else 0.0)
			player.set_rating(key, clampi(roundi(hard), 20, 99))
			continue
		var value := base + (own if key == "acceleration" else (mind if key in Player.IQ_RATINGS + Player.GOALIE_CRAFT else _rng)).randfn(0.0, GOALIE_SPREAD if player.is_goalie() else 5.0)
		if player.position == "D":
			value += {"defense": 5.0, "checking": 4.0, "shooting": -8.0, "puck_handling": -5.0, "faceoffs": -40.0, "offensive_iq": -5.0, "defensive_iq": 4.0}.get(key, 0.0)
		elif player.position != "G":
			value += {"defense": -5.0, "checking": -4.0, "defensive_iq": -4.0}.get(key, 0.0)
			if key == "faceoffs" and player.position != "C":
				value -= 25.0
		player.set_rating(key, clampi(roundi(value), 20, 99))
	_specialise(player)


## Makes him better at some things and worse at others without changing his overall, so that two players who are
## just as good are not good at the same things.
func _specialise(player: Player) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from(_key + "/ratings")
	var amount := float(_odds["ratings"]["specialists"])
	var overall := player.overall()
	for pull: Dictionary in GOALIE_PULLS if player.is_goalie() else PULLS:
		var way := rng.randfn(0.0, amount)
		for key: String in pull:
			player.set_rating(key, clampi(roundi(player.rating(key) + way * float(pull[key])), 20, 99))
	# Ratings that hit the limits take a few tries to make up for.
	for attempt in 6:
		if player.overall() == overall:
			break
		_shift_ratings(player, overall)


func _shift_ratings(player: Player, overall: float) -> void:
	Skills.shift(player, roundi(overall - player.overall()))
