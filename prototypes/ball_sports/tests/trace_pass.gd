extends SceneTree
## Follows the receiver a pass goes to. seed as the first word.
func _init() -> void:
	var snap := Snap.new(int(OS.get_cmdline_user_args()[0]), "pass")
	while snap.over < 0.0 and snap.time < 8.0:
		snap.step()
		if snap.thrown and (snap.tick % 12 == 0 or snap.ball.at.distance_to(snap.target.middle) < 3.0):
			var m := snap.target
			print("%.2f left %.2f man %.1v v %.1f yaw off %.0f tilt %.0f %s want %.2v | ball %.2v aims %.2v | hands %.2f %.2f want to %.2f %.2f rel %.2v goal %.2v hands at %.2v %.2v" % [snap.time, snap.arrives - snap.time, m.middle, m.speed.length(), rad_to_deg(angle_difference(atan2(m.speed.x, m.speed.z), m._yaw)), rad_to_deg(m.tilt), "DOWN" if m.limp else "", m.want, snap.ball.at, snap.aims, snap.ball.at.distance_to(m.x[7]), snap.ball.at.distance_to(m.x[8]), snap.ball.at.distance_to(m.hand_to[0]), m.x[7].distance_to(m.hand_to[0]), m.facing.inverse() * (snap.ball.at - m.chest()), m.facing.inverse() * (m.hand_to[0] - m.chest()), m.facing.inverse() * (m.x[7] - m.chest()), m.facing.inverse() * (m.x[8] - m.chest())])
	quit()
