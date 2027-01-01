class_name SettingsScreen
extends Control
## The look of the menus, the difficulty and the rules of the league being played.

signal closed
## The text size or the theme file changed, so the screen has to be made again.
signal look_changed
signal mods_pressed

## How far the two sliders for transfers go: in steps of 10%, and in players. One step more is no limit.
const EASIEST := 30
const MOST := 12

## The league being played, or null on the start screen.
var league: League


func _ready() -> void:
	var column := UiKit.framed(self, "Settings", func() -> void: closed.emit())
	var body := UiKit.column(column, 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var halves := UiKit.row(UiKit.scroll(body), 14)
	var left := UiKit.column(halves, 14)
	var right := UiKit.column(halves, 14)
	var look := OptionRow.list(left, "Look")
	OptionRow.choice(look, "Text size", UiKit.TEXT_SIZES.keys(), UiKit.TEXT_SIZES.keys().find(UiKit.text_size), func(index: int) -> void:
		UiKit.text_size = UiKit.TEXT_SIZES.keys()[index]
		UiKit.save_options()
		look_changed.emit.call_deferred(), "Makes a difference in windows bigger than 1280 x 720.")
	OptionRow.toggle(look, "Reduce motion", not UiKit.motion, func(on: bool) -> void:
		UiKit.motion = not on
		UiKit.save_options(), "Pages, bars and pictures appear at once instead of sliding and fading.")
	OptionRow.action(look, "Open theme folder", func() -> void: OS.shell_open(Palette.prepare_folder()), "Your own colors and fonts for the menus. Change theme.json in a text editor. Delete it to get the usual colors back.")
	OptionRow.action(look, "Read the theme again", func() -> void: look_changed.emit.call_deferred(), "Shows what you changed without leaving the game.")
	for problem in UiKit.palette.problems:
		UiKit.paragraph(look, problem, UiKit.SMALL, UiKit.WARNING)
	if league:
		OptionRow.choice(OptionRow.list(right, "Difficulty"), "Level", Difficulty.TITLES, Difficulty.level(league), func(index: int) -> void: league.rules["difficulty"] = index,
				func() -> String: return Difficulty.explain(Difficulty.level(league)))
		var job := OptionRow.list(right, "This league")
		OptionRow.toggle(job, "You can be fired", bool(league.rules.get("director_can_fire", true)), func(on: bool) -> void: league.rules["director_can_fire"] = on, "The athletic director lets you go when you keep missing the goals.")
		OptionRow.toggle(job, "Staff does the recruiting", league.staff_recruits, func(on: bool) -> void: league.staff_recruits = on, "Your coaches pick the targets and spend the points every week. You can still look, and take over again at any time.")
		OptionRow.choice(job, "Injuries", ["Off", "Fewer", "Normal", "More"], [0.0, 0.5, 1.0, 1.6].find(float(league.rules.get("injuries", 1.0))), func(index: int) -> void: league.rules["injuries"] = [0.0, 0.5, 1.0, 1.6][index], "How often players of all teams get hurt.")
		OptionRow.slide(job, "Transfers", range(EASIEST + 1).map(func(at: int) -> String: return "Nobody" if at == 0 else ("Normal" if at == 10 else "%d%%" % (at * 10))), roundi(float(league.rules.get("transfers", 1.0)) * 10.0), func(at: int) -> void: league.rules["transfers"] = at / 10.0, "How easily players of all schools leave for another one. The list is made when the season ends.")
		var limit := int(league.rules.get("transfer_most", 0))
		OptionRow.slide(job, "Most transfers a school", range(1, MOST + 2).map(func(at: int) -> String: return str(at) if at <= MOST else "No limit"), (limit if limit > 0 else MOST + 1) - 1, func(at: int) -> void: league.rules["transfer_most"] = at + 1 if at < MOST else 0, "The most players who can leave one school for another in a summer.")
	OptionRow.action(OptionRow.list(right, "Mods"), "Mods and rosters", func() -> void: mods_pressed.emit(), "Leagues, players and logos of your own.")
	OptionRow.explainer(body)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
