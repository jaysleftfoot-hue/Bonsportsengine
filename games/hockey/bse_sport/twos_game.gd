class_name TwosGame
extends LiveGame
## An exhibition on the full rink: two skaters and a goalie for each side, playing by the same decisions, skating, puck
## and contact as any other game. There are no penalties, since nobody could be spared, and whoever starts stays on.

const PERIOD := 300.0


class Rules:
	extends LiveRules

	func on_ice(side: int, now: Array[LiveGame.Man]) -> Array[LiveGame.Man]:
		if not now.is_empty():
			var same: Array[LiveGame.Man] = []
			for man in now:
				if not man.leaving:
					same.append(man)
			return same
		var squad := game.sides[side]
		var all: Array[LiveGame.Man] = [squad.lines[0][1], squad.pairs[0][0], squad.goalie]
		all[0].role = "C"
		all[1].role = "LD"
		return all

	func next_shift(_side: int) -> bool:
		return true

	func changes() -> bool:
		return true

	func has_fouls() -> bool:
		return false

	func pulls_goalie(_side: int) -> bool:
		return false


func _init(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> void:
	law = Rules.new()
	super(home, away, rules, rng)
	period_length = PERIOD
