class_name FitPanel
extends RefCounted
## What screens say about how players suit the systems their team plays: a panel for the player's page, a line for
## every choice on the tactics page, and a word for a line or a unit. See SystemFit. Nothing is shown in a league
## that has the rule "system_fit" turned off.

const COLORS := {"Great": "good", "Good": "good", "Fair": "muted", "Poor": "warning", "Bad": "bad"}

## The last roster that was looked at, so a page with many choices only does it once.
static var _seen := {}


static func _color(word: String) -> Color:
	match COLORS.get(word, "muted"):
		"good": return UiKit.GOOD
		"warning": return UiKit.WARNING
		"bad": return UiKit.BAD
	return UiKit.MUTED


static func _level_color(level: int) -> Color:
	return UiKit.GOOD if level > 0 else (UiKit.MUTED if level == 0 else (UiKit.WARNING if level == -1 else UiKit.BAD))


static func _on(league: League) -> bool:
	SystemFit.use(league.rules, league.pack)
	return SystemFit.shown()


static func _system(key: String) -> String:
	var topic := key.get_slice("/", 0)
	return "%s: %s" % [TacticsTab.TITLES[topic], TacticsTab._word(topic, key.get_slice("/", 1))]


## { lineup, fit, plan } of the GM's team as it stands. The plan is the one for the next game, as on the tactics page.
static func _read(league: League) -> Dictionary:
	var team := league.user_team
	var key := [team, Engine.get_process_frames(), team.tactics.hash(), team.lines.hash()]
	if _seen.get("key") != key:
		var lineup := team.lineup()
		var fixture := league.next_fixture(team)
		var theirs: Team = null
		if fixture:
			theirs = fixture.away if fixture.home == team else fixture.home
		_seen = {"key": key, "lineup": lineup, "fit": SystemFit.roster_fit(team, lineup), "plan": Tactics.plan_for(team, theirs)}
	return _seen


## The player's page: his style, how he suits the systems the GM's team plays, and the systems he is best and worst
## in anywhere. A few short lines, with the rest in their tooltips. `on_tactics` opens the tactics page.
static func build(parent: Node, league: League, player: Player, on_tactics := Callable()) -> void:
	if not _on(league) or player.is_goalie():
		return
	var box := UiKit.panel(parent, "Style and systems")
	box.add_theme_constant_override("separation", 1)
	var heading := box.get_child(0)
	var about := UiKit.row(box, 8)
	UiKit.label(about, player.style(), UiKit.SMALL).add_theme_font_override("font", UiKit.bold_font)
	if ProScouting.knows(league, player, "puck_handling"):
		for key in SubSkills.traits(player):
			TraitBadge.make(about, key, false).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiKit.short_label(about, Tendencies.style_text(player), UiKit.SMALL, UiKit.MUTED)
	var club := league.user_team
	if club and club.everyone().any(func(other: Player) -> bool: return other.is_goalie()):
		var plan: Dictionary = _read(league)["plan"]
		var word := SystemFit.player_word(SystemFit.in_plan(player, plan))
		var mark := UiKit.label(heading, ("%s fit in your systems" if UiKit.look.id == MenuLook.DEFAULT else "%s fit") % word, UiKit.SMALL, _color(word))
		mark.add_theme_font_override("font", UiKit.bold_font)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.tooltip_text = "How his style suits the tactics you play now. A player who suits them does more than his ratings say, and one who doesn't does less, and drags his line down with him."
		mark.mouse_filter = Control.MOUSE_FILTER_PASS
		if on_tactics.is_valid():
			UiKit.more_button(heading, "Tactics", on_tactics)
		var lists := {true: [], false: []}
		var tips := {true: [], false: []}
		for entry in SystemFit.list(player, plan):
			if entry["level"] != 0:
				var is_good: bool = entry["level"] > 0
				lists[is_good].append(TacticsTab.TITLES[entry["topic"]])
				tips[is_good].append("%s: %s\n%s" % [_system("%s/%s" % [entry["topic"], entry["choice"]]), str(entry["word"]).to_lower(), entry["why"]])
		for is_good: bool in [true, false]:
			if (lists[is_good] as Array).is_empty():
				continue
			var text := "%s: %s" % ["Suits how you play" if is_good else "Doesn't suit how you play", ", ".join(lists[is_good]).to_lower()]
			UiKit.short_label(box, text, UiKit.TINY, UiKit.GOOD if is_good else (UiKit.BAD if word == "Bad" else UiKit.WARNING)).tooltip_text = "\n\n".join(tips[is_good])
		if (lists[true] as Array).is_empty() and (lists[false] as Array).is_empty():
			UiKit.short_label(box, "Nothing in your plan helps or hurts him.", UiKit.TINY, UiKit.MUTED)
	var found := SystemFit.extremes(player)
	for kind: Array in [["best", "At his best in", "The systems that suit his style, anywhere"], ["worst", "Wrong for him", "The systems that don't suit his style, anywhere"]]:
		var keys: Array = found[kind[0]]
		if keys.is_empty():
			continue
		# The clearest few, said in full ("forecheck 2-1-2, hard"). The tooltip has them all.
		var names := keys.slice(0, 2).map(func(key: String) -> String:
			var topic := key.get_slice("/", 0)
			return "%s %s" % [str(TacticsTab.TITLES[topic]).to_lower(), TacticsTab._word(topic, key.get_slice("/", 1)).to_lower()])
		var more := " and %d more" % (keys.size() - 2) if keys.size() > 2 else ""
		var line := UiKit.short_label(box, "%s: %s%s" % [kind[1], "; ".join(names), more], UiKit.TINY, UiKit.MUTED)
		line.tooltip_text = "%s:\n%s" % [kind[2], "\n".join(keys.map(func(key: String) -> String:
			return "%s (%s)" % [_system(key), str(SystemFit.WORDS[SystemFit.level(player, key.get_slice("/", 0), key.get_slice("/", 1))]).to_lower()]))]
	if found["best"].is_empty() and found["worst"].is_empty():
		UiKit.short_label(box, "He can play any system.", UiKit.TINY, UiKit.MUTED)


## The tactics page: under one choice, how the roster suits it, before it is picked. `inside` is the tile's column.
static func tile_note(inside: Node, league: League, topic: String, choice: String) -> void:
	if not _on(league) or not topic in SystemFit.TOPICS:
		return
	var team := league.user_team
	var seen := _read(league)
	var word := SystemFit.word_for(topic, float((seen["fit"] as Dictionary).get("%s/%s" % [topic, choice], 0.0)))
	var counts := SystemFit.count(team, seen["lineup"], topic, choice)
	var row := UiKit.row(UiKit.margin(inside, 10, 3), 6)
	(row.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text := "%s fit" % word
	if word in ["Poor", "Bad"]:
		text = "%s fit for your players" % word
	var mark := UiKit.label(row, text, UiKit.SMALL, _color(word))
	mark.add_theme_font_override("font", UiKit.bold_font)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var who := UiKit.short_label(row, "Suits %d, not %d" % [counts[0], counts[1]], UiKit.TINY, UiKit.MUTED)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.tooltip_text = ""
	var tile := inside.get_parent() as Control
	if tile:
		tile.tooltip_text = "%s\n\n%s" % [SystemFit.why(topic, choice), _names(team, seen["lineup"], topic, choice)]


## Who a system suits and who it doesn't, by name.
static func _names(team: Team, lineup: Dictionary, topic: String, choice: String) -> String:
	var players: Array = []
	if topic in SystemFit.EVEN:
		for unit: Array in lineup["forwards"] + lineup["defense"]:
			players.append_array(unit)
	else:
		for unit: Array in Lines.special_units(team, lineup)["power" if topic == "power_play" else "kill"]:
			players.append_array(unit)
	var lists := {2: [], 1: [], -1: [], -2: []}
	for player: Player in players:
		if player:
			var level := SystemFit.level(player, topic, choice)
			if level != 0:
				lists[level].append("%s (%s)" % [player.last_name, player.style()])
	var lines: Array[String] = []
	for level: int in lists:
		if not (lists[level] as Array).is_empty():
			lines.append("%s: %s" % [SystemFit.WORDS[level], ", ".join(lists[level])])
	return "\n".join(lines) if not lines.is_empty() else "It makes no difference to anyone in the lineup."


## The tactics page: how the whole plan suits the roster, with a warning when it doesn't.
static func plan_note(box: Node, league: League, plan: Dictionary) -> void:
	if not _on(league):
		return
	var team := league.user_team
	var seen := _read(league)
	var wrong: Array[String] = []
	for topic in SystemFit.TOPICS:
		if SystemFit.word_for(topic, float((seen["fit"] as Dictionary).get("%s/%s" % [topic, plan[topic]], 0.0))) in ["Poor", "Bad"]:
			wrong.append(TacticsTab.TITLES[topic])
	# A plan is no better than its parts: one or two that don't fit make it poor, and more make it bad.
	var word := SystemFit.group_word(maxf(SystemFit.plan_fit(team, plan), 0.0))
	if not wrong.is_empty():
		word = "Poor" if wrong.size() < 3 else "Bad"
	var row := UiKit.row(box, 8)
	UiKit.caption(row, "Fit with your players").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.label(row, word, UiKit.SMALL, _color(word)).add_theme_font_override("font", UiKit.bold_font)
	if not wrong.is_empty():
		UiKit.paragraph(box, "Your players don't suit: %s. A team in the wrong system plays well below its ratings." % ", ".join(wrong), UiKit.TINY, _color(word))
	else:
		UiKit.paragraph(box, "Players do more in a system that suits their style, and much less in one that doesn't.", UiKit.TINY, UiKit.MUTED)


## The lines page: a word in the heading of a line, a pair or a unit that suits the plan clearly better or worse than
## usual. `topics` are the parts of the plan it plays.
static func line_note(heading: Node, league: League, players: Array, topics: Array = SystemFit.EVEN) -> void:
	if not _on(league):
		return
	var plan: Dictionary = _read(league)["plan"]
	var word := SystemFit.group_word(SystemFit.unit_fit(players, topics, plan), true)
	if word == "Fair":
		return
	var mark := UiKit.label(heading, "Suits the plan" if word in ["Good", "Great"] else "Wrong for the plan", UiKit.SMALL, _color(word))
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lines: Array[String] = ["How these players suit your tactics: %s." % word.to_lower()]
	for player: Player in players:
		if player == null or player.is_goalie():
			continue
		var good: Array[String] = []
		var bad: Array[String] = []
		for topic: String in topics:
			var level := SystemFit.level(player, topic, plan[topic])
			if level != 0:
				(good if level > 0 else bad).append(TacticsTab.TITLES[topic].to_lower())
		lines.append("%s (%s): %s" % [player.last_name, player.style(), "; ".join(([] if good.is_empty() else ["suits " + ", ".join(good)]) + ([] if bad.is_empty() else ["out of place in " + ", ".join(bad)])) if not (good.is_empty() and bad.is_empty()) else "fine anywhere"])
	mark.tooltip_text = "\n".join(lines)
	mark.mouse_filter = Control.MOUSE_FILTER_PASS
