class_name UniformsTab
extends HubTab
## Every school's uniforms on its own players in 3D, the company that makes them, and the shoes that come with the deal.

const KITS := {"home": "Home", "away": "Away", "alternate": "Alternate"}
const MOVES := {"Pose": "", "Stand": "stand", "Triple threat": "hold", "Dribble": "dribble", "Shoot": "shoot", "Dunk": "dunk", "Defend": "defend"}

var _team: Team
var _player: Player
var _which := "home"
var _move := ""
var _bar: HBoxContainer
var _view: PlayerView
var _under: HBoxContainer
var _side: VBoxContainer


func _ready() -> void:
	_bar = _head("Uniforms")
	var parts := UiKit.row(self, UiKit.SPACE)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiKit.panel(parts)
	var frame := left.get_parent() as Control
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = 1.5
	_view = PlayerView.make(left, 300)
	_under = UiKit.row(left, 10)
	_side = UiKit.scroll(parts)


## A team, or a player to look at.
func open(about: Variant) -> void:
	if about is Team:
		_team = about
		_player = null
	elif about is Player:
		_player = about
		_team = _uniform_of(about)


func refresh() -> void:
	if _team == null:
		_team = league.user_team
	if _player == null or (league.team_of(_player) != _team and league.team_of(_player) != null):
		_player = _team.rotation()[0] if not _team.rotation().is_empty() else _team.roster[0]
	while _bar.get_child_count() > 1:
		_bar.get_child(1).free()
	UiKit.spacer(_bar)
	_conference_choice(_bar, _team.conference, func(id: String) -> void:
		_team = league.teams_in(id)[0]
		_player = null
		refresh())
	_team_choice(_bar, _team.conference, _team, func(team: Team) -> void:
		_team = team
		_player = null
		refresh())
	UiKit.clear(_under)
	UiKit.segments(_under, KITS.values(), KITS.keys().find(_which), func(index: int) -> void:
		_which = KITS.keys()[index]
		_show())
	var men := UiKit.option(_under, [], func(index: int) -> void:
		_player = _team.roster[index]
		refresh())
	men.custom_minimum_size.x = 210
	men.clip_text = true
	for player in _team.roster:
		men.add_item("%d  %s, %s" % [player.number, player.full_name(), player.position])
	men.select(_team.roster.find(_player))
	var moves := UiKit.option(_under, MOVES.keys(), func(index: int) -> void:
		_move = MOVES.values()[index]
		_show())
	moves.select(MOVES.values().find(_move))
	if _team == league.user_team:
		UiKit.main_button(_under, "New haircut", _cut_hair).tooltip_text = "Sends him to the barber for another style. Now: %s." % _hair_text()
	_build_side()
	_show()


func _show() -> void:
	_view.show_player(_player, _team, _which, _move)


func _build_side() -> void:
	UiKit.clear(_side)
	var brand := Brands.of(_team)
	var deal := UiKit.panel(_side, "Uniform sponsor")
	var row := UiKit.row(deal, 16)
	UiKit.picture(row, Brands.picture(brand, UiKit.TEXT), 84)
	var words := UiKit.column(row, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.headline(words, brand["name"], UiKit.HEADING + 6)
	UiKit.paragraph(words, "\"%s\"" % brand["slogan"], UiKit.BODY, UiKit.MUTED)
	UiKit.paragraph(deal, "%s wears %s from head to toe. Nobody on the team may play in another company's shoes." % [_team.school, brand["name"]], UiKit.BODY)
	var shoes := UiKit.panel(_side, "Shoes in the deal")
	var worn: Dictionary = Brands.shoe(_player, _team)
	for shoe: Dictionary in brand["shoes"]:
		var line := UiKit.row(shoes, 8)
		var wearers := 0
		for player in _team.roster:
			wearers += int(Brands.shoe(player, _team)["name"] == shoe["name"])
		UiKit.as_name(UiKit.short_label(line, shoe["name"], UiKit.TITLE, UiKit.ACCENT if shoe["name"] == worn["name"] else UiKit.TEXT))
		UiKit.spacer(line)
		UiKit.label(line, "%s cut, worn by %d" % [str(shoe["cut"]).capitalize(), wearers], UiKit.BODY, UiKit.MUTED)
	var gear := UiKit.panel(_side, "What %s wears" % _player.last_name)
	var any := false
	for key: String in PlayerRandomizer.EXTRAS + ["eyewear"] as Array[String]:
		if _player.gear[key] != "none":
			any = true
			var line := UiKit.row(gear, 8)
			UiKit.label(line, key.capitalize(), UiKit.BODY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiKit.label(line, str(_player.gear[key]).capitalize(), UiKit.BODY, UiKit.MUTED)
	if not any:
		UiKit.paragraph(gear, "Only the uniform.", UiKit.BODY, UiKit.MUTED)
	UiKit.label(gear, "%s shorts, %s socks" % [str(_player.gear["shorts"]).capitalize(), _player.gear["socks"]], UiKit.BODY, UiKit.MUTED)
	if _team == league.user_team:
		UiKit.label(gear, "Hair: %s" % _hair_text(), UiKit.BODY, UiKit.MUTED)
		var buttons := UiKit.row(gear, 8)
		UiKit.main_button(buttons, "New accessories", _randomize.bind("gear", false)).tooltip_text = "Rolls shorts, socks, sleeves, bands and shoes again for him"
		UiKit.button(buttons, "New look", _randomize.bind("looks", false)).tooltip_text = "Rolls his face and hair again"
		UiKit.button(buttons, "Whole team", _randomize.bind("gear", true)).tooltip_text = "New accessories for everybody on the team"


func _hair_text() -> String:
	var parts: Array[String] = [str(_player.looks["hair_style"]).capitalize()]
	for key: String in ["fade", "hair_design"]:
		if _player.looks[key] != "none":
			parts.append(str(_player.looks[key]))
	if _player.looks["lineup"] == "sharp":
		parts.append("sharp line-up")
	if _player.looks["hair_tips"] != "none":
		parts.append("team color tips" if _player.looks["hair_tips"] == "team" else "%s tips" % _player.looks["hair_tips"])
	return ", ".join(parts)


func _cut_hair() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	PlayerRandomizer.new_hair(_player, rng, league.odds)
	changed.emit("%s has a new haircut." % _player.full_name())


func _randomize(section: String, all: bool) -> void:
	var who: Array[Player] = _team.roster.duplicate() if all else [_player] as Array[Player]
	PlayerRandomizer.randomize_players(who, [section] as Array[String], league.odds)
	changed.emit("Everybody has new accessories." if all else ("%s has new accessories." if section == "gear" else "%s has a new look.") % _player.full_name())
