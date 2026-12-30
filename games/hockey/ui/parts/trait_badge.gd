class_name TraitBadge
extends PanelContainer
## A trait a player has (SubSkills.TRAITS), such as net-front hands: a small plate with its name, and what it means under it.

## With `explain` off only the plate, for beside other words: the meaning is in its tooltip.
static func make(parent: Node, key: String, explain := true) -> TraitBadge:
	var about: Dictionary = SubSkills.TRAITS[key]
	var badge := TraitBadge.new()
	badge.add_theme_stylebox_override("panel", UiKit.slab(UiKit.PANEL.lerp(UiKit.GOOD, 0.25), 10, 3))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.tooltip_text = "%s: %s" % [about["title"], about["about"]]
	parent.add_child(badge)
	UiKit.label(badge, about["title"], UiKit.SMALL).add_theme_font_override("font", UiKit.bold_font)
	if explain:
		UiKit.paragraph(parent, about["about"], UiKit.TINY, UiKit.MUTED)
	return badge
