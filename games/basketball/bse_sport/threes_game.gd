class_name ThreesGame
extends LiveGame
## An exhibition on the full floor: three against three, playing by the same decisions, movement, ball and contact as any
## other game. A guard, a wing and a big man start for each side and stay on.

const PLAYS := 300.0


func begin(home: Team, away: Team, neutral: bool, game_seed: int, record := true) -> void:
	super(home, away, neutral, game_seed, record)
	_left = PLAYS


func _choose_fives(all_new: bool) -> void:
	if not fives[0].is_empty():
		return
	super(all_new)
	men.clear()
	leaving.clear()
	for side in 2:
		var five: Array = fives[side]
		var stays: Array = [five[0], five[2], five[4]]
		_sides[side].five.clear()
		for man: LiveMan in five:
			man.line.on = man in stays
			if man in stays:
				_sides[side].five.append(man.line)
				men.append(man)
		fives[side] = stays
	for i in 3:
		fives[0][i].mark = fives[1][i]
		fives[1][i].mark = fives[0][i]


## Too short a game to stop for.
func _stop_in_play() -> void:
	pass
