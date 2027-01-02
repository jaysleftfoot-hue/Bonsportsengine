extends SceneTree
## Sacks: the quarterback never gets rid of the ball here, so that every play ends in one. How fast the rusher comes in, how long the
## quarterback stays up once two hands have him, and how he goes down. Arguments: first and last play.
const STEP := 1.0 / 60
## A real sack: he is on the ground about half a second after the arms close round him, and never stands there like a post.
const DOWN_MEDIAN := 0.75
const DOWN_LATEST := 1.8

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var from := int(args[0]) if args.size() > 0 else 1
	var to := int(args[1]) if args.size() > 1 else 40
	var takes: Array[float] = []
	var hits: Array[float] = []
	var driven: Array[float] = []
	var late := 0
	var alone := 0
	var never := 0
	for number in range(from, to + 1):
		var s := Snap.new(number, "pass")
		var qb := s.man_at("QB")
		var first := -1.0
		var came := 0.0
		var who: Man
		var last := {}
		var at := Vector3.ZERO
		while s.over < 0.0 and s.time < 12.0 and not qb.limp:
			if first < 0.0:
				s._wind = -1.0
				s.target = null
			for man in s.crowd.men:
				last[man.id] = man.speed
			s.step()
			if first < 0.0:
				for man in s.crowd.men:
					if man.team == 1 and s.crowd.hands_on(man, qb) > 0:
						first = s.time
						who = man
						var way := (qb.middle - man.middle) * Vector3(1, 0, 1)
						came = ((last[man.id] as Vector3) - qb.speed).dot(way.normalized())
						at = qb.middle
		if first < 0.0:
			never += 1
			continue
		if not qb.limp:
			late += 1
			print("play %d: %s has him at %.2f s and he is still up, %s" % [number, who.place, first, "whistle" if s.over >= 0.0 else "no whistle"])
			continue
		var took := s.time - first
		var hands := 0
		for man in s.crowd.men:
			hands += int(man.team == 1 and s.crowd.hands_on(man, qb) > 0)
		alone += int(hands <= 1)
		takes.append(took)
		hits.append(came)
		driven.append(Vector2(qb.middle.x - at.x, qb.middle.z - at.z).length())
		print("play %d: %s at %.1f m/s, down after %.2f s, %.1f m from there, goes down at %.1f m/s, %d men on him, he is %s" % [number, who.place, came, took, driven[-1], (qb.speed * Vector3(1, 0, 1)).length(), hands, "on the turf with him" if who.limp else "up, the tackler too"])
	takes.sort()
	hits.sort()
	driven.sort()
	if takes.is_empty():
		print("FAIL no sack at all")
		quit(1)
		return
	var median := takes[takes.size() / 2]
	var bad := median > DOWN_MEDIAN or late > 0 or takes[-1] > DOWN_LATEST
	print("%d sacks: median %.2f s, slowest %.2f s, over 1 s %d; hit at %.1f m/s, fastest %.1f; %.1f m driven; %d by one man; %d never down, %d never reached" % [takes.size(), median, takes[-1], takes.filter(func(t: float) -> bool: return t > 1.0).size(), hits[hits.size() / 2], hits[-1], driven[driven.size() / 2], alone, late, never])
	print("FAIL" if bad else "ALL GOOD")
	quit(int(bad))
