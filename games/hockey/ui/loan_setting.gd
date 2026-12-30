class_name LoanSetting
extends RefCounted
## The choice of who sends players on loan. It is on the start screen for a new league, and in the settings for the one being played.

const TITLE := "Loans to other leagues"
const CHOICES: Array[String] = ["Only my team", "Every team"]
const ABOUT := "Who sends prospects to clubs in other leagues. Players who are already away finish their season there."


## `on_changed` gets whether every team does it, once the league has been changed.
static func add(parent: Node, league: League, on_changed := Callable()) -> void:
	UiKit.segments(parent, CHOICES, int(LoanMarket.is_on(league)), func(index: int) -> void:
		LoanMarket.set_on(league, index == 1)
		if on_changed.is_valid():
			on_changed.call(index == 1)).tooltip_text = ABOUT
