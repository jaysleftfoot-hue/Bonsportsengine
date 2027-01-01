class_name GridOfficial
extends GridironOfficial
## An official of a watched game: nothing on his wrists or elbows, as players have it.


func _extras(club: Team, sleeved: int) -> void:
	super(club, sleeved)
	for name: String in _parts:
		if name.begins_with("wristband") or name.begins_with("elbow_pad"):
			_show(name, false)


## Hair would come through the cap. What shows below it is painted on his skin.
func _under_helmet() -> void:
	looks._hair_mesh.visible = false


## Only the referee, who is the first of them, has a white cap.
func _helmet_of(_club: Team) -> void:
	var own := PlayerLooks.size_of(player)
	var tint := Color("f2f2ee") if player.id % 100 == 0 else Color("17181b")
	var hat := Gear.make("cap", tint, tint)
	hat.position = HAT
	hat.scale = Vector3(own.x, 1.0, own.z)
	_on("head").add_child(hat)
