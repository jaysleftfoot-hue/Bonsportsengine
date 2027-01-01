class_name Development
extends RefCounted
## How players change between seasons: towards what they can become, faster when they work on it, play and have a good teacher.

const SPEED := 0.23
## The body is nearly done growing. What a player learns is mostly in his head and hands.
const PACE := {"offensive_iq": 1.25, "defensive_iq": 1.25, "speed": 0.45, "agility": 0.5, "speed_with_ball": 0.8, "driving_dunk": 0.7, "standing_dunk": 0.7, "vertical": 0.45, "strength": 1.2, "stamina": 0.8, "durability": 0.0, "discipline": 0.4, "three_point": 1.1, "free_throw": 0.9}


static func summer(league: League, team: Team, player: Player) -> void:
	var rng := league.rng
	var by := Personality.strength(league)
	var minutes := Player.average(player.stats, "sec") / 60.0 if not player.stats.is_empty() else 0.0
	var speed := SPEED * (1.0 + Personality.lean(player, "drive") * 0.35 * by)
	speed *= 0.84 + minf(minutes, 28.0) / 110.0
	speed *= 1.0 + (team.coach.teaching - 65) * 0.006
	if player.redshirting:
		speed *= 1.12
	speed *= Bench.learning(team, player)
	speed *= Player.GROWS[maxi(player.tier, 0)]
	var room := maxf(player.potential - player.exact_overall(), 0.0)
	var better := room * speed + rng.randfn(0.0, 1.3)
	better = clampf(better, -2.0, maxf(room, 0.5))
	var before := player.overall()
	for key in Player.RATINGS:
		var change := better * float(PACE.get(key, 1.0)) * Bench.practice(team, key) + rng.randfn(0.0, 1.4)
		if key == Player.DISCIPLINE:
			# That comes with the years.
			change += 1.0
		player.ratings[key] = clampi(roundi(player.rating(key) + change), 25, 99)
	player.forget()
	# Now and then somebody turns out better, or not as good, as anyone thought.
	if rng.randf() < 0.09:
		player.potential += roundi(rng.randfn(0.0, 5.0))
	player.potential = clampi(player.potential, player.overall(), 99)
	player.scout_error *= 0.6
	if player.overall() > before:
		player.weight += rng.randi_range(0, 4)
	grow(league, team, player)
	# A new year, a new haircut.
	if rng.randf() < 0.16:
		PlayerRandomizer.new_hair(player, rng, league.odds)
	# Skinny ones fill out.
	player.weight += roundi(maxf(BodySize.usual_weight(player.height) - player.weight, 0.0) * rng.randf_range(0.05, 0.30))
	player.weight = BodySize.weight_in_limits(player.weight, player.height)


## Some are still growing, the youngest most often, and a few shoot up. What comes with a longer body comes with it.
static func grow(league: League, team: Team, player: Player) -> void:
	var rng := league.rng
	var year := clampi(player.year, 0, 4)
	var inches := 0
	if rng.randf() < [0.34, 0.24, 0.12, 0.05, 0.0][year]:
		inches = 1
	if rng.randf() < [0.030, 0.016, 0.005, 0.0, 0.0][year]:
		inches = rng.randi_range(2, 5)
	inches = mini(inches, BodySize.MAX - player.height)
	if inches <= 0:
		return
	player.height += inches
	player.wingspan += inches + (1 if rng.randf() < 0.25 * inches else 0)
	player.weight += roundi(inches * rng.randf_range(4.0, 8.0))
	for key: String in BodySize.PER_INCH:
		player.ratings[key] = clampi(roundi(float(player.ratings[key]) + inches * BodySize.PER_INCH[key]), 25, 99)
	player.forget()
	player.potential = clampi(maxi(player.potential, player.overall()), 25, 99)
	if inches >= 3 or (team == league.user_team and inches >= 2):
		league.add_news("%s of %s grew %d inches over the summer. The %s is %s now, and none of his pants fit." % [player.full_name(), team.school, inches, Player.POSITION_NAMES[player.position].to_lower(), player.height_text()], [team])


## A coach changes a little with his results.
static func coach(league: League, team: Team) -> void:
	var one := team.coach
	one.age += 1
	one.wins += team.wins
	one.losses += team.losses
	for key: String in Coach.RATINGS:
		var up := (team.win_share() - 0.5) * 2.0 + league.rng.randfn(0.1, 1.2)
		one.set(key, clampi(int(one.get(key)) + roundi(up), 30, 97))
