class_name CharacterReport
extends RefCounted
## What the user gets to know about a player's character: a type and a few words, never numbers. His own players he knows,
## the rest is hearsay and can be wrong. The same player looks the same however often his page is opened.

## Games together before a player holds no more secrets.
const KNOWN_AFTER := 20
## How far off each trait can be, as a spread in points.
const OWN := 13.0
const REPUTATION := 9.0
const FAR_AWAY := 16.0
## For every point the scouts are unsure about a prospect's potential.
const PROSPECT := 2.6


## { type, line, how, sure, traits, words }: his type, a line about him, how we know, how sure we are from 0 to 1, his traits as
## they look from here, and up to two of them in words.
static func about(league: League, player: Player) -> Dictionary:
	var texts := Personality.texts(league)
	var known := _known(league, player)
	var seen := seen_traits(player, known["spread"])
	var type := Personality.type_of(league, seen)
	var lines: Array = texts["plain_lines"] if type == texts["plain_type"] else texts["types"][type]["lines"]
	var pick := PlayerRandomizer.seed_from("%d/%s/line" % [player.id, player.full_name()])
	var words: Array[String] = []
	var order := Personality.TRAITS.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool: return absi(seen[a] - 50) > absi(seen[b] - 50))
	for key: String in order.slice(0, 2):
		if absi(seen[key] - 50) >= 12:
			words.append(str(texts["traits"][key][1 if seen[key] > 50 else 0]))
	return {
		"type": type, "line": str(lines[pick % lines.size()]), "how": str(texts["how"][known["how"]]),
		"sure": clampf(1.0 - known["spread"] / FAR_AWAY, 0.0, 1.0), "traits": seen, "words": words,
	}


## How well the user's staff know him: { how, spread }.
static func _known(league: League, player: Player) -> Dictionary:
	var team := league.user_team
	if team and team.has_player(player):
		return {"how": "well", "spread": 0.0} if games_together(league, player, team) >= KNOWN_AFTER else {"how": "new", "spread": OWN}
	if player in league.draft.prospects:
		var spread := player.scout_range * PROSPECT
		if Scouting.share(player) >= AmateurScouts.CHARACTER:
			# By now the scouts have talked to his coaches, his teachers and his mother.
			return {"how": "prospect_sure", "spread": spread * 0.25}
		return {"how": "prospect_unsure" if player.scout_range >= 5 else ("prospect" if player.scout_range >= 3 else "prospect_sure"), "spread": spread}
	if player in league.free_agents or league.team_of(player) != null:
		return {"how": "reputation", "spread": REPUTATION * (0.5 if league.team_of(player) and league.user_team and ProScouting.seen(league, league.team_of(player)) >= ProScouting.PLAYERS else 1.0)}
	return {"how": "far", "spread": FAR_AWAY}


## Games he played for the club or its farm team. Players from before anyone kept count are known as well.
static func games_together(league: League, player: Player, team: Team) -> int:
	if player.since.is_empty() and Negotiation.seasons_with(league, player, team) > 0:
		return KNOWN_AFTER
	var games := player.stat("gp") + int(player.club_stats.get("gp", 0))
	for season in player.career:
		if season["team"] == team.id:
			games += int(season["stats"].get("gp", 0))
	var farm: WorldTeam = league.world.farm_of(team) if league.world else null
	for row: Array in player.path:
		if farm and row[World.PATH_CLUB] == farm.id:
			games += int(row[World.PATH_STATS])
	# A youngster in his junior league is watched too, just not every day.
	return maxi(games, Negotiation.seasons_with(league, player, team) * KNOWN_AFTER)


## His traits as they look to somebody who is this far off. The mistakes stay the same and shrink as people learn more.
static func seen_traits(player: Player, spread: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from("%d/%s/hearsay" % [player.id, player.full_name()])
	var seen := {}
	for key in Personality.TRAITS:
		seen[key] = clampi(roundi(float(player.personality.get(key, 50)) + rng.randfn(0.0, 1.0) * spread), 0, 100)
	return seen


## What seems to matter most to him in a new contract, in a word or two.
static func looks_for(league: League, player: Player) -> String:
	var seen: Dictionary = seen_traits(player, _known(league, player)["spread"])
	var texts: Dictionary = Personality.texts(league)["looks_for"]
	var most := "nothing"
	for key: String in ["money", "ambition", "loyalty"]:
		if seen[key] >= (60 if most == "nothing" else seen[most] + 1):
			most = key
	return str(texts[most])


## What kind of example a veteran seems to be for the young, in words.
static func example_text(league: League, player: Player) -> String:
	var words: Array = Personality.texts(league)["examples"]["veteran"]
	var seen := Mentors.example_of(seen_traits(player, _known(league, player)["spread"]))
	for i in words.size() - 1:
		if seen < [-0.2, 0.0, 0.15, 0.3][i]:
			return str(words[i])
	return str(words[-1])
