class_name LabGame
extends LiveGame
## The floor with only the athletes of a trial on it. They are told where to go, and the game's own running and body contact
## take them there.

var trial: BseTrial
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
	for i in trial.athletes.size():
		var man: LiveMan = _all[trial.athletes[i].id]
		man.at = trial.start(i)
		man.speed = Vector2.ZERO
		man.face = Vector2(-signf(man.at.x), 0)
		man.stagger = 0.0
		man.stop()
		for k in 2:
			man.hands[k] = man.from_him(0.1, 0.3 * (1 if k == 1 else -1), man.tall * 0.5)
		men.append(man)


func step() -> void:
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
