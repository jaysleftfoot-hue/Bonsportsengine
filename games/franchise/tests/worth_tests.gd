extends SceneTree
## What is a rating worth? Half the clubs get 8 more points of one rating, then a season is played.
## Start: --script res://tests/worth_tests.gd -- <baseball|football|basketball> [seasons] [part/parts] [points instead of 8]
## In parts it can run several times side by side: 1/4, 2/4 and so on.

var sport := ""
## A big change shows small effects sooner.
var points := 8


func _initialize() -> void:
	sport = OS.get_cmdline_user_args()[0]
	var seasons := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 3
	if OS.get_cmdline_user_args().size() > 3:
		points = int(OS.get_cmdline_user_args()[3])
	World.names()
	Playbook.warm()
	var w := World.make(sport, false, "", 5)
	var names := {}
	for man in w.everybody():
		for name: String in man.ratings:
			names[name] = true
	var list := names.keys()
	if OS.get_cmdline_user_args().size() > 2:
		var part := OS.get_cmdline_user_args()[2].split("/")
		list = range(int(part[0]) - 1, list.size(), int(part[1])).map(func(i: int) -> String: return list[i])
	var found: Array = []
	found.resize(list.size())
	var group := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var sum := 0.0
		for luck in seasons:
			sum += _season(list[i], luck + 1)
		found[i] = [sum / seasons, list[i]], list.size(), 5 if OS.get_cmdline_user_args().size() < 3 else 3)
	WorkerThreadPool.wait_for_group_task_completion(group)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("%s: wins added to a season share by %d points of" % [sport, points])
	for row: Array in found:
		print("  %+.3f  %s" % row)
	if sport != Sport.BASEBALL:
		print("BEST IS IQ: %s" % ("IQ" in (found[0][1] as String)))
	quit()


func _season(name: String, luck: int) -> float:
	var w := World.make(sport, false, "", luck)
	for i in w.clubs.size():
		if i % 2 == 0:
			for man: Man in w.clubs[i].men:
				if man.ratings.has(name):
					man.ratings[name] = float(man.ratings[name]) + points
	for club in w.clubs:
		w._rate(club)
	w._units.clear()
	while w.phase == "season" and w.cursor < w.games.size() - 1:
		Season.step(w)
	var up := 0.0
	var down := 0.0
	for i in w.clubs.size():
		if i % 2 == 0:
			up += w.clubs[i].share()
		else:
			down += w.clubs[i].share()
	var edge := (up - down) / (w.clubs.size() / 2.0)
	return edge if name == "nothing" else edge - _base(luck)


var _bases := {}
var _lock := Mutex.new()


## The same halves without any help.
func _base(luck: int) -> float:
	_lock.lock()
	if not _bases.has(luck):
		_bases[luck] = 0.0
		_bases[luck] = _season("nothing", luck)
	var found: float = _bases[luck]
	_lock.unlock()
	return found
