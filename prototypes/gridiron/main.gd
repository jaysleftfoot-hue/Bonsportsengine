extends Node3D
## Football of the shared engine in its stadium. After "--" the words PlayShow knows.


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	if not "empty" in words:
		add_child(Stadium.new())
	add_child(PlayShow.new(words))
