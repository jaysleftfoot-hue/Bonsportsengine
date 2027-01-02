extends SceneTree
## Nobody who falls or lies on the ground has a limb where no body can have it: check_limbs.gd <kind> <from> <to>.
## Every man, every tick, with half a degree or so of slack for the arithmetic. The limits are BseAthlete's own (FALLEN_...), measured here
## on the angles themselves and not through its code.
const SLACK := 3.0
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var looks := 0
	var wrong := {}
	var worst := {}
	for n in range(int(a[1]), int(a[2]) + 1):
		var s := Snap.new(n, a[0])
		s.checks = false
		while s.time < 14.0 and (s.over < 0.0 or s.time < s.over + 1.0):
			s.step()
			for m: Man in s.crowd.men:
				# In his first tenth of a second a stride that was wider may still come in.
				if m.limp and m.rises < 0 and s.crowd.now - m.down_at < Man.FALLEN_EASES + 0.02:
					continue
				looks += 1
				# Of those on their feet or getting up only what nobody can do in any pose.
				for what: Array in _looks(m) if m.limp and m.rises < 0 else _always(m):
					if what[1] > what[2] + SLACK:
						wrong[what[0]] = wrong.get(what[0], 0) + 1
						if what[1] - what[2] > worst.get(what[0], [0.0])[0]:
							worst[what[0]] = [what[1] - what[2], "%s %d %s %.2f" % [a[0], n, m.place, s.time]]
	for key: String in wrong:
		print("FAIL %s: %.2f%% of looks, worst %.0f degrees past it, %s" % [key, 100.0 * wrong[key] / looks, worst[key][0], worst[key][1]])
	print("LIMBS %s %s to %s: %d looks, %s" % [a[0], a[1], a[2], looks, "ALL GOOD" if wrong.is_empty() else "FAIL"])
	quit(int(not wrong.is_empty()))


static func _always(m: Man) -> Array:
	var f := m.facing
	var all := []
	for i in 2:
		var thigh := (m.x[11 + i] - m.x[9 + i]).normalized()
		all.append(["thigh up beside or behind him, standing" if not m.limp else "thigh up beside or behind him, rising", rad_to_deg(asin(clampf(thigh.dot((f.y - f.z * Man.KNEE_FOLDS) / sqrt(1.0 + Man.KNEE_FOLDS * Man.KNEE_FOLDS)) - m.trails_by(i), -1, 1))), 0.0])
		if m.limp:
			all.append(["thigh out, rising", rad_to_deg(asin(clampf(thigh.dot(f.x * (1 - 2 * i)), -1, 1))), 45.0])
		var by_head := Geometry3D.get_closest_point_to_segment(m.x[2], m.x[5 + i], m.x[7 + i]).distance_to(m.x[2])
		all.append(["forearm in his own helmet, cm, standing", 100.0 * (m.thick[3] + m.thick[6 + i] - by_head), 0.0])
	return all


## Name, angle and the most it may be, in degrees.
static func _looks(m: Man) -> Array:
	var f := m.facing
	var all := [["neck bent", rad_to_deg((m.x[2] - m.x[1]).angle_to(f * (Man.STAND[2] - Man.STAND[1]))), 30.0]]
	all.append(["legs split", rad_to_deg((m.x[11] - m.x[9]).angle_to(m.x[12] - m.x[10])), 100.0])
	for i in 2:
		var out := f.x * (1 - 2 * i)
		var upper := (m.x[5 + i] - m.x[3 + i]).normalized()
		var fore := (m.x[7 + i] - m.x[5 + i]).normalized()
		var thigh := (m.x[11 + i] - m.x[9 + i]).normalized()
		var shin := (m.x[13 + i] - m.x[11 + i]).normalized()
		all.append(["elbow stretched stiff", 35.0 - rad_to_deg(upper.angle_to(fore)), 0.0])
		all.append(["elbow folded shut", rad_to_deg(upper.angle_to(fore)), 145.0])
		all.append(["upper arm behind him", rad_to_deg(asin(clampf(-upper.dot(f.z), -1, 1))), 45.0])
		all.append(["upper arm across him", rad_to_deg(asin(clampf(-upper.dot(out), -1, 1))), 40.0])
		# Centimetres again: a hand on his own back, and a forearm in his own helmet.
		var hand := m.x[7 + i] - m.x[1]
		if hand.dot(f.z) < -0.06 * m.size and hand.dot(f.y) > -0.5 * m.size:
			all.append(["hand on his own back, cm", 20.0 - 100.0 * hand.dot(out) / m.size, 0.0])
		if hand.dot(f.y) > -0.25 * m.size:
			all.append(["hand behind his shoulders, cm", -100.0 * hand.dot(f.z) / m.size, 14.0])
		var by_head := Geometry3D.get_closest_point_to_segment(m.x[2], m.x[5 + i], m.x[7 + i]).distance_to(m.x[2])
		all.append(["forearm in his own helmet, cm", 100.0 * (m.thick[3] + m.thick[6 + i] - by_head), 0.0])
		all.append(["thigh behind him", rad_to_deg(asin(clampf(-thigh.dot(f.z), -1, 1))), 30.0])
		all.append(["thigh out", rad_to_deg(asin(clampf(thigh.dot(out), -1, 1))), 45.0])
		all.append(["thigh across", rad_to_deg(asin(clampf(-thigh.dot(out), -1, 1))), 25.0])
		all.append(["thigh up beside or behind him", rad_to_deg(asin(clampf(thigh.dot((f.y - f.z) * 0.7071), -1, 1))), 0.0])
		all.append(["thigh up in front", rad_to_deg(asin(clampf(thigh.dot(f.y), -1, 1))), 35.0])
		# Here it is centimetres, not degrees: how deep the middle of a shin is in his own trunk.
		var near := Geometry3D.get_closest_points_between_segments(m.x[11 + i], m.x[13 + i], m.x[0], m.x[1])
		all.append(["shin inside his own trunk, cm", 100.0 * ((Man.THICK[0] + Man.THICK[10]) * m.size - near[0].distance_to(near[1])), 1.0])
		all.append(["knee folded shut", rad_to_deg(thigh.angle_to(shin)), 145.0])
		var fore_way := thigh.cross(f.x)
		if fore_way.length() > 0.3:
			all.append(["knee bent forwards", rad_to_deg(asin(clampf(shin.dot(fore_way.normalized()), -1, 1))), 3.0])
	return all
