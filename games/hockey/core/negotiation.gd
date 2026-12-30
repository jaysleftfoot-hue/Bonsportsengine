class_name Negotiation
extends RefCounted
## What a player's character does to his contract: what he asks for, which club he prefers, and whether he re-signs or looks around.
## Everything is measured against the rest of the league, so it moves players and money around without making the league pricier.
## What a player is worth in a trade never depends on any of this.

## The most each thing changes what a player asks for, at the far ends of the trait behind it.
const MONEY := 0.18
const LOYALTY := 0.18
const WINNING := 0.15
const HOME := 0.06
const LIMIT := 0.3
## Seasons with a club before he feels at home there. Someone who just arrived gives no discounts, however loyal he is.
const SETTLED := 3.0
## A player who only looks at the money cares this much less about everything else.
const MONEY_FIRST := 0.6
## How often players who could re-sign look around first, on average and at the ends.
const LOOKS_AROUND := 0.18
const LOOKS_AROUND_LIMITS := [0.02, 0.65]
## Up to this age nobody looks around.
const STAYS_UNTIL := 23
## What the user has to pay to keep someone who would rather look around.
const STAY_PRICE := 1.2


# --- Time with a club ---

## Called when a player joins a team.
static func joined(league: League, player: Player, team: Team) -> void:
	player.since = {"team": team.id, "year": league.year if league.phase == League.PRESEASON else league.year + 1}


## Full seasons a player has been with this team, without a break.
static func seasons_with(league: League, player: Player, team: Team) -> int:
	if not player.since.is_empty():
		var now := league.year if league.phase in [League.PRESEASON, League.SEASON, League.PLAYOFFS] else league.year + 1
		return maxi(now - int(player.since["year"]), 0) if player.since["team"] == team.id else 0
	# He was there before anyone kept count.
	var seasons := 0
	while seasons < player.career.size() and player.career[-1 - seasons]["team"] == team.id:
		seasons += 1
	if seasons == player.career.size() and (seasons > 0 or team.has_player(player)):
		seasons += clampi(player.age - seasons - 20, 0, 5)
	return seasons


# --- The league's average, which everything is measured against ---

## Works out the averages again. Called whenever prices are.
static func update(league: League) -> void:
	if Personality.strength(league) <= 0.0:
		return
	var averages := {"money": 0.0, "ambition": 0.0, "loyalty": 0.0, "own": 0.0, "odds": 1.0}
	league.market["character"] = averages
	var minimum := int(league.rules["minimum_salary"])
	# Whoever earns more counts for more, because it is the league's payroll that has to stay the same.
	var weights := {}
	var teams := {}
	var total := 0.001
	for team in league.teams:
		for player in team.everyone():
			var weight := maxf(Contracts.market_value(league, player) - minimum, 0.0) / minimum
			if weight > 0.0:
				weights[player] = weight
				teams[player] = team
				total += weight
	for key: String in ["money", "ambition", "loyalty"]:
		var sum := 0.0
		for player: Player in weights:
			sum += Personality.lean(player, key) * weights[player]
		averages[key] = sum / total
	var pulled := 0.0
	var time := 0.001
	for player: Player in weights:
		pulled += _sum(_pulls(league, player, teams[player], true)) * weights[player]
		time += _settled(league, player, teams[player]) * weights[player]
	averages["own"] = pulled / time
	# However different players are, about as many of them look around as ever.
	var wishes: Array[float] = []
	for player: Player in weights:
		if player.age > STAYS_UNTIL:
			wishes.append(_wish_to_leave(league, player, teams[player]))
	var low := 0.01
	var high := 10.0
	for attempt in 30:
		var middle := sqrt(low * high)
		var sum := 0.0
		for wish in wishes:
			sum += _chance(wish, middle)
		if sum > LOOKS_AROUND * wishes.size():
			high = middle
		else:
			low = middle
	averages["odds"] = sqrt(low * high) if not wishes.is_empty() else 1.0
	# Short numbers come back from a save exactly as they were.
	for key: String in averages:
		averages[key] = snappedf(averages[key], 1.0 / 4096.0)


static func _average(league: League, key: String) -> float:
	if not league.market.has("character"):
		update(league)
	return float(league.market["character"][key])


static func _above_average(league: League, player: Player, key: String) -> float:
	return Personality.lean(player, key) - _average(league, key)


# --- Prices and preferences ---

## Turns the going rate into what this player asks this team for. Without `personal`, only his taste for money counts: that is
## what computer teams offer free agents, so that their offers don't cancel out what he likes and dislikes about them.
static func wanted(league: League, player: Player, team: Team, price: float, personal := true) -> float:
	if Personality.strength(league) <= 0.0:
		return price
	var minimum := float(league.rules["minimum_salary"])
	if price > minimum:
		price = minimum + (price - minimum) * (1.0 + greed(league, player))
	if personal:
		price /= 1.0 + pull(league, player, team)
		if looks_around(league, player, team):
			price *= STAY_PRICE
	return price


## What a player gives up a year in this deal because of his character. It stays with the contract, wherever he goes, so that
## nobody can sign somebody cheaply and sell the bargain on. Asked before he signs.
static func favour(league: League, player: Player, team: Team, salary: int, years: int) -> int:
	if Personality.strength(league) <= 0.0:
		return 0
	var usual := Contracts.round_salary(league, Contracts.usual_price(league, player, team, years))
	var asked := mini(Contracts.asking_price(league, player, team, years), Contracts.asking_price(league, player, team, years, false))
	return maxi(usual - maxi(salary, asked), 0)


## How much more than others he asks for because of the money itself. 0.1 is ten percent.
static func greed(league: League, player: Player) -> float:
	return clampf(_above_average(league, player, "money") * MONEY * Personality.strength(league), -LIMIT, LIMIT)


## How much he likes the idea of playing for a team: 0.1 makes its offers feel ten percent better.
static func pull(league: League, player: Player, team: Team) -> float:
	return clampf(_sum(pulls(league, player, team)) * Personality.strength(league), -LIMIT, LIMIT)


## The same by reason: { club, winning, home, usual }, before the rule "personalities".
static func pulls(league: League, player: Player, team: Team) -> Dictionary:
	var own := not _is_free(league, player) and team.has_player(player)
	var found := _pulls(league, player, team, own)
	if own:
		found["usual"] = -_average(league, "own") * _settled(league, player, team)
	return found


static func _pulls(league: League, player: Player, team: Team, own: bool) -> Dictionary:
	var settled := _settled(league, player, team)
	var care := 1.0 - MONEY_FIRST * Personality.lean(player, "money")
	# His own club has to earn the rest as well, or teams could trade for somebody just to sign him cheaply.
	var rest := care * (settled if own else 1.0)
	return {
		"club": LOYALTY * _above_average(league, player, "loyalty") * settled * care,
		"winning": WINNING * _above_average(league, player, "ambition") * _standing(league, team) * rest,
		"home": HOME * (1.0 + Personality.lean(player, "loyalty")) * nearness(league, player, team) * rest,
	}


static func _sum(parts: Dictionary) -> float:
	var total := 0.0
	for key: String in parts:
		total += parts[key]
	return total


static func _settled(league: League, player: Player, team: Team) -> float:
	return clampf(seasons_with(league, player, team) / SETTLED, 0.0, 1.0)


static func _is_free(league: League, player: Player) -> bool:
	return player.contract_years <= 0 and not league.phase in [League.DRAFT, League.RESIGNING]


## From 1 for the best team in the league to -1 for the worst.
static func _standing(league: League, team: Team) -> float:
	return 1.0 - 2.0 * (team.rank + 0.5) / league.teams.size()


## 1 when a team plays in his hometown, 0.5 in his part of the country, otherwise 0.
static func nearness(league: League, player: Player, team: Team) -> float:
	if player.hometown == "" or league.world == null:
		return 0.0
	if player.hometown == team.city:
		return 1.0
	var regions: Dictionary = league.world.people.table.get(player.nationality, {}).get("regions", {})
	for region: String in regions:
		if team.city in regions[region]["cities"]:
			return 0.5 if player.hometown in regions[region]["cities"] else 0.0
	return 0.0


# --- Staying or looking around ---

## The chance that a player whose contract ends wants to hear other offers first.
static func chance_to_look_around(league: League, player: Player, team: Team) -> float:
	if Personality.strength(league) <= 0.0:
		return LOOKS_AROUND
	return _chance(_wish_to_leave(league, player, team), _average(league, "odds"))


static func _chance(wish: float, odds: float) -> float:
	return clampf(LOOKS_AROUND * odds * exp(wish), LOOKS_AROUND_LIMITS[0], LOOKS_AROUND_LIMITS[1])


static func _wish_to_leave(league: League, player: Player, team: Team) -> float:
	var settled := _settled(league, player, team)
	return Personality.strength(league) * (1.3 * _above_average(league, player, "money") - 2.4 * _above_average(league, player, "loyalty") * settled
		- 1.2 * _above_average(league, player, "ambition") * _standing(league, team) - 0.5 * nearness(league, player, team) * settled)


## True for a player of the user who would rather see what others offer this summer. He stays if he is paid well for it.
## He keeps to it all year, unless the team gets a lot better or worse.
static func looks_around(league: League, player: Player, team: Team) -> bool:
	return team == league.user_team and not _is_free(league, player) and Contracts.can_extend(league, player) and team.has_player(player) and leaves(league, player, team)


## Whether he looks around this summer, for any team. The same all year, and drawn without the league's own luck.
static func leaves(league: League, player: Player, team: Team) -> bool:
	var by := Personality.strength(league)
	if by <= 0.0 or player.age <= STAYS_UNTIL:
		return false
	var roll := (PlayerRandomizer.seed_from("%d/%d/%d/market" % [league.rng.seed, league.year, player.id]) % 10000) / 10000.0
	return roll < _chance(_wish_to_leave(league, player, team), _average(league, "odds")) * minf(by, 1.0)


# --- In plain words ---

## Why a player asks this team for more or less than the going rate, biggest reason first: { text, size }, where 0.1 is ten
## percent more money. Small things are left out.
static func reasons(league: League, player: Player, team: Team) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var by := Personality.strength(league)
	if by <= 0.0:
		return found
	var words: Dictionary = Personality.texts(league)["reasons"]
	var sizes := {"money": greed(league, player)}
	var likes := pulls(league, player, team)
	for key: String in ["club", "winning", "home"]:
		sizes[key] = -float(likes[key]) * by
	if looks_around(league, player, team):
		sizes["market"] = STAY_PRICE - 1.0
	for key: String in sizes:
		if absf(sizes[key]) >= 0.015:
			var text := str(words[key + ("_more" if sizes[key] > 0.0 else "_less")])
			found.append({"text": text.format({"team": team.name, "place": Owner.ordinal(team.rank + 1), "teams": league.teams.size()}), "size": sizes[key]})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a["size"]) > absf(b["size"]))
	return found


## Why he chose another team over the user's, as a sentence to add to the news, or "".
static func why_not_you(league: League, player: Player, chosen: Team, salary: int, offered: int) -> String:
	if Personality.strength(league) <= 0.0:
		return ""
	var theirs := pulls(league, player, chosen)
	var yours := pulls(league, player, league.user_team)
	var best := "money" if salary > offered else ""
	var most := (salary - offered) / maxf(offered, 1.0)
	for key: String in ["club", "winning", "home"]:
		if float(theirs[key]) - float(yours[key]) > maxf(most, 0.02):
			best = key
			most = float(theirs[key]) - float(yours[key])
	return " " + str(Personality.texts(league)["reasons"]["chose_" + best]) if best != "" else ""
