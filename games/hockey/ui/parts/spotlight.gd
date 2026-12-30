class_name Spotlight
extends VBoxContainer
## The player under the pointer, beside a long table: his portrait, overall, ratings and contract.

## The user changed what his scouts spend on the prospect shown.
signal board_changed

const WIDE := 276.0

var league: League
var _player: Player
var _marks := {}


## Follows the table: it shows the player pointed at last, and `first()` before that.
static func make(parent: Node, new_league: League, table: StatTable) -> Spotlight:
	var spotlight := Spotlight.new()
	spotlight.league = new_league
	spotlight.custom_minimum_size.x = WIDE
	spotlight.add_theme_constant_override("separation", 0)
	parent.add_child(spotlight)
	table.pointed_at.connect(func(data: Variant) -> void:
		if data is Player and data != spotlight._player:
			spotlight.show_player(data))
	return spotlight


func show_player(player: Player) -> void:
	_player = player
	UiKit.clear(self)
	visible = player != null
	if player == null:
		return
	var team := league.team_of(player)
	var club := league.world.club_of(player) if league.world else null
	if club:
		club.count_games()
		league.world.fill_in(league, player)
	# Smaller in small windows, to leave room for the ratings.
	var tall := 172.0 if get_viewport_rect().size.y > 800.0 else 144.0
	var top := TeamHero.make(self, tall, 0, 0)
	top.crest_spots = [0.78]
	top.show_teams([team if team else club], team)
	var picture := PortraitView.make(top, player, team if team else club, tall)
	picture.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	picture.offset_left = -30
	picture.offset_right = 228
	top.move_child(picture, top.body.get_index())
	var dials := UiKit.column(UiKit.margin(top.body, 6, 0), 2)
	dials.alignment = BoxContainer.ALIGNMENT_CENTER
	RatingDial.overall(dials, player, tall * 0.45).size_flags_horizontal = Control.SIZE_SHRINK_END
	var potential := RatingDial.make(dials, player.potential_text(), player.potential_level(), "Potential", tall * 0.45)
	potential.tooltip_text = PotentialGrade.explain(player)
	potential.size_flags_horizontal = Control.SIZE_SHRINK_END
	var outside := UiKit.panel(self)
	(outside.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := UiKit.scroll(outside)
	box.add_theme_constant_override("separation", 1)
	var line := UiKit.row(box, 7)
	var letter := Captains.letter(player, team)
	if letter != "":
		var patch := UiKit.picture(line, Icons.patch(letter, team, 22), 22)
		patch.tooltip_text = Captains.TITLES[letter]
		patch.mouse_filter = Control.MOUSE_FILTER_PASS
	var title := UiKit.short_label(line, player.full_name().to_upper(), UiKit.HEADING)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", UiKit.head_font)
	UiKit.short_label(box, "%s%s, %d years old%s" % ["#%d  " % player.number if player.number > 0 and team else "", Positions.text(player), player.age, ", %s" % team.name if team else ""], UiKit.SMALL, UiKit.MUTED)
	if player.nationality != "" and league.world:
		UiKit.short_label(box, "From %s, %s" % [player.hometown, league.world.people.country_name(player.nationality)], UiKit.SMALL, UiKit.MUTED)
	UiKit.short_label(box, CharacterPanel.type_text(league, player), UiKit.SMALL, UiKit.TEAM_MARK)
	if club:
		UiKit.short_label(box, "%s, %s" % [club.full_name(), WorldLeague.stat_text(player) if int(player.club_stats.get("gp", 0)) > 0 else "no games yet"], UiKit.SMALL)
	if not player.is_healthy():
		UiKit.short_label(box, "Injured, back in %s" % UiKit.plural(player.injury_days, "day"), UiKit.SMALL, UiKit.BAD)
	if team and player.contract_years > 0:
		UiKit.short_label(box, Contracts.deal_text(player.salary, player.contract_years), UiKit.SMALL)
	var is_prospect := player in league.draft.prospects
	if is_prospect:
		ScoutReport.make(box, league, player, func() -> void: board_changed.emit())
	if not _marks.has(player.position):
		_marks[player.position] = Attributes.usual(league, player.position)
	Attributes.build(box, player, _marks[player.position], 23, is_prospect, league)
	if SenseRows.is_known(player) if is_prospect else ProScouting.known_share(league, player) >= 1.0:
		SenseRows.build_words(box, player)
	Meter.legend(box, "Usual for his position")


## Shows somebody if nobody is shown yet, or if the one shown is not in the table any more.
func show_one_of(players: Array) -> void:
	_marks.clear()
	show_player(_player if _player in players else (players[0] if not players.is_empty() else null))
