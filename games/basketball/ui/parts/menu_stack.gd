class_name MenuStack
extends VBoxContainer
## The main menu: a stack of shiny bars with steel ends, one for every screen.

signal chosen(title: String)


func add_group(entries: Dictionary) -> void:
	if get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 5
		add_child(gap)
	for title: String in entries:
		add_bar(title, entries[title][1])


func add_bar(title: String, icon: String) -> Button:
	var bar := UiKit.button(self, title.to_upper(), func() -> void: chosen.emit(title))
	bar.theme_type_variation = "StackButton"
	bar.icon = Icons.of(icon, 18)
	bar.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size.y = 29
	return bar


func _init() -> void:
	add_theme_constant_override("separation", 3)
