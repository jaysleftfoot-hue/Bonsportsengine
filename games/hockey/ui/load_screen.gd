class_name LoadScreen
extends Control
## Every saved league, the newest first, with its team, date and record. Backups from before an import are at the end.

signal closed
signal chosen(path: String)

const ROW := 74.0

var _list: VBoxContainer
var _message: Label


func _ready() -> void:
	var column := UiKit.page(self)
	var header := UiKit.row(column)
	UiKit.icon_button(header, "back", "Back (Esc)", func() -> void: closed.emit())
	UiKit.page_title(header, "Load a league")
	_list = UiKit.scroll(column)
	_list.add_theme_constant_override("separation", 8)
	(_list.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message = UiKit.paragraph(column, "", UiKit.BODY, UiKit.WARNING)
	_fill()


func _fill() -> void:
	UiKit.clear(_list)
	var files := Saves.files()
	var first: MenuPlate = null
	for backups in 2:
		var some := files.filter(func(path: String) -> bool: return Saves.is_backup(path) == (backups == 1))
		if some.is_empty():
			continue
		UiKit.panel_title(_list, "Your leagues" if backups == 0 else "Backups from before an import")
		for path: String in some:
			var plate := _add(path)
			if first == null and plate:
				first = plate
	if files.is_empty():
		UiKit.paragraph(_list, "Nothing is saved yet.", UiKit.TITLE, UiKit.MUTED)
	if first:
		first.grab_focus.call_deferred()


## Returns the plate to press, or null for a file that can't be read.
func _add(path: String) -> MenuPlate:
	var card := Saves.card(path)
	var row := UiKit.row(_list, 10)
	var plate: MenuPlate = null
	if card["readable"]:
		var team: Team = card["team"]
		plate = MenuPlate.make(row, team.full_name(), "save", func() -> void: chosen.emit(path), "%s   %s, %s   %s   %s" % [
			card["record"], MainMenu.date_text(card), HubScreen.PHASE_NAMES.get(card["phase"], ""), card["league"], Saves.saved_text(card)])
		plate.crest = UiKit.team_picture(team, 56)
		plate.custom_minimum_size.y = ROW
	else:
		var words := UiKit.panel(row)
		UiKit.headline(words, path.get_file(), UiKit.TITLE, UiKit.MUTED)
		UiKit.paragraph(words, "This file can't be read. It is damaged, from a newer version of the game, or no league at all.", UiKit.SMALL, UiKit.WARNING)
	var remove := UiKit.button(row, "Delete", _on_delete.bind(path, (card["team"] as Team).full_name() if card["readable"] else path.get_file()))
	remove.theme_type_variation = "DangerButton"
	remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	remove.accessibility_name = "Delete " + path.get_file()
	return plate


func _on_delete(path: String, title: String) -> void:
	UiKit.confirm(self, "Delete this save", "%s\n\nThe file goes to your computer's recycle bin." % title, "Delete", func() -> void:
		var error := Saves.remove(path)
		_message.text = "" if error == OK else "It could not be deleted: %s." % error_string(error)
		_fill())


func show_message(text: String) -> void:
	_message.text = text


## Before anything else sees the key, or the small text beside the pointer would swallow it. An open list or question is a
## window of its own and still gets it first.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
