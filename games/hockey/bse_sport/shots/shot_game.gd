class_name ShotGame
extends LiveGame
## One man taking the same shot again and again, by himself with a goalie in front of him, so that a shot can be looked at and
## measured. His skating, his stick, the puck and the shot are those of any other game: he is only told where to skate and
## when to shoot, and which kind.

## Where each kind starts, which way he goes, how fast, and how far from the net he is told to shoot.
const KINDS := {
	"wrist": {"from": Vector2(8.0, 1.5), "way": Vector2(1, -0.05), "pace": 6.5, "at": 9.5},
	"snap": {"from": Vector2(8.0, 1.5), "way": Vector2(1, -0.05), "pace": 6.5, "at": 9.5},
	"slap": {"from": Vector2(3.0, 2.0), "way": Vector2(1, -0.05), "pace": 5.0, "at": 16.5},
	"backhand": {"from": Vector2(18.5, -7.0), "way": Vector2(0.25, 1), "pace": 5.0, "at": 7.0},
	"once": {"from": Vector2(12.5, -4.0), "way": Vector2(1, 0.25), "pace": 0.0, "at": 0.0},
	"turning": {"from": Vector2(11.0, 8.0), "way": Vector2(0.7, -1), "pace": 6.0, "at": 13.0},
}
const LASTS := 6.0
const AFTER := 1.8

## In a game he may push it far ahead of him when nobody is near. Here he keeps it on his stick.
class Close:
	extends LiveRules

	func keeps_it_close(_man: LiveGame.Man) -> bool:
		return true

	func has_fouls() -> bool:
		return false


var kind := "wrist"
var man: Man
var feeder: Man
var asked := false
var shot_at := -1.0


func _init(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> void:
	law = Close.new()
	super(home, away, rules, rng)
	man = sides[0].lines[0][1]
	feeder = sides[0].lines[0][0]
	period_length = 36000.0


## He starts over, with this kind of shot.
func begin(a_kind: String) -> void:
	kind = a_kind
	var plan: Dictionary = KINDS[kind]
	var way := (plan["way"] as Vector2).normalized()
	asked = false
	shot_at = -1.0
	clock += 1.0
	phase = Phase.PLAY
	owner = null
	_shot = {}
	_passer = null
	_target = null
	men.clear()
	_place(man, plan["from"], way, float(plan["pace"]))
	men.append(man)
	sides[0].on.assign([man])
	if kind == "once":
		var there := man.pos + Vector2(3.5, 9.0)
		_place(feeder, there, (man.pos - there).normalized(), 0.0)
		men.append(feeder)
		sides[0].on.append(feeder)
	var goalie := sides[1].goalie
	_place(goalie, Vector2(GOAL_LINE - 1.2, 0), Vector2(-1, 0), 0.0)
	sides[1].on.assign([goalie])
	men.append(goalie)
	var has := feeder if kind == "once" else man
	puck.launch(Vector3(has.stick.x, 0, has.stick.y), Vector3(has.vel.x, 0, has.vel.y))
	_take(has)


func _place(who: Man, spot: Vector2, way: Vector2, pace: float) -> void:
	who.pos = spot
	who.vel = way * pace
	who.facing = way
	who.look = way
	who.want = who.vel
	who.accel = Vector2.ZERO
	who.spin = 0.0
	who.shift = 0.0
	who.stagger = 0.0
	who.down = 0.0
	who.doing = ""
	who.leaving = false
	who.busy_until = 0.0
	who.follow_until = 0.0
	who.sweep_until = 0.0
	who.knock = Vector2.ZERO
	who.reach = Vector2.ZERO
	who.reach_vel = Vector2.ZERO
	who.stick = _blade(who)
	who.stick_vel = who.vel
	who.one_hand = false


func is_done() -> bool:
	return shot_at >= 0.0 and clock > shot_at + AFTER


func _asks(for_kind: String) -> void:
	asked = true
	_set_to(man, "shoot", null, 0.0)
	man.once = kind == "once"
	if for_kind == "backhand":
		man.back_move = true
		man.kind = "backhand"
		man.lead = 0.28 + (0.0 if man.backhand and man.on_blade else 0.12)
		man.on_blade = man.backhand and man.on_blade
		man.swing_at = clock
	else:
		man.back_move = false
		man.kind = for_kind
		man.lead = clampf(float(ShotChoice.TAKES[for_kind]) - (man.player.rating("quick_release") - 70.0) * ShotChoice.RELEASE, 0.18, 0.5)
	man.do_at = man.swing_at + man.lead


func _step() -> void:
	clock += STEP
	played += STEP
	var had := owner
	var goalie := sides[1].goalie
	var net := net_of(1)
	var plan: Dictionary = KINDS[kind]
	man.want = man.vel
	man.look = man.vel if man.vel.length() > 1.0 else net - man.pos
	if owner == man:
		if not asked and (kind == "once" or man.pos.distance_to(net) < float(plan["at"])):
			_asks({"once": "slap", "turning": "wrist"}.get(kind, kind))
		if man.doing != "":
			_carry(man)
			if kind == "once" and not man.swings:
				man.want = Vector2.ZERO
			man.look = net - man.pos if not man.back_move else man.vel
		elif kind == "turning":
			man.want = man.vel.rotated(0.9 * STEP * 6.0).limit_length(float(plan["pace"]))
			man.look = man.want
		else:
			man.want = (plan["way"] as Vector2).normalized() * float(plan["pace"])
	elif owner == feeder:
		feeder.look = man.pos - feeder.pos
		if feeder.doing == "" and clock > feeder.got_at + 1.0 and shot_at < 0.0:
			_set_to(feeder, "pass", man, 0.3)
			feeder.back_move = false
		if feeder.doing != "":
			_carry(feeder)
			feeder.want = Vector2.ZERO
	elif owner == null and _passer == feeder:
		_chase(man)
	if kind == "once" and owner != man:
		man.look = (puck_at() - man.pos).normalized() + (net - man.pos).normalized()
	_mind_net(goalie)
	_move_men()
	_move_sticks()
	sticks.step(self)
	_move_puck()
	for each in men:
		OneHand.update(each, clock)
	if had == man and owner != man and asked and shot_at < 0.0:
		shot_at = clock
