class_name LabGame
extends LiveGame
## The rink with only the athletes of a trial on it. They are told where to go, and the game's own skating and body contact
## take them there. Everybody has the same night here, so that what differs is what the ratings make of it.

var trial: BseTrial
## For a trial of many tries.
var tasks: LabTasks
var _all := {}
var _usual: LiveRules
var _close := ShotGame.Close.new()


func _init(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator, players: Array[Player]) -> void:
	super(home, away, rules, rng)
	_close.setup(self, rules)
	# Nobody is hurt in a trial.
	coach._injuries = 0.0
	var line: Array[Man] = []
	var visitors: Array[Man] = []
	for player in players:
		var man := _athlete(player)
		_all[player.id] = man
		if man.side == 0:
			line.append(man)
		else:
			visitors.append(man)
	sides[0].lines = [line]
	sides[0].pairs = [[]]
	sides[1].lines = [visitors]
	sides[1].pairs = [[]]
	phase = Phase.PLAY
	puck.begin()
	puck.pos = Vector3(-27.5, 0.0127, -9.0)
	puck.vel = Vector3.ZERO
	period_length = 3600.0
	men.clear()


func _athlete(player: Player) -> Man:
	# The same night for everybody, whatever dice the lab was opened with.
	_rng.seed = 1
	var man := _man(player, "LW", 1 if player.has_meta("visitor") else 0)
	man.skate = player.rating("skating")
	man.quick = player.rating("acceleration")
	if man.edges >= 0.0:
		man.edges = player.rating("edge_work")
	man.checking = player.rating("checking")
	return man


func take(the_trial: BseTrial) -> void:
	trial = the_trial
	trial.begin()
	_rng.seed = 1
	men.clear()
	tasks = null
	owner = null
	if _usual == null:
		_usual = law
	law = _usual
	if trial is BseSeries:
		# He keeps the puck on his stick until he is told to shoot or pass.
		law = _close
		tasks = LabTasks.new(self, trial)
		return
	for i in trial.athletes.size():
		var man: Man = _all[trial.athletes[i].id]
		settle(man, trial.start(i), Vector2(-signf(trial.start(i).x), 0), 0.0)
		men.append(man)
	sides[0].on.assign(men)
	sides[1].on.clear()


## Puts somebody down in a place, with nothing left of what he did before.
func settle(man: Man, spot: Vector2, way: Vector2, pace: float) -> void:
	man.pos = spot
	man.vel = way * pace
	man.want = man.vel
	man.accel = Vector2.ZERO
	man.spin = 0.0
	man.shift = 0.0
	man.stagger = 0.0
	man.down = 0.0
	man.facing = way
	man.look = way
	man.reach = Vector2.ZERO
	man.reach_vel = Vector2.ZERO
	man.stick = _blade(man)
	man.stick_was = man.stick
	man.stick_vel = man.vel
	man.doing = ""
	man.back_move = false
	man.swings = false
	man.one_hand = false
	man.bare = false
	man.commits = false
	man.checker = null
	man.sees_check = false
	man.knock = Vector2.ZERO
	man.met.clear()
	man.vel_in = man.vel


## The same player with nothing on his mind, as if he had never been here.
func fresh(id: int) -> Man:
	var was: Man = _all[id]
	var man := _athlete(was.player)
	# The view counts these.
	man.falls = was.falls
	_all[id] = man
	return man


func step() -> void:
	if tasks:
		played += STEP
		trial.time += STEP
		tasks.step()
		return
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
