class_name LabGame
extends LiveGame
## The rink with only the athletes of a trial on it. They are told where to go, and the game's own skating and body contact
## take them there. Nobody has a good or a bad night here, so that what differs is what the ratings make of it.

var trial: BseTrial
var _all := {}


func _init(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator, players: Array[Player]) -> void:
	super(home, away, rules, rng)
	var line: Array[Man] = []
	for player in players:
		var man := _man(player, "LW", 0)
		man.skate = player.rating("skating")
		man.quick = player.rating("acceleration")
		if man.edges >= 0.0:
			man.edges = player.rating("edge_work")
		man.checking = player.rating("checking")
		_all[player.id] = man
		line.append(man)
	sides[0].lines = [line]
	sides[0].pairs = [[]]
	sides[1].lines = [[]]
	sides[1].pairs = [[]]
	phase = Phase.PLAY
	puck.begin()
	puck.pos = Vector3(-27.5, 0.0127, -9.0)
	puck.vel = Vector3.ZERO
	period_length = 3600.0
	men.clear()


func take(the_trial: BseTrial) -> void:
	trial = the_trial
	trial.begin()
	men.clear()
	for i in trial.athletes.size():
		var man: Man = _all[trial.athletes[i].id]
		man.pos = trial.start(i)
		man.vel = Vector2.ZERO
		man.accel = Vector2.ZERO
		man.spin = 0.0
		man.shift = 0.0
		man.stagger = 0.0
		man.down = 0.0
		man.facing = Vector2(-signf(man.pos.x), 0)
		man.stick = _blade(man)
		man.reach = Vector2.ZERO
		man.reach_vel = Vector2.ZERO
		men.append(man)
	sides[0].on.assign(men)
	sides[1].on.clear()


func step() -> void:
	clock += STEP
	played += STEP
	trial.time += STEP
	for i in men.size():
		var man := men[i]
		var gap := trial.goal(i) - man.pos
		man.want = Vector2.ZERO
		if gap.length() > 0.15:
			man.want = gap.normalized() * minf(man.top(), sqrt(2.0 * 5.0 * gap.length()))
			if trial.kind != BseTrial.Kind.SPRINT and gap.length() > 0.5:
				man.want = gap.normalized() * man.top()
		if trial.kind == BseTrial.Kind.CIRCLE and trial.time >= BseTrial.READY:
			# He picks his own way round, as in a game.
			man.want = Skating.curve(man.vel, gap, man.top(), 1.0, man.grip()) if float(trial.notes[i]["done"]) < 0.0 else Vector2.ZERO
		man.look = man.want if man.want.length() > 0.5 else man.facing
	_move_men()
	_move_sticks()
	for i in men.size():
		trial.note(i, men[i].pos, men[i].vel)


## In a trial nobody makes room for anybody.
func _steer_clear() -> void:
	pass
