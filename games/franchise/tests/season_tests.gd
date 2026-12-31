extends SceneTree
## Plays whole years without a window, the games at the same time.
## Start: --script res://tests/season_tests.gd -- <edition or all> [years] [seed]

func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var editions: Array = ["baseball_pro", "baseball_college", "football_pro", "football_college", "basketball_pro"] if words[0] == "all" else [words[0]]
	World.names()
	Playbook.warm()
	var runs: Array[SeasonRun] = []
	var threads: Array[Thread] = []
	for edition: String in editions:
		var run := SeasonRun.new()
		runs.append(run)
		var thread := Thread.new()
		thread.start(run.run.bind(edition, int(words[1]) if words.size() > 1 else 1, int(words[2]) if words.size() > 2 else 9))
		threads.append(thread)
	var bad := 0
	for i in runs.size():
		threads[i].wait_to_finish()
		print("\n".join(runs[i].lines))
		bad += runs[i].bad
	quit(mini(bad, 1))
