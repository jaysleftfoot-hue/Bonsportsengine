extends SceneTree
## Pictures of sandbox mode: the switch for a new league, and every page of the editor.
## Start: --resolution 1600x900 --script res://tests/sandbox_shots.gd -- <folder>

var folder := ""
var main: Control


func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _wait(20)
	main.show_start()
	await _wait(40)
	for row: OptionRow in main._screen.find_children("*", "Control", true, false).filter(func(one: Node) -> bool: return one is OptionRow and one.title == BseSandbox.NAME):
		row.step(1)
	await _keep("start", 120)
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 4)
	league.sandbox = true
	Owner.hire(league, league.teams[2])
	SandboxMoves.move(league, league.teams[5].roster[2], SandboxMoves.FREE)
	main._league = league
	var skater: Player = league.user_team.depth("C")[0]
	var goalie: Player = league.user_team.depth("G")[0]
	var names := ["player", "looks", "ratings", "hidden", "contract", "season"]
	for tab in 6:
		await _shot(league, "player_" + names[tab], "players", league.user_team.id, skater, tab)
	await _shot(league, "goalie_hidden", "players", league.user_team.id, goalie, 3)
	await _shot(league, "goalie_ratings", "players", league.user_team.id, goalie, 2)
	await _shot(league, "team", "teams", "", league.user_team, 0)
	await _shot(league, "team_other", "teams", "", league.teams[5], 0)
	for tab in 3:
		await _shot(league, ["coach", "coach_skills", "coach_hidden"][tab], "staff", league.user_team.id, league.user_team.coach, tab)
	await _shot(league, "scout", "staff", league.user_team.id, league.scouts[0], 0)
	await _shot(league, "league", "league", "", league, 0)
	await _shot(league, "move", "move", "", null, 0)
	quit()


func _shot(league: League, name: String, kind: String, team: String, thing: Variant, tab: int) -> void:
	SandboxTab.show_first(league, kind, team, thing, tab)
	HubScreen.next_tab = "Sandbox"
	main.show_hub()
	await _keep(name, 70)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _keep(name: String, frames: int) -> void:
	await _wait(frames)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])
