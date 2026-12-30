class_name WorthPips
extends Control
## How much another team thinks of one piece of a trade, as five short round bars. Red for a contract it doesn't want.
## On the hardest levels other GMs say less, so only every other step is shown.

const WORDS: Array[String] = ["nothing", "a spare part", "useful", "good", "very good", "a star"]
const PIP := Vector2(15, 10)
const GAP := 3.0

var step := 0


static func make(parent: Node, league: League, team: Team, asset: Variant, giving: bool) -> WorthPips:
	var pips := WorthPips.new()
	pips.step = Trades.piece_step(league, team, asset, giving)
	if not Difficulty.shows_reasons(league) and pips.step > 0:
		pips.step = [1, 1, 3, 3, 5][pips.step - 1]
	pips.custom_minimum_size = Vector2((PIP.x + GAP) * Trades.PIECE_STEPS.size() - GAP, PIP.y)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.tooltip_text = "The %s see %s as %s." % [team.name, "this pick" if asset is DraftPick else "him", WORDS[pips.step]] if pips.step >= 0 else "The %s don't want his contract." % team.name
	parent.add_child(pips)
	return pips


func _draw() -> void:
	for i in Trades.PIECE_STEPS.size():
		var tint := UiKit.PANEL.lerp(UiKit.TEXT, 0.1) if UiKit.is_light else UiKit.RAISED.lightened(0.08)
		if step < 0:
			tint = UiKit.BAD if i == 0 else tint
		elif i < step:
			tint = UiKit.TEAM_SECOND
		Meter.draw_bar(self, Rect2(Vector2(i * (PIP.x + GAP), 0), PIP), 1.0, tint)
