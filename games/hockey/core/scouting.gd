class_name Scouting
extends RefCounted
## What is known about prospects. Everybody believes about the same of a prospect, and is often wrong. The user's scouts find out
## more: every week there are points to spend on the prospects on the board, and once one is fully scouted he may turn out
## to be a gem or a bust.

const WEEK := 7
## The points it takes to know everything about a prospect, and the most that can be spent on him in a week.
const FULL := 400
const MOST_A_WEEK := 100
const BOARD_SIZE := 35
## What can be spent on one prospect each week.
const STEPS: Array[int] = [0, 25, 50, 100]
## How far off the public opinion has to be for a gem or a bust.
const SURPRISE := 8
## Nobody is a gem without a chance to play in the league one day, or a bust if nobody expected him to. In points below an
## average regular.
const GOOD_ENOUGH := 6.0
## Most prospects are about what they seem. This share of them is anyone's guess.
const RISKY := 0.34
const SMALL_DOUBT := 4.0
const BIG_DOUBT := 12.0
## The best in a class are seldom quite as good as people think, and the worst seldom as bad.
const CAUTION := 0.2
## How much of what people believe of a prospect comes from how good he already is.
const SEEMS := 0.8
## People are slow to call anyone better than this, in points above an average regular.
const PRAISE := 7.0
const MODESTY := 0.75
const RANGE := 12
## The most the scouts can be off for good is twice this, and about its size is common.
const LASTING := 4.5
## From this much doubt a grade gets a question mark.
const UNSURE := 4.5
## One in how many prospects another team knows the truth about.
const RIVAL_FINDS := 80
## How much more often the best scouting department does than the worst.
const RIVAL_SCOUTS := 0.9
## What the scouts do without instructions: so many prospects a week, from the best this many of the class.
const ROUTINE := 10
const ROUTINE_PLACES := 130
## How much of a point spent without instructions leads to anything.
const ROUTINE_SHARE := 0.25
## What class_level() usually is.
const USUAL_CLASS := Vector2(9.8, -1.0)


# --- What everybody thinks ---

## Makes up how wrong everybody is about a young player whose potential is known. `level` is Draft.standard() for his group. It is
## as hard to tell for a goalie as for a skater. What sets goalies apart comes later, see Development.GOALIE_SURPRISES.
static func doubt(player: Player, level: float, rng: RandomNumberGenerator) -> void:
	var above := player.potential - level
	# Everybody sees it when someone is really special.
	var risk := RISKY * clampf(1.5 - above / 12.0, 0.25, 1.0)
	var spread := (BIG_DOUBT if rng.randf() < risk else SMALL_DOUBT * clampf(1.5 - above / 20.0, 0.5, 1.0))
	var believed := above + rng.randfn(0.0, spread) - CAUTION * (above + 8.0)
	believed *= MODESTY if believed > 0.0 else 1.0
	var limit := maxf(PRAISE, above * MODESTY)
	if believed > limit:
		believed = limit + (believed - limit) * 0.35
	player.scout_error = clampi(roundi(believed - above), 30 - player.potential, 97 - player.potential)
	player.scout_range = RANGE


## How good a prospect looks today, which says little about what will become of him.
static func seeming(player: Player, potential: float) -> float:
	return potential + player.scout_error * SEEMS


## What a computer team thinks of a prospect. Now and then it knows better than the rest.
static func opinion_of(team: Team, player: Player) -> int:
	# Some of them have better scouts than others.
	var finds := roundi(RIVAL_FINDS / (1.0 + RIVAL_SCOUTS * (absi(hash("scouts/" + team.id)) % 100) / 100.0))
	return player.potential if absi(hash("%s/%d" % [team.id, player.id])) % finds == 0 else player.scouted_potential()


# --- The user's scouts ---

## From 0 to 1.
static func share(player: Player) -> float:
	return clampf(player.scouted / float(FULL), 0.0, 1.0)


## How far off the user's scouts are. Early reports are shaky and can mislead, and some doubt stays for good. Good scouts are
## closer to the truth from their first report on, see AmateurScouts.certainty().
static func own_error(player: Player) -> float:
	var known := share(player)
	return player.scout_error * (1.0 - known) + _luck(player, "report") * 12.0 * sqrt(known) * (1.0 - known) * (1.0 - player.sure) + lasting_error(player)


## Nobody ever knows for certain what a young player will become, however long they have watched him. It matters less every year,
## until he is as good as he is going to be. A prospect nobody has looked at has all of the usual doubt instead, see doubt().
static func lasting_error(player: Player) -> float:
	if Generational.is_one(player):
		return 0.0
	var years := player.age - (Development.GOALIE_EXTRA_YEARS if player.is_goalie() else 0)
	var young := clampf((28 - years) / 8.0, 0.0, 1.0)
	var settled := maxf(share(player), 1.0 - player.scout_range / float(RANGE))
	return (_luck(player, "doubt") + _luck(player, "nerve")) * LASTING * young * clampf(settled, 0.0, 1.0) * (1.0 - player.sure)


static func is_unsure(player: Player) -> bool:
	return player.scout_range * (1.0 - 0.85 * share(player)) >= UNSURE


## The same for a player every time, from -1 to 1.
static func _luck(player: Player, what: String) -> float:
	return (absi(hash("%s/%d" % [what, player.id])) % 2001) / 1000.0 - 1.0


## How wrong a grade for what a prospect can do now still is, from -1 to 1. Nothing is left of it once he is fully scouted.
static func misread(player: Player, key: String) -> float:
	return _luck(player, "now/" + key) * (1.0 - share(player)) * (1.0 - player.sure)


## Whether a rating is in the report yet. They come in one at a time, in a different order for everyone.
static func knows(player: Player, key: String) -> bool:
	# A main rating comes with all its parts.
	key = Skills.main_of(key) if not player.is_goalie() else key
	var keys: Array = Player.GOALIE_RATINGS.duplicate() if player.is_goalie() else Skills.MAIN.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return hash("%d/%s" % [player.id, a]) < hash("%d/%s" % [player.id, b]))
	return keys.find(key) < floori(share(player) * keys.size() + 0.001)


## What there is to spend every week: the usual points, and more for good scouts.
static func points(league: League) -> int:
	var usual := int(league.rules["scouting_points"])
	return usual + AmateurScouts.extra_points(league) if usual > 0 else 0


static func board_size(league: League) -> int:
	return BOARD_SIZE + roundi(AmateurScouts.total(league, "board"))


static func planned(league: League) -> int:
	var total := 0
	for amount: int in league.scouting_board.values():
		total += amount
	return total


## Those who are fully scouted don't take up a place any more.
static func places_taken(league: League) -> int:
	return league.draft.prospects.filter(func(player: Player) -> bool: return league.scouting_board.has(player.id) and player.scouted < FULL).size()


## Puts a prospect on the board, changes what is spent on him each week, or takes him off with a negative amount.
## Returns what is wrong, or "".
static func plan(league: League, player: Player, amount: int) -> String:
	if amount < 0:
		league.scouting_board.erase(player.id)
		return ""
	if not league.scouting_board.has(player.id) and places_taken(league) >= board_size(league):
		return "The board is full. It has room for %d prospects." % board_size(league)
	var before := int(league.scouting_board.get(player.id, 0))
	amount = mini(amount, MOST_A_WEEK)
	if planned(league) - before + amount > points(league):
		return "You only have %d points a week." % points(league)
	league.scouting_board[player.id] = amount
	return ""


## Once a week the reports come in. Points nobody planned are spent by the scouts themselves, a little on many prospects.
static func daily(league: League) -> void:
	if league.day % WEEK != 0 or league.user_team == null or league.draft == null or league.draft.prospects.is_empty():
		return
	for scout in league.scouts:
		AmateurScouts.reward(league, scout, AmateurScouts.A_WEEK, true)
	var left := points(league)
	for player in league.draft.prospects:
		if league.scouting_board.has(player.id):
			var spent := mini(mini(int(league.scouting_board[player.id]), FULL - player.scouted), left)
			left -= spent
			_study(league, player, spent)
	var others: Array[Player] = []
	for player in league.draft.prospects:
		if not league.scouting_board.has(player.id) and (league.scouting_focus == "" or player.group() == league.scouting_focus):
			others.append(player)
	Draft.sort_by_scouts(league, others)
	others = others.slice(0, ROUTINE_PLACES)
	var place := {}
	for i in others.size():
		place[others[i]] = i
	others.sort_custom(func(a: Player, b: Player) -> bool: return a.scouted < b.scouted if a.scouted != b.scouted else place[a] < place[b])
	for player in others.slice(0, ROUTINE):
		var spent := mini(mini(points(league) / ROUTINE, left), FULL - player.scouted)
		left -= spent
		_study(league, player, ceili(spent * ROUTINE_SHARE))


static func _study(league: League, player: Player, amount: int) -> void:
	if amount <= 0:
		return
	# Who watches him decides how much comes of it.
	player.scouted = mini(player.scouted + maxi(roundi(amount * AmateurScouts.speed(league, player)), 1), FULL)
	player.sure = maxf(player.sure, AmateurScouts.certainty(league, player))
	var scout := AmateurScouts.best_for(league, player)
	if player.verdict == "" and share(player) >= 1.0 - (AmateurScouts.gives(scout, "verdict") if scout else 0.0):
		_call(league, player, scout)
	if player.scouted < FULL:
		return
	if scout:
		AmateurScouts.reward(league, scout, AmateurScouts.A_REPORT, true)
	# There is nothing left to find out, so the points are free for someone else.
	if league.scouting_board.has(player.id):
		league.scouting_board[player.id] = 0


## Whether he is a gem or a bust. The best scouts know before they have seen everything.
static func _call(league: League, player: Player, scout: Scout) -> void:
	if Generational.is_one(player):
		return
	var level := Draft.standard(league, player.group())
	if player.scout_error <= -SURPRISE and player.potential >= level - GOOD_ENOUGH:
		player.verdict = "gem"
	elif player.scout_error >= SURPRISE and player.scouted_potential() >= level - GOOD_ENOUGH:
		player.verdict = "bust"
	if player.verdict != "":
		league.add_news("Your scouts have made up their minds about %s (%s): he is a %s." % [player.full_name(), player.position, player.verdict], [league.user_team])
		if scout:
			AmateurScouts.reward(league, scout, AmateurScouts.A_CALL, false, "calls")


# --- The class as a whole ---

## How good people think the best few are, and those of the second and third round, in points above an average regular.
static func class_level(league: League) -> Vector2:
	var levels: Array[float] = []
	for player in league.draft.prospects:
		levels.append(player.scouted_potential() - Draft.standard(league, player.group()))
	levels.sort()
	levels.reverse()
	var teams := league.teams.size()
	return Vector2(_average(levels.slice(0, ceili(teams / 4.0))), _average(levels.slice(teams, teams * 3)))


## What people say about the class, or "" when it is like most others.
static func class_text(league: League) -> String:
	if league.draft.prospects.size() < league.teams.size() * 4:
		return ""
	var level := class_level(league) - USUAL_CLASS
	var top := "special at the top" if level.x > 1.2 else ("short of stars" if level.x < -1.2 else "")
	var depth := "deep" if level.y > 1.1 else ("thin after the first round" if level.y < -1.1 else "")
	if top == "" and depth == "":
		return ""
	var word := " and " if (level.x > 0.0) == (level.y > 0.0) else " but "
	return "People call this class %s." % (top + word + depth if top != "" and depth != "" else top + depth)


static func _average(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / maxf(values.size(), 1.0)
