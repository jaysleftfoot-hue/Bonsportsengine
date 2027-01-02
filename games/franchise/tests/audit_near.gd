extends SceneTree
## What is drawn within 3 m of first base before anybody is there?
func _initialize() -> void:
	var w := World.make(Sport.BASEBALL, false)
	Look.make(Sport.BASEBALL, false, w.user)
	var watch := BallWatch.make(w, w.next_game(w.user)); watch.pace = 0; root.add_child(watch)
	while not watch.ready_to_show: await process_frame
	for i in 3: await process_frame
	var bag: Vector3 = PlayPlan.BASES[1]
	for one: Node in root.find_children("*", "VisualInstance3D", true, false):
		var v := one as VisualInstance3D
		var box := v.global_transform * v.get_aabb()
		if box.grow(3.0).has_point(bag) and box.size.length() < 30.0 and v.is_visible_in_tree(): print("NEAR ", v.get_path(), " ", box, " ", v.get_class())
	print("BAG ", bag)
	quit()
