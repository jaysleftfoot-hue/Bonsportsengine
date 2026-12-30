extends SceneTree
class P extends LiveGame:
	var t := {}
	func add(k: String, from: int) -> void:
		t[k] = int(t.get(k, 0)) + Time.get_ticks_usec() - from
	func step() -> void:
		if phase == Phase.OVER or phase == Phase.BREAK:
			super()
			return
		time += STEP
		var a := Time.get_ticks_usec()
		mind.think()
		add("think", a); a = Time.get_ticks_usec()
		for man in men: _act(man)
		add("act", a); a = Time.get_ticks_usec()
		for man in men:
			man.move(STEP, holder == man and dribbling)
			_keep_in(man)
		add("move", a); a = Time.get_ticks_usec()
		_bodies_meet()
		add("bodies", a); a = Time.get_ticks_usec()
		_move_ball()
		add("ball", a); a = Time.get_ticks_usec()
		_rules()
		_run_clock()
		add("rules", a)
		t["n"] = int(t.get("n", 0)) + 1
func _init() -> void:
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var g := P.new()
	g.quick = true
	g.begin(league.teams[10], league.teams[40], false, 5)
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 8000 and g.phase != LiveGame.Phase.OVER: g.step()
	for k: String in g.t: print(k, " ", g.t[k] / float(g.t["n"]), " us a step")
	print("game seconds a second: ", g.time / 8.0)
	quit()
