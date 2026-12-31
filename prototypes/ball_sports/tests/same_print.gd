extends SceneTree
## The print of a play without a window, after as many steps as the watched one took: kind seed steps
func _init() -> void:
	var words := OS.get_cmdline_user_args()
	var number := int(words[1])
	var game: Object = AtBat.new(number) if words[0] == "baseball" else Snap.new(number, words[0])
	var recorder := BseRecorder.new(AtBatReader.new() if words[0] == "baseball" else SnapReader.new())
	recorder.note(game)
	for i in int(words[2]):
		game.step()
		recorder.note(game)
	print("HEADLESS %s %d: %s after %d steps, print %08x" % [words[0], number, game.result, recorder.prints.size() - 1, recorder.total()])
	quit()
