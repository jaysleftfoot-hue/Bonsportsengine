class_name Injuries
extends RefCounted
## Knocks and worse. [what, least days, most days, how often]
const KINDS := [["ankle sprain", 4, 16, 32], ["knee bruise", 3, 9, 16], ["jammed finger", 2, 7, 14], ["back spasms", 3, 12, 10], ["concussion", 7, 16, 8], ["groin strain", 8, 24, 8], ["broken hand", 26, 45, 4], ["stress fracture", 35, 70, 3], ["torn ligament", 160, 300, 2], ["bad burrito", 1, 3, 3]]
const CHANCE := 0.0052


static func after_game(league: League, team: Team, player: Player, minutes: float) -> void:
	var chance := CHANCE * minutes / 25.0 * (2.2 - player.rating("durability") / 62.0) * float(league.rules.get("injuries", 1.0)) * clampf(1.0 - Bench.gives(team, "hurt"), 0.4, 1.4)
	if league.luck.randf() >= chance:
		return
	var total := 0
	for kind: Array in KINDS:
		total += kind[3]
	var at := league.luck.randi() % total
	for kind: Array in KINDS:
		at -= kind[3]
		if at < 0:
			player.injury = kind[0]
			player.injury_days = maxi(roundi(league.luck.randi_range(kind[1], kind[2]) * clampf(1.0 - Bench.gives(team, "heal"), 0.4, 1.4)), 1)
			break
	if team == league.user_team:
		league.add_news("%s is out %s: %s." % [player.full_name(), "%d days" % player.injury_days if player.injury_days > 1 else "a day", player.injury], [team])
