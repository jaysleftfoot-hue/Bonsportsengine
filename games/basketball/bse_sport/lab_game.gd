class_name LabGame
extends LiveGame
## The floor with only the athletes of a trial on it. They are told where to go, and the game's own running and body contact
## take them there.

var trial: BseTrial
## For a trial of many tries.
var tasks: LabTasks
var athletes: Array[Player] = []
var _all := {}


func begin(home: Team, away: Team, neutral: bool, game_seed: int, record := true) -> void:
	super(home, away, neutral, game_seed, record)
	men.clear()
	leaving.clear()
	fives = [[], []]
	holder = null
	attack = -1
	for side in _sides:
		side.men.clear()
		side.five.clear()
	for i in athletes.size():
		var line := _man(athletes[i], i, 0)
		line.energy = 1.0
		# Nobody has a good or a bad night here.
		line.night = 0.0
		_sides[0].men.append(line)
		_all[athletes[i].id] = LiveMan.new(athletes[i], line, 0)
	restart = {}
	flight = {"kind": "loose", "since": 0.0, "side": 0, "rim": true, "dead": true}
	phase = Phase.DEAD
	clock_runs = false
	ball.at = Vector3(0, BallFlight.R, -HALF_WIDE + 0.6)
	ball.speed = Vector3.ZERO


func take_trial(the_trial: BseTrial) -> void:
	trial = the_trial
	trial.begin()
	men.clear()
	tasks = null
	holder = null
	if trial is BseSeries:
		tasks = LabTasks.new(self, trial)
		return
	for i in trial.athletes.size():
		var man: LiveMan = _all[trial.athletes[i].id]
		settle(man, trial.start(i), Vector2(-signf(trial.start(i).x), 0))
		men.append(man)


## Puts somebody down in a place, with nothing left of what he did before.
func settle(man: LiveMan, at: Vector2, way: Vector2) -> void:
	man.at = at
	man.speed = Vector2.ZERO
	man.want = Vector2.ZERO
	man.high = 0.0
	man.rise = 0.0
	man.face = way
	man.look = way
	man.stagger = 0.0
	man.low = 0.0
	man.stoop = 0.0
	man.hunch = 0.0
	man.sight = 0.0
	man.called = -9.0
	man.job = ""
	man.stop()
	for k in 2:
		man.hands[k] = man.from_him(0.1, 0.3 * (1 if k == 1 else -1), man.tall * 0.5)
		man.hand_was[k] = man.hands[k]


## The same player with nothing on his mind, as if he had never been here.
func fresh(id: int) -> LiveMan:
	var was: LiveMan = _all[id]
	_all[id] = LiveMan.new(was.player, was.line, 0)
	return _all[id]


func step() -> void:
	if tasks:
		trial.time += STEP
		tasks.step()
		return
	time += STEP
	trial.time += STEP
	for i in men.size():
		var man := men[i]
		var goal := trial.goal(i)
		man.head_for(goal, 1.0, trial.kind == BseTrial.Kind.SPRINT or man.at.distance_to(goal) < 0.5)
		man.look = man.want if man.want.length() > 0.5 else man.face
		man.move(STEP, false)
		_keep_in(man)
	_bodies_meet()
	for i in men.size():
		trial.note(i, men[i].at, men[i].speed)
