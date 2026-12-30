class_name PortalTab
extends HubTab
## Who leaves and who can still be talked into staying, and how the transfer portal works.

var _body: HBoxContainer
var _table_view: StatTable
var _talk: VBoxContainer
var _side: VBoxContainer


func _ready() -> void:
	_head("Transfer portal")
	_body = UiKit.row(self, UiKit.SPACE)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_talk = UiKit.scroll(_body)
	_side = UiKit.scroll(_body)


func refresh() -> void:
	UiKit.clear(_talk)
	UiKit.clear(_side)
	var box := UiKit.panel(_talk, "Your players who want to leave")
	var unhappy := league.unhappy()
	if league.phase == League.LEAVING:
		UiKit.paragraph(box, "You have time for %s. Loyal players and those who will play more next season listen best." % UiKit.plural(league.talks_left, "talk") if not unhappy.is_empty() else "Everybody else is happy here.", UiKit.BODY, UiKit.MUTED)
		for player in unhappy:
			var row := UiKit.row(box, 10)
			FaceView.make(row, player, league.user_team, 72, 48)
			_player_link(row, player, UiKit.TITLE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiKit.label(row, "%s, %s" % [player.position, player.year_text()], UiKit.BODY, UiKit.MUTED)
			UiKit.headline(row, str(player.overall()), UiKit.HEADING, UiKit.rating_color(player.overall()))
			var talk := UiKit.main_button(row, "Talk to him", func() -> void: changed.emit(league.talk(player)))
			talk.disabled = league.talks_left <= 0
	elif league.phase == League.PORTAL:
		var gone := league.recruits.filter(func(one: Recruit) -> bool: return one.from == league.user_team.id)
		UiKit.paragraph(box, "The portal is open. %s left you." % (UiKit.plural(gone.size(), "player") if gone.size() > 0 else "Nobody"), UiKit.BODY, UiKit.MUTED)
		for one: Recruit in gone:
			var row := UiKit.row(box, 10)
			_player_link(row, one.player, UiKit.TITLE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiKit.headline(row, str(one.player.overall()), UiKit.HEADING, UiKit.rating_color(one.player.overall()))
			UiKit.label(row, "to " + league.team_by_id(one.committed).school if one.committed != "" else "still looking", UiKit.BODY, UiKit.MUTED)
		UiKit.main_button(box, "See who is in the portal", func() -> void: tab_wanted.emit("Recruiting"))
	else:
		UiKit.paragraph(box, "The portal opens when the season is over. Players who don't play, lose a lot or are far from home think about leaving first. Bench players with talent are the ones other schools want.", UiKit.BODY, UiKit.MUTED)
	if not league.farewell.is_empty() and league.phase in [League.LEAVING, League.PORTAL]:
		var done := UiKit.panel(_talk, "Thank you")
		for entry: Dictionary in league.farewell:
			UiKit.label(done, "%s %s." % [entry["name"], "finished his college career" if entry["why"] == "finished" else "turns pro early"], UiKit.BODY)
	var next := UiKit.panel(_side, "Next season")
	UiKit.paragraph(next, "%s open of %d." % [UiKit.plural(maxi(Recruiting.openings(league, league.user_team), 0), "scholarship"), int(league.rules.get("scholarships", 13))], UiKit.BODY)
	for player in league.user_team.roster:
		if player.years_left() > 0:
			_line(next, player, "%s now" % player.year_text())
	for one: Recruit in league.commits_of(league.user_team):
		_line(next, one.player, "coming" if one.from == "" else "transfer")


func _line(box: VBoxContainer, player: Player, note: String) -> void:
	var row := UiKit.row(box, 10)
	UiKit.label(row, player.position, UiKit.BODY, UiKit.MUTED).custom_minimum_size.x = 30
	_player_link(row, player).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.label(row, note, UiKit.SMALL, UiKit.GOOD if note in ["coming", "transfer"] else UiKit.MUTED)
	var hidden := ProspectGrade.hides(player)
	UiKit.headline(row, ProspectGrade.of(player) if hidden else str(player.overall()), UiKit.TITLE + 1, UiKit.rating_color(ProspectGrade.level(player) if hidden else player.overall())).custom_minimum_size.x = 30
