class_name PaperOptions
extends RefCounted
## The newspaper's part of the settings screen.


## Fills a settings panel.
static func build(box: VBoxContainer, _again: Callable) -> void:
	OptionRow.toggle(box, "Paper after games", PaperSettings.opens_after_games(), PaperSettings.set_opens_after_games,
			"Opens the paper when you play or watch your team's game. You can always find it on the Newspaper page.")
