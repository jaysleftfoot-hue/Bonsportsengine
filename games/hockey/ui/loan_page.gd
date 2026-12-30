class_name LoanPage
extends HubTab
## Where the GM decides which club one of his players goes to: every league that would have him, the best for him first, why the
## others wouldn't, and the clubs of the league that is picked. open() says which player.

const ABOUT := "He stays your player, and his contract counts like any other reserve's. You can bring him back on any day, but he can go on loan only once a season. The loan ends with the season."

var player: Player

var _title: Label
var _now: Label
var _back: Button
var _open_leagues: StatTable
var _closed_leagues: StatTable
var _league_name: Label
var _league_about: Label
var _clubs: StatTable
var _note: Label
var _send: Button
var _options: Array[Dictionary] = []
var _shown: WorldLeague
var _club: WorldTeam


func _ready() -> void:
	var bar := UiKit.row(self, 14)
	bar.custom_minimum_size.y = 36
	_title = UiKit.page_title(bar, "Send to...")
	_back = UiKit.button(bar, "Bring him back", _on_back)
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_now = UiKit.paragraph(self, "", UiKit.BODY, UiKit.MUTED)
	var halves := UiKit.row(self, UiKit.SPACE)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiKit.column(halves)
	left.size_flags_stretch_ratio = 1.75
	_open_leagues = _table(left, [
		StatTable.col("Open to him", 190, {"left": true, "grow": 2.0, "fixed": true}), StatTable.col("Country", 66, {"left": true, "fixed": true}),
		StatTable.col("Level", 146, {"left": true, "fixed": true, "tip": "How good the league is next to the %s" % league.name}),
		StatTable.col("He would be", 124, {"left": true, "fixed": true, "tip": "Next to the usual player there"}),
		StatTable.col("Likely role", 128, {"left": true, "fixed": true, "tip": "At the club that suits him best"}),
		StatTable.col("Develops", 96, {"left": true, "fixed": true, "tip": "How fast he should get better there, compared with a usual season"})])
	_open_leagues.keeps_selection = true
	_open_leagues.fills = false
	_open_leagues.row_chosen.connect(_on_league)
	_closed_leagues = _table(left, [
		StatTable.col("Closed to him", 190, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Country", 74, {"left": true, "fixed": true}),
		StatTable.col("Why not", 430, {"left": true, "grow": 2.0, "fixed": true})])
	_closed_leagues.fills = false
	_closed_leagues.size_flags_stretch_ratio = 0.8
	var right := UiKit.panel(halves)
	(right.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_league_name = UiKit.short_label(right, "", UiKit.HEADING)
	_league_name.add_theme_font_override("font", UiKit.head_font)
	_league_about = UiKit.paragraph(right, "", UiKit.SMALL, UiKit.MUTED)
	_clubs = _table(right, [
		StatTable.col("Club", 150, {"left": true, "grow": 1.0, "fixed": true}), StatTable.col("Likely role", 128, {"left": true, "fixed": true}),
		StatTable.col("Develops", 96, {"left": true, "fixed": true})])
	_clubs.keeps_selection = true
	_clubs.fills = false
	_clubs.bare = true
	_clubs.row_chosen.connect(func(club: WorldTeam) -> void:
		_club = club
		_refresh_send())
	_note = UiKit.paragraph(right, "", UiKit.SMALL)
	_send = UiKit.main_button(right, "", _on_send)
	UiKit.paragraph(right, ABOUT, UiKit.TINY, UiKit.MUTED)


func open(about: Variant) -> void:
	if about is Player:
		player = about
	_shown = null
	_club = null
	_open_leagues.scroll_to_top()
	_closed_leagues.scroll_to_top()


func refresh() -> void:
	if player == null or league.world == null:
		_now.text = "This league has no other leagues around it."
		return
	league.world.sync(league)
	_title.text = (("%s, on loan" if Loans.is_away(player) else "Send %s to...") % player.full_name()).to_upper()
	_now.text = "%s, %d years old, %d overall, potential %s.  %s" % [Positions.words(player), player.age, player.overall(), player.potential_text(), _where_now()]
	_back.visible = Loans.is_away(player) and player in league.user_team.reserves
	_options = LoanOutlook.options(league, league.user_team, player)
	var open_rows: Array[StatTable.Row] = []
	var closed_rows: Array[StatTable.Row] = []
	for option in _options:
		var world_league: WorldLeague = option["league"]
		var name := {"text": world_league.name, "tip": world_league.about}
		if option["club"] == null:
			closed_rows.append(StatTable.row([name, _countries(world_league), {"text": option["problem"], "tip": option["problem"], "color": UiKit.MUTED}]))
			continue
		open_rows.append(StatTable.row([name, _countries(world_league), {"text": LeagueStanding.words(league, world_league)},
			{"text": LoanOutlook.comparison(player, world_league)}, {"text": LoanOutlook.role(player, option["club"])}, _speed(option["club"])], option))
	_open_leagues.set_rows(open_rows, "Nobody can take him right now. The list below says why.")
	_closed_leagues.set_rows(closed_rows, "Every league would have him.")
	var chosen: Dictionary = {}
	for option in _options:
		if option["club"] and (chosen.is_empty() or option["league"] == _shown):
			chosen = option
	if chosen.is_empty():
		_show_nothing()
	else:
		_open_leagues.choose(chosen)
		_on_league(chosen)


## Where he plays now and how that works out for him.
func _where_now() -> String:
	if not league.user_team.has_player(player):
		return "He isn't one of your players."
	var club := league.world.club_of(player)
	if club == null:
		return "He is on your active roster."
	var text := "He is%s with the %s, %s: %s." % [" on loan" if Loans.is_away(player) else "", club.full_name(), league.world.league_of(club).name, LoanOutlook.role(player, club).to_lower()]
	return text + (" He develops %s there." % LoanOutlook.learning_text(league, player, club).to_lower() if LoanOutlook.is_growing(player) else " He is done growing.")


func _countries(world_league: WorldLeague) -> Dictionary:
	return {"text": "/".join(world_league.countries), "tip": ", ".join(world_league.countries.map(league.world.people.country_name))}


func _speed(club: WorldTeam) -> Dictionary:
	var text := LoanOutlook.learning_text(league, player, club)
	return {"text": text, "color": UiKit.GOOD if "aster" in text else (UiKit.WARNING if "lower" in text else UiKit.TEXT)}


func _show_nothing() -> void:
	_club = null
	_league_name.text = "On loan already" if Loans.is_away(player) else "Nowhere to go"
	_league_about.text = Loans.player_problem(league, league.user_team, player)
	_clubs.set_rows([] as Array[StatTable.Row])
	_refresh_send()


func _on_league(option: Dictionary) -> void:
	var world_league: WorldLeague = option["league"]
	if _shown != world_league or _club == null or _club.league_id != world_league.id:
		_club = option["club"]
		_clubs.scroll_to_top()
	_shown = world_league
	_league_name.text = world_league.name
	_league_about.text = "%s, %s of the %d other leagues. The usual player is %d overall, %d to %d years old. %d games a season." % [
		LeagueStanding.words(league, world_league), Owner.ordinal(LeagueStanding.place(league, world_league)), league.world.leagues.size(), roundi(world_league.level),
		world_league.youngest, world_league.oldest, world_league.games]
	var clubs: Array[WorldTeam] = []
	for club in world_league.teams:
		if world_league.kind != "farm" or club.parent == "" or club.parent == league.user_team.id:
			clubs.append(club)
	var scores := {}
	for club in clubs:
		scores[club] = LoanOutlook.score(league, player, club) if Loans.problem(league, league.user_team, player, club) == "" else -INF
	clubs.sort_custom(func(a: WorldTeam, b: WorldTeam) -> bool: return scores[a] > scores[b] if scores[a] != scores[b] else a.id < b.id)
	var rows: Array[StatTable.Row] = []
	for club in clubs:
		var name := {"text": club.full_name(), "icon": UiKit.team_picture(club), "in_color": true}
		if is_inf(scores[club]):
			name["color"] = UiKit.MUTED
			rows.append(StatTable.row([name, {"text": "No room", "color": UiKit.MUTED, "tip": Loans.problem(league, league.user_team, player, club)}, null], club))
		else:
			rows.append(StatTable.row([name, {"text": LoanOutlook.role(player, club)}, _speed(club)], club))
	_clubs.set_rows(rows)
	_clubs.choose(_club)
	_refresh_send()


func _refresh_send() -> void:
	var reason := Loans.problem(league, league.user_team, player, _club) if _club else ""
	_send.visible = _club != null
	_send.disabled = reason != ""
	_note.text = reason
	_note.add_theme_color_override("font_color", UiKit.WARNING if reason != "" else UiKit.TEXT)
	if _club == null:
		return
	_send.text = "Send him to the %s" % _club.name
	if reason == "":
		_note.text = ("Best fit. " if _club == _options[0]["club"] and _options.size() > 1 and _options[1]["club"] else "") + _advice()


## What the GM should know about the club he picked, in a sentence or two.
func _advice() -> String:
	var role := LoanOutlook.role(player, _club)
	var parts: Array[String] = ["%s for the %s." % [role, _club.full_name()] if role != LoanOutlook.NO_ROLE else "The %s have too many better players. He would hardly play." % _club.full_name()]
	if not LoanOutlook.is_growing(player):
		parts.append("He is done growing, so this only decides where he plays.")
	elif role != LoanOutlook.NO_ROLE and _shown.level < player.overall() - 6.0:
		parts.append("The level is too low to test him.")
	elif role != LoanOutlook.NO_ROLE and _shown.level >= player.overall():
		parts.append("The level tests him, which is how young players get better.")
	if _shown.kind == "farm":
		parts.append("Your farm team, so he can be called up by itself when you are short.")
	return " ".join(parts)


func _on_send() -> void:
	var farm := league.world.farm_of(league.user_team)
	var problem := Loans.send(league, league.user_team, player, _club)
	if problem != "":
		_note.text = problem
		_note.add_theme_color_override("font_color", UiKit.WARNING)
		return
	changed.emit.call_deferred("%s was sent to the %s." % [player.full_name(), "farm team" if _club == farm else _club.full_name()])
	_leave()


func _on_back() -> void:
	var problem := Loans.bring_back(league, league.user_team, player)
	if problem == "":
		var club := league.world.club_of(player)
		changed.emit.call_deferred("%s is back%s." % [player.full_name(), " and plays for the " + club.full_name() if club else ""])
		_leave()


## Back to where the GM came from, once the button that was pressed is done.
func _leave() -> void:
	if office:
		office.go_back.call_deferred()
