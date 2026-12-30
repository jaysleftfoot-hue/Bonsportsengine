class_name ScoutReport
extends VBoxContainer
## What the user's scouts know about a prospect, and what they spend on him every week.

const CHOICES: Array[String] = ["Off", "0", "25", "50", "100"]


static func make(parent: Node, league: League, player: Player, on_changed: Callable) -> ScoutReport:
	var report := ScoutReport.new()
	report.add_theme_constant_override("separation", 5)
	report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(report)
	if player.verdict != "":
		report._show_verdict(player)
	var share := Scouting.share(player)
	var row := UiKit.row(report, 10)
	UiKit.label(row, "Scouted", UiKit.SMALL, UiKit.MUTED)
	Meter.make(row, share, 1.0, UiKit.GOOD if share >= 1.0 else UiKit.ACCENT, 8.0)
	UiKit.headline(row, "%d%%" % roundi(share * 100.0), UiKit.TITLE)
	if league.phase in [League.PRESEASON, League.SEASON, League.PLAYOFFS] and share < 1.0:
		report._show_choices(league, player, on_changed)
	return report


## Everything in the report, one part after the other, with what is still missing. For the prospect's own page.
static func build_details(parent: Node, league: League, player: Player, on_changed: Callable) -> void:
	var share := Scouting.share(player)
	var box := UiKit.column(parent, 5)
	var there := AmateurScouts.watching(league, player)
	if not league.scouts.is_empty() and player.nationality != "":
		_part(box, "Watched by", "%s%s" % [there[0].name, ", who knows %s best" % AmateurScouts.GROUPS[there[0].knack] if there[0].knack == player.group() else ""] if not there.is_empty() else "Nobody. None of your scouts is in his region.")
	if share >= AmateurScouts.STYLE:
		var words := AmateurScouts.standing_out(player)
		var text := "%s." % player.style()
		if not (words[0] as Array).is_empty():
			text += " Likes: %s." % " and ".join(words[0])
		if not (words[1] as Array).is_empty():
			text += " Worries: %s." % " and ".join(words[1])
		_part(box, "First look", text)
	else:
		_missing(box, "First look", AmateurScouts.STYLE)
	if share >= AmateurScouts.SENSE:
		_part(box, "Ready", AmateurScouts.ready_text(league, player) + ".")
	else:
		_missing(box, "Ready", AmateurScouts.SENSE)
	if share >= AmateurScouts.CHARACTER:
		var about := CharacterReport.about(league, player)
		var other := AmateurScouts.reminds_of(league, player)
		_part(box, "Character", "%s. %s" % [about["type"], about["line"]])
		if other:
			_part(box, "Reminds them of", "%s, %s" % [other.full_name(), league.team_of(other).name])
	else:
		_missing(box, "Character and who he is like", AmateurScouts.CHARACTER)
	if share >= AmateurScouts.PROJECTION:
		_part(box, "Doubt left", "Hardly any" if player.sure >= 0.5 else ("A little" if player.sure >= 0.25 else "Some, as with every young player"))
	else:
		_missing(box, "Gem, bust or neither", AmateurScouts.PROJECTION)
	if player.id in league.workouts:
		UiKit.label(box, "He came for a private workout.", UiKit.SMALL, UiKit.GOOD)
	elif AmateurScouts.workout_problem(league, player) == "":
		UiKit.button(box, "Private workout (%d left)" % AmateurScouts.workouts_left(league), func() -> void:
			AmateurScouts.work_out(league, player)
			on_changed.call_deferred())


static func _part(parent: Node, title: String, text: String) -> void:
	var both := UiKit.column(parent, -2)
	UiKit.label(both, title, UiKit.TINY, UiKit.MUTED)
	UiKit.paragraph(both, text, UiKit.SMALL)


static func _missing(parent: Node, title: String, from: float) -> void:
	UiKit.short_label(parent, "%s: at %d%%" % [title, roundi(from * 100.0)], UiKit.SMALL, UiKit.MUTED)


func _show_verdict(player: Player) -> void:
	var is_gem := player.verdict == "gem"
	var words := UiKit.column(self, 0)
	if Generational.is_one(player):
		var great := Generational.is_great(player)
		UiKit.headline(words, "One of a kind" if great else "Generational", UiKit.HEADING, Color("b98cff") if great else Color("ffc83d"))
		UiKit.paragraph(words, "There has never been anyone like him, and there never will be again" if great else "The kind of player who comes along once in years", UiKit.SMALL, UiKit.MUTED)
		return
	UiKit.headline(words, "Gem" if is_gem else "Bust", UiKit.HEADING, UiKit.GOOD if is_gem else UiKit.BAD)
	UiKit.paragraph(words, "Far better than people think" if is_gem else "Not nearly as good as people think", UiKit.SMALL, UiKit.MUTED)


func _show_choices(league: League, player: Player, on_changed: Callable) -> void:
	UiKit.label(self, "Points a week", UiKit.SMALL, UiKit.MUTED)
	var now := Scouting.STEPS.find(int(league.scouting_board.get(player.id, -1))) + 1
	var problem := UiKit.paragraph(self, "", UiKit.SMALL, UiKit.WARNING)
	UiKit.segments(self, CHOICES, now, func(index: int) -> void:
		problem.text = Scouting.plan(league, player, Scouting.STEPS[index - 1] if index > 0 else -1)
		problem.visible = problem.text != ""
		if problem.text == "":
			on_changed.call_deferred())
	move_child(problem, -1)
	problem.visible = false
