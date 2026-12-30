class_name CharacterPanel
extends RefCounted
## What a player's page says about his character and way of playing, who looks after him, and what his character does to his
## contract. Only words: how sure they are depends on how well he is known.

const WELL_KNOWN := 0.95


## His type, with a question mark when that is only what people say.
static func type_text(league: League, player: Player) -> String:
	var about := CharacterReport.about(league, player)
	return str(about["type"]) + ("" if float(about["sure"]) >= WELL_KNOWN else "?")


## His type and what is known about it.
static func build(parent: Node, league: League, player: Player) -> void:
	var box := UiKit.panel(parent, "Character")
	box.add_theme_constant_override("separation", 4)
	var about := CharacterReport.about(league, player)
	var known := float(about["sure"]) >= WELL_KNOWN
	UiKit.headline(box, type_text(league, player), UiKit.TITLE)
	UiKit.paragraph(box, str(about["line"]), UiKit.SMALL)
	var words: Array = about["words"]
	if not words.is_empty():
		var text := " and ".join(words)
		UiKit.paragraph(box, (text[0].to_upper() + text.substr(1) if known else "Seems like someone who " + text) + ".", UiKit.SMALL)
	UiKit.paragraph(box, str(about["how"]), UiKit.TINY, UiKit.MUTED)


## His way of playing, his traits once they are `known`, and his form.
static func build_style(parent: Node, league: League, player: Player, known := true) -> void:
	var box := UiKit.panel(parent, Tendencies.style(player))
	UiKit.paragraph(box, Tendencies.style_text(player), UiKit.SMALL)
	if known:
		for key in SubSkills.traits(player):
			TraitBadge.make(box, key)
	if league.phase in [League.SEASON, League.PLAYOFFS] and player.form_text() != "":
		UiKit.paragraph(box, "He is %s right now." % player.form_text().to_lower(), UiKit.SMALL, UiKit.GOOD if player.form > 0.0 else UiKit.WARNING)


## Who looks after a young player of the user, or whom a veteran looks after.
static func build_mentoring(parent: Node, league: League, player: Player, on_done: Callable, on_problem: Callable) -> void:
	if league.user_team == null or not league.user_team.has_player(player) or Personality.strength(league) <= 0.0:
		return
	if Mentors.can_learn(player):
		_build_mentor(UiKit.panel(parent, "Mentor"), league, player, on_done, on_problem)
	elif Mentors.can_teach(player):
		_build_pupils(UiKit.panel(parent, "Mentor"), league, player)


## The user picks who looks after a young player. The coach's own choice is shown with the first item.
static func _build_mentor(box: VBoxContainer, league: League, player: Player, on_done: Callable, on_problem: Callable) -> void:
	var team := league.user_team
	var now: Player = Mentors.pairs(league, team).get(player)
	var items: Array[String] = ["Coach decides" + (": %s" % (now.full_name() if now else "nobody") if player.mentor == Mentors.AUTOMATIC else ""), "Nobody"]
	var mentors: Array[Player] = []
	for other in team.everyone():
		if Mentors.can_teach(other):
			mentors.append(other)
	mentors.sort_custom(func(a: Player, b: Player) -> bool: return a.last_name < b.last_name)
	for mentor in mentors:
		var full := Mentors.chosen_pupils(team, mentor, player) >= Mentors.PUPILS
		items.append("%s, %d: %s%s" % [mentor.full_name(), mentor.age, CharacterReport.example_text(league, mentor), ", no time left" if full else ""])
	var choice := UiKit.option(box, items, func(index: int) -> void:
		var problem := Mentors.choose(league, player, mentors[index - 2] if index >= 2 else null, Mentors.NOBODY if index == 1 else Mentors.AUTOMATIC)
		if problem == "":
			on_done.call("%s will look after %s." % [mentors[index - 2].full_name(), player.full_name()] if index >= 2
				else ("The coach picks a mentor for %s." if index == 0 else "%s has no mentor now.") % player.full_name())
		else:
			on_problem.call(problem))
	choice.clip_text = true
	choice.fit_to_longest_item = false
	choice.select(1 if player.mentor == Mentors.NOBODY else 0)
	for i in mentors.size():
		if mentors[i].id == player.mentor:
			choice.select(i + 2)
	if now:
		var apart := Mentors.closeness(team, now, player) < 1.0
		UiKit.paragraph(box, "%s is %s for the young.%s" % [now.full_name(), CharacterReport.example_text(league, now),
			" They see less of each other while one of them is in the reserves." if apart else ""], UiKit.SMALL, UiKit.MUTED)
	UiKit.paragraph(box, "A good mentor makes him improve faster and rubs off on him. A bad one does the opposite.", UiKit.TINY, UiKit.MUTED)


static func _build_pupils(box: VBoxContainer, league: League, player: Player) -> void:
	var names: Array[String] = []
	var pairs := Mentors.pairs(league, league.user_team)
	for pupil: Player in pairs:
		if pairs[pupil] == player:
			names.append(pupil.full_name())
	var example := CharacterReport.example_text(league, player)
	UiKit.paragraph(box, "%s for the young. %s" % [example[0].to_upper() + example.substr(1), "He looks after %s." % " and ".join(names) if not names.is_empty() else "Nobody is learning from him."], UiKit.SMALL)
	UiKit.paragraph(box, "Choose mentors on the pages of players up to %d. He has time for %d." % [Mentors.LEARNS_UNTIL, Mentors.PUPILS], UiKit.TINY, UiKit.MUTED)


## What his cheap contract means in a trade, or "" when it isn't one because of his character.
static func favour_text(league: League, player: Player) -> String:
	if player.favour * 20 < player.salary:
		return ""
	var text := "%s signed for %s a year less than usual because of who he is. " % [player.last_name, UiKit.money(player.favour)]
	if league.team_of(player) == league.user_team:
		return text + "Other teams won't pay extra for that in a trade."
	return text + "His team wants something for that in a trade, but you couldn't sell it on."


## Why he asks the user for more or less than others would. Nobody can ask for less than the minimum, so then there is nothing to say.
static func build_reasons(box: VBoxContainer, league: League, player: Player) -> void:
	var minimum := int(league.rules["minimum_salary"])
	if Contracts.market_value(league, player) <= minimum and Contracts.asking_price(league, player, league.user_team, Contracts.preferred_years(league, player)) <= minimum:
		return
	for reason in Negotiation.reasons(league, player, league.user_team):
		var size := roundi(float(reason["size"]) * 100.0)
		var row := UiKit.row(box, 8)
		UiKit.paragraph(row, str(reason["text"]) + ".", UiKit.SMALL, UiKit.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(row, "%+d%%" % size, UiKit.SMALL, UiKit.WARNING if size > 0 else UiKit.GOOD)
