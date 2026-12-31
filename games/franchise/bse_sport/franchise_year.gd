class_name FranchiseYear
extends RefCounted
## Moves a franchise on by one step, all year round: a day or a week in the season, one stage in the summer. Where the user has
## to do something, it does what his staff would. For checks: always the same, so that two runs can be compared.


static func step(w: World) -> bool:
	if w.phase in ["season", "playoffs"]:
		Season.step(w)
		return true
	if w.phase == "draft" and not Season.draft_over(w) and Season.on_clock(w) == w.user:
		Season.take(w, Season.advice(w))
		return true
	if w.phase == "contracts":
		for man: Man in w.user.men.filter(func(one: Man) -> bool: return one.years <= 0 and one.overall > 74):
			Season.resign(w, man, 2)
	elif w.phase == "camp":
		Season.tidy(w, w.user)
	var wrong := Season.next(w)
	if wrong != "":
		push_error("The summer is stuck in %s: %s" % [w.phase, wrong])
	return wrong == ""
