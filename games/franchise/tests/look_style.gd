extends SceneTree
## Sheets of deliveries or swings: one man a row, moments across. -- what=pitch|swing out=... rows=word,word times=.. view=0
func _initialize() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var w := World.make(Sport.BASEBALL, false, "", 78)
	Look.make(Sport.BASEBALL, false, w.user)
	var pitch: bool = o["what"] == "pitch"
	var times: Array = Array((o["times"] as String).split(",")).map(func(t: String) -> float: return float(t))
	var men: Array = w.user.men.filter(func(m: Man) -> bool: return PitchStyle.pitches(m) == pitch)
	var rows := (o["rows"] as String).split(",")
	var size := int(o.get("size", "260"))
	var sheet := Image.create(size * times.size(), size * rows.size(), false, Image.FORMAT_RGB8)
	root.size = Vector2i(size, size)
	for r in rows.size():
		var man: Man = men[r % men.size()]
		var stage := StancePage.Stage.new(); root.add_child(stage); stage.size = Vector2(size, size)
		stage.set_up(man, w.user, false, pitch); stage.wears(rows[r]); stage._view = int(o.get("view", "0")); stage._look(); stage._camera.fov = float(o.get("fov", "24")); stage.set_process(false)
		for f in 3: await process_frame
		var t := float(times[0]) - 1.0 - 1.0 / 60.0 * 0.0; var k := 0; var fresh := true
		var aim := Vector3(0, 0.9, 16.0) if pitch else Vector3(-9.0 if stage._actor.bats_left else 9.0, 1.6, 0)
		while k < times.size():
			t += 1.0 / 60.0
			stage._actor.show_at(stage._track, t, 1.0 / 60.0, aim, fresh); fresh = false
			if t >= times[k] - 0.0001:
				await process_frame; await process_frame; await process_frame
				var img := stage._port.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(size, size)
				sheet.blit_rect(img, Rect2i(0, 0, size, size), Vector2i(k * size, r * size)); k += 1
		if pitch: print("ROW ", r, " ", PitchStyle.words(rows[r]), " lets go at ", stage._actor.lets_go("pitch").snappedf(0.01))
		stage.queue_free()
	sheet.save_jpg(o["out"], 0.9); print("SAVED"); quit()
