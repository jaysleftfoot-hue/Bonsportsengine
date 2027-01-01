class_name LiveGame
extends RefCounted
## A hockey game played live, with nothing decided beforehand. The puck is a free body on the ice. Players skate with what
## their legs can do, see where the puck and everybody else is, and decide for themselves what to try. What comes of it is
## up to the ice: a pass gets there or it doesn't, a shot beats the goalie or it doesn't.
##
## First stage: five on five, faceoffs, periods, line changes, shots, saves, goals, hits and loose pucks.
## Icing, overtime, the shootout and who has won: LiveRules (law). The box score: LiveBook (book).
## Penalties: LivePenalties (pens). Coaches, legs, plans and injuries: LiveCoach (coach).

const STEP := 0.05
const GOAL_LINE := MatchDirector.GOAL_LINE
const BLUE := MatchDirector.BLUE_LINE
## How far from his body a stick reaches a puck on the ice, and how wide a body is for a puck, in metres.
const REACH := 1.55
const BODY := 0.42
## How far from the middle of him a shot can still hit somebody who is in its way, in metres: his legs and his arms as far out as they are,
## and what somebody who is good at it makes himself wider by. A puck that is stopped further out would stop in the air.
const BLOCKS := Vector2(0.37, 0.32)
## A carried puck trails his blade by about this long, in seconds. Further than LOST from him it is nobody's.
const CARRY_LAG := 0.11
## How far a blade can go from where he usually holds it, how near the puck it has to get to play it, and how fast it
## moves against his body, in metres and metres a second. The stick goes to the puck. The puck never comes to the stick.
const STICK_REACH := 1.0
## How far ahead he sees somebody in his way, in seconds, and how far from him he means to pass, middle to middle, in metres.
const LOOKS_AHEAD := 1.0
const CLEAR_BY := 1.5
## Two bodies closing faster than this knock each other off their line, in m/s. Slower is only leaning on each other.
const BUMPS := 2.0
## A check on the puck carrier: a man coming at him faster than this, in m/s, who will pass within this many metres of him.
const CHECK_COMES := 2.6
const CHECK_NEAR := 1.25
## A defender who runs into the puck carrier faster than this, in m/s, has hit him, whether he set out to or not.
const RUNS_INTO := 5.3
## From further out than this a shot is one from the point or outside, in metres.
const FAR_SHOT := 11.0
## How much faster than the blade a puck leaves a stick that bends: wrist shots and passes, and slap shots.
const WHIP := 2.0
const SLAP_WHIP := 2.4
## How fast his arms get a blade moving, in m/s2, before his shot power is added.
const ARM := 45.0
## Slower than this into the puck and it has hardly been hit, in m/s.
const SOFT := 2.5
## How far to either side of where he holds it a blade can be swung, in radians.
const ARC := 1.45
const TOUCH := 0.45
## How near the puck a blade has to be to do anything to it, and how much farther than usual he can stretch for his own.
const CONTACT := 0.26
const STRETCHES := 0.4
## From the middle of a blade to the middle of a puck lying against it, in metres.
const BLADE_ROUND := 0.13
## How far along his blade from its middle a puck can be before it runs off the heel or the toe, in metres.
const HEEL := -0.13
const TOE := 0.13
## Where on the blade the puck is when it leaves on a wrist shot, a pass and a slap shot.
const OFF_WRIST := 0.05
const OFF_PASS := 0.02
const OFF_SLAP := -0.02
## A blade has met the puck when the two are this near: half a blade and half a puck.
const MEETS := 0.19
## How hard a blade has to hit a puck that is cupped in a carrier's blade to knock it off (m/s).
const POKE_HOLDS := 10.0
## Where he can move it to, away from trouble: across and ahead of where he would like it, in metres.
## How far past his middle to the backhand side he takes the puck, in metres.
const MOST_BACKHAND := 0.3
const PROTECTS: Array[Vector2] = [Vector2.ZERO, Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0.8, -0.3), Vector2(-0.8, -0.3), Vector2(0, -0.45)]
## How near two players' middles can get, in metres.
const APART := 0.95
## For how long after they ran into each other two men stay up against one another, in seconds.
const AGAINST := 0.5
## How fast he gets round to where he is about to shoot or pass, in radians a second, and how long he follows through.
const TURNS_TO_IT := 5.0
const FOLLOWS := 0.4
const STICK_SPEED := 7.0
## How much of a puck's speed across a blade takes it along the blade. The hands and the tape take the rest out of it.
const SLIDES := 0.3
## How much of his own turning a puck on his blade is swung round with.
const TURNS_WITH := 0.35
const LOST := 2.1
## A shift, in seconds of play.
const SHIFT := 42.0
## A change on the fly: his replacement comes on when he is this near the bench, in metres.
const HOPS_ON := 2.4
## How often a carrier thinks again, in seconds: quick minds a little sooner.
const THINK := 0.3
## How readily a carrier shoots: his chance each time he thinks, per point of how likely the shot is to go in.
## How far past his body a goalie gets to a shot he sees all the way, in metres, before his reflexes are counted.
const REACHES := 0.4
## How often a shot he is square to gets through him anyway.
const HOLES := 0.059
const SHOOTS := 4.1

enum Phase {WAIT, PLAY, OVER}


class Man:
	var player: Player
	var side := 0
	var role := ""
	## He skates to the bench for a change. His replacement comes on when he is nearly there.
	var heads_off := false
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var facing := Vector2.RIGHT
	var spin := 0.0
	var accel := Vector2.ZERO
	## The speed he is going for, and what he looks at (zero: where he is going).
	var want := Vector2.ZERO
	var look := Vector2.ZERO
	var think_at := 0.0
	## He can't play the puck before this.
	var busy_until := 0.0
	var tried_at := -9.0
	var kicked_at := -9.0
	## Where his blade was a step ago.
	var stick_was := Vector2.ZERO
	var facing_was := Vector2.RIGHT
	var poke_at := 0.0
	var hit_at := 0.0
	## Whether he goes through the puck carrier or stays with him, and until when he has made up his mind.
	var commits := false
	var commits_until := -1.0
	## How far beside the middle of the puck carrier his line goes, in metres, see CheckLine.
	var beside := 0.0
	var stagger := 0.0
	var shift := 0.0
	## On his way to the bench: he is still on the ice but out of the play.
	var leaving := false
	## When he got the puck he has now.
	var got_at := 0.0
	## Where his blade is on the ice, and how far that is from where he usually holds it.
	## What bumps have done to his speed since anyone last looked, and how long he is down on the ice for.
	var knock := Vector2.ZERO
	var down := 0.0
	var down_for := 0.0
	var up_for := 0.0
	var falls := 0
	## How hard he was hit when he last went down, in metres a second, and which way it sent him. For whatever happens to his stick then.
	var fell_force := 0.0
	var fell_way := Vector2.ZERO
	## How fast he was going just before that. The blow stops him, not his stick: it flies on like this.
	var fell_from := Vector2.ZERO
	var stick := Vector2.ZERO
	var reach := Vector2.ZERO
	var reach_vel := Vector2.ZERO
	## He is turning round to a puck that is behind him.
	var turns_until := -1.0
	## Until when he tries to get round to where he wants to send the puck. See TurnFirst.
	var turns_by := 0.0
	## He has made up his mind to get his stick to a puck, when he sees that he can, and until when he keeps it in mind. See PuckTry.
	var goes_for := false
	var sees_at := 0.0
	var tries_until := -1.0
	## When he began the swing he is in.
	var swung_at := -10.0
	## How long the puck he has has been where his stick can't get at it, in seconds.
	var behind_for := 0.0
	## A checker the puck carrier has noticed coming, or has failed to, and when he last came at him.
	var checker: Man
	var checker_at := -9.0
	var sees_check := false
	## The way he cuts to get out of a check, and until when.
	var slip := Vector2.ZERO
	var slips_until := -1.0
	## It is his puck, but his blade isn't at it just now.
	var gathers := false
	## Where he means to have the puck, ahead and across from where he holds his stick, and how his blade is moving.
	var plan := Vector2(0.1, 0.0)
	var stick_vel := Vector2.ZERO
	## He has only one hand on his stick, and until when at the least. See OneHand.
	var one_hand := false
	var one_hand_until := 0.0
	## Open ice: how much faster than himself he pushes it, and whether it is running ahead of him now.
	var pushes := 0.0
	var glides := false
	var on_blade := false
	## The puck is on the back of his blade, and the pass or shot he is making is off the backhand.
	var backhand := false
	## Where along his blade the puck is, from the heel (less than 0) to the toe, in metres, and where he is rolling it to.
	var along := 0.0
	var rolls_to := 0.0
	var back_move := false
	## He has no stick: it broke or got away from him. And how long he has stood at his bench for another one.
	var bare := false
	var handed := 0.0
	## When he was last given a new one.
	var new_stick_at := -99.0
	var sweep := Vector2.ZERO
	var sweep_until := 0.0
	## When he means to touch it next, and to which side the last touch went.
	var touch_at := 0.0
	var touch_side := 1.0
	var touched := 0.0
	## How long the motion takes that he is about to make.
	var lead := 0.0
	## The kind of shot he is taking ("wrist", "snap", "slap" or "backhand"), whether it is straight off a pass, and whether
	## he got the puck from one of his own. See ShotChoice.
	var kind := "wrist"
	var once := false
	var fed := false
	var wants_once := false
	var keeps_low := false
	## Whether his motion for this shot has begun.
	var wound := false
	## How he shoots (see ShotStyle), and how ready he is to block one.
	var shot := {}
	var blocks := 0.5
	## What he has made up his mind to do with the puck, and when his stick gets there.
	var doing := ""
	var do_at := 0.0
	var do_to: Man
	## When his stick starts the motion (he turns to it first), and whether it has.
	var swing_at := 0.0
	var swings := false
	## After letting go he stays turned that way while his stick follows through.
	var follow := Vector2.ZERO
	var follow_until := 0.0
	## Which side he is taking it round the net by: 0 when he isn't.
	var round_by := 0.0
	## His speed before this step's bumps.
	var vel_in := Vector2.ZERO
	## Whom he has run into in this step, and which way that one was the moment they touched.
	var met := {}
	## Until when he is up against somebody he has just hit or been hit by: they part again little by little.
	var against_until := -1.0
	## How quickly he reads the play without the puck and how well he chooses with it, from about -1.5 to 1.5. See Sense.
	var reads := 0.0
	## His positioning: the part of his IQ that puts him in the right place, and set for what is coming, from about -1.5 to 1.5.
	var places := 0.0
	var decides := 0.0
	var calm := 0.0
	## How well he reads the game when the other side has the puck: his defensive IQ, from about -1.5 to 1.5. (With it,
	## his offensive IQ is "decides".)
	var defends := 0.0
	## How well he keeps out of his own goalie's way, from 0 to 1: his defensive IQ, whatever he plays.
	var minds_goalie := 0.5
	## He is the one going for the puck, or for the man who has it.
	var on_puck := false
	## Off the puck he goes by what he last saw: when he next looks up, and whom he had then.
	var looks_at := 0.0
	var marks: Man
	## Until when he only has eyes for the puck, and to which side of the line to it he has stepped. See LiveSense.
	var watches_until := -1.0
	var steps := 0.0
	## In alone or two against one: what he means to do. See LiveRush.
	var rush := {}
	## Tonight's ratings.
	var skate := 60.0
	var quick := 60.0
	## Edge work, for turns and stops, or below 0 while his skating stands for it.
	var edges := -1.0
	## How well he turns, see BodyPlay.agility.
	var agile := BodyPlay.USUAL_AGILITY
	var hands := 60.0
	var passing := 60.0
	var shooting := 60.0
	## How hard he fires it: with his wrists, and with a slap shot.
	var wrist := 60.0
	var slap := 60.0
	var checking := 60.0
	var guard := 60.0
	var hand := 1.0
	## What his size does for him and costs him, see BodyPlay.
	var body := BodyPlay.new()
	## What he brought tonight, in rating points, and what he is worth with nothing added: see play_at().
	var night := 0.0
	var luck := 0.0
	var usual := PackedFloat32Array()
	## Out for the rest of the game.
	var hurt := false
	## Goalies: how much his ratings count, and what is added to them. See LiveCoach.
	var impact := 1.0
	var extra := 0.0
	## A goalie: the post he is against (1 on his left, -1 on his right, 0 for neither), whether he is down there, whether he
	## is lying on the puck, which side of the net he last went to, and when he last went down.
	var post := 0
	var low := false
	var covering := false
	var corner := 0.0
	var down_at := -9.0
	var first_down := -9.0
	## His post play, his decisions and his nerve, from about -1.5 to 1.5, and when he last let one in. See GoalieMind.
	var at_post := 0.0
	var judges := 0.0
	var nerve := 0.0
	var beaten_at := -999.0

	func top() -> float:
		return Skating.top_speed(skate)

	## How hard he can turn, in m/s².
	func grip() -> float:
		return Skating.EDGE_TURN.at(edges) if edges >= 0.0 else Skating.EDGE

	## What he is worth right now: `all` more or less at everything, and `team` for getting up the ice, making chances,
	## defending and winning pucks, in rating points. See LiveCoach.settle().
	func play_at(all: float, team: Vector4) -> void:
		skate = usual[0] + (all + team.x) * 0.5
		quick = usual[1] + (all + team.x) * 0.5
		if edges >= 0.0:
			edges = usual[14] + (all + team.x) * 0.5
		hands = usual[2] + all + (team.x + team.y) * 0.5
		passing = usual[3] + all + (team.x + team.y) * 0.5
		shooting = usual[4] + all + team.y
		wrist = usual[5] + all * 0.5
		slap = usual[6] + all * 0.5
		checking = usual[7] + all * 0.5 + team.w
		guard = usual[8] + all * 0.5 + team.z
		reads = usual[9] + (all + (team.x + team.y + team.z + team.w) * 0.25) / LiveCoach.SENSE
		decides = usual[10] + (all + (team.x + team.y) * 0.5) / LiveCoach.SENSE
		places = usual[11] + (all + (team.y + team.z) * 0.5) / LiveCoach.SENSE
		defends = usual[12] + (all + team.z) / LiveCoach.SENSE
		agile = usual[13] + (all + team.x) * 0.5

	## A goalie's rating tonight, and how well he stops one kind of shot (see Goaltending).
	func rated(key: String) -> float:
		return player.rating(key) * impact + GameSim.USUAL_GOALIE * (1.0 - impact) + extra

	func skill(kind: Dictionary) -> float:
		return Goaltending.skill(player, kind) * impact + GameSim.USUAL_GOALIE * (1.0 - impact) + extra


class Squad:
	var team: Team
	var lines: Array = []
	var pairs: Array = []
	var goalie: Man
	var line := 0
	var pair := 0
	var on: Array[Man] = []
	## A change on the fly that is still going on: who is to come on, and who stays out there until it is his turn to go.
	var swaps := {}
	var next_swap := 0.0


var phase := Phase.WAIT
## Seconds of play since the game began, and since this period began.
var clock := 0.0
var played := 0.0
var period := 1
var periods := 3
var period_length := 1200.0
var puck := PuckMotion.new()
var owner: Man
var sides: Array[Squad] = []
var men: Array[Man] = []
var stats := {"goals": [0, 0], "shots": [0, 0], "missed": [0, 0], "blocked": [0, 0], "hits": [0, 0], "passes": [0, 0], "passes_made": [0, 0],
	"takeaways": [0, 0], "offsides": [0, 0], "faceoffs": [0, 0], "with_puck": [0.0, 0.0], "loose": 0.0, "freezes": 0, "attempts": [0, 0], "in_pass": 0.0, "in_shot": 0.0, "holds": 0, "zone_time": 0.0, "crowd": 0.0, "crowded": 0.0}
## What happened, for whoever shows the game: { what, time, period, side, player, ... }
var events: Array[Dictionary] = []
## Fouls, calls, the box and special teams. PENALTIES
var pens := LivePenalties.new()
## Broken and lost sticks.
var sticks := LiveSticks.new()

# RULES
var law := LiveRules.new()
## The benches: coaches, tired legs, plans and injuries.
var coach := LiveCoach.new()
var book := LiveBook.new()

## What each side has agreed on without the puck: who goes at it, and who takes whom. See LiveSense.
var minds: Array[Dictionary] = [{}, {}]

var _rng := RandomNumberGenerator.new()
var _wait := 0.0
## How much longer the linesman holds on to the puck for somebody who isn't in his place yet.
var _patience := 0.0
var _spot := Vector2.ZERO
## A pass on its way: who made it and who it's for.
var _passer: Man
var _target: Man
## A shot on its way: { by, settled }.
var _shot := {}
var _last: Man
var _stripped_by: Man
## Which end the puck is in: -1, 0 for between the blue lines, or 1.
var _zone := 0
var _left_at := -9.0
var _left_by: Man
var _dbg_holds := false
var _dropped_at := -9.0
## The side that went in ahead of the puck and has to come back out before it may touch it, or -1.
var _delayed := -1
var _free_for := 0.0
## AUDIT
static var FIX := {"turnfirst": 1.0, "twohands": true, "agile": 1.0, "oomph": 1.0, "commit": 0.66, "wary": 1.0, "clears": 1.0, "solid": 1.0, "swing": 1.0, "goesback": 1.0, "vside": 2.0, "vself": 1.0, "vclear": 1.0, "holds": 1.0, "above": 1.0, "trails": 1.0, "lastman": 1.0, "trail": 1.0, "turn": 1.0, "glove": 1.0, "slide": 1.0, "draw": 1.0, "meets": 1.0, "slapdown": 1.0, "aim": 1.0, "vreach": 14.0, "nopull": 1.0, "behind": 0.1, "recover": 0.025, "room": 1.0, "edges": 1.0, "sweep": 1.0, "craft": 1.0, "posts": 1.0, "judgment": 1.0, "nerve": 1.0, "tough": 1.0}
static var AUD := false
var aud := {}
var _why := ""
var _slides := false
var _caught_by: Man
var _a_frozen := false
var _a_goalie_froze := false
var _a_what := ""
var _run_touch := 0
var _run_gap := 0
func _h(key: String, value: float) -> void:
	if not aud.has(key):
		aud[key] = []
	(aud[key] as Array).append(value)
func _n(key: String, by := 1.0) -> void:
	aud[key] = float(aud.get(key, 0.0)) + by


func _init(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> void:
	_rng = rng
	law.setup(self, rules) # RULES
	periods = int(rules.get("periods", 3))
	period_length = float(rules.get("period_minutes", 20)) * 60.0
	pens.strict = float(rules.get("penalties", 1.0)) # PENALTIES: the league's own setting, as in GameSim
	var lineups: Array[Dictionary] = []
	# Days off for each team, when the league knows. See League.live_rules().
	var rest: Array = rules.get("rest", [2, 2])
	for team: Team in [home, away]:
		var side := Squad.new()
		side.team = team
		var lineup: Dictionary = team.lineup(rng, int(rest[sides.size()]))
		for unit: Array in lineup["forwards"]:
			side.lines.append(_unit(unit, Team.FORWARD_SLOTS, sides.size()))
		for unit: Array in lineup["defense"]:
			side.pairs.append(_unit(unit, Team.DEFENSE_SLOTS, sides.size()))
		side.goalie = _man(lineup["goalie"], "G", sides.size())
		sides.append(side)
		lineups.append(lineup)
		pens.setup(self, sides.size() - 1, lineup) # PENALTIES
	# RULES
	for i in 2:
		law.dress(i, lineups[i])
	book.setup(self)
	coach.setup(self, rules, lineups, rest)
	for i in 2:
		_put_on(sides[i])
	_set_faceoff(Vector2.ZERO, 2.0)
	for man in men:
		man.pos = _faceoff_place(man)
		man.facing = Vector2(dir(man.side), 0)


func _unit(players: Array, slots: Array[String], side: int) -> Array:
	var unit: Array = []
	for i in players.size():
		if players[i] != null:
			unit.append(_man(players[i], slots[i], side))
	return unit


func _man(player: Player, role: String, side: int) -> Man:
	var man := Man.new()
	man.player = player
	man.role = role
	man.side = side
	# Everybody has better and worse nights.
	man.luck = _rng.randfn(0.0, 2.2)
	# Away from his own position he does everything a bit worse. See Positions.
	var lost := Positions.cost_in(player, role, law._rules)
	var night := man.luck + player.form * 0.5 - lost
	man.night = night
	man.skate = player.rating("skating") + night * 0.5
	man.quick = player.rating("acceleration") + night * 0.5
	if FIX.has("edges") and role != "G":
		man.edges = player.rating("edge_work") + night * 0.5
	if role != "G":
		man.agile = BodyPlay.agility(player) + night * 0.5
	man.hands = player.rating("puck_handling") + night
	man.passing = player.rating("passing") + night
	man.shooting = player.rating("shooting") + night
	man.wrist = player.rating("wrist_power") + night * 0.5
	man.slap = player.rating("slap_power") + night * 0.5
	man.checking = player.rating("checking")
	man.guard = player.defend() + night * 0.5 - lost * 0.5
	if role == "G":
		man.reads = Sense.edge(player, "reads")
		man.at_post = Sense.edge(player, "posts")
		man.judges = Sense.edge(player, "judgment")
		man.nerve = Sense.edge(player, "nerve")
	else:
		man.reads = (Sense.edge(player, "anticipation") + Sense.places(player)) * 0.5
		man.decides = Sense.edge(player, "decisions")
		man.places = Sense.places(player)
		man.defends = Sense.edge(player, "anticipation")
		man.minds_goalie = clampf(0.5 + (player.rating("defensive_iq") - float(Sense.USUAL_IQ[player.group()]["defensive_iq"])) / 24.0, 0.0, 1.0)
		man.calm = Sense.edge(player, "composure")
		man.reads -= lost / LiveCoach.SENSE
		man.decides -= lost / LiveCoach.SENSE
		man.places -= lost / LiveCoach.SENSE
		man.defends -= lost / LiveCoach.SENSE
	man.hand = -1.0 if player.shoots == "L" else 1.0
	man.body = BodyPlay.of(player)
	man.skate += man.body.legs
	man.quick += man.body.first_step
	man.shot = ShotStyle.numbers(player)
	man.blocks = ShotStyle.blocks(player)
	man.usual = PackedFloat32Array([man.skate, man.quick, man.hands, man.passing, man.shooting, man.wrist, man.slap, man.checking, man.guard, man.reads, man.decides, man.places, man.defends, man.agile, man.edges])
	return man


## Whoever should be out there for this side now.
func _who(side: Squad, was: Array[Man]) -> Array[Man]:
	var index := sides.find(side)
	var all: Array[Man] = []
	# PENALTIES: their special units first.
	var special: Array[Man] = []
	if law.has_fouls():
		special = pens.picks(self, index)
	var own: Array[Man] = []
	if special.is_empty():
		# RULES: three on three, a sixth skater or a shootout. Otherwise the line, the pair and the goalie.
		own = law.on_ice(index, was)
	if not special.is_empty():
		all.append_array(special)
		var sixth := law.sixth_skater(index, special) if law.pulls_goalie(index) and not pens.goalie_off[index] else null
		if sixth:
			sixth.role = "X"
			all.append(sixth)
		elif not pens.goalie_off[index]:
			all.append(side.goalie)
	elif not own.is_empty():
		all.append_array(own)
	else:
		for man: Man in coach.healthy(index, coach.five(index)):
			all.append(man)
		all.append(side.goalie)
	return all


## A change during play. They don't all go at once: each goes when it is safe for him, and his replacement comes on for him.
func _change_over(side: Squad) -> void:
	side.swaps.clear()
	var target := _who(side, side.on)
	var gone: Array[Man] = []
	for man in side.on:
		if man.role != "G" and not man in target:
			gone.append(man)
	for man in target:
		if man.role == "G" or man in side.on or gone.is_empty():
			continue
		var best := gone[0]
		for other in gone:
			if _alike(other, man) > _alike(best, man):
				best = other
		side.swaps[man] = best
		gone.erase(best)
	side.next_swap = clock + _rng.randf_range(0.0, 0.5)
	_put_on(side)


func _alike(one: Man, two: Man) -> int:
	return 2 if one.role == two.role else (1 if (one.role in ["LD", "RD"]) == (two.role in ["LD", "RD"]) else 0)


## The change goes on, a man or two at a time.
func _swap(i: int) -> void:
	var side := sides[i]
	if side.swaps.is_empty():
		return
	var at := puck_at()
	var ahead := at.x * dir(i)
	var ours := owner.side == i if owner else false
	# They are coming, or about to.
	var safe := ahead > -4.0 and (ours or ahead > BLUE + 2.0) and (owner != null or puck_speed().x * dir(i) > -2.0)
	var changed := false
	var heading := 0
	var defender_off := false
	for man: Man in side.swaps.keys():
		var old: Man = side.swaps[man]
		if not old.heads_off:
			continue
		var gap := old.pos.distance_to(_bench_spot(old))
		if old == owner or old == _target or old.down > 0.0:
			old.heads_off = false
		elif gap < HOPS_ON or (not safe and gap < HOPS_ON * 2.0):
			side.swaps.erase(man)
			changed = true
		elif not safe:
			# Not now: he turns round and gets back into it.
			old.heads_off = false
		else:
			heading += 1
			defender_off = defender_off or old.role in ["LD", "RD"]
	# A power play unit goes almost together while the puck is out of their end: five fresh men have to be set up again at once.
	var unit := pens.has_power(i)
	if safe and heading < (4 if unit else 2) and clock >= side.next_swap:
		var best: Man
		var least := INF
		for man: Man in side.swaps:
			var old: Man = side.swaps[man]
			var defends := old.role in ["LD", "RD"]
			if old.heads_off or old == owner or old == _target or old == _passer or old.bare or old.down > 0.0 or old.stagger > 0.0 or old == minds[i].get("presser"):
				continue
			if defends and not unit and (defender_off or ahead < 2.0 and not (ours and _room(owner) > 5.0)):
				# One stays back, and neither goes while it could come the other way.
				continue
			if ahead > BLUE and old.pos.x * dir(i) > BLUE + (5.0 if ours else 1.0) and old.shift < SHIFT * 1.6:
				# He is in the middle of it in there, with the puck or after it.
				continue
			if not ours and not defends and ahead > BLUE and old.shift < SHIFT * 1.3:
				# They have it in their own end: nobody leaves the forecheck short unless his legs are gone.
				continue
			var cost := old.pos.distance_to(_bench_spot(old)) - 0.6 * minf(old.pos.distance_to(at), 20.0)
			if cost < least:
				least = cost
				best = old
		if best:
			best.heads_off = true
			best.doing = ""
			side.next_swap = clock + (_rng.randf_range(0.15, 0.45) if unit else _rng.randf_range(0.7, 1.7))
	if changed:
		_put_on(side)


func _put_on(side: Squad) -> void:
	var was := side.on.duplicate()
	# Whoever comes on comes over the boards at his bench. Whoever goes off skates there.
	var index := sides.find(side)
	var target := _who(side, was)
	for man: Man in side.swaps.keys():
		var old: Man = side.swaps[man]
		var place := target.find(man)
		if place < 0 or old in target or not old in was or old.hurt or pens.is_out(old):
			side.swaps.erase(man)
			continue
		old.role = man.role
		target[place] = old
	side.on.assign(target)
	for man in side.on:
		if not man in side.swaps.values():
			man.heads_off = false
	var entering := 0
	for man in side.on:
		if man.leaving:
			# Called back before he got off.
			man.leaving = false
			man.shift = 0.0
			man.busy_until = clock
			continue
		if man in was:
			continue
		man.shift = 0.0
		man.heads_off = false
		if was.is_empty():
			continue
		# Over the boards, each at his own place along the bench.
		man.pos = Vector2(Benches.half(index) * (2.2 + (entering if phase != Phase.PLAY else side.on.find(man) % 5) * 1.7 + _rng.randf_range(-0.3, 0.3)), -Benches.HALF_WIDTH + 0.5)
		if man.role == "G":
			man.pos.x = Benches.half(index) * Benches.BENCH_GATES[0]
		entering += 1
		man.vel = Vector2.ZERO
		man.accel = Vector2.ZERO
		man.spin = 0.0
		man.facing = Vector2(0, 1)
		man.doing = ""
		man.reach = Vector2.ZERO
		man.reach_vel = Vector2.ZERO
		man.gathers = false
		man.bare = false
		man.stagger = 0.0
		man.down = 0.0
		man.knock = Vector2.ZERO
		man.follow_until = 0.0
		man.stick = _blade(man)
		man.busy_until = clock + 0.4
	for old: Man in was:
		if not old in side.on:
			old.leaving = true
			old.heads_off = false
			old.doing = ""
	var going: Array[Man] = []
	for man in men:
		if man.leaving:
			going.append(man)
	men.clear()
	for each in sides:
		men.append_array(each.on)
	men.append_array(going)
	coach.settle(index)


func dir(side: int) -> float:
	return 1.0 if side == 0 else -1.0


func net_of(side: int) -> Vector2:
	return Vector2(-dir(side) * GOAL_LINE, 0)


func puck_at() -> Vector2:
	return Vector2(puck.pos.x, puck.pos.z)


func puck_speed() -> Vector2:
	return Vector2(puck.vel.x, puck.vel.z)


func is_over() -> bool:
	return phase == Phase.OVER


func run() -> void:
	while phase != Phase.OVER:
		step()


## The finished game in the same shape as GameSim's, or as far as it is. It counts for nothing until somebody records it.
func result() -> GameResult: # RULES
	return book.result


func step() -> void:
	var was_playing := phase == Phase.PLAY
	_step()
	# RULES
	book.read(was_playing)
	if phase == Phase.OVER:
		book.finish()


func _step() -> void:
	match phase:
		Phase.WAIT:
			_wait -= STEP
			if _wait < 0.6 and _patience > 0.0 and not _lined_up():
				_wait = 0.6
				_patience -= STEP
			if AUD and _wait < FETCHED and _wait + STEP >= FETCHED and _a_goalie_froze:
				var a_g := sides[0].goalie if puck.pos.x < 0.0 else sides[1].goalie
				_h("frozen_puck_from_goalie", puck_at().distance_to(a_g.pos))
				if puck.pos.y > 0.1 and puck_at().distance_to(a_g.pos) > 0.5:
					_n("frozen_puck_hung_in_air_3s")
			if _caught_by and _wait >= FETCHED:
				# It is in his glove or under his pads, wherever he goes.
				var hands_at := Vector3(_caught_by.pos.x, 0.55, _caught_by.pos.y)
				var gap := hands_at - puck.pos
				var reach := maxf(puck.vel.length(), 12.0) * STEP
				puck.begin()
				puck.pos = hands_at if gap.length() <= reach else puck.pos + gap.normalized() * reach
				puck.vel = Vector3.ZERO if gap.length() <= reach else gap.normalized() * maxf(puck.vel.length(), 12.0)
				puck.trail.append(puck.pos)
			elif _wait < FETCHED:
				_caught_by = null
				for man in men:
					man.covering = false
				# The linesman has it.
				puck.launch(Vector3(_spot.x, 0, _spot.y), Vector3.ZERO)
			elif puck.in_net or (FIX.has("slide") and puck.vel.length() > 0.02):
				# It drops down the mesh and lies there. One that was sliding when the whistle went slides on.
				var a_from := puck.pos
				puck.begin()
				puck.run(PuckMotion.PARTS)
				if AUD and not puck.in_net and a_from.distance_to(puck.pos) > 0.01:
					_n("slides_on_after_whistle_steps")
			if not law.lines_up(): # RULES
				_line_up()
			_move_men()
			_move_sticks()
			sticks.step(self)
			if _wait <= 0.0:
				_drop()
		Phase.PLAY:
			clock += STEP
			played += STEP
			for man in men:
				man.shift += STEP
			coach.step()
			if owner:
				stats["with_puck"][owner.side] += STEP
			else:
				stats["loose"] += STEP
				stats["in_pass" if _passer else ("in_shot" if not _shot.is_empty() else "freezes_dummy")] = float(stats.get("in_pass" if _passer else ("in_shot" if not _shot.is_empty() else "freezes_dummy"), 0.0)) + STEP
			if absf(puck.pos.x) > BLUE:
				# How many skaters stand around the net the puck is near.
				var net := Vector2(signf(puck.pos.x) * GOAL_LINE, 0)
				var close := 0
				for man in men:
					if man.role != "G" and man.pos.distance_to(net) < 4.5:
						close += 1
				stats["zone_time"] += STEP
				stats["crowd"] += close * STEP
				if close >= 5:
					stats["crowded"] += STEP
			var a_p := puck.pos
			var a_v := puck.vel
			var a_owner := owner
			_why = ""
			_settle_stuck_puck()
			if phase != Phase.PLAY:
				return
			_think()
			_makes_room()
			_move_men()
			_move_sticks()
			sticks.step(self)
			_move_puck()
			for man in men:
				OneHand.update(man, clock)
			_offside()
			_check()
			law.watch() # RULES
			if law.has_fouls():
				pens.step(self) # PENALTIES
			if AUD:
				_audit_step(a_p, a_v, a_owner)
			_change_lines()
			if played >= period_length:
				_end_period()


func _audit_step(p0: Vector3, v0: Vector3, had: Man) -> void:
	_n("steps")
	if phase != Phase.PLAY:
		_n("stopped_moving", 1.0 if v0.length() > 1.0 else 0.0)
		_h("whistle_speed", v0.length())
		return
	var ghost := PuckMotion.new()
	ghost.pos = p0
	ghost.vel = v0
	ghost.may_score = puck.may_score
	ghost.run(PuckMotion.PARTS)
	var why := _why if _why != "" else ("carry" if had else "none")
	var dp := puck.pos.distance_to(ghost.pos)
	var dv := (puck.vel - ghost.vel).length()
	_h("dp_" + why, dp)
	_h("dv_" + why, dv)
	if why == "carry" and dv > 3.0:
		_n("carry_dv_over_3")
	if why == "none" and (dp > 0.01 or dv > 0.05):
		_n("unexplained")
		if int(aud.get("unexplained", 0)) <= 6:
			print("UNEXPLAINED t=%.2f dp=%.3f dv=%.3f had=%s owner=%s p0=%s v0=%s p=%s v=%s ghost=%s %s strikes=%s shot=%s" % [clock, dp, dv, had != null, owner != null, p0, v0, puck.pos, puck.vel, ghost.pos, ghost.vel, puck.strikes, _shot])
	# What the view is given: the trail has to end where the puck is, and have no jumps in it.
	if puck.trail.size() >= 2:
		var gap := puck.trail[puck.trail.size() - 1].distance_to(puck.pos)
		if gap > 0.005:
			_h("trailgap_" + why, gap)
		if p0.distance_to(puck.trail[0]) > 0.005:
			_h("trailstart_" + why, p0.distance_to(puck.trail[0]))
		var most := 0.0
		for i in puck.trail.size() - 1:
			most = maxf(most, puck.trail[i].distance_to(puck.trail[i + 1]))
		var fair := maxf(v0.length(), puck.vel.length()) * STEP / (puck.trail.size() - 1) * 1.5 + 0.02
		if most > fair and why != "carry":
			_h("trailjump_" + why, most)


## What the view is shown of a step in which something turned the puck: to where it was met, then on from there.
func _trail_via(before: Vector2, via: Vector2, along: float) -> void:
	var from_height := puck.trail[0].y
	var shown := PackedVector3Array()
	along = clampf(along, 0.0, 1.0)
	for i in PuckMotion.PARTS + 1:
		var share := float(i) / PuckMotion.PARTS
		var spot := before.lerp(via, share / along) if share < along else via.lerp(puck_at(), (share - along) / maxf(1.0 - along, 0.001))
		shown.append(Vector3(spot.x, lerpf(from_height, puck.pos.y, share), spot.y))
	shown[PuckMotion.PARTS] = puck.pos
	puck.trail = shown


## The way he is about to send it.
func _sends(man: Man, what: String) -> Vector2:
	if what == "shoot":
		return (net_of(1 - man.side) - puck_at()).normalized()
	if what == "pass" and man.do_to:
		return (man.do_to.pos + man.do_to.vel * 0.3 - puck_at()).normalized()
	return Vector2(dir(man.side), 0)


func _bin(man: Man) -> String:
	return "h%d" % clampi(int(man.hands / 10.0) * 10, 50, 90)


func _audit_carry(man: Man, touched: int) -> void:
	var d := puck_at().distance_to(man.stick)
	_n("carry_steps")
	_h("carry_gap", d)
	_n("carrysec_" + _bin(man), STEP)
	_h("carry_touch_parts", touched)
	if touched > 0:
		_n("carry_touch_steps")
		if _run_gap > 0:
			_h("gap_run", _run_gap * STEP)
		_run_gap = 0
		_run_touch += 1
	else:
		if _run_touch > 0:
			_h("touch_run", _run_touch * STEP)
		_run_touch = 0
		_run_gap += 1
	if man.on_blade:
		_n("carry_cupped_steps")
	if man.glides:
		_n("carry_glide_steps")
	var pace := man.vel.length()
	var way := man.vel / pace if pace > 0.5 else man.facing
	var along := man.accel.dot(way)
	var across := (man.accel - way * along).length()
	_h("man_spin", absf(man.spin))
	_h("man_brake", -along)
	_h("man_cut", across)
	var hard := absf(man.spin) > 5.0 or (along < -4.0 and pace > 2.0) or across > 8.5
	_n("hard_steps" if hard else "easy_steps")
	if d < BLADE_ROUND + 0.04:
		_n("hard_glued" if hard else "easy_glued")
	if hard:
		_h("hard_gap", d)
	_h("carry_rel_speed", (puck_speed() - man.vel).length())


# --- Stops and starts ---

## How long before a faceoff the linesman has picked the puck up.
const FETCHED := 3.0


func _set_faceoff(spot: Vector2, wait: float, puck_stays := false) -> void:
	if law.stops_attempt(): # RULES
		return
	if law.has_fouls():
		# PENALTIES: whatever was waiting for a whistle is called now, and moves the faceoff.
		var after := pens.stopped(self, spot, wait)
		spot = after[0]
		wait = after[1]
	phase = Phase.WAIT
	# Nobody drops a puck with half a stick lying about.
	_wait = maxf(wait, sticks.clearing())
	_patience = 6.0
	_spot = spot
	owner = null
	_passer = null
	_target = null
	_shot = {}
	_last = null
	_zone = 0
	_delayed = -1
	# After a goal it drops down the mesh. Otherwise it is dead where it is, until the linesman has fetched it.
	_a_goalie_froze = _a_frozen
	if AUD and puck.vel.length() > 1.0 and not puck_stays:
		_n("stops_dead_" + ("offside" if _slides else ("freeze" if _a_frozen else "other")))
		_h("stops_dead_speed", puck.vel.length())
	_a_frozen = false
	if not (FIX.has("slide") and _slides):
		puck.vel = puck.vel * 0.5 if puck_stays else Vector3.ZERO
	_slides = false
	law.at_stop(spot) # RULES
	# The visitors first: the home coach sees who they send.
	for i: int in [1, 0]:
		var side := sides[i]
		if law.may_change(i) and not side.swaps.is_empty(): # RULES
			# In the middle of a change: now they can all go.
			side.swaps.clear()
			_put_on(side)
			continue
		if not law.may_change(i) or law.next_shift(i): # RULES
			_put_on(side)
			continue
		# Fresh legs at every whistle, if the ones out there have been on a while.
		if coach.by_man(i):
			coach.turn(i, true)
			_put_on(side)
			continue
		var lines_for := coach.shift_length(i, false) * 0.6
		var pairs_for := coach.shift_length(i, true) * 0.55
		if coach.shift_of(i, side.lines[side.line]) > lines_for and not sticks.plays_on(self, side.lines[side.line], lines_for):
			side.line = coach.next_line(i, true, spot)
		if coach.shift_of(i, side.pairs[side.pair]) > pairs_for and not sticks.plays_on(self, side.pairs[side.pair], pairs_for):
			side.pair = coach.next_pair(i)
		_put_on(side)


func _faceoff_place(man: Man) -> Vector2:
	var special := law.place(man) # RULES
	if special.is_finite():
		return special
	var back := -dir(man.side)
	match man.role:
		"C": return _spot + Vector2(back * 0.7, 0)
		"LW": return _spot + Vector2(back * 1.2, -dir(man.side) * 4.5)
		"RW": return _spot + Vector2(back * 1.2, dir(man.side) * 4.5)
		"LD": return _spot + Vector2(back * 5.5, -dir(man.side) * 2.5)
		"RD": return _spot + Vector2(back * 5.5, dir(man.side) * 2.5)
	return net_of(man.side) + Vector2(dir(man.side) * 0.9, 0)


func _lined_up() -> bool:
	for man in men:
		if not man.leaving and (man.bare or man.pos.distance_to(MatchDirector.inside_rink(_faceoff_place(man), 0.6)) > 1.3):
			return false
	return true


func _line_up() -> void:
	for man in men:
		if man.covering:
			# He lies on it until the linesman comes for it.
			man.want = Vector2.ZERO
			continue
		if sticks.fetches(self, man):
			continue
		var place := MatchDirector.inside_rink(_faceoff_place(man), 0.6)
		# Nobody races to a faceoff: they coast over.
		_go(man, place, pens.pace(man, 4.2)) # PENALTIES
		man.look = _spot - man.pos


func _drop() -> void:
	sticks.at_drop(self)
	if law.drops(): # RULES
		return
	phase = Phase.PLAY
	_dropped_at = clock
	_free_for = 0.0
	owner = null
	var centres: Array[Man] = []
	for side in sides:
		for man in side.on:
			if man.role == "C":
				centres.append(man)
	var winner := _rng.randi() % 2
	if centres.size() == 2:
		var edge := (centres[0].player.rating("faceoffs") - centres[1].player.rating("faceoffs")) * 0.004
		winner = 0 if _rng.randf() < 0.5 + edge else 1
	stats["faceoffs"][winner] += 1
	# Drawn back towards his defenders, not always cleanly.
	var way := Vector2(-dir(winner), _rng.randf_range(-0.8, 0.8)).normalized()
	puck.launch(Vector3(_spot.x, 0, _spot.y), Vector3(way.x, 0, way.y) * _rng.randf_range(4.0, 8.0))
	if AUD and puck.trail.size() >= 2 and puck.trail[puck.trail.size() - 1].distance_to(puck.pos) > 0.3:
		_n("drop_shows_stale_trail")
		_h("drop_stale_trail_far", puck.trail[puck.trail.size() - 1].distance_to(puck.pos))
	if FIX.has("trail"):
		# The view is shown where it is now, not where the last whistle found it.
		puck.trail = PackedVector3Array([puck.pos, puck.pos])
	_note("faceoff", winner, centres[winner] if centres.size() == 2 else null)
	if centres.size() == 2:
		if AUD:
			_h("drop_winner_blade_to_puck", centres[winner].stick.distance_to(_spot))
			if centres[winner].stick.distance_to(_spot) > 0.25:
				_n("drop_moves_untouched")
		if FIX.has("draw"):
			# His blade is what draws it back.
			centres[winner].sweep = way * 0.55
			centres[winner].sweep_until = clock + 0.28
	for man in men:
		man.busy_until = clock + (0.0 if man.role != "C" else 0.25)
		man.think_at = clock


func _end_period() -> void:
	law.end_period() # RULES


## Offside: the puck has to be the first over the blue line. A man in there ahead of it stops the play as soon as his
## side has the puck, unless they have all come back out first.
func _offside() -> void:
	if phase != Phase.PLAY:
		return
	var was := _zone
	# The line is a foot wide and belongs to the zone the puck is in: it has to be all the way over to go in or come out.
	if absf(puck.pos.x) > BLUE + 0.19:
		_zone = int(signf(puck.pos.x))
	elif absf(puck.pos.x) < BLUE - 0.19:
		if _zone != 0:
			_left_at = clock
			_left_by = owner
			# It is out: everybody who was attacking in there sees it at once and has to get out too.
			for man in sides[0 if dir(0) * _zone > 0.0 else 1].on:
				man.looks_at = minf(man.looks_at, clock + clampf(0.15 - 0.08 * man.decides, 0.03, 0.35))
		_zone = 0
	if _delayed >= 0:
		if _zone == 0 or not _in_ahead(_delayed, null):
			_delayed = -1
		elif owner and owner.side == _delayed and puck_at().distance_to(owner.stick) < 0.4:
			_call_offside(_delayed)
		return
	if _zone == 0 or _zone == was:
		return
	var side := 0 if dir(0) * _zone > 0.0 else 1
	var by := owner if owner else _last
	if by == null or by.side != side or not _in_ahead(side, owner):
		return
	if owner and puck_at().distance_to(owner.stick) < 0.4:
		_call_offside(side)
	else:
		# Nobody has touched it in there yet: the linesman's arm is up, and they can still all get out.
		_delayed = side
		stats["delayed"] = int(stats.get("delayed", 0)) + 1


## Whether any skater of this side, other than the one bringing the puck, is over the far blue line.
func _in_ahead(side: int, but: Man) -> bool:
	for man in sides[side].on:
		if man != but and man.role != "G" and man.pos.x * dir(side) > BLUE + 0.3:
			return true
	return false


func _call_offside(side: int) -> void:
	stats["offsides"][side] += 1
	var deep := 0.0
	var who: Man
	for man in sides[side].on:
		if man != owner and man.role != "G" and man.pos.x * dir(side) - BLUE > deep:
			deep = man.pos.x * dir(side) - BLUE
			who = man
	var key := "off_" + ("carry" if owner and _delayed < 0 else "touch") + ("_re" if clock - _left_at < 4.0 else "") + ("_leaving" if who and who.leaving else "") + ("_deep" if deep > 2.0 else "")
	stats[key] = int(stats.get(key, 0)) + 1
	if OS.get_cmdline_user_args().has("trace") and owner:
		var f := dir(side)
		var line := "OFF t=%.1f left %.1fs ago by %s; owner %s x=%.1f vx=%.1f had %.1fs doing=%s want=(%.1f,%.1f) roll=%.2f lim=%.2f held=%s puckx=%.2f |" % [clock, clock - _left_at, (_left_by.role + ("*" if _left_by.side != side else "")) if _left_by else "-", owner.role, owner.pos.x * f - BLUE, owner.vel.x * f, clock - owner.got_at, owner.doing, owner.want.x * f, owner.want.y, float(hash([owner.player.id, int(owner.got_at * 10.0)]) % 100) / 100.0, clampf(0.06 - 0.06 * owner.decides, 0.0, 0.2), str(_dbg_holds), puck.pos.x * f - BLUE]
		for man in sides[side].on:
			if man != owner and man.role != "G":
				line += " %s %.1f v%.1f%s" % [man.role, man.pos.x * f - BLUE, man.vel.x * f, "L" if man.leaving else ""]
		print(line)
	if clock - _left_at < 4.0:
		var k2 := "re_" + ("same" if _left_by == owner else ("mate" if _left_by and _left_by.side == side else ("foe" if _left_by else "loose"))) + ("_quick" if clock - _left_at < 1.0 else "") + "_" + (who.role if who else "?") + ("_held" if owner and owner.doing != "" else "")
		stats[k2] = int(stats.get(k2, 0)) + 1
	stats["off_since_drop"] = float(stats.get("off_since_drop", 0.0)) + (1.0 if clock - _dropped_at < 4.0 else 0.0)
	_note("offside", side, null)
	_slides = true
	_whistle(Vector2(dir(side) * (BLUE - 2.0), puck.pos.z))


## A puck that lies dead where nobody gets a stick on it: against the goalie's post, or under two men on the boards. The
## goalie covers it or sweeps it out, a man kicks it loose with his skate, and if it is still jammed the referee blows it dead.
var _stuck_at := Vector2.ZERO
var _stuck_for := 0.0
func _settle_stuck_puck() -> void:
	var at := puck_at()
	if at.distance_to(_stuck_at) > 0.25 or puck.pos.y > 0.3 or law.in_shootout():
		_stuck_at = at
		_stuck_for = 0.0
		return
	_stuck_for += STEP
	if _stuck_for < 1.5:
		return
	if owner == null:
		for side in sides:
			var goalie := side.goalie
			if not goalie in side.on or goalie.pos.distance_to(at) > 1.0:
				continue
			for other in sides[1 - goalie.side].on:
				if other.pos.distance_to(at) < 4.0:
					stats["freezes"] += 1
					stats["covers"] = int(stats.get("covers", 0)) + 1
					goalie.covering = true
					_note("reaches", goalie.side, goalie, {"move": "save"})
					_whistle(goalie.pos)
					_stuck_for = 0.0
					return
			puck.vel = Vector3(dir(goalie.side) * 3.0, 0, 0)
			_last = goalie
			stats["swept_out"] = int(stats.get("swept_out", 0)) + 1
			_stuck_for = 0.0
			return
	elif owner.role != "G" and at.distance_to(owner.stick) > CONTACT and at.distance_to(owner.pos) < 1.2 and _stuck_for < 1.5 + STEP * 1.5:
		# Along the boards, the way his side is going, and off them a little.
		var man := owner
		var off := MatchDirector.inside_rink(at, 1.5) - at
		var way := (Vector2(dir(man.side), 0) + off.normalized() * 0.4).normalized()
		_release(man, 0.0)
		puck.vel = Vector3(way.x, 0, way.y) * 3.5
		stats["kicked_loose"] = int(stats.get("kicked_loose", 0)) + 1
		return
	if _stuck_for < 4.0:
		return
	# Still there. With both sides on it, it is a faceoff.
	var on_it := [false, false]
	for man in men:
		if man.pos.distance_to(at) < 2.0 and not man.leaving:
			on_it[man.side] = true
	if on_it[0] and on_it[1] or _stuck_for > 7.0:
		stats["jammed"] = int(stats.get("jammed", 0)) + 1
		_whistle(at)
		_stuck_for = 0.0


func _whistle(spot: Vector2) -> void:
	_never_got_there()
	# The nearest faceoff dot in that end.
	var end := signf(spot.x) if absf(spot.x) > BLUE else 0.0
	var dot := Vector2(end * MatchDirector.END_DOT.x, signf(spot.y if spot.y != 0.0 else 1.0) * 6.7) if end != 0.0 else Vector2(signf(spot.x) * 6.1, signf(spot.y if spot.y != 0.0 else 1.0) * 6.7)
	_set_faceoff(dot, 6.0)


func _change_lines() -> void:
	for i in 2:
		_swap(i)
	if law.changes(): # RULES
		return
	# On the fly: when his line has been out long enough and the puck is far from their own net.
	for i in 2:
		if not sides[i].swaps.is_empty():
			continue
		if pens.changes(self, i): # PENALTIES
			continue
		var side := sides[i]
		var away := puck_at().x * dir(i) > -4.0 and (owner == null or owner.side == i)
		# Never in the middle of a pass or a shot, or while the carrier is about to make one.
		if not away or _passer != null or not _shot.is_empty() or (owner and owner.doing != ""):
			continue
		# Nor while a loose puck is on its way into their end.
		if owner == null and puck_speed().x * dir(i) < -2.0:
			continue
		if coach.by_man(i):
			if coach.turn(i):
				_change_over(side)
			continue
		var changed := false
		var lines_for := coach.shift_length(i, false)
		var pairs_for := coach.shift_length(i, true)
		if coach.shift_of(i, side.lines[side.line]) > lines_for and not (owner in (side.lines[side.line] as Array)) and not sticks.plays_on(self, side.lines[side.line], lines_for):
			side.line = coach.next_line(i)
			changed = true
		if coach.shift_of(i, side.pairs[side.pair]) > pairs_for and not (owner in (side.pairs[side.pair] as Array)) and not sticks.plays_on(self, side.pairs[side.pair], pairs_for):
			side.pair = coach.next_pair(i)
			changed = true
		if changed:
			_change_over(side)


# --- Thinking ---

## A puck at his skates, against the boards, is closer than his blade can get: he backs off it.
func _makes_room() -> void:
	if owner == null or owner.role == "G" or owner.on_blade or clock - owner.touched < 0.5 or puck_speed().length() > 1.0:
		return
	var off := owner.pos - puck_at()
	if off.length() < 0.75:
		owner.want = (off.normalized() if off.length() > 0.01 else -owner.facing) * 1.6
		owner.look = -off


func _think() -> void:
	var at := puck_at()
	var has := owner.side if owner else (_passer.side if _passer else -1)
	# The nearest of each side to a puck that is nobody's.
	var chasers: Array[Man] = [null, null]
	if owner == null:
		for i in 2:
			var best := INF
			for man in sides[i].on:
				if man.role == "G" or man.busy_until > clock + 0.3 or man.bare or man.heads_off:
					continue
				var time := _time_to(man, at + puck_speed() * 0.4)
				if man == _target:
					time *= 0.4
				if time < best:
					best = time
					chasers[i] = man
		# The last man back doesn't go up ice after a puck he may not win: lose that race and they are in alone. He
		# leaves it to a forward and backs off, unless he reads it wrong.
		for i in 2:
			var last := chasers[i]
			var rival := chasers[1 - i]
			if FIX.get("lastman", 0.0) <= 0.0 or _passer != null or last == null or rival == null or last == _target or not last.role in ["LD", "RD"] or at.x * dir(i) < -BLUE:
				continue
			var home := net_of(i)
			var is_last := true
			for mate in sides[i].on:
				if mate != last and mate.role != "G" and mate.down <= 0.0 and mate.pos.distance_to(home) < last.pos.distance_to(home) + 1.0:
					is_last = false
			var there := at + puck_speed() * 0.4
			if not is_last or _time_to(last, there) < _time_to(rival, there) * clampf(0.75 + 0.1 * last.defends, 0.55, 0.95) \
					or _rng.randf() < clampf(0.1 - 0.1 * last.defends, 0.0, 0.35) * STEP * 4.0:
				continue
			var best := INF
			for man in sides[i].on:
				if man.role == "G" or man == last or man.busy_until > clock + 0.3 or man.bare:
					continue
				var time := _time_to(man, there)
				if time < best:
					best = time
					chasers[i] = man
			stats["backs_off"] = int(stats.get("backs_off", 0)) + 1
	for i in 2:
		var side := sides[i]
		var attacking := has == i or (has == -1 and chasers[i] != null and chasers[1 - i] != null and _time_to(chasers[i], at) < _time_to(chasers[1 - i], at))
		var marked := {}
		var presser: Man
		if not attacking and owner:
			var nearest := INF
			for man in side.on:
				# A defenseman doesn't leave his end to chase a carrier far up the ice when a forward could.
				var far_off := man.pos.distance_to(owner.pos) * (1.7 if man.role in ["LD", "RD"] and owner.pos.distance_to(net_of(i)) > 30.0 else 1.0)
				# In their end he only goes at a carrier he is already on top of: a pinch, not a chase.
				if FIX.get("holds", 0.0) > 0.0 and man.role in ["LD", "RD"] and (owner.pos.x - net_of(i).x) * dir(i) > GOAL_LINE + BLUE and far_off > 3.5 * 1.7:
					far_off *= 2.0
				far_off = LiveSense.stays_on(self, man, far_off)
				if man.role != "G" and man.down <= 0.0 and far_off < nearest and not man.heads_off:
					nearest = far_off
					presser = man
		minds[i]["presser"] = presser
		# Nobody between the carrier and their net: whoever can get there soonest leaves his man and gets in the way.
		var helper: Man
		if presser and owner.role != "G" and owner.pos.distance_to(net_of(i)) < 36.0:
			var net := net_of(i)
			var gap := owner.pos.distance_to(net)
			var open := true
			for man in side.on:
				if man.role != "G" and man.down <= 0.0 and man.pos.distance_to(net) < gap - 0.3 \
						and Geometry2D.get_closest_point_to_segment(man.pos, owner.pos, net).distance_to(man.pos) < 2.2:
					open = false
			if open:
				var spot := _between(owner, net)
				var soonest := INF
				for man in side.on:
					if man.role == "G" or man.down > 0.0 or man.heads_off or man == presser and gap > 12.0:
						continue
					# It is a defender's job before it is a forward's.
					# It is a defender's job before it is a forward's, and the ones who read the game are there sooner.
					var time := _time_to(man, spot) * (1.0 if man.role in ["LD", "RD"] else 1.4) * (1.0 - 0.12 * man.defends)
					if time < soonest:
						soonest = time
						helper = man
				stats["open_lane"] = int(stats.get("open_lane", 0)) + 1
		var jobs := {} if attacking or not coach.is_even(i) else LiveSense.jobs(self, i, presser, helper, chasers[i])
		# Whoever isn't looking up this step still has his man, and the others have to know it.
		for man in side.on:
			if man.role != "G" and man != owner and man != chasers[i] and man != _target and clock < man.looks_at and man.marks:
				marked[man.marks] = true
		for man in side.on:
			if man.role != "G" and man != owner and man != chasers[i] and man != _target:
				# Nobody follows every twitch of the puck. He looks up, makes up his mind and skates, and sharp readers
				# of the game look up sooner. A sudden change of the play finds him still doing the last thing.
				if clock < man.looks_at:
					if man.marks:
						marked[man.marks] = true
					continue
				man.looks_at = clock + clampf(0.28 - 0.08 * man.reads, 0.15, 0.45) * _rng.randf_range(0.6, 1.3) * (0.6 if man == presser else 1.0)
				man.marks = null
			man.look = Vector2.ZERO
			man.on_puck = man == presser or owner == null and (man == chasers[i] or man == _target)
			if man.role == "G":
				_mind_net(man)
			elif man.heads_off and man != owner and man != _target:
				_go(man, _bench_spot(man), man.top() * 0.9)
			elif _delayed == i and (man.pos.x * dir(i) > BLUE - 0.5 or man == owner or man == chasers[i]):
				# In there ahead of the puck: he gets back out over the line before anything else. Nobody goes in after it.
				_go(man, Vector2((BLUE - 2.0) * dir(i), man.pos.y), man.top())
				man.look = at - man.pos
			elif man == owner:
				_carry(man)
			elif sticks.directs(self, man, attacking):
				pass
			elif owner and owner.side != i and owner.doing == "shoot" and owner.swings and man != presser and _gets_in_front(man):
				pass
			elif owner == null and ShotChoice.waits_for_it(self, man):
				pass
			elif owner == null and (man == chasers[i] or man == _target):
				_chase(man)
			elif pens.directs(self, man, attacking, man == presser, man == helper): # PENALTIES
				pass
			elif coach.directs(man, attacking, presser, helper):
				pass
			elif attacking and ShotChoice.goes_in_front(self, man):
				pass
			elif attacking:
				_get_open(man)
			elif man == helper:
				_help(man)
			elif man == presser:
				_press(man)
			else:
				_cover(man, marked, presser, jobs)


## Someone is winding up. Those near his line to the net who are ready to take one get in its way.
func _gets_in_front(man: Man) -> bool:
	var from := puck_at()
	var net := net_of(man.side)
	var near := Geometry2D.get_closest_point_to_segment(man.pos, from, net)
	var off := near.distance_to(man.pos)
	if off > 1.8 + 2.6 * man.blocks or near.distance_to(from) < 0.9 or near.distance_to(net) < 1.8:
		return false
	# He makes up his mind once for each shot.
	if float(hash([man.player.id, int(owner.do_at * 20.0)]) % 1000) / 1000.0 > man.blocks * 1.35:
		return false
	man.want = ((near - man.pos) / 0.12).limit_length(man.top())
	man.look = from - man.pos
	return true


func _time_to(man: Man, there: Vector2) -> float:
	var gap := there - man.pos
	var distance := gap.length()
	if distance < 0.01:
		return 0.0
	# Already going that way helps. Going the other way costs.
	return distance / maxf(man.top() * 0.75 + man.vel.dot(gap / distance) * 0.35, 2.0)


func _go(man: Man, there: Vector2, pace: float, stops := true) -> void:
	var offset := Skating.round_net(man.pos, there, 1.5) - man.pos
	var distance := offset.length()
	var speed := minf(pace, man.top())
	if stops:
		speed = minf(speed, minf(distance * 1.8, sqrt(9.0 * distance)))
	man.want = Skating.curve(man.vel, offset, speed, 1.0, man.grip()) if distance > 0.05 else Vector2.ZERO


## After a puck that is loose or coming to him: to where it will be when he gets there.
func _chase(man: Man) -> void:
	if law.races(man): # RULES
		return
	var at := puck_at()
	var speed := puck_speed()
	var soon := clampf(_time_to(man, at), 0.05, 1.2)
	var there := MatchDirector.inside_rink(at + speed * soon * 0.8, 0.5)
	if man == _target and speed.length() > 3.0:
		# He meets a pass on its line.
		var way := speed.normalized()
		there = at + way * maxf((man.pos - at).dot(way), 0.0)
		if man.vel.length() < 3.0 and there.distance_to(at) > 4.0:
			# Standing still for it, he steps to the puck and doesn't wait for it.
			there -= way * minf(1.5, there.distance_to(at) * 0.15)
	var forward := dir(man.side)
	if _last and _last.side == man.side and at.x * forward < BLUE and (at.x + speed.x * 0.25) * forward < BLUE:
		# His own side's puck hasn't crossed the line yet: nor does he.
		there.x = minf(there.x * forward, BLUE - 1.5 - maxf(man.vel.x * forward, 0.0) * 0.3) * forward
	if at.x * forward < BLUE and at.x * forward > BLUE - 6.0 and _in_ahead(man.side, man):
		# Mates are still in there: he takes it well short of the line, or lets it go.
		there.x = minf(there.x * forward, BLUE - 2.8 - maxf(man.vel.x * forward, 0.0) * 0.4) * forward
	var offset := there - man.facing * 0.8 - man.pos
	man.want = (speed * 0.5 + offset * 3.0).limit_length(man.top()) if offset.length() < 3.0 else Skating.curve(man.vel, offset, man.top(), 1.0, man.grip())
	man.look = at - man.pos


## How good a place is to have the puck, from 0 to about 0.4: how likely a shot from there goes in.
func chance_from(spot: Vector2, side: int) -> float:
	var net := net_of(1 - side)
	var gap := net - spot
	var distance := gap.length()
	if gap.x * dir(side) < 0.3:
		return 0.004
	# The net looks narrower from the side.
	var open := absf(gap.x) / distance
	return 0.36 * exp(-distance / 7.5) * pow(open, 1.3) + 0.004


## How near the nearest opponent is to him, in metres.
func _room(man: Man) -> float:
	var nearest := 99.0
	for other in sides[1 - man.side].on:
		if other.role != "G":
			nearest = minf(nearest, other.pos.distance_to(man.pos))
	return nearest


## How likely a pass from here gets to someone there, from 0 to 1: nobody close to its line, and not too far.
func _lane(from: Vector2, to: Vector2, side: int) -> float:
	var distance := from.distance_to(to)
	var open := 1.0
	for other in sides[1 - side].on:
		var along := (other.pos - from).dot((to - from) / maxf(distance, 0.01))
		if along < 0.6 or along > distance + 0.5:
			continue
		var near := Geometry2D.get_closest_point_to_segment(other.pos, from, to).distance_to(other.pos)
		# The further along, the more time he has to step into it.
		var covers := (0.5 if other.role == "G" or other.bare else other.body.reach) + along * 0.11
		open = minf(open, smoothstep(covers * 0.45, covers * 1.6, near))
	return open * clampf(1.25 - distance / 38.0, 0.25, 1.0)


## How clear the way to the net is for a shot, from 0 to 1: skaters standing in it, not the goalie.
func _shot_lane(from: Vector2, side: int) -> float:
	var net := net_of(1 - side)
	var open := 1.0
	for other in sides[1 - side].on:
		if other.role == "G" or (other.pos - from).dot(net - from) < 0.0:
			continue
		var near := Geometry2D.get_closest_point_to_segment(other.pos, from, net).distance_to(other.pos)
		open = minf(open, smoothstep(0.3, 1.15, near / other.body.width))
	return open


func _carry(man: Man) -> void:
	var forward := dir(man.side)
	var net := net_of(1 - man.side)
	var room := _room(man)
	var ahead := man.pos.x * forward
	# Where he skates with it.
	var there := net - Vector2(forward * 5.5, -signf(man.pos.y) * 2.0)
	if ahead > GOAL_LINE - 9.0 and absf(man.pos.y) > 6.0:
		# Low on the wall: he cuts to the front of the net.
		there = net - Vector2(forward * 3.5, -signf(man.pos.y) * 2.5)
	elif ahead < BLUE + 2.0:
		# Up the ice, where there is the most room.
		var best := -INF
		for turn: float in [0.0, 0.55, -0.55, 1.1, -1.1]:
			var way := Vector2(forward, 0).rotated(turn)
			var spot := MatchDirector.inside_rink(man.pos + way * 7.0, 1.2)
			var free := 99.0
			for other in sides[1 - man.side].on:
				free = minf(free, Geometry2D.get_closest_point_to_segment(other.pos, man.pos, spot).distance_to(other.pos))
			var worth := minf(free, 5.0) + (spot.x - man.pos.x) * forward * 0.45 - absf(turn) * 0.4
			if worth > best:
				best = worth
				there = spot
	if ahead > BLUE and man.role in ["LD", "RD"]:
		# A defender stays up high with it and walks the line.
		there = Vector2(forward * (BLUE + 3.0), man.pos.y * 0.5)
	var pace := man.top() * (0.86 + (man.hands - 60.0) * 0.002)
	if ahead < GOAL_LINE - 3.0 and man.pos.y * man.round_by < -4.0 or ahead < BLUE:
		# Out the far side, or out of there altogether.
		man.round_by = 0.0
	if ahead > BLUE and ((man.round_by != 0.0 and ahead > GOAL_LINE - 3.0) or (_shot_lane(man.pos, man.side) < 0.5 and man.pos.distance_to(net) > 4.0)):
		# Somebody is in his way: he takes it wide and down the wall, and waits for something to open.
		# He keeps his feet moving one way: down the wall, behind the net and out the other side.
		if man.round_by == 0.0:
			man.round_by = signf(man.pos.y) if absf(man.pos.y) > 0.5 else man.hand
		var wall := man.round_by
		if ahead < GOAL_LINE - 1.0 and absf(man.pos.y) < 9.0:
			there = Vector2(forward * (GOAL_LINE - 2.0), wall * 10.5)
		elif ahead < GOAL_LINE + 0.6:
			there = Vector2(forward * (GOAL_LINE + 2.2), wall * 3.0)
		else:
			there = Vector2(forward * (GOAL_LINE - 4.0), -wall * 7.0) if man.pos.y * wall < 1.5 else Vector2(forward * (GOAL_LINE + 2.2), 0)
		pace *= 0.88
	var holds := false
	if _in_ahead(man.side, man) and float(hash([man.player.id, int(man.got_at * 10.0)]) % 100) / 100.0 >= clampf(0.06 - 0.06 * man.decides, 0.0, 0.2):
		if _zone * forward > 0.0:
			# In with his mates: he doesn't take it back out over the line.
			if ahead < BLUE + 2.0:
				there.x = maxf(there.x * forward, BLUE + 3.0) * forward
		elif ahead > BLUE - 4.5 - maxf(man.vel.x * forward, 0.0) * 0.9:
			# A mate is still in there: he holds up short of the line and goes along it until they are out.
			there = Vector2(forward * (BLUE - 3.5), man.pos.y - (signf(man.pos.y) if absf(man.pos.y) > 0.5 else man.hand) * 6.0)
			holds = true
	var rush := LiveRush.plan(self, man)
	var goes_in := LiveRush.way(self, man, rush)
	if goes_in.is_finite() and not holds:
		there = Vector2(goes_in.x, goes_in.y)
		pace = man.top() * goes_in.z
	var special := law.carry_way(man) # RULES
	if special.is_finite():
		there = special
		pace = man.top() * law.pace()
		holds = false
	_dbg_holds = holds
	var post := pens.holds_post(self, man, room) # PENALTIES
	if post != Vector2.INF:
		there = post
		pace *= 0.6
		holds = true
	if FIX.has("wary") and not holds and man.doing == "" and _minds_check(man, (there - man.pos).normalized()):
		there = MatchDirector.inside_rink(man.pos + man.slip * 6.0, 0.9)
		pace = man.top()
	_go(man, there, pace, holds)
	if post != Vector2.INF:
		holds = false
	if holds:
		# He turns away from the line, to keep the puck on his stick short of it.
		man.look = Vector2(-forward, signf(there.y - man.pos.y) * 0.8)
		if ahead > BLUE - 2.4:
			man.want = Vector2(-forward * man.top() * 0.7, signf(there.y - man.pos.y) * man.top() * 0.5)
	if man.doing != "" and man.swings:
		# He glides through his swing.
		man.want = man.vel
	elif puck_at().distance_to(_blade(man)) > 0.85:
		# First he gets back on top of it.
		_chase(man)
	if man.doing != "":
		if not man.swings and puck_at().distance_to(man.stick) > CONTACT:
			# He needs his stick on it first.
			man.do_at = maxf(man.do_at, clock + man.lead)
			return
		if FIX.has("turnfirst") and not man.swings and clock >= man.swing_at and not TurnFirst.is_round(self, man, man.doing):
			# He turns round to it first.
			stats["turns_first"] = float(stats.get("turns_first", 0.0)) + STEP
			if clock > man.turns_by:
				man.doing = ""
				man.back_move = false
				man.think_at = clock + 0.1
				stats["never_round"] = int(stats.get("never_round", 0)) + 1
				return
			if man.back_move and absf(TurnFirst.round_to(self, man, man.doing)) > TurnFirst.BACK_SIDE.y:
				man.back_move = false
			man.do_at = maxf(man.do_at, clock + man.lead)
			return
		if not man.swings and clock >= man.swing_at and not ShotChoice.is_set(self, man):
			# For a slap shot he lays it where he will hit it before he draws his stick back.
			man.do_at = clock + man.lead
		elif not man.swings and clock >= man.swing_at:
			man.swings = true
			man.swung_at = clock
			man.do_at = clock + man.lead
			# One last touch, to where he will strike it.
			man.touch_at = clock
		if man.swings and not man.wound and (man.doing != "shoot" or man.do_at - clock < ShotChoice.STRIKES_AT + 0.01):
			# A long wind-up starts from standing still, a quick one is already on its way.
			man.wound = true
			if not man.back_move:
				_note("winds", man.side, man, {"move": ("slap" if man.kind == "slap" else "wrist") if man.doing == "shoot" else "pass", "in": man.do_at - clock})
			elif man.doing == "shoot" and ShotSweep.is_on():
				_note("winds", man.side, man, {"move": "backhand", "in": man.do_at - clock})
		if clock >= man.do_at:
			var what := man.doing
			man.doing = ""
			if not _slaps_now(man, what) and puck_at().distance_to(man.stick) > BLADE_ROUND + 0.12 and clock < man.do_at + 0.3:
				# Still bringing his blade through to it.
				man.doing = what
				return
			if FIX.has("aim") and not _slaps_now(man, what) and (puck_at() - man.stick).dot(_sends(man, what)) < 0.0 and clock < man.do_at + 0.3:
				# His blade isn't behind it yet.
				man.doing = what
				_n("waits_for_blade")
				return
			if (puck_at() - man.pos).dot(man.facing) < -0.3 or puck_at().distance_to(_blade(man) if _slaps_now(man, what) else man.stick) > (0.5 if _slaps_now(man, what) else BLADE_ROUND + 0.12):
				# It isn't where he swung.
				man.think_at = clock + 0.2
				stats["whiffs"] = int(stats.get("whiffs", 0)) + 1
				var missed := "whiffs_" + ((man.kind + ("_once" if man.once else "")) if what == "shoot" else what)
				stats[missed] = int(stats.get(missed, 0)) + 1
				return
			if what == "shoot" and not law.net_empty(1 - man.side) and chance_from(puck_at(), man.side) < 0.025 and _rng.randf() > clampf(0.25 - 0.25 * man.decides, 0.0, 0.6):
				# He has carried it past where there was anything to shoot at.
				man.think_at = clock + 0.1
				stats["held_shots"] = int(stats.get("held_shots", 0)) + 1
				return
			if what == "pass" and _lane(puck_at(), man.do_to.pos + man.do_to.vel * 0.3, man.side) < 0.25 and _rng.randf() < clampf(0.6 + 0.3 * man.decides, 0.1, 0.95):
				# Somebody has stepped into the lane while he was drawing it back: he holds on to it.
				man.think_at = clock + 0.15
				stats["held_passes"] = int(stats.get("held_passes", 0)) + 1
				return
			if FIX.has("turnfirst") and absf(TurnFirst.round_to(self, man, what)) > (TurnFirst.BACK_SIDE.y if man.back_move else TurnFirst.LEAVES):
				# It would have to go out behind him by now: he holds on to it and comes round.
				man.think_at = clock + 0.1
				stats["kept_it"] = int(stats.get("kept_it", 0)) + 1
				return
			_a_what = what
			match what:
				"shoot": _shoot(man)
				"pass": _pass(man, man.do_to)
				"dump": _dump(man)
		return
	if clock < man.think_at:
		return
	man.think_at = clock + (THINK - 0.05 * man.decides) * _rng.randf_range(0.7, 1.3)
	if LiveRush.decides(self, man, rush):
		man.wants_once = false
		return
	if pens.clears(self, man, room): # PENALTIES
		_set_to(man, "dump", null, 0.21)
		return
	if law.decides(man): # RULES
		return
	if pens.moves_it(self, man, room): # PENALTIES: a power play works it round
		return
	if coach.sends_it_in(man, ahead, room) and law.may_dump(man):
		_set_to(man, "dump", null, 0.21)
		return
	# A shot?
	var odds := chance_from(puck_at(), man.side)
	var in_zone := ahead > BLUE
	var lane := _shot_lane(puck_at(), man.side)
	var blocked := 1.0 - float(man.shot["lane"]) * (1.0 - lane)
	var shoots := clampf(ShotChoice.appetite(self, man, (odds - 0.012) * SHOOTS, odds, lane) * (1.0 + 0.5 * man.player.tendency("shoot")) * float(man.shot["volume"]), 0.0, 0.7) if in_zone else 0.0
	if in_zone and odds > 0.03:
		shoots = maxf(shoots, float(man.shot["floor"]))
	if in_zone and man.role in ["LD", "RD"] and ahead < BLUE + 9.0:
		# From the point he lets it go when he can see the net.
		shoots = maxf(shoots, 0.15)
	if room < 1.6:
		shoots *= float(man.shot["pressed"])
	shoots *= law.shot_appetite(odds) # RULES
	shoots *= coach.shoots(man)
	if in_zone and _rng.randf() < shoots * blocked * LiveSense.holds_shot(self, man, lane, odds):
		var better := LiveSense.better_than_shot(self, man)
		if better:
			_set_to(man, "pass", better, 0.21)
			stats["passed_up"] = int(stats.get("passed_up", 0)) + 1
			return
		_set_to(man, "shoot", null, 0.35)
		stats["shot_wants"] = int(stats.get("shot_wants", 0)) + 1
		return
	# A pass?
	var best_man: Man
	var best_worth := 0.0
	var mine := chance_from(man.pos, man.side) + (ahead + GOAL_LINE) * 0.0022
	# Under pressure he would rather be rid of it. Good hands hold on longer.
	var squeezed := clampf((2.6 - room) / 2.6, 0.0, 1.0) * (1.25 - man.hands / 100.0) * (1.0 - 0.25 * man.calm)
	if man.sees_check and clock - man.checker_at < 0.15:
		# He sees the check coming, and would rather move it now than from under it.
		squeezed = maxf(squeezed, clampf(0.45 + 0.15 * man.decides, 0.2, 0.75))
	# With room he keeps it until something better than what he has turns up.
	var patience := 0.075 * coach.waits(man) * (1.0 - squeezed) * (1.0 - 0.4 * man.player.tendency("risk"))
	# Nobody holds it for ever: the longer he has had it, the less he waits for the perfect play.
	var held := clock - man.got_at
	patience *= clampf(1.0 - (held - 0.8) / 2.0, 0.0, 1.0)
	# Nobody but the goalie between him and the net: he goes in alone, and doesn't turn back to pass.
	var alone := ahead > -8.0 and ahead < GOAL_LINE - 2.0
	for other in sides[1 - man.side].on:
		if other.role != "G" and other.down <= 0.0 and ((other.pos.x - man.pos.x) * forward > -0.8 or other.pos.distance_to(net) < man.pos.distance_to(net) + 0.5):
			alone = false
	if alone and _rng.randf() < clampf(0.1 - 0.1 * man.decides, 0.0, 0.3):
		# He hasn't seen that he is in alone.
		alone = false
	if alone:
		patience = maxf(patience, 0.06)
		stats["alone"] = int(stats.get("alone", 0)) + 1
	var most_open: Man
	var most := 0.3
	# They worked to get it in there. Out over the line again it goes only from a man in real trouble, or from one who doesn't think.
	var stays_in := in_zone and not (room < 1.5 and held > 0.5 or _rng.randf() < clampf(0.04 - 0.04 * man.decides, 0.0, 0.15))
	for mate in sides[man.side].on:
		if mate == man or mate.role == "G" or mate.down > 0.0 or mate.bare or mate.heads_off:
			continue
		if _rng.randf() < clampf(0.14 - 0.09 * man.decides, 0.03, 0.3):
			# He doesn't see him.
			continue
		var to := mate.pos + mate.vel * 0.4
		if ahead < BLUE and mate.pos.x * forward > BLUE + 0.2:
			# He is offside.
			continue
		if stays_in and to.x * forward < BLUE + 0.5:
			stats["stays_in"] = int(stats.get("stays_in", 0)) + 1
			continue
		var behind := (man.pos.x - to.x) * forward
		if alone and behind > 1.0:
			continue
		var open := LiveSense.lane(self, man, to)
		if behind > 3.0:
			# Back to the point is the one that gets picked off and goes the other way: a smart player wants to be surer of it.
			open = lerpf(open, open * open, clampf(0.6 + 0.4 * man.decides, 0.0, 1.0))
			# And the long one back is the one that doesn't get there.
			open *= clampf(1.0 - (puck_at().distance_to(to) - 10.0) / 12.0, 0.4, 1.0)
		if open < 0.3:
			# No lane to him at all.
			continue
		# With nothing better he would still rather not send it a long way back.
		if open * (0.5 if behind > 8.0 else 1.0) > most:
			most = open * (0.5 if behind > 8.0 else 1.0)
			most_open = mate
		var worth := chance_from(to, man.side) + (to.x * forward + GOAL_LINE) * 0.0022
		# Not across the front of his own net.
		if to.x * forward < -GOAL_LINE + 12.0 and absf(to.y) < 5.0:
			open *= 0.4
		var gain := open * (worth - mine + squeezed * 0.11) - (1.0 - open) * (0.06 + 0.1 * maxf(-ahead, 0.0) / GOAL_LINE)
		# A man with somebody on top of him is no better off with it than he is.
		var covered := INF
		for other in sides[1 - man.side].on:
			if other.role != "G":
				covered = minf(covered, other.pos.distance_to(to))
		gain -= 0.035 * clampf(1.0 + 0.5 * man.decides, 0.3, 1.8) * clampf((1.8 - covered) / 1.8, 0.0, 1.0)
		gain += _rng.randfn(0.0, 0.02 * exp(-0.6 * man.decides)) + 0.012 * man.player.tendency("risk") * (worth - mine)
		gain += coach.likes_pass(man, mate, in_zone)
		if gain > best_worth and gain > patience:
			best_worth = gain
			best_man = mate
	if best_man:
		_set_to(man, "pass", best_man, 0.21)
	elif alone:
		if in_zone and odds > 0.1 and puck_at().distance_to(net) < 6.5 + _rng.randf_range(-1.5, 1.5):
			_set_to(man, "shoot", null, 0.35)
			stats["alone_shots"] = int(stats.get("alone_shots", 0)) + 1
	elif held > 3.2 + (man.hands - 60.0) * 0.02 - 1.2 * squeezed:
		# Time to do something with it: to whoever is open, at the net, or down the ice.
		if most_open:
			_set_to(man, "pass", most_open, 0.21)
		elif in_zone and odds > 0.03:
			_set_to(man, "shoot", null, 0.35)
		elif law.may_dump(man) and LiveSense.gives_it_away(self, man, room): # RULES
			_set_to(man, "dump", null, 0.21)
	elif squeezed > 0.55 and ahead < BLUE and _rng.randf() < 0.35 and law.may_dump(man): # RULES
		# Nobody open and someone on him: off the boards and out.
		_set_to(man, "dump", null, 0.21)


## How much of a jolt the man with the puck takes in his legs, from 0 to 1: only from a check he saw coming, and the better
## his positioning the better he is set for it. The push itself he gets in full, as any body does.
func _braced(man: Man, by: Man) -> float:
	if man != owner or man.role == "G" or not FIX.has("wary") or not man.sees_check or man.checker != by or clock - man.checker_at > 0.5:
		return 0.0
	return clampf(0.35 + 0.15 * man.places, 0.1, 0.65)


## Whether the man with the puck is getting out of the way of a check. How early he sees it coming, and whether he sees it at
## all, is his positioning. Then he cuts to where nobody will be, the more surely the better it is. One who doesn't see
## it skates right into it.
func _minds_check(man: Man, way: Vector2) -> bool:
	var comes: Man
	var first := 99.0
	for other in sides[1 - man.side].on:
		if other.role == "G" or other.down > 0.0 or other.leaving:
			continue
		var gap := other.pos - man.pos
		var over := other.vel - man.vel
		var near := gap.length()
		if near < 0.01 or near > 10.0 or -over.dot(gap) / near < CHECK_COMES:
			continue
		var soon := -gap.dot(over) / over.length_squared()
		# Behind his back he hears it late.
		var early := clampf(0.7 + 0.25 * man.places, 0.25, 1.2) * (1.0 if gap.dot(man.facing) > -0.2 * near else 0.55)
		if (gap + over * soon).length() < CHECK_NEAR and soon < early and soon < first:
			first = soon
			comes = other
	if comes:
		if comes != man.checker or clock - man.checker_at > 0.8:
			# Once for each check, not again every moment of it.
			man.sees_check = _rng.randf() < clampf(0.65 + 0.2 * man.places, 0.15, 0.97)
			_n("check_seen" if man.sees_check else "check_unseen")
			man.slips_until = -1.0
			if man.sees_check:
				# Time to think again, about whom to give it to.
				man.think_at = minf(man.think_at, clock + 0.1)
		man.checker = comes
		man.checker_at = clock
	if not man.sees_check:
		return false
	if clock < man.slips_until:
		return true
	if comes == null:
		return false
	var best := -INF
	var fast := maxf(man.vel.length(), 4.0)
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3]:
		var line := way.rotated(turn)
		# He can't turn on the spot: it is part where he was going already.
		var goes := man.vel * 0.4 + line * fast * 0.6
		var clear := 2.5
		for other in sides[1 - man.side].on:
			if other.role == "G":
				continue
			var from := other.pos - man.pos
			var ends := from + (other.vel - goes) * 0.8
			clear = minf(clear, Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, ends).length())
		var spot := man.pos + goes * 0.8
		var wall := spot.distance_to(MatchDirector.inside_rink(spot, 0.8))
		var worth := clear - absf(turn) * 0.35 - wall * 1.5 + _rng.randfn(0.0, 0.3 * exp(-0.6 * man.places))
		if worth > best:
			best = worth
			man.slip = line
	man.slips_until = clock + 0.3
	return true


## He has decided. It takes his stick a moment, and in that moment he can still lose it.
func _set_to(man: Man, what: String, to: Man, lead: float) -> void:
	man.doing = what
	man.do_to = to
	# He gets himself round to it first. Nobody shoots or passes properly over his shoulder.
	var way := net_of(1 - man.side) - man.pos if what == "shoot" else (to.pos - man.pos if to else Vector2(dir(man.side), 0))
	var off := maxf(absf(man.facing.angle_to(way)) - 0.35, 0.0)
	man.swing_at = clock + minf(off / TURNS_TO_IT, 0.45)
	# On his stick side he needn't come round: he sends it off the back of his blade, if there is no time or it is already there.
	var aside := man.facing.orthogonal().dot(way.normalized())
	man.back_move = what != "dump" and aside > 0.5 and man.facing.dot(way.normalized()) > -0.6 and (what == "pass" or way.length() < SkaterFigure.SLAP_RANGE) \
			and ((man.backhand and man.on_blade) or _room(man) < 2.0 or _rng.randf() < 0.2 + man.hands * 0.002)
	if man.back_move:
		man.swing_at = clock
		lead = 0.2 if what == "pass" else 0.28
		if not (man.backhand and man.on_blade):
			# His blade has to come round to the other side of it first.
			man.on_blade = false
			lead += 0.12
	if what == "shoot":
		lead = ShotChoice.choose(self, man, lead)
	if man.one_hand and _room(man) > 1.2:
		# He takes the moment to get his other hand back on the stick.
		lead += 0.12
	if what == "shoot":
		lead *= man.body.swing
	man.lead = lead
	man.wound = false
	man.do_at = man.swing_at + lead
	man.swings = false
	man.turns_by = clock + TurnFirst.TRIES


func _shoot(man: Man) -> void:
	var net := net_of(1 - man.side)
	var goalie := sides[1 - man.side].goalie
	var from := puck_at()
	var distance := from.distance_to(net)
	# For the side the goalie has left open, low or high as he likes.
	var open_side := -signf(goalie.pos.y - net.y) if absf(goalie.pos.y - net.y) > 0.05 else (1.0 if _rng.randf() < 0.5 else -1.0)
	var aim := Vector3(net.x, _rng.randf_range(0.12, 0.95), open_side * _rng.randf_range(0.45, 0.78))
	aim = ShotChoice.aims(self, man, aim, distance, open_side)
	aim = LiveRush.aims(self, man, aim, open_side)
	if law.net_empty(1 - man.side): # RULES
		aim = Vector3(net.x, 0.1, 0.0)
	# Nobody puts every shot where he wants it. Someone on top of him makes it worse.
	var skill := ShotChoice.accuracy(man)
	var wild: float = ShotChoice.strays(man) * 0.042 * exp((70.0 - skill) * 0.022) * (1.0 + clampf((2.2 - _room(man)) / 2.2, 0.0, 1.0) * 0.8) * float(man.shot["wild"]) * OneHand.wild(man)
	var off := _rng.randfn(0.0, wild * (1.05 if distance > SkaterFigure.SLAP_RANGE else 1.0) * (1.35 if man.back_move else 1.0))
	var flat := (Vector2(aim.x, aim.z) - from).rotated(off)
	aim = Vector3(from.x + flat.x, maxf(aim.y + _rng.randfn(0.0, ShotChoice.strays_up(man) * (0.22 + distance * 0.012) * (1.45 - skill * 0.0064)), 0.05), from.y + flat.y)
	# A slap shot from out there and a wrist shot from closer in, the same as the motion he makes.
	var slaps := man.kind == "slap" and not man.back_move
	# How hard it goes is his shot power, not his aim: about 30 to 41 m/s for a slap shot, 22 to 30 for a wrist shot.
	var speed := (35.0 + (man.slap - 70.0) * 0.3 if slaps else (25.5 + (man.wrist - 70.0) * 0.22) * ShotChoice.pace(man)) + man.body.shot + _rng.randfn(0.0, 1.5)
	stats["slap_speed" if slaps else "wrist_speed"] = float(stats.get("slap_speed" if slaps else "wrist_speed", 0.0)) + speed
	stats["slaps" if slaps else "wrists"] = int(stats.get("slaps" if slaps else "wrists", 0)) + 1
	if man.back_move:
		# Off the backhand there is less on it. Good hands lose less.
		speed *= 0.72 + (man.hands - 50.0) * 0.002
		stats["backhands"] = int(stats.get("backhands", 0)) + 1
	# Nor is there much on it with one hand.
	speed *= OneHand.power(man)
	if man.one_hand:
		stats["one_hand_shots"] = int(stats.get("one_hand_shots", 0)) + 1
	# What it really gets is what his blade gives it.
	var struck := _strike(man, flat, speed, skill, slaps)
	speed = struck.length()
	if slaps:
		var kept := sticks.after_slap(self, man, struck / speed, speed, _caught)
		speed *= kept
		struck *= kept
	flat = struck / speed * flat.length()
	aim = Vector3(from.x + flat.x, aim.y, from.y + flat.y)
	var start := Vector3(from.x, 0.03, from.y)
	puck.launch(start, ShotChoice.leaves(man, PuckMotion.lift(start, aim, PuckMotion.flight_time(distance, speed))))
	_shot = {"by": man, "settled": false, "from": from, "time": clock, "kind": man.kind}
	_release(man, 0.45)
	_let_go(man, flat)
	stats["attempts"][man.side] += 1
	_note("shot", man.side, man, {"distance": distance, "odds": chance_from(from, man.side), "room": _room(man), "kind": man.kind, "once": man.once})


func _pass(man: Man, to: Man) -> void:
	var from := puck_at()
	var distance := from.distance_to(to.pos)
	var speed := clampf(9.0 + distance * 0.75 + (man.passing - 60.0) * 0.05, 9.0, 24.0)
	if man.one_hand:
		# He can't put a long one through with one hand.
		speed = minf(speed, 24.0 * OneHand.power(man))
		stats["one_hand_passes"] = int(stats.get("one_hand_passes", 0)) + 1
	var time := distance / speed
	# To where he will be, onto his stick.
	var there := to.pos + to.vel * time * 0.9 + to.facing * 0.95 + to.facing.orthogonal() * MatchDirector.BLADE.x
	var wild: float = 0.055 * exp((70.0 - man.passing) * 0.028) * (1.0 + clampf((2.2 - _room(man)) / 2.2, 0.0, 1.0) * 0.7) * (1.25 if man.back_move else 1.0) * OneHand.wild(man)
	if man.back_move:
		speed *= 0.88
		stats["back_passes"] = int(stats.get("back_passes", 0)) + 1
	var way := (there - from).rotated(_rng.randfn(0.0, wild)).normalized()
	var struck := _strike(man, way, speed + PuckMotion.FRICTION * time * 0.5, man.passing, false)
	way = struck.normalized()
	puck.launch(Vector3(from.x, 0, from.y), Vector3(struck.x, 0, struck.y))
	_passer = man
	_target = to
	_release(man, 0.4)
	_let_go(man, way)
	stats["passes"][man.side] += 1
	_note("pass", man.side, man, {"to": to.player.id})


func _dump(man: Man) -> void:
	var from := puck_at()
	var forward := dir(man.side)
	var wall := signf(man.pos.y) if absf(man.pos.y) > 1.0 else (1.0 if _rng.randf() < 0.5 else -1.0)
	var way := Vector2(forward, wall * _rng.randf_range(0.25, 0.6)).normalized()
	var speed := _rng.randf_range(14.0, 20.0) + pens.clears_with(man) # PENALTIES: clears
	var clears := law.dump_way(man) # RULES
	if not clears.is_empty():
		way = (clears["way"] as Vector2).normalized()
		speed = clears["speed"]
	var struck := _strike(man, way, speed * OneHand.power(man), man.passing, false)
	way = struck.normalized()
	puck.launch(Vector3(from.x, 0, from.y), Vector3(struck.x, 0, struck.y))
	_release(man, 0.4)
	_follow_through(man, way)
	_note("dump", man.side, man)


## A slap shot: his blade is up and away from the puck until it strikes it.
func _slaps(man: Man) -> bool:
	return _slaps_now(man, man.doing)


func _slaps_now(man: Man, what: String) -> bool:
	return what == "shoot" and not man.back_move and man.kind == "slap"


## How well he caught the last puck he struck, from 0 to 1.
var _caught := 1.0


## His blade strikes the puck: how it leaves is what the blade gave it. Off the toe or the heel it goes off line and
## with less on it, a puck sliding across the blade keeps some of that, and his own speed goes into it too.
func _strike(man: Man, way: Vector2, speed: float, skill: float, slaps: bool) -> Vector2:
	way = way.normalized()
	var off := puck_at() - (_blade(man) if slaps and not FIX.has("slapdown") else man.stick)
	var sits := clampf(1.0 - maxf(off.length() - (0.15 if slaps else 0.1), 0.0) / (0.4 if slaps else 0.3), 0.0, 1.0)
	var turned := way.rotated(clampf(off.dot(way.orthogonal()) * (0.05 if slaps else 0.2), -0.15, 0.15))
	if man.role != "G" and not slaps:
		# Away from where it should leave the blade there is less on it, and it goes a little off line.
		var wrong := man.along - (OFF_WRIST if _a_what == "shoot" and not man.back_move else OFF_PASS)
		sits *= 1.0 - clampf((absf(wrong) - 0.03) * 1.5, 0.0, 0.2)
		turned = turned.rotated(clampf(wrong * 0.15, -0.02, 0.02) * man.hand)
	if man.role == "G":
		# He plays it from his feet with the paddle.
		sits = 1.0
		turned = way
	var drift := puck_speed() - man.vel
	drift -= way * drift.dot(way)
	# He allows for his own skating as well as he can.
	var own := man.vel - way * man.vel.dot(way)
	var keeps := clampf(0.22 - skill * 0.0025, 0.02, 0.2)
	var struck := turned * speed * lerpf(0.6, 1.0, sits) + (drift + own * 0.5) * keeps
	var blade_speed := minf(speed, STICK_SPEED * 2.0)
	if FIX.has("swing") and man.role != "G":
		# The puck gets its speed from the blade that hits it, and from nothing else. A stick bends and whips, so the
		# puck leaves faster than the blade came: by how fast the two were closing. One coming on to his stick leaves
		# harder, one running away from him softer, and a blade that has had no time to get moving gives it little.
		var whip := SLAP_WHIP if slaps else WHIP
		var away := (puck_speed() - man.vel).dot(turned)
		if _a_what == "shoot" and not slaps and ShotSweep.is_on():
			# Swept, not hit: the blade has been behind it and pushing all the way, so what it already has isn't lost.
			away = minf(away, 0.0)
		var swung := clock - man.swung_at
		var arm := (ARM + (man.slap if slaps else man.wrist) * 0.3) * maxf(swung, STEP)
		# A shot is swung as hard as he can. A pass is weighted: he allows for how the puck is moving.
		var wants := speed / whip if _a_what == "shoot" else (speed + (whip - 1.0) * away) / whip
		blade_speed = clampf(wants, 0.0, arm)
		var closing := blade_speed - away
		var gets := clampf(blade_speed + (whip - 1.0) * closing, 0.0, speed * 1.2)
		_h("swing_blade", blade_speed)
		_h("swing_gets_of_wanted", gets / speed)
		if closing < SOFT:
			# Hardly a touch: it trickles off his blade.
			stats["soft"] = int(stats.get("soft", 0)) + 1
		struck = turned * gets * lerpf(0.6, 1.0, sits) + (drift + own * 0.5) * keeps
	stats["struck"] = int(stats.get("struck", 0)) + 1
	_why = "release"
	if AUD and man.role != "G":
		var a_kind := ("slap" if slaps else ("backshot" if man.back_move else "wrist")) if _a_what == "shoot" else _a_what + ("_back" if man.back_move else "")
		var a_off := puck_at() - man.stick
		_h("rel_gap_" + a_kind, a_off.length())
		_h("rel_rest_" + a_kind, off.length())
		# The blade has to be behind the puck, on the far side from where it is sent.
		_n("rel_" + a_kind)
		if a_off.dot(way) < -0.03:
			_n("rel_wrongside_" + a_kind)
		if a_off.length() > BLADE_ROUND + 0.06:
			_n("rel_off_blade_" + a_kind)
		_h("rel_since_touch_" + a_kind, clock - man.touched)
		_h("rel_side_" + a_kind, a_off.normalized().dot(way))
		if a_off.normalized().dot(way) < -0.3:
			_n("rel_through_blade_" + a_kind)
		_h("rel_blade_into_" + a_kind, (man.stick_vel - puck_speed()).dot(way))
		_h("rel_kick_" + a_kind, (turned * speed - puck_speed()).length())
	stats["sits"] = float(stats.get("sits", 0.0)) + sits
	_caught = sits
	# His blade goes through it.
	man.stick_vel = man.vel + turned * blade_speed
	man.reach_vel = man.stick_vel - man.vel
	return struck


func _follow_through(man: Man, way: Vector2) -> void:
	man.follow = way
	man.follow_until = clock + FOLLOWS


## After a pass or shot: he stays turned to it, or off the backhand his stick alone sweeps after it.
func _let_go(man: Man, way: Vector2) -> void:
	if man.back_move:
		man.back_move = false
		man.sweep = way.normalized() * 0.55
		man.sweep_until = clock + 0.28
	else:
		_follow_through(man, way)


func _release(man: Man, busy: float) -> void:
	owner = null
	_last = man
	man.doing = ""
	man.gathers = false
	_free_for = 0.0
	man.busy_until = clock + busy


## Without the puck, on the team that has it: somewhere useful, and never standing still.
func _get_open(man: Man) -> void:
	var forward := dir(man.side)
	var at := puck_at()
	var ahead := at.x * forward
	var strong := signf(at.y) if absf(at.y) > 0.5 else 1.0
	var left := -forward
	var there := Vector2.ZERO
	var inside := _zone != 0 and forward * _zone > 0.0
	if inside:
		match man.role:
			"C": there = Vector2(GOAL_LINE - 2.8, -strong * 1.0)
			"LW", "RW":
				# One on the wall by the puck, the other up in the slot. Only the centre goes to the net.
				var mine := (left if man.role == "LW" else -left) * strong > 0.0
				there = Vector2(GOAL_LINE - 7.5, strong * 10.0) if mine else Vector2(GOAL_LINE - 10.0, -strong * 2.5)
			"LD", "RD":
				var mine := (left if man.role == "LD" else -left) * strong > 0.0
				there = Vector2(BLUE + 2.6, strong * 8.5) if mine else Vector2(BLUE + 3.0, -strong * 3.0)
				# Nobody gets behind a defenseman: he stays above their highest forward, and backs out of the zone if he has to.
				# How much room he keeps, and whether he notices at all, is his reading of the game.
				if FIX.get("above", 0.0) > 0.0 and _rng.randf() > clampf(0.12 - 0.12 * man.defends, 0.0, 0.4):
					var highest := INF
					for other in sides[1 - man.side].on:
						if other.role != "G" and other.down <= 0.0:
							highest = minf(highest, (other.pos.x + other.vel.x * 0.5) * forward)
					var room := (1.0 if mine else 2.2) + 0.6 * man.defends
					if highest - room < there.x:
						there.x = maxf(highest - room, BLUE - 6.0)
						stats["stays_above"] = int(stats.get("stays_above", 0)) + 1
		there.x *= forward
	else:
		var lane: float = {"LW": 8.0, "C": 0.5, "RW": -8.0, "LD": 5.0, "RD": -5.0}.get(man.role, 0.5) * left
		var lead: float = {"LW": 9.0, "C": 5.0, "RW": 9.0, "LD": -6.0, "RD": -6.0}.get(man.role, 5.0)
		there = Vector2(clampf(ahead + lead, -GOAL_LINE + 2.5, GOAL_LINE - 5.0) * forward, lane)
		if FIX.get("trails", 0.0) > 0.0 and man.role in ["LD", "RD"] and _rng.randf() > clampf(0.12 - 0.12 * man.defends, 0.0, 0.4):
			# A defenseman coming up behind the play keeps their men in front of him: any of them level with the puck or
			# behind it is one pass from being in alone if it turns over.
			var highest := INF
			for other in sides[1 - man.side].on:
				var up := (other.pos.x + other.vel.x * 0.5) * forward
				if other.role != "G" and other.down <= 0.0 and up < ahead + 2.0 and up > ahead - 22.0:
					highest = minf(highest, up)
			var room := 1.6 + 0.6 * man.defends
			if highest - room < there.x * forward:
				there.x = maxf(highest - room, -GOAL_LINE + 2.5) * forward
				stats["stays_above"] = int(stats.get("stays_above", 0)) + 1
	var planned := coach.open_spot(man, inside, ahead, strong)
	if planned.is_finite():
		there = planned
	var special := law.open_spot(man, inside) # RULES
	if special.is_finite():
		there = special
	# He drifts around his place, looking for a lane.
	var id := float(man.player.id % 97)
	there += Vector2(sin(clock * 0.8 + id), cos(clock * 0.6 + id * 1.7)) * 1.6
	there = LiveSense.supports(self, man, there)
	there = LiveRush.goes_with(self, man, there)
	if not inside:
		# The puck goes over the blue line first. He holds up at it, or times it to go in right behind the puck, and how
		# finely he cuts it is his own judgment.
		var going := maxf(man.vel.x * forward, 0.0)
		var coming := puck_speed().x * forward
		# Only a puck that is being carried in can be timed. A pass may be taken short of the line.
		var until := (BLUE - ahead) / coming if coming > 1.0 and owner and owner.doing == "" else INF
		var cuts := _rng.randfn(0.0, 0.3 * exp(-0.6 * man.decides))
		if until > 0.6 or man.pos.x * forward + going * (until + 0.45) > BLUE - 0.2 + cuts:
			# His stick is a stride ahead of him, and a pass taken on it has to stay out too.
			there.x = minf(there.x * forward, BLUE - 2.0 - going * 0.4 + cuts) * forward
			if man.pos.x * forward > BLUE:
				# Caught in there: he gets out as fast as he can.
				_go(man, MatchDirector.inside_rink(there, 1.0), man.top())
				man.look = at - man.pos if man.vel.length() < 3.0 else Vector2.ZERO
				return
	_go(man, MatchDirector.inside_rink(there, 1.0), man.top() * 0.9)
	man.look = at - man.pos if man.vel.length() < 3.0 else Vector2.ZERO


## The nearest man to the carrier takes him: between him and the net, then body on body.
func _press(man: Man) -> void:
	var net := net_of(man.side)
	var home := owner.pos.direction_to(net)
	var inwards := MatchDirector.inside_rink(owner.pos, 3.5) - owner.pos
	var lateral := inwards.normalized() if inwards.length() > 0.3 else home.orthogonal() * (1.0 if (puck_at() - owner.pos).dot(home.orthogonal()) < 0.0 else -1.0)
	var bite := 0.45 + man.checking * 0.0055
	var rush := maxf(owner.vel.dot(home), 0.0)
	var gives := clampf((rush - 3.0 * bite) / 2.0, 0.0, 1.0) * clampf((owner.pos.distance_to(net) - 20.0) / 4.0, 0.0, 1.0) * (0.0 if inwards.length() > 0.3 else 1.0)
	var want := lerpf(1.05, clampf(rush * 0.3, 1.2, 2.4), gives)
	var spot := MatchDirector.inside_rink(owner.pos + (home * 0.7 + lateral * 0.7).normalized() * want + _misplaced(man) * 0.6, 0.4)
	man.want = (owner.vel + (spot - man.pos) / lerpf(0.6, 0.3, bite)).limit_length(man.top())
	# The last man back doesn't lunge at him out there: he stays between him and the net, backing in at his speed, and
	# lets him come to him.
	var last_back := owner.pos.distance_to(net) > 14.0
	for mate in sides[man.side].on:
		if mate != man and mate.role != "G" and mate.down <= 0.0 and mate.pos.distance_to(net) < man.pos.distance_to(net) + 1.0:
			last_back = false
	if last_back and _rng.randf() > clampf(0.2 - 0.16 * man.defends, 0.0, 0.5):
		var keeps := clampf(rush * 0.45, 2.2, 4.5) + clampf(0.4 * man.defends, -0.6, 0.6)
		spot = MatchDirector.inside_rink(owner.pos + home * keeps + _misplaced(man) * 0.4, 0.4)
		man.want = (home * rush * 0.9 + (spot - man.pos) * 3.0).limit_length(man.top())
		stats["contains"] = int(stats.get("contains", 0)) + 1
	elif FIX.has("commit"):
		_body_or_stay(man)
	man.look = owner.pos - man.pos
	_pivot(man)


## Close to the puck carrier he does one thing or the other: he goes through him, or he slows down to skate with him and works
## with his stick. Which one is his nature. How good a chance he waits for, how early he goes and how straight is his checking and his
## defensive sense, see CheckLine. How well he judges his speed is his positioning.
func _body_or_stay(man: Man) -> void:
	var gap := owner.pos - man.pos
	var near := gap.length()
	if near > 4.5 or near < 0.01:
		return
	var way := gap / near
	if clock > man.commits_until:
		man.commits = _rng.randf() < clampf((0.06 + man.checking * 0.0016 + 0.12 * man.player.tendency("physical")) * float(FIX["commit"]) * CheckLine.takes(man, owner), 0.02, 0.8)
		man.beside = CheckLine.misses_by(man, _rng)
		man.commits_until = clock + 2.0
	if man.commits:
		if clock >= man.hit_at and near < CheckLine.starts(man):
			# At where he will be, with all he has.
			man.want = CheckLine.skates(man, owner, man.beside)



## Whoever isn't out to hit the puck carrier slows down as he gets to him, instead of skating into him.
func _stays_off(man: Man) -> void:
	if owner == null or owner.side == man.side or owner.role == "G" or man.commits and clock <= man.commits_until:
		return
	var gap := owner.pos - man.pos
	var near := gap.length()
	if near > 6.0 or near < 0.01:
		return
	var way := gap / near
	# From how fast he is going now as well as from where he means to go: he starts to slow down in time.
	var into := (man.want - owner.vel).dot(way)
	var most := 1.0 + sqrt(5.0 * maxf(near - 1.3, 0.0)) * clampf(1.05 - 0.15 * man.places, 0.8, 1.35)
	if into > most:
		man.want -= way * (into - most)


## Where a defender stands to be in the carrier's way to the net.
func _between(carrier: Man, net: Vector2) -> Vector2:
	var gap := carrier.pos.distance_to(net)
	return carrier.pos + carrier.pos.direction_to(net) * clampf(gap * 0.45, minf(1.6, gap * 0.8), 6.0)


## He leaves his man to get between the carrier and the net, backing in with him.
## Too far to make up going backwards: he turns and skates.
func _pivot(man: Man) -> void:
	if man.want.length() > man.top() * 0.6 and man.want.dot(man.look) < -0.3 * man.want.length() * man.look.length():
		man.look = man.want


## Whether the other defenseman already has the front of the net.
func _front_taken(man: Man, net: Vector2, presser: Man) -> bool:
	var front := net + net.direction_to(puck_at()) * 2.5
	for mate in sides[man.side].on:
		if mate != man and mate != presser and mate.role in ["LD", "RD"] and mate.down <= 0.0 and mate.pos.distance_to(front) < 2.2 and mate.pos.distance_to(front) < man.pos.distance_to(front):
			return true
	return false


func _help(man: Man) -> void:
	var net := net_of(man.side)
	var spot := _between(owner, net) + _misplaced(man) * 0.5
	var home := owner.pos.direction_to(net)
	man.want = (home * maxf(owner.vel.dot(home), 0.0) * 0.7 + (MatchDirector.inside_rink(spot, 0.5) - man.pos) * 3.0).limit_length(man.top())
	man.look = owner.pos - man.pos
	_pivot(man)
	man.marks = null


## How far from the right place he ends up, in metres: nothing for the best, well over a metre for the worst.
func _misplaced(man: Man) -> Vector2:
	var most := clampf((92.0 - man.guard) * 0.035 - 0.25 * man.reads, 0.0, 1.8)
	return Vector2(_rng.randfn(0.0, most), _rng.randfn(0.0, most))


## Everybody else on the team without it takes a man, on the side of his own net and a little towards the pass.
func _cover(man: Man, marked: Dictionary, presser: Man, jobs := {}) -> void:
	var net := net_of(man.side)
	if LiveSense.watches_puck(self, man, man.looks_at - clock):
		_go(man, puck_at() + puck_at().direction_to(net) * 1.8, man.top() * 0.85)
		man.look = puck_at() - man.pos
		return
	var given: bool = jobs.has(man) and LiveSense.knows_job(self, man)
	if given and jobs[man] == null:
		# His is the front of the net, and nobody is there yet.
		man.want = ((net + net.direction_to(puck_at()) * 2.8 + _misplaced(man) * 0.7 - man.pos) * 2.2).limit_length(man.top() * 0.95)
		man.look = puck_at() - man.pos
		_pivot(man)
		return
	var best: Man
	var best_worth := -INF
	for other in sides[1 - man.side].on:
		if other.role == "G" or other == owner or marked.has(other):
			continue
		# Defenders take whoever is nearest their net. Forwards take the ones up high.
		var low := other.pos.distance_to(net)
		var worth := -man.pos.distance_to(other.pos) - (low if man.role in ["LD", "RD"] else -low * 0.3)
		if worth > best_worth:
			best_worth = worth
			best = other
	if given:
		best = jobs[man]
	if best == null:
		_go(man, net + net.direction_to(puck_at()) * 4.0, man.top() * 0.8)
		return
	marked[best] = true
	man.marks = best
	# A man up high is covered from further off, in the way of his shot. Nobody follows him out to the blue line.
	var off := coach.covers_from(man, 3.4 if best.pos.distance_to(net) > 12.0 else 1.7)
	var tight := LiveSense.tight(man, best, net) if given else 0.0
	off = lerpf(LiveSense.sags(self, man, best, net, off) if given else off, 1.0, tight)
	var spot := best.pos + best.vel * 0.25 * tight + best.pos.direction_to(net) * off + best.pos.direction_to(puck_at()) * 0.9
	# Nobody leaves the front of his own net empty to follow a man to the blue line.
	if man.role in ["LD", "RD"] and best.pos.distance_to(net) > 16.0 and puck_at().distance_to(net) < 20.0:
		spot = net + net.direction_to(puck_at()) * (6.0 if _front_taken(man, net, presser) else 2.5)
	# With the puck in their end one defender holds the front of the net: the one farther from it, unless his man is there.
	if not given and man.role in ["LD", "RD"] and (puck_at().x - net.x) * dir(man.side) <= 20.0 and best.pos.distance_to(net) > 6.0:
		var farther := true
		for mate in sides[man.side].on:
			if mate != man and mate.role in ["LD", "RD"] and mate != presser and mate.pos.distance_to(puck_at()) > man.pos.distance_to(puck_at()):
				farther = false
		if farther and not _front_taken(man, net, presser) and _rng.randf() > clampf(0.15 - 0.13 * man.defends, 0.0, 0.4):
			spot = net + net.direction_to(puck_at()) * 2.6
			stats["net_front"] = int(stats.get("net_front", 0)) + 1
	# Out of their own end nobody lets the puck get behind him. Defenders back off ahead of it, one to each side, and
	# faster the faster it is coming. Forwards come back with it.
	var out := dir(man.side)
	var puck_out := (puck_at().x - net.x) * out
	var with := best.vel * 0.6
	spot = coach.covers(man, best, spot, puck_out)
	if puck_out > 20.0:
		var defends := man.role in ["LD", "RD"]
		var comes := maxf(-puck_speed().x * out, 0.0)
		# How much room he leaves is his reading of the play: too little and one pass beats him.
		var most := maxf(puck_out - 9.0 - 2.0 * man.defends - comes * (1.2 + 0.2 * man.defends), 13.0) if defends else LiveSense.comes_back(man, puck_out, puck_out + 4.0 - 1.5 * man.defends) - coach.comes_back(man)
		if defends:
			most = LiveSense.gap(self, man, puck_out, comes, most)
		if defends and FIX.get("holds", 0.0) > 0.0 and owner and owner.side != man.side:
			# Once they have it, a defenseman is no deeper than their blue line. Following the puck into their end is how
			# both of them get caught up ice; the ones who read the game worst creep in anyway.
			most = minf(most, GOAL_LINE + BLUE - 1.0 + maxf(-man.defends, 0.0) * 3.0)
		if defends:
			# Nor any of their forwards: the deepest of them is kept in front too.
			for other in sides[1 - man.side].on:
				if other.role != "G":
					most = minf(most, maxf((other.pos.x - net.x) * out + other.vel.x * out * 0.8 - 3.5 - 1.2 * man.defends, 5.0))
					comes = maxf(comes, -other.vel.x * out)
		if (spot.x - net.x) * out > most:
			spot.x = net.x + most * out
			if defends:
				spot.y = puck_at().y * 0.4 + 3.5 * (-out if man.role == "LD" else out)
				# Already going back with them, not standing waiting to be passed.
				with = Vector2(-out * minf(comes, 9.0) * 0.85, 0)
			stats["backs_off"] = int(stats.get("backs_off", 0)) + 1
	# Good defenders are where they should be. Others are a step off it, or leave a gap.
	spot += _misplaced(man)
	man.want = (with + (MatchDirector.inside_rink(spot, 0.6) - man.pos) * 2.2).limit_length(man.top() * (1.0 if with.y == 0.0 and with.x != 0.0 else 0.95))
	man.look = puck_at() - man.pos
	_pivot(man)


func _mind_net(man: Man) -> void:
	var net := net_of(man.side)
	var at := law.goalie_sees(man, puck_at()) # RULES
	if owner and owner.side != man.side and ShotSweep.draws(owner) and not law.in_shootout():
		# He knows a puck drawn back comes through again, and stays square to where it will leave.
		at = at.lerp(ShotSweep.leaves_from(owner), clampf(0.6 + (man.rated("positioning") - 70.0) * 0.012, 0.2, 1.0))
	# Out along the line to the puck, square to it, never off his crease.
	var out := law.challenge(man, clampf(0.9 + man.player.tendency("challenge") * 0.3, 0.5, 1.4)) # RULES
	var way := net.direction_to(at) if at.distance_to(net) > 0.5 else Vector2(dir(man.side), 0)
	if way.x * dir(man.side) < 0.15:
		way = Vector2(dir(man.side) * 0.15, signf(way.y)).normalized()
	var place := net + way * out
	var quick := 2.6 + (man.rated("positioning") - 50.0) * 0.03
	man.post = 0
	man.low = false
	man.covering = false
	var threat := owner == null or owner.side != man.side
	# Down already, with the puck still loose or theirs in front of him: he stays down and moves across on his pads.
	if clock - man.down_at < 0.85 and clock - man.down_at > 0.6 and clock - man.first_down < 4.0 and threat and _shot.is_empty() and puck.pos.y < 0.5 and at.distance_to(net) < 4.5 and (at.x - net.x) * dir(man.side) > 0.0:
		_note("reaches", man.side, man, {"move": "save"})
		stats["stays_down"] = int(stats.get("stays_down", 0)) + 1
	# With the puck behind his goal line or down beside it he closes the short side against the post.
	var deep := (at.x - net.x) * dir(man.side)
	if absf(at.y) > 0.8:
		man.corner = signf(at.y)
	if _shot.is_empty() and deep < 0.9 and at.distance_to(net) < 9.0 and man.corner != 0.0 and (absf(at.y) > 0.8 or deep < 0.0):
		var at_post := net + Vector2(dir(man.side) * 0.06, man.corner * 0.254)
		man.want = ((at_post - man.pos) * 6.0).limit_length(quick * 1.3 * GoalieMind.to_post(man))
		var there := man.pos.distance_to(at_post) < 0.5
		man.post = int(man.corner * signf(net.x)) if there else 0
		# Down only when they can jam it in or bank it off him.
		man.low = there and owner != null and owner.side != man.side and at.distance_to(net) < 3.6
		man.look = Vector2(dir(man.side), 0) if man.pos.distance_to(at_post) < 0.7 else at - man.pos
		stats["at_post"] = float(stats.get("at_post", 0.0)) + STEP
		return
	# Across his crease he pushes off hard: a pass from one side to the other has him sliding.
	var far := place.distance_to(man.pos)
	man.want = ((place - man.pos) * 6.0).limit_length(quick * (1.0 + clampf((far - 0.35) / 0.8, 0.0, 1.0) * 0.7))
	man.look = at - man.pos
	if owner == null and _shot.is_empty() and puck.pos.y < 0.3 and puck_speed().length() < 5.0 and at.distance_to(net) < 2.2 and at.distance_to(man.pos) < 1.9 and (at.x - net.x) * dir(man.side) > -0.2:
		# A loose puck by his crease with somebody coming for it: he goes down on it.
		for other in sides[1 - man.side].on:
			if other.pos.distance_to(at) < 3.5:
				man.want = ((at - man.pos) * 8.0).limit_length(quick * 1.4)
				break


# --- Moving ---

func _move_men() -> void:
	for man in men:
		if man.leaving:
			_go(man, _bench_spot(man) + Vector2(0, 0.3), pens.pace(man, man.top() * 0.8)) # PENALTIES: pace
			man.look = Vector2.ZERO
	if FIX.has("clears"):
		_steer_clear()
	if FIX.has("room"):
		for i in 2:
			_leave_goalie_room(i)
	for man in men:
		man.facing_was = man.facing
		man.stagger = maxf(man.stagger - STEP, 0.0)
		if man.down > 0.0:
			# Down on the ice: he slides to a stop and gets up. Nothing else.
			man.down = maxf(man.down - STEP, 0.0)
			man.vel = man.vel.move_toward(Vector2.ZERO, (Contact.SLIDE_SLOWING if man.down > man.up_for else 3.0) * STEP)
			man.want = man.vel
			man.accel = Vector2.ZERO
			man.busy_until = maxf(man.busy_until, clock + 0.3)
		var agile := 1.0
		var control := (1.0 - 0.75 * minf(man.stagger * 2.5, 1.0)) * (0.0 if man.down > 0.0 else 1.0)
		if man.role == "G":
			man.vel = man.vel.move_toward(man.want, 14.0 * STEP)
		else:
			# Tired legs late in a shift: less of a push, and a little less speed.
			var tired := clampf((man.shift - 25.0 * man.body.wind) / 50.0, 0.0, 1.0)
			if FIX.has("agile"):
				agile = BodyPlay.turns(man.agile - 12.0 * tired)
			var goes := man.want.limit_length(man.top() * (1.0 - 0.06 * tired))
			man.accel = Skating.build_up(man.accel, Skating.change(man.vel, goes, man.facing, man.skate, control, man.quick - 12.0 * tired, maxf(man.edges - 8.0 * tired, 0.0) if man.edges >= 0.0 else -1.0, man.body.skates) - man.vel, goes - man.vel)
			man.vel += man.accel * STEP
		man.pos += man.vel * STEP
		var inside := MatchDirector.outside_nets(MatchDirector.inside_rink(man.pos, 0.4), 1.3) if man.role != "G" else man.pos
		if not inside.is_equal_approx(man.pos):
			# The boards stop him.
			var wall := man.pos.direction_to(inside)
			man.vel -= wall * minf(man.vel.dot(wall), 0.0)
			man.pos = inside
		var look := man.look
		if look == Vector2.ZERO or (man.vel.length() > 3.2 and man.role != "G" and man != owner and look.dot(man.vel) > 0.0):
			look = man.vel
		if clock < man.turns_until and man != owner and man.role != "G":
			# The puck is behind where his stick can go: he turns to it.
			look = puck_at() - man.pos
		if man == owner:
			look = man.vel if man.vel.length() > 1.0 else net_of(1 - man.side) - man.pos
			if man.gathers:
				# He gets the puck under control before he turns to use it.
				pass
			elif man.back_move and man.doing != "":
				pass
			elif man.doing == "shoot":
				look = net_of(1 - man.side) - man.pos
			elif man.doing == "pass" and man.do_to:
				look = man.do_to.pos - man.pos
			elif man.doing == "dump" and FIX.has("turnfirst"):
				look = _sends(man, "dump")
		elif clock < man.follow_until and man.role != "G":
			look = man.follow
		if look.length() > 0.2:
			var turned := Skating.turn(man.facing, man.spin, look, control * man.body.spin, agile)
			man.facing = turned[0]
			man.spin = turned[1]
	for i in range(men.size() - 1, -1, -1):
		if men[i].leaving and men[i].pos.distance_to(_bench_spot(men[i])) < 1.1:
			# Over the boards and onto the bench.
			men[i].leaving = false
			men[i].bare = false
			men.remove_at(i)
	for man in men:
		man.vel_in = man.vel
		man.met.clear()
	if FIX.has("solid"):
		_bodies_meet()
	# Nobody skates through anybody. Speeds are settled once, and then they are moved apart until nobody overlaps.
	for turn in 2:
		for i in men.size():
			for j in range(i + 1, men.size()):
				var one := men[i]
				var two := men[j]
				var gap := two.pos - one.pos
				var distance := gap.length()
				if distance >= APART or distance < 0.001:
					continue
				var way := gap / distance
				var fast := _collide(one, two) and (one.vel - two.vel).length() > HitForce.LEAST
				var against := _collide(one, two) and minf(one.against_until, two.against_until) > clock
				if turn == 0 and (not fast or against):
					var after := Contact.collide(one.vel, two.vel, Contact.weight(one.player) * (3.0 if one.role == "G" else 1.0), Contact.weight(two.player) * (3.0 if two.role == "G" else 1.0), way, 0.0)
					# A real bump is felt: the view leans them with it.
					if (after[0] - one.vel).length() > 0.8:
						one.knock += after[0] - one.vel
					if (after[1] - two.vel).length() > 0.8:
						two.knock += after[1] - two.vel
					one.vel = after[0]
					two.vel = after[1]
				# A goalie holds his ground, so the other man gives all of it. Otherwise the heavier one gives less.
				var deep := minf(APART - distance, 0.015 if fast or against else 0.09)
				var heavy := Contact.weight(two.player) / (Contact.weight(one.player) + Contact.weight(two.player))
				var gives := 0.0 if one.role == "G" else (1.0 if two.role == "G" else heavy)
				one.pos -= way * deep * gives
				two.pos += way * deep * (1.0 - gives)
	for i in men.size():
		if men[i].role != "G" and not men[i].leaving:
			men[i].pos = MatchDirector.inside_rink(men[i].pos, 0.4)
		for j in range(i + 1, men.size()):
			if men[i].pos.distance_to(men[j].pos) < HitForce.touch(men[i], men[j]) - 0.1:
				stats["overlap"] = float(stats.get("overlap", 0.0)) + STEP


## Nobody skates into someone he can see and has no business with. He looks a second ahead, and bends his line to whichever
## side he is passing him on. A checker going for the puck carrier, and two men after the same loose puck, don't.
func _steer_clear() -> void:
	var at := puck_at()
	for man in men:
		if man.role == "G" or man.down > 0.0:
			continue
		if FIX.has("commit"):
			_stays_off(man)
		if man.stagger > 0.0 or man.want.length() < 1.0:
			continue
		var bends := 0.0
		for other in men:
			if other == man or other.side != man.side and (other == owner or man == owner):
				continue
			var gap := other.pos - man.pos
			var near := gap.length()
			if near > 9.0 or near < 0.01:
				continue
			if owner == null and man.pos.distance_to(at) < 2.5 and other.pos.distance_to(at) < 2.5 and man.side != other.side:
				continue
			# Half where he is going now, half where he means to go.
			var over := other.vel - (man.vel + man.want) * 0.5
			var closing := -over.dot(gap) / near
			if closing < 0.6:
				continue
			var soon := -gap.dot(over) / over.length_squared()
			if soon <= 0.0 or soon > LOOKS_AHEAD:
				continue
			var passes := gap + over * soon
			var tight := CLEAR_BY - passes.length()
			if tight <= 0.0:
				continue
			var aside := man.want.normalized().orthogonal()
			var side := signf(passes.dot(aside))
			if absf(passes.dot(aside)) < 0.1:
				# Dead ahead: both give way to the same hand, so they don't mirror each other.
				side = 1.0
			# A man with the puck has the right of way over his own mates, and everybody has it over one going off.
			bends -= side * tight / maxf(soon, 0.25) * (0.35 if man == owner else (1.0 if other == owner or man.leaving else 0.7))
		if bends != 0.0:
			# Coming to his place he only settles into it. It is at speed that he has to go round people.
			var pace := man.want.length()
			man.want = (man.want + man.want.normalized().orthogonal() * clampf(bends, -4.0, 4.0) * clampf((pace - 2.0) / 4.0, 0.0, 1.0)).limit_length(pace)


## Defending his own end, a skater leaves his goalie room to move and a clear look at the puck: he stands beside the line of
## sight and not on it, and off the edge of the crease and not in it. How much of that he does is his defensive IQ. The puck
## comes first: the one going for it or for the man who has it, and anybody close to it, goes where it takes him.
func _leave_goalie_room(side: int) -> void:
	var goalie := sides[side].goalie
	var at := puck_at()
	# Once they have it themselves nobody has to see past him, but he still doesn't skate through the crease.
	var theirs := owner == null or owner.side != side
	if owner == goalie or goalie.leaving or not goalie in sides[side].on or (at.x - net_of(side).x) * dir(side) > 22.0:
		return
	var sight := goalie.pos.direction_to(at)
	var far := goalie.pos.distance_to(at)
	for man in sides[side].on:
		if man == goalie or man == owner or man.on_puck or man.down > 0.0 or man.stagger > 0.0 or man.leaving or man.minds_goalie <= 0.0:
			continue
		if man.pos.distance_to(goalie.pos) > 7.0 or man.pos.distance_to(at) < 1.8:
			continue
		# Where he is on his way to.
		var heads := man.pos + man.want / 2.2
		var goes := heads
		var off := goes - goalie.pos
		var along := off.dot(sight)
		if theirs and along > 0.3 and along < minf(5.0, far - 2.5):
			var beside := sight.orthogonal()
			var across := off.dot(beside)
			var clear := 1.15 * man.minds_goalie
			if absf(across) < clear:
				# To the side he is on already.
				var now := (man.pos - goalie.pos).dot(beside)
				goes += beside * ((clear if (now if absf(now) > 0.1 else across) >= 0.0 else -clear) - across)
		var room := 0.95 + 1.15 * man.minds_goalie
		off = goes - goalie.pos
		if off.length() < room:
			var way := off.normalized() if off.length() > 0.2 else goalie.pos.direction_to(man.pos)
			# Never into the net: out to the front of it.
			way.x = maxf(way.x * dir(side), 0.15) * dir(side)
			goes = goalie.pos + way.normalized() * room
		if goes != heads:
			man.want = ((goes - man.pos) * 2.2).limit_length(man.top())
		# The short way there may be through him: then he goes round, out in front. From beside the post
		# he takes the way behind the net as ever.
		var nearest := Geometry2D.get_closest_point_to_segment(goalie.pos, man.pos, goes)
		var passes := nearest - goalie.pos
		var berth := 0.95 + 0.75 * man.minds_goalie
		if (man.pos.x - goalie.pos.x) * dir(side) > 0.4 and passes.length() < berth and nearest.distance_to(goes) > 0.3 and nearest.distance_to(man.pos) > 0.3:
			var wide := passes.normalized() if passes.length() > 0.1 else Vector2(dir(side), 0)
			wide.x = maxf(wide.x * dir(side), 0.5) * dir(side)
			man.want = man.pos.direction_to(goalie.pos + wide.normalized() * (berth + 0.3)) * man.want.length()


## When two last bumped, for measuring only.
var _met := {}


## Whether these two can run into each other for real: opponents on their skates, and not a goalie in his crease.
static func _collide(one: Man, two: Man) -> bool:
	return one.side != two.side and one.role != "G" and two.role != "G" and not one.leaving and not two.leaving and one.down <= 0.0 and two.down <= 0.0


## Bodies that ran into each other during this step. They meet where they touched, not where they would have been by the end
## of it, and a real bump throws both of them off their line: until they have their balance back they go where it sent them.
func _bodies_meet() -> void:
	for i in men.size():
		for j in range(i + 1, men.size()):
			var one := men[i]
			var two := men[j]
			var gap := two.pos - one.pos
			var over := two.vel - one.vel
			var near := APART
			if _collide(one, two) and over.length() > HitForce.LEAST:
				# At speed nobody keeps his distance: it is their bodies that stop them.
				near = HitForce.touch(one, two)
			if gap.length() > near + over.length() * STEP:
				continue
			var was := gap - over * STEP
			var touch := 0.0
			if was.length() > near:
				# When, in the step, the two were just touching.
				var a := over.length_squared() * STEP * STEP
				var b := was.dot(over) * STEP
				var c := was.length_squared() - near * near
				if b >= 0.0 or a < 0.000001 or b * b - a * c < 0.0:
					continue
				touch = (-b - sqrt(b * b - a * c)) / a
				if touch > 1.0:
					continue
			var way := (was + over * STEP * touch).normalized()
			var closing := -over.dot(way)
			if closing <= 0.0 or way == Vector2.ZERO:
				continue
			one.met[two] = way
			two.met[one] = -way
			if near < APART:
				one.against_until = clock + AGAINST
				two.against_until = clock + AGAINST
			var after := Contact.collide(one.vel, two.vel, Contact.weight(one.player) * (3.0 if one.role == "G" else 1.0), Contact.weight(two.player) * (3.0 if two.role == "G" else 1.0), way)
			for man: Man in [one, two]:
				var now: Vector2 = after[0] if man == one else after[1]
				var change := now - man.vel
				man.pos += change * STEP * (1.0 - touch)
				man.vel = now
				if closing < BUMPS or man.role == "G" or man.down > 0.0:
					continue
				man.knock += change
				# He has to find his feet again. Whoever is good on his skates and strong in the body does so sooner.
				var shaken := change.length() * man.body.tips * (1.0 - _braced(man, two if man == one else one))
				if shaken > 0.0:
					man.stagger = maxf(man.stagger, clampf(shaken * 0.14 * (1.35 - man.body.feet(man.skate, man.checking) * 0.005) * HitForce.stands(man), 0.0, 0.5))
			if closing >= BUMPS:
				stats["bumps"] = int(stats.get("bumps", 0)) + 1
				if AUD:
					var who := "goalie" if one.role == "G" or two.role == "G" else ("mates" if one.side == two.side else ("carrier" if one == owner or two == owner else "opponents"))
					_n("bump_" + who + ("_loose" if owner == null else "") + ("_hard" if closing > 5.0 else ""))
					if one.leaving or two.leaving:
						_n("bump_leaving")
					if clock - float(_met.get([one, two], -9.0)) < 1.0:
						_n("bump_again")
					_met[[one, two]] = clock


## Where he gets off: the nearest part of his own bench.
func _bench_spot(man: Man) -> Vector2:
	var to_box := pens.way_off(man) # PENALTIES
	if to_box != Vector2.INF:
		return to_box
	if man.role == "G":
		# Nobody climbs over the boards in those pads.
		return Benches.bench_gate(man.side, man.pos.x)
	var half := Benches.half(man.side)
	return Vector2(half * clampf(man.pos.x * half, 1.5, 10.0), -Benches.HALF_WIDTH)


## Blades go after a puck that is near enough to get to, and come back to where they are held.
func _move_sticks() -> void:
	var soon := puck_at() + puck_speed() * STEP
	var loose: bool = owner == null and phase == Phase.PLAY and puck.pos.y < 0.45 and (_shot.is_empty() or bool(_shot["settled"])) and not _shot.get("in", false)
	# Where it will be for the next moment: a blade is put in its way, it isn't chased from behind.
	for man in men:
		man.stick_was = man.stick
		var rest := _blade(man)
		var arm_long := STICK_REACH * man.body.reach
		if man.bare:
			man.reach = Vector2.ZERO
			man.reach_vel = Vector2.ZERO
			man.stick = rest
			man.stick_vel = man.vel
			continue
		var want := Vector2.ZERO
		# As he sees it coming, skating as he is: his blade is there waiting, and still, when it arrives.
		var meets := Geometry2D.get_closest_point_to_segment(rest, soon, soon + (puck_speed() - man.vel) * 0.6)
		var waits := false
		if loose and not man.leaving and man.role != "G" and man.busy_until <= clock and meets.distance_to(rest) < arm_long + 0.5 \
				and PuckTry.goes(self, man, meets, man.reads, man == _target or man.on_puck):
			# Somebody else's pass is harder to get a stick to than one meant for him.
			want = (meets - rest).limit_length(arm_long * (clampf(0.5 + 0.1 * man.defends, 0.3, 0.7) if _passer and man.side != _passer.side else 1.0))
			waits = true
		# With the puck on it he brings it back in gently.
		# A stick has weight: it speeds up and slows down, it doesn't snap.
		if man == owner and man.role != "G" and phase == Phase.PLAY:
			# His blade is moved where it meets the puck, see _handle.
			continue
		if owner and owner.side != man.side and owner.role != "G" and man.role != "G" and man.busy_until <= clock and clock >= man.poke_at - 0.15 and soon.distance_to(rest) < arm_long + 0.3 \
				and PuckTry.goes(self, man, soon, man.defends, man.on_puck):
			# A defender goes for it with his.
			want = (soon - rest).limit_length(arm_long)
		if FIX.has("draw") and phase == Phase.WAIT and man.role == "C" and _wait < 0.6:
			# Sticks down at the dot for the drop.
			want = (_spot - man.facing * (BLADE_ROUND + 0.02) - rest).limit_length(STICK_REACH)
		if not _shot.is_empty():
			var tip := ShotChoice.tip_at(self, man, rest)
			if tip.is_finite():
				want = (tip - rest).limit_length(STICK_REACH)
				waits = true
		if clock < man.sweep_until:
			want = man.sweep
		var fast := STICK_SPEED * (1.1 + man.hands * 0.005) if man == owner else STICK_SPEED * man.body.stick_speed
		man.reach_vel = man.reach_vel.move_toward(((want - man.reach) * (10.0 if waits else 14.0)).limit_length(fast), 90.0 * STEP)
		man.reach += man.reach_vel * STEP
		man.stick = rest + man.reach
		if FIX.has("arc") and man.role != "G":
			# Only where a stick in his hands can be: in front of him and out to either side, never behind his back or
			# through his legs. For a puck back there he has to turn round, and that takes him a moment.
			var arm := man.stick - man.pos
			var usual := rest - man.pos
			var swung := usual.angle_to(arm)
			if absf(swung) > ARC or arm.length() < 0.5:
				var held := man.pos + usual.normalized().rotated(clampf(swung, -ARC, ARC)) * maxf(arm.length(), 0.5)
				man.reach_vel = (held - rest - (man.reach - man.reach_vel * STEP)) / STEP
				man.reach_vel = man.reach_vel.limit_length(STICK_SPEED)
				man.reach = held - rest
				man.stick = held
				if absf(swung) > ARC and want != Vector2.ZERO:
					man.turns_until = clock + 0.35
					stats["turns_for_it"] = float(stats.get("turns_for_it", 0.0)) + STEP
		# Not through the boards or the netting either.
		man.stick = StickRoom.inside(man.pos + man.facing * 0.3, man.stick, 0.05)
		# How the blade really moved, the swing of his turn included.
		man.stick_vel = (man.stick - man.stick_was) / STEP


func _blade(man: Man) -> Vector2:
	# Where the figures hold their sticks, whichever way he shoots.
	return man.pos + man.facing * 0.95 + man.facing.orthogonal() * MatchDirector.BLADE.x


func _move_puck() -> void:
	puck.begin()
	if owner:
		if owner.role == "G":
			# He has it covered, or on his stick until he has moved it.
			var to := PuckMotion.out_of_net(MatchDirector.inside_rink(owner.stick, 0.1))
			puck.vel = Vector3.ZERO
			puck.pos = Vector3(to.x, 0, to.y)
			puck.trail.append(puck.pos)
			return
		_handle(owner)
		return
	_free_for += STEP
	if _free_for > 8.0 or (puck.pos.y > 0.45 and puck.vel.length() < 0.5 and _free_for > 1.0):
		# Nobody can get at it.
		_whistle(puck_at())
		return
	if _passer and (puck_speed().length() < 2.0 or _free_for > 3.0):
		# A pass that got nowhere is anybody's.
		_passer = null
		_target = null
	var before := puck_at()
	if not _shot.is_empty() and not _shot["settled"]:
		# The goalie is judged before it moves, so one from right in front of him can still go in.
		_follow_shot(before, puck_speed())
		if phase != Phase.PLAY:
			return
		if before.distance_to(puck_at()) > 0.001:
			_why = "save"
		# A rebound starts from the goalie.
		before = puck_at()
	puck.may_score = _shot.get("beaten", false)
	puck.run(PuckMotion.PARTS)
	if puck.in_net:
		_goal()
		return
	if not _shot.is_empty() and _shot["settled"] and puck.strikes.any(func(strike: Dictionary) -> bool: return strike["what"] == "post"):
		# Off the iron: no shot on goal, and the puck is loose.
		_never_got_there()
		_shot = {}
	if (_shot.is_empty() or _shot["settled"] and not _shot.get("in", false)) and sticks.turns_puck(self, before):
		_why = "stick"
		_passer = null
		_target = null
	var at := puck_at()
	var speed := puck_speed()
	if not _shot.is_empty() and _shot["settled"]:
		_follow_shot(at, speed)
	# Whoever is nearest gets the first try, whichever team he is on.
	var order: Array[Man] = men.duplicate()
	order.sort_custom(func(one: Man, two: Man) -> bool: return one.pos.distance_to(at) - (one.hands + one.checking) * 0.008 < two.pos.distance_to(at) - (two.hands + two.checking) * 0.008)
	for man in order:
		if man.leaving or puck.pos.y > 1.7:
			continue
		if man.side == _delayed and man.role != "G":
			# He keeps his stick off it until they are all back onside.
			continue
		if _shot.get("in", false):
			# On its way in past the goalie: nobody gets a stick on it now.
			continue
		var distance := man.pos.distance_to(at)
		if not _shot.is_empty() and not _shot["settled"]:
			# A shot goes by sticks. A body in its way stops it.
			# Anywhere along the way it came this step, not only where it ended up.
			if man.side == (_shot["by"] as Man).side and ShotChoice.tips(self, man, before):
				return
			# The shaft of a stick held across its way turns it aside, if it is at the height the puck comes through.
			var hands := man.pos + man.facing * 0.3
			var crosses: Variant = Geometry2D.segment_intersects_segment(before, at, man.stick, hands)
			if crosses != null and man.role != "G" and not man.bare and man.side != (_shot["by"] as Man).side and speed.length() > 8.0:
				var up := (crosses as Vector2).distance_to(man.stick) / maxf(hands.distance_to(man.stick), 0.1) * 0.95
				if absf(puck.pos.y - up) < 0.09:
					var turned := speed.rotated(_rng.randfn(0.0, 0.6)) * _rng.randf_range(0.3, 0.6)
					puck.pos = Vector3((crosses as Vector2).x, puck.pos.y, (crosses as Vector2).y)
					puck.vel = Vector3(turned.x, _rng.randf_range(-1.0, 2.0), turned.y)
					stats["blocked"][man.side] += 1
					stats["stick_blocks"] = int(stats.get("stick_blocks", 0)) + 1
					_why = "block"
					if FIX.has("trail"):
						_trail_via(before, crosses, before.distance_to(crosses) / maxf(before.distance_to(at), 0.001))
					_note("block", man.side, man)
					_shot = {}
					return
			var hit := Geometry2D.get_closest_point_to_segment(man.pos, before, at)
			if man.role != "G" and man.side != (_shot["by"] as Man).side and hit.distance_to(man.pos) < (BLOCKS.x + BLOCKS.y * man.blocks) * man.body.width and speed.length() > 8.0 and puck.pos.y < 0.5 + 0.9 * man.blocks:
				var way := (hit - man.pos).normalized() if hit.distance_to(man.pos) > 0.01 else -speed.normalized()
				puck.pos = Vector3(hit.x, minf(puck.pos.y, 0.4), hit.y)
				puck.vel = Vector3(way.x, 0, way.y) * _rng.randf_range(1.5, 5.0)
				_why = "block"
				if FIX.has("trail"):
					_trail_via(before, hit, before.distance_to(hit) / maxf(before.distance_to(at), 0.001))
				stats["blocked"][man.side] += 1
				_note("block", man.side, man)
				_shot = {}
				return
			continue
		if man.busy_until > clock:
			continue
		if clock - man.tried_at < 0.2:
			continue
		if man.role == "G":
			# A goalie smothers what is at his feet.
			if distance > REACH or puck.pos.y > 0.45:
				continue
			if speed.length() > 9.0 and _passer == null:
				# Too hot to handle: it is still there for anyone else.
				man.tried_at = clock
				continue
			if _goalie_plays(man, speed):
				_why = "goalie"
				return
			continue
		if man.bare:
			continue
		# Anybody else has to get his blade to it: nothing is his until his stick has met it.
		var blade_was := man.stick_was
		# Whoever the pass is for has his blade down flat and waiting for it.
		var along := BseSolid.comes_within(before - blade_was, at - man.stick, (BLADE_ROUND + 0.01 if FIX.has("meets") else MEETS + (0.04 if man == _target else 0.0)))
		if along < 0.0 or puck.pos.y > 0.2:
			continue
		var met := before.lerp(at, along)
		var blade := blade_was.lerp(man.stick, along)
		var over := speed - man.stick_vel
		var out := (met - blade).normalized() if met.distance_to(blade) > 0.01 else -over.normalized()
		# His blade is never held quite square to it.
		out = out.rotated(_rng.randfn(0.0, 0.12 * exp((70.0 - man.hands) * 0.02)))
		var into := over.dot(out)
		if into >= 0.0:
			# Going away from his blade: it can't stop that.
			continue
		man.tried_at = clock
		# His hands give as it arrives and take the speed out of it: nearly all of it with soft hands.
		var gives := clampf(0.3 - (man.hands - 50.0) * 0.005, 0.04, 0.4)
		if man != _target and _passer and man.side != _passer.side:
			# Someone else's pass he stabs at: he has to read it to meet it softly.
			gives = clampf(0.75 - (man.guard - 50.0) * 0.008, 0.3, 0.9)
		gives *= exp(_rng.randfn(0.0, 0.25))
		var square := clampf(-into / maxf(over.length(), 0.01), 0.0, 1.0)
		var slides := lerpf(1.0, clampf(0.45 - (man.hands - 50.0) * 0.006, 0.1, 0.6), square)
		var left := (over - out * into) * slides - out * into * gives
		var goes := man.stick_vel + left
		puck.vel = Vector3(goes.x, 0, goes.y)
		var on := met + goes * (1.0 - along) * STEP
		puck.pos = Vector3(on.x, 0, on.y)
		puck.trail = PackedVector3Array([Vector3(before.x, puck.trail[0].y, before.y), Vector3(met.x, 0, met.y), puck.pos])
		if FIX.has("trail"):
			_trail_via(before, met, along)
		stats["met"] = int(stats.get("met", 0)) + 1
		_why = "blade"
		if AUD:
			var a_kind := "target" if man == _target else ("pass_other" if _passer else "loose")
			var a_took := left.length() < 4.0 + (man.hands - 50.0) * 0.05 and (goes - man.vel).length() < 4.6 + (man.hands - 50.0) * 0.05
			_h("meet_over_" + a_kind, over.length())
			_h("meet_left_" + a_kind, left.length())
			_h("meet_dv_" + a_kind, (goes - speed).length())
			_h("meet_gap_" + a_kind, met.distance_to(blade))
			_n("meet_" + a_kind + ("_take" if a_took else "_tip"))
			if a_took and over.length() > 8.0:
				_n("meet_hot_takes")
				_h("meet_hot_left", (goes - man.vel).length())
			# How fast his blade was going to get there.
			_h("meet_blade_speed", (man.stick_vel - man.vel).length())
		if left.length() < 4.0 + (man.hands - 50.0) * 0.05 and (goes - man.vel).length() < 4.6 + (man.hands - 50.0) * 0.05:
			# Slow enough against his blade to be his. His blade goes back with it as it gives.
			_take(man)
			man.stick_vel = man.vel + (goes - man.vel).limit_length(STICK_SPEED * 1.4)
			man.reach_vel = man.stick_vel - man.vel
			return
		# Off his stick and away.
		stats["tipped"] = int(stats.get("tipped", 0)) + 1
		var kind := "target" if man == _target else ("mate" if _passer and man.side == _passer.side else ("foe" if _passer else "loose"))
		stats["tip_" + kind] = int(stats.get("tip_" + kind, 0)) + 1
		stats["tip_reach"] = float(stats.get("tip_reach", 0.0)) + man.reach_vel.length()
		stats["tip_left"] = float(stats.get("tip_left", 0.0)) + left.length()
		stats["tip_over"] = float(stats.get("tip_over", 0.0)) + over.length()
		stats["tip_square"] = float(stats.get("tip_square", 0.0)) + square
		man.busy_until = clock + 0.15
		_passer = null
		_target = null
		return
	if not _shot.is_empty() and not _shot["settled"] or _shot.get("in", false):
		return
	# No blade met it. Skates and bodies are in its way all the same.
	for man in order:
		if man.leaving or man.role == "G" or clock - man.kicked_at < 0.3 or (man == _last and _free_for < 0.4):
			continue
		# As he sees it: he moved this step too.
		var start := before + man.vel * STEP
		var feet := Geometry2D.get_closest_point_to_segment(man.pos, start, at)
		var from_him := feet - man.pos
		var over := speed - man.vel
		var near := from_him.length()
		if near < 0.01 or over.dot(from_him) >= 0.0 or over.length() < 1.0:
			continue
		var way := from_him / near
		if puck.pos.y < 0.3 and near < 0.22:
			# Off somebody's skates.
			man.kicked_at = clock
			var bounced := speed - way * over.dot(way) * 1.35
			puck.vel = Vector3(bounced.x, puck.vel.y, bounced.y)
			puck.pos = Vector3(feet.x + bounced.x * STEP * 0.5, puck.pos.y, feet.y + bounced.y * STEP * 0.5)
			stats["skates"] = int(stats.get("skates", 0)) + 1
			stats["loose_skates"] = int(stats.get("loose_skates", 0)) + 1
			_why = "skate"
			if FIX.has("trail"):
				_trail_via(before, feet, before.distance_to(feet) / maxf(before.distance_to(at), 0.001))
			_passer = null
			_target = null
			return
		if puck.pos.y >= 0.3 and puck.pos.y < 1.7 and near < BODY:
			# Into his body: it drops at his feet.
			man.kicked_at = clock
			var dropped := man.vel + (speed - way * over.dot(way) * 1.1 - man.vel) * 0.25
			puck.vel = Vector3(dropped.x, minf(puck.vel.y, 0.0), dropped.y)
			puck.pos = Vector3(feet.x, puck.pos.y, feet.y)
			puck.strikes.append({"what": "body", "at": puck.pos, "speed": over.length()})
			stats["loose_bodies"] = int(stats.get("loose_bodies", 0)) + 1
			_why = "body"
			if FIX.has("trail"):
				_trail_via(before, feet, before.distance_to(feet) / maxf(before.distance_to(at), 0.001))
			_passer = null
			_target = null
			return


## The puck is never tied to anybody. Between touches it slides, bounces off boards and skates and runs away like any
## loose puck. All a carrier can do is get his blade to it and send it to where he will be next, as well as his hands allow.
func _handle(man: Man) -> void:
	var before := puck_at()
	var rest := _blade(man)
	var pace := man.vel.length()
	var lays := not man.swings and clock >= man.swing_at and _slaps(man)
	var strikes := man.doing != "" and man.swings or lays
	var slaps := strikes and not lays and _slaps(man)
	var forward := man.vel / pace if pace > 1.0 else man.facing
	var open_ice := man.doing == "" and pace > 5.0 and _room(man) > 2.2 and man.facing.dot(man.vel) > pace * 0.8 and not law.keeps_it_close(man) and not LiveRush.keeps_it_close(self, man) # RULES
	if clock >= man.touch_at or (man.pushes > 0.0 and not open_ice):
		_plan(man, open_ice)
	var fast := STICK_SPEED * (1.1 + man.hands * 0.005)
	# One hand on the stick: he is slower with it and has less hold of the puck.
	var control: float = OneHand.control(man)
	fast *= lerpf(0.6, 1.0, control)
	var strength: float = (60.0 + man.hands * 0.8) * PuckMotion.PART * control
	var bounce := clampf(0.35 - (man.hands - 50.0) * 0.006, 0.05, 0.45)
	var grip: float = clampf(0.2 + man.hands * 0.003, 0.2, 0.5) * control
	var holds: float = (38.0 + man.hands * 0.6) * PuckMotion.PART * control
	var rough: float = 0.3 * exp((70.0 - man.hands) * 0.03) * (0.6 + pace / 10.0) * OneHand.wild(man)
	var hold := man.facing
	if strikes:
		# He is turning to where it is going, so that is where he will need it.
		var way := net_of(1 - man.side) - man.pos if man.doing == "shoot" else (man.do_to.pos - man.pos if man.do_to else Vector2(dir(man.side), 0))
		var left := maxf(man.do_at - clock, STEP)
		hold = man.facing.rotated(clampf(man.facing.angle_to(way), -2.2 * left, 2.2 * left))
		if man.back_move:
			hold = way.normalized()
	puck.may_score = false
	if strikes:
		# A wrist shot starts at the heel and rolls off the toe, which is what spins it. Everything else goes from the middle.
		var last := clock > man.do_at - 0.14
		man.rolls_to = (OFF_WRIST if last else -0.07) if man.doing == "shoot" and not slaps and not man.back_move else (OFF_SLAP if slaps else OFF_PASS)
	var rolls := (0.35 + man.hands * 0.008) * (2.0 if strikes else 1.0) * PuckMotion.PART
	var a_touch := 0
	var body := man.pos
	var faces_now := man.facing
	for part in PuckMotion.PARTS:
		if FIX.has("turn"):
			# He turned and moved over the whole step, not all at once at the start of it.
			var done := float(part + 1) / PuckMotion.PARTS
			body = man.pos - man.vel * STEP * (1.0 - done)
			faces_now = man.facing_was.slerp(man.facing, done) if man.facing_was.dot(man.facing) > -0.99 else man.facing
			rest = body + faces_now * 0.95 + faces_now.orthogonal() * MatchDirector.BLADE.x
		var at := puck_at()
		var speed := puck_speed()
		# Where he wants it, and so how it has to move.
		var spot := rest + man.facing * man.plan.x + man.facing.orthogonal() * man.plan.y
		# The place he holds it swings round with him as he turns.
		var swings_round := (spot - man.pos).rotated(PI * 0.5) * clampf(man.spin, -4.0, 4.0)
		var want := man.vel + swings_round * (TURNS_WITH if man.on_blade else 0.0) + ((spot - at) * 4.5).limit_length(3.5)
		if strikes and man.back_move:
			# Drawn back across him a little, then swept away off the back of the blade.
			spot = rest - hold * 0.22
			if FIX.has("twohands"):
				# From as far out as he carries it: there is no time to bring it in first.
				spot += man.facing * TwoHands.keeps(Vector2.ZERO, Vector2(0.95, MatchDirector.BLADE.x), 0.0).x
			want = man.vel + ((spot - at) * 8.0).limit_length(4.0) if man.do_at - clock > 0.1 else man.vel + (_sends(man, man.doing) if FIX.has("aim") else hold) * 5.0
		elif strikes:
			var draws := ShotSweep.draws(man)
			spot = ShotSweep.spot(man, hold) if draws else man.pos + hold * 1.05 + hold.orthogonal() * MatchDirector.BLADE.x
			want = man.vel + ((spot - at) * (ShotSweep.DRAWS if draws else 8.0)).limit_length(ShotSweep.DRAWS_MOST) if man.do_at - clock > (ShotSweep.SWEEPS if draws else 0.1) else man.vel + (_sends(man, man.doing) if FIX.has("aim") else hold) * 6.0
		elif man.pushes > 0.0:
			# Open ice: one push ahead, and he skates onto it.
			var across := man.facing.orthogonal()
			want = man.vel + man.facing * man.pushes + across * clampf((spot - at).dot(across) * 4.0, -2.0, 2.0)
			if man.glides and ((at - rest).dot(man.facing) < 0.12 or absf((at - rest).dot(across)) > 0.5 or (speed - man.vel).dot(man.facing) < -0.3):
				# He has caught it up.
				man.glides = false
				man.pushes = 0.0
				man.touch_at = clock
		# His blade goes behind the puck, on the side he has to push it from.
		var change := want - speed
		var push := (change + forward * 0.5).normalized() if change.length() < 0.5 else change.normalized()
		var gap := at - man.stick
		var gap_way := gap.normalized()
		# A puck he hasn't got hold of he stops with whichever side of his blade is nearer.
		var traps := not man.on_blade and not man.glides and clock - man.touched > 0.3
		var to := at + speed * PuckMotion.PART - (gap_way if traps else push) * (BLADE_ROUND - 0.03)
		var blade_wants := speed + (to - man.stick) * (30.0 if traps else 15.0)
		# Only a blade that is behind the puck is on the ice against it. Coming round to get there it is turned away.
		var drives := gap.length() < BLADE_ROUND + 0.03 and (traps or gap_way.dot(push) > 0.1 or change.length() < 0.5)
		if man.on_blade and not man.glides and (not FIX.has("behind") or gap_way.dot(push) > float(FIX.get("behind", 0.0)) or change.length() < 0.5):
			# Cupped in the curve of his blade, it goes where the blade goes.
			drives = true
			blade_wants = want
		elif drives:
			# On it: his blade goes the way the puck should, and takes the puck along.
			blade_wants = (speed if traps else want) + gap_way * (0.1 + rough * 0.4 + (0.6 if traps else 0.0))
		elif gap.length() < 0.4 and (traps or gap_way.dot(push) > 0.0):
			# Coming onto it he slows his blade, so as to meet it and not to slap it. Soft hands meet it softer.
			var most := (speed.dot(gap_way) + 1.5 if traps else want.dot(gap_way)) + rough
			blade_wants -= gap_way * maxf(blade_wants.dot(gap_way) - most, 0.0)
		# Shaken a little he still works the puck, only slower and with less in his hands. Shaken harder he can't.
		var shaken := man.stagger > (0.12 + man.hands * 0.0016 if FIX.has("solid") else 0.0)
		if man.glides or shaken or (slaps and not (FIX.has("slapdown") and man.do_at - clock < 0.15)):
			# It runs on by itself. His stick is where he holds it.
			blade_wants = man.vel + (rest - man.stick) * 10.0
		blade_wants = man.vel + (blade_wants - man.vel).limit_length(fast)
		# Stopping one that is getting away he is as quick as he can be.
		var a_sv0 := man.stick_vel
		var a_s0 := man.stick
		man.stick_vel = man.stick_vel.move_toward(blade_wants, strength * (clampf(1.0 - man.stagger * 2.5, 0.3, 1.0) if FIX.has("solid") else 1.0) * (1.8 if traps else ((0.8 + (man.hands - 50.0) * 0.03) * float(FIX["quick"]) if FIX.has("quick") and not drives else 1.0)))
		var goes := man.stick + man.stick_vel * PuckMotion.PART
		# Only as far as his arms go, and never behind him.
		# Only where a stick in his hands can be: swung so far to either side, and a little nearer or farther.
		var arm := goes - body
		var usual := rest - body
		# With the puck out on his toe he reaches that much further, and at the heel he has it that much closer in.
		var held := body + usual.normalized().rotated(clampf(usual.angle_to(arm), -1.3, 1.3)) * clampf(arm.length(), usual.length() - 0.45 + man.along, usual.length() + 0.55 + man.along)
		held = StickRoom.inside(body + faces_now * 0.3, held, 0.03)
		if held != goes:
			# Stopped at the end of his reach, it doesn't keep the speed it was sent with.
			man.stick_vel = man.vel + ((held - man.stick) / PuckMotion.PART - man.vel).limit_length(fast)
		man.stick = held
		if AUD:
			_n("carry_parts")
			_h("blade_speed", ((man.stick - a_s0) / PuckMotion.PART - man.vel).length())
			_h("blade_accel", (man.stick_vel - a_sv0).length() / PuckMotion.PART)
			var a_bs := ((man.stick - a_s0) / PuckMotion.PART - man.vel).length()
			if a_bs > 13.0:
				_n("blade_fast_parts")
				if part == 0:
					_n("blade_fast_first_part")
			if a_bs > 25.0:
				_n("blade_jump_parts")
			if held != goes:
				_n("blade_clamped")
		puck._move(PuckMotion.PART)
		puck.trail.append(puck.pos)
		# The blade is the only thing of his that moves the puck.
		at = puck_at()
		var apart := at - man.stick
		var far := apart.length()
		if far < ((BLADE_ROUND + 0.005 if FIX.has("nopull") else BLADE_ROUND + 0.04) if man.on_blade or traps else BLADE_ROUND) and puck.pos.y < 0.2 and not man.glides and man.stagger <= 0.0 and not slaps:
			var out := apart / far if far > 0.001 else push
			var lets_slip := false
			if drives:
				speed = puck_speed()
				var a_v0 := speed
				var a_on := man.on_blade
				a_touch += 1
				# His hands give as it meets the puck, so it gets no more than he means it to. Hard hands give less.
				var gives := want + (man.stick_vel - want).limit_length(rough + 0.3)
				var over := speed - gives
				var into := over.dot(out)
				var pulls := (speed - man.stick_vel).dot(out)
				# The toe hooks round the puck, so that is where he can drag it back from.
				if man.on_blade and pulls > (0.8 + man.hands * 0.02 + maxf(man.along, 0.0) * 6.0) * control and not traps:
					# His blade is leaving it faster than the curve can bring it along: it stays behind, and he has to come round it.
					man.on_blade = false
					lets_slip = true
				elif man.on_blade:
					# The curve of the blade and his wrists keep it there, as long as it isn't asked to change too fast.
					var held_to := speed.move_toward(man.stick_vel + (gives - man.stick_vel).limit_length(0.5), holds)
					if FIX.has("nopull"):
						# A blade pushes. It can't pull a puck back towards itself.
						var back := (held_to - speed).dot(out)
						if back < 0.0:
							held_to -= out * back
					speed = held_to
				elif into < 0.0:
					speed -= out * into * (1.0 + (bounce if into < -1.5 else 0.0))
					if not man.on_blade:
						# Meeting it again is where hands show: a bobble for some, nothing for others.
						var miss := 0.2 * exp((70.0 - man.hands) * float(FIX.get("slope", 0.03))) * (0.5 + pace / 8.0) * (1.0 + 0.7 * clampf((2.6 - _room(man)) / 2.6, 0.0, 1.0)) * (0.4 if strikes else 1.0) * float(FIX.get("bobble", 1.0)) * OneHand.wild(man)
						speed += Vector2(_rng.randfn(0.0, miss), _rng.randfn(0.0, miss))
						stats["touches"] = int(stats.get("touches", 0)) + 1
				# The curve of the blade keeps it from sliding off the end.
				over = speed - gives
				speed -= (over - out * over.dot(out)) * grip
				puck.vel = Vector3(speed.x, puck.vel.y, speed.y)
				# It slides along the blade as fast as it moves across it, and he rolls it to where he wants it.
				man.along = move_toward(man.along + (speed - gives).dot(_toe_way(man)) * PuckMotion.PART * SLIDES * exp((70.0 - man.hands) * 0.015), man.rolls_to, rolls)
				if man.along < HEEL or man.along > TOE:
					# Off the end of his blade.
					stats["off_the_end"] = int(stats.get("off_the_end", 0)) + 1
					man.along = clampf(man.along, HEEL, TOE)
					man.on_blade = false
					lets_slip = true
				if AUD:
					var a_dv := speed - a_v0
					var a_n := a_dv.dot(out)
					_n("touch_parts")
					_n("touch_parts_cupped" if a_on else "touch_parts_meeting")
					if a_n < -0.02:
						_n("pull_parts")
						_h("pull_dv", -a_n)
						if (a_v0 - man.stick_vel).dot(out) > 0.0:
							_n("pull_parts_separating")
					elif a_n > 0.02:
						_h("push_dv", a_n)
					_h("tang_dv", (a_dv - out * a_n).length())
					if far > BLADE_ROUND:
						_n("touch_parts_at_a_distance")
				if lets_slip:
					if AUD:
						_n("slips")
					continue
				var on := (man.stick + out * BLADE_ROUND).lerp(at, (1.0 if FIX.has("nopull") else 0.5) if far > BLADE_ROUND else 0.0)
				if AUD:
					_h("snap_in" if far > BLADE_ROUND else "snap_out", on.distance_to(at))
					if man.touched < 0.0:
						_h("take_to_touch", clock - man.got_at)
				puck.pos = Vector3(on.x, puck.pos.y, on.y)
				puck.trail[puck.trail.size() - 1] = puck.pos
				man.on_blade = true
				man.touched = clock
				# Which side of the blade it is on: the forehand faces across his body.
				var faces := -out.dot(man.facing.orthogonal())
				if faces < -0.4:
					man.backhand = true
				elif faces > -0.05:
					man.backhand = false
				if man.pushes > 0.0 and (speed - man.vel).dot(man.facing) > man.pushes * 0.85:
					man.glides = true
					man.on_blade = false
			elif AUD:
				_n("ghost_parts")
				_h("ghost_depth", BLADE_ROUND - far)
		elif far > BLADE_ROUND + 0.06:
			man.on_blade = false
		elif AUD and far < BLADE_ROUND and puck.pos.y < 0.2:
			_n("ghost_parts_idle")
	man.reach = man.stick - rest
	man.reach_vel = man.stick_vel - man.vel
	var at := puck_at()
	for other in men:
		if other == man or other.leaving:
			continue
		var near := Geometry2D.get_closest_point_to_segment(other.pos, before, at)
		var way := near - other.pos
		var over := puck_speed() - other.vel
		if way.length() < 0.22 and way.length() > 0.01 and over.dot(way) < 0.0 and puck.pos.y < 0.5 and clock - other.kicked_at > 0.3:
			other.kicked_at = clock
			man.on_blade = false
			# Off somebody's skates.
			way = way.normalized()
			var bounced := puck_speed() - way * over.dot(way) * 1.35
			puck.vel = Vector3(bounced.x, puck.vel.y, bounced.y)
			stats["skates"] = int(stats.get("skates", 0)) + 1
			_why = "carry_skate"
	if AUD:
		_audit_carry(man, a_touch)
	man.gathers = at.distance_to(man.stick) > 0.4
	var off := at.distance_to(rest)
	var nearest := INF
	for other in sides[1 - man.side].on:
		if other.role == "G" or other.busy_until <= clock and not other.bare:
			nearest = minf(nearest, other.stick.distance_to(at))
	# Good hands get a stick back on one that has run away from them. Poor ones watch it go.
	var gets_back := (man.hands - 70.0) * float(FIX.get("recover", 0.0))
	if off > 3.0 + gets_back or off > STICK_REACH + STRETCHES + gets_back and nearest < off - STICK_REACH * 0.5 + gets_back:
		# It has got away from him, and is anybody's.
		stats["lost"] = int(stats.get("lost", 0)) + 1
		_n("lost_" + _bin(man))
		_release(man, 0.0)
	elif FIX.has("goesback"):
		# Behind him, or in his feet, where no stick in his hands can get at it: it isn't his any more. He has to turn
		# round for it like anybody else, and it is there for whoever gets a stick on it first.
		var from_him := at - man.pos
		var out_of_reach := from_him.dot(man.facing) < -0.2 or from_him.length() < 0.36
		man.behind_for = man.behind_for + STEP if out_of_reach and at.distance_to(man.stick) > BLADE_ROUND + 0.12 else 0.0
		if man.behind_for > 0.3:
			man.behind_for = 0.0
			man.turns_until = clock + 0.5
			stats["lost"] = int(stats.get("lost", 0)) + 1
			stats["lost_behind"] = int(stats.get("lost_behind", 0)) + 1
			_release(man, 0.0)


## Which way the toe of his blade points. It turns with the stick as he swings it round himself.
func _toe_way(man: Man) -> Vector2:
	var usual := man.facing * 0.95 + man.facing.orthogonal() * MatchDirector.BLADE.x
	return man.facing.rotated(clampf(usual.angle_to(man.stick - man.pos), -1.3, 1.3))


## Where on his blade he wants the puck for what he is about to do with it: cupped at the heel when somebody is on him, out
## on the toe to reach for something or to drag it back, and rolling a little either way when nothing is going on.
func _along_blade(man: Man, spot: Vector2, pressed: float) -> float:
	var on := _rng.randf_range(-0.05, 0.05)
	if man.pushes > 0.0:
		on = 0.02
	elif spot.x < -0.1:
		on = 0.10
	elif spot.x > 0.35 or absf(spot.y) > 0.6:
		on = 0.08
	elif pressed > 0.4:
		on = -0.08
	return clampf(on + _rng.randfn(0.0, 0.015 * exp((70.0 - man.hands) * 0.03)), -0.11, 0.11)


## Where he means to have the puck for the next moment: ahead and across from where he holds his stick.
func _plan(man: Man, open_ice: bool) -> void:
	var pace := man.vel.length()
	var room := _room(man)
	var pressed := clampf((2.6 - room) / 2.6, 0.0, 1.0)
	var time := lerpf(0.7, 0.3, pressed) * _rng.randf_range(0.8, 1.25)
	var spot := Vector2(0.1, 0.0)
	man.pushes = 0.0
	man.glides = false
	if open_ice and room > 2.4 and man.want.dot(man.vel) > man.want.length() * pace * 0.85:
		# He pushes it ahead and skates onto it. Soft hands keep it nearer.
		man.pushes = _rng.randf_range(0.5, 1.1) * (1.3 - man.hands * 0.005)
		time = _rng.randf_range(0.6, 1.0)
	elif pressed > 0.35 or _rng.randf() < 0.1:
		# Side to side, away from whoever is on him: wider with good hands.
		man.touch_side = -man.touch_side
		spot.y = man.touch_side * (0.08 + 0.22 * pressed + maxf(man.hands - 50.0, 0.0) * 0.003)
	if room < 2.8 and man.pushes == 0.0:
		# He keeps it away from the bodies and sticks round him. Good hands find the safe side more often.
		var rest := _blade(man)
		var at := puck_at()
		var best := spot
		var best_worth := -INF
		for turn: Vector2 in PROTECTS:
			var tried := spot + Vector2(turn.y, turn.x) * 0.6
			var there := rest + man.vel * 0.3 + man.facing * tried.x + man.facing.orthogonal() * tried.y
			var worth := _rng.randfn(0.0, (100.0 - man.hands) * 0.004) - turn.length() * 0.25
			var clear := 1.2
			var from_sticks := 0.7
			for other in sides[1 - man.side].on:
				if other.pos.distance_squared_to(man.pos) > 16.0:
					continue
				var way := Geometry2D.get_closest_point_to_segment(other.pos + other.vel * 0.2, at, there)
				clear = minf(clear, way.distance_to(other.pos + other.vel * 0.2))
				if other.role != "G" and not other.bare:
					from_sticks = minf(from_sticks, there.distance_to(_blade(other) + other.vel * 0.3))
			worth += clear + from_sticks * 0.7
			if worth > best_worth:
				best_worth = worth
				best = tried
		spot = best
	# Not so near his feet or so far round to his backhand that he would have to stand his stick on end.
	spot.x = maxf(spot.x, -0.15)
	var side := signf(MatchDirector.BLADE.x)
	spot.y = maxf(spot.y * side, -absf(MatchDirector.BLADE.x) - MOST_BACKHAND) * side
	var meant := spot
	if FIX.has("twohands"):
		spot = TwoHands.keeps(spot, Vector2(0.95, MatchDirector.BLADE.x), pressed)
	# Nobody puts it exactly where he means to.
	var miss := 0.05 * exp((70.0 - man.hands) * 0.03) * (0.5 + pace / 8.0) * (1.0 + 0.7 * pressed)
	man.plan = spot + Vector2(_rng.randfn(0.0, miss), _rng.randfn(0.0, miss))
	man.rolls_to = _along_blade(man, meant, pressed)
	man.touch_at = clock + time


## His blade meets a pass or a loose puck and takes the speed out of it: nearly all of it with soft hands.
func _cushion(man: Man, before: Vector2, touch: float) -> void:
	var at := Geometry2D.get_closest_point_to_segment(man.stick, before, puck_at())
	var over := puck_speed() - man.vel
	var left: Vector2 = over * clampf(0.3 - (man.hands - 50.0) * 0.005, 0.04, 0.4) * OneHand.wild(man)
	left = left.rotated(_rng.randfn(0.0, 0.5))
	# Only what his blade really met is taken out of it. One that he just got a piece of keeps most of its speed.
	left = over.lerp(left, clampf(1.0 - (touch - 0.2) / 0.6, 0.6, 1.0))
	puck.pos = Vector3(at.x, 0, at.y)
	puck.vel = Vector3(man.vel.x + left.x, 0, man.vel.y + left.y)
	puck.trail = PackedVector3Array([Vector3(before.x, puck.trail[0].y, before.y), puck.pos])


func _take(man: Man) -> void:
	if _passer and man.side == _passer.side and man != _passer:
		stats["passes_made"][man.side] += 1
	elif _last and _last.side != man.side and _last.role != "G" and _free_for < 2.5 and _stripped_by and _stripped_by.side == man.side:
		stats["takeaways"][man.side] += 1
	_stripped_by = null
	var passed_by := _passer
	if _last == null or _last.side != man.side:
		# It has changed hands: the defenders who were up the ice see it at once and start back.
		for other in sides[1 - man.side].on:
			if not other.role in ["LD", "RD"]:
				other.looks_at = minf(other.looks_at, clock + LiveSense.turns_back(other))
			else:
				other.looks_at = minf(other.looks_at, clock + clampf(0.12 - 0.07 * other.defends, 0.02, 0.3))
	man.fed = _passer != null and _passer.side == man.side and _passer != man
	owner = man
	if AUD:
		_h("take_gap", puck_at().distance_to(man.stick))
		_n("takes_" + _bin(man))
		_run_touch = 0
		_run_gap = 0
	# His blade goes the rest of the way to the puck. The puck doesn't come to it.
	man.gathers = false
	# He has it wherever on his blade it met it, and brings it to the middle.
	man.along = clampf((puck_at() - man.stick).dot(_toe_way(man)), -0.11, 0.11)
	man.rolls_to = 0.0
	man.touch_at = clock + 0.1
	man.plan = Vector2(0.1, 0.0)
	man.pushes = 0.0
	man.glides = false
	man.on_blade = false
	man.backhand = false
	man.back_move = false
	man.touched = -9.0
	man.got_at = clock
	man.round_by = 0.0
	man.doing = ""
	_passer = null
	_target = null
	_never_got_there()
	_shot = {}
	# He needs a moment to settle it and look up.
	man.think_at = clock + 0.75 - man.hands * 0.003
	man.wants_once = false
	ShotChoice.at_once(self, man)
	LiveRush.at_once(self, man, passed_by)
	stats["holds"] += 1
	_note("has", man.side, man)


## A shot nears the net: the goalie stops what he can get to.
func _follow_shot(at: Vector2, speed: Vector2) -> void:
	var by: Man = _shot["by"]
	var net := net_of(1 - by.side)
	var goalie := sides[1 - by.side].goalie
	var towards := -dir(1 - by.side)
	if law.empty_net_shot(at, speed): # RULES
		return
	if not _shot["settled"]:
		var left := (goalie.pos.x - at.x) * towards
		if not _shot.has("told") and speed.x * towards > 2.0 and left / (speed.x * towards) < 0.2:
			# He moves for it before it gets to him, whether he gets there or not.
			_shot["told"] = true
			var soon := maxf(left, 0.0) / (speed.x * towards)
			var comes := Vector2(goalie.pos.x, at.y + speed.y * soon)
			var high := puck.pos.y + puck.vel.y * soon > 0.45
			var move := "save"
			if high and absf(comes.y - goalie.pos.y) > 0.15:
				move = "blocker" if (comes - goalie.pos).dot(-goalie.facing.orthogonal()) > 0.0 else "glove"
			_note("reaches", goalie.side, goalie, {"move": move})
		if speed.x * towards < 2.0 or absf(at.x) > GOAL_LINE + 0.3:
			# Going nowhere near.
			stats["missed"][by.side] += 1
			_shot["settled"] = true
		elif left < maxf(speed.length() * STEP * 1.2, 0.35):
			_shot["settled"] = true
			# Where it crosses his line, and whether it would be in.
			var time := maxf(left, 0.0) / maxf(speed.x * towards, 1.0)
			var across := at.y + speed.y * time
			var height := maxf(puck.pos.y + puck.vel.y * time, 0.0)
			var goal_time := maxf((net.x - at.x) * towards, 0.0) / maxf(speed.x * towards, 1.0)
			var on_net := absf(at.y + speed.y * goal_time) < PuckMotion.GOAL_HALF_WIDTH and puck.pos.y + puck.vel.y * goal_time - 4.9 * goal_time * goal_time < PuckMotion.GOAL_HEIGHT
			if not on_net:
				stats["missed"][by.side] += 1
				_shot["beaten"] = true
				_shot["wide"] = true
				return
			stats["shots"][by.side] += 1
			var off := Vector2(across - goalie.pos.y, maxf(height - 0.75, 0.0) * 0.85).length()
			# He sees it late from close in, and through bodies in front of him.
			var flown := (_shot["from"] as Vector2).distance_to(at)
			# What counts is time: how long it is on its way, less how long he takes to react. Reading it early helps.
			var to_react := 0.19 - (goalie.rated("reflexes") - 70.0) * 0.0015 - 0.08 - 0.02 * goalie.reads - ShotSweep.tells(by, _shot["kind"], law.in_shootout())
			# What kind of shot it is decides which of his ratings stop it: from far out the one who stays on his feet, in
			# close the one who gets down, and a man carrying it across him the one who doesn't drop too soon.
			var kind := Goaltending.CLOSE
			var came := (_shot["from"] as Vector2).distance_to(net)
			if came > FAR_SHOT:
				kind = Goaltending.FAR
			elif came < 4.5 and absf(by.vel.y) > 3.0:
				kind = Goaltending.AROUND
			var craft := goalie.skill(kind) if FIX.has("craft") else -1.0
			var places := goalie.rated("positioning") if craft < 0.0 else (goalie.rated("positioning") + craft) * 0.5
			var quick := goalie.rated("reflexes") if craft < 0.0 else (goalie.rated("reflexes") + craft) * 0.5
			var tight := goalie.rated("reflexes") if craft < 0.0 else craft
			var seen := 0.35 + 0.65 * smoothstep(0.0, 0.24, flown / maxf(speed.length(), 5.0) - to_react)
			for man in men:
				if man.role != "G" and man.pos.distance_to(goalie.pos) < 2.4 and (man.pos.x - goalie.pos.x) * towards < 0.0:
					# Right in his line of sight he hides it. Beside it he is only something else to look round.
					var hides := absf((man.pos - goalie.pos).cross(goalie.pos.direction_to(_shot["from"])))
					seen *= 0.9 if not FIX.has("room") else lerpf(0.84, 0.97, smoothstep(0.3, 0.8, hides))
			var covers := 0.42 + (places - 50.0) * 0.004
			var gets := covers + (REACHES + 0.18 + (quick - 70.0) * 0.007) * seen
			# Even square to it there are holes: between the pads, over the shoulder, under the arm.
			var hole := clampf(HOLES + (1.0 - seen) * 0.09 * ShotSweep.opens(by, _shot["kind"], goalie, law.in_shootout()) + ((by.shooting - 70.0) - (tight - 70.0)) * 0.0015, 0.01, 0.4)
			var stops := (1.0 - smoothstep(covers * 0.95, gets + 0.1, off) * 0.95) * (1.0 - hole)
			stops = 1.0 - minf((1.0 - stops) * GoalieMind.lets_in(self, goalie, _shot["from"], net), 1.0)
			# How many should have gone in, for checks: steadier over a few games than those that did.
			stats["likely"] = float(stats.get("likely", 0.0)) + 1.0 - stops
			if _rng.randf() < stops:
				# Where it meets him: on its own line, as far across as he reached for it.
				_save(goalie, by, speed, Vector2(goalie.pos.x - towards * 0.2, clampf(across, goalie.pos.y - 1.0, goalie.pos.y + 1.0)), height)
			else:
				_shot["beaten"] = true
				_shot["in"] = true
	elif puck.pos.y <= 0.0 and speed.length() < 6.0 or absf(at.x) > GOAL_LINE + 0.5 or clock - float(_shot["time"]) > 2.5:
		_never_got_there()
		_shot = {}


## It beat him and still didn't get to the net, because it went past or somebody got to it first: that was never a shot on goal.
func _never_got_there() -> void:
	if not _shot.get("in", false):
		return
	_shot["in"] = false
	stats["shots"][(_shot["by"] as Man).side] -= 1
	stats["missed"][(_shot["by"] as Man).side] += 1


func _save(goalie: Man, by: Man, speed: Vector2, where: Vector2, height: float) -> void:
	_note("save", goalie.side, goalie, {"by": by.player.id})
	var holds := 0.17 + (goalie.rated("rebounds") - 50.0) * 0.005 - (speed.length() - 25.0) * 0.006
	holds *= GoalieMind.holds_on(goalie)
	if _rng.randf() < holds:
		stats["freezes"] += 1
		_shot = {}
		_h("held_save_from_goalie", puck_at().distance_to(goalie.pos))
		_h("held_save_height", puck.pos.y)
		if puck.pos.y > 0.1:
			_n("held_save_hangs_in_air")
		_a_frozen = true
		_whistle(goalie.pos)
		# A low one he smothers. A high one stays in his glove.
		goalie.covering = height < 0.45
		if FIX.has("glove"):
			_caught_by = goalie
			puck.vel = Vector3(speed.x, puck.vel.y, speed.y)
		return
	# Off his pads and out in front or into the corner.
	# It comes off him where it hit him: off a pad along the ice, or it drops from his body or his glove.
	var out := Vector2(dir(goalie.side), _rng.randf_range(-1.4, 1.4) + signf(where.y - goalie.pos.y) * 0.5).normalized()
	var came_from := Vector2(puck.trail[0].x, puck.trail[0].z)
	puck.pos = Vector3(where.x + out.x * 0.12, minf(height, 0.9), where.y + out.y * 0.12)
	puck.vel = Vector3(out.x, 0, out.y) * _rng.randf_range(2.5, 8.0) * (0.6 if height > 0.45 else 1.0)
	_trail_via(came_from, where, 0.75)
	_shot = {}
	_last = goalie
	goalie.busy_until = clock + 0.5


## What the goalie does with a puck in his reach. False if he leaves it for whoever else can get to it.
func _goalie_plays(goalie: Man, speed: Vector2) -> bool:
	var away := puck_at().distance_to(goalie.pos)
	if speed.length() > 9.0:
		if _passer == null or away > 0.7:
			# Too hard to play with his stick: only what hits him stops.
			return false
		# A hard pass through his crease hits a pad and dies there.
		goalie.tried_at = clock
		var off := Vector2(dir(goalie.side), _rng.randf_range(-1.2, 1.2)).normalized() * _rng.randf_range(1.5, 4.5)
		puck.vel = Vector3(off.x, 0, off.y)
		_passer = null
		_target = null
		_last = goalie
		stats["pad_stops"] = int(stats.get("pad_stops", 0)) + 1
		_note("reaches", goalie.side, goalie, {"move": "save"})
		return true
	if _passer and _passer.side == goalie.side and _target != goalie and speed.length() > 3.0:
		# His own side's pass, and not for him.
		return false
	# A puck at his feet: he covers it when they are on top of him and moves it when they aren't.
	var near := 99.0
	for other in sides[1 - goalie.side].on:
		near = minf(near, other.pos.distance_to(goalie.pos))
	if near < GoalieMind.covers_at(goalie, 2.0):
		if away > 0.8:
			# He has to get on top of it first, and until he does it is anybody's.
			return false
		goalie.tried_at = clock
		stats["freezes"] += 1
		stats["covers"] = int(stats.get("covers", 0)) + 1
		_a_frozen = true
		goalie.covering = true
		_note("reaches", goalie.side, goalie, {"move": "save"})
		_whistle(goalie.pos)
		return true
	goalie.tried_at = clock
	var best: Man
	var best_open := 0.3
	for mate in sides[goalie.side].on:
		if mate == goalie or mate.down > 0.0 or mate.bare:
			continue
		var open := _lane(puck_at(), mate.pos, goalie.side)
		if open > best_open:
			best_open = open
			best = mate
	owner = goalie
	_never_got_there()
	_shot = {}
	_passer = null
	_target = null
	if best:
		_pass(goalie, best)
	else:
		_dump(goalie)
	return true


func _goal() -> void:
	if law.shootout_goal(): # RULES
		return
	var by: Man = _shot.get("by", _last)
	var side := 0 if puck.pos.x > 0.0 else 1
	stats["goals"][side] += 1
	sides[1 - side].goalie.beaten_at = clock
	if by and by.side == side and _shot.get("wide", false):
		# It looked to be going wide and went in.
		stats["missed"][side] -= 1
		stats["shots"][side] += 1
	var told := book.goal(side, by) # RULES: strength, assists, and whether the net was empty.
	told["distance"] = (_shot.get("from", puck_at()) as Vector2).distance_to(net_of(1 - side))
	_note("goal", side, by, told)
	pens.scored(self, side, by) # PENALTIES
	if law.scored(side, by):
		return
	_set_faceoff(Vector2.ZERO, 7.0, true)


# --- Sticks and bodies ---

func _check() -> void:
	if owner == null or owner.role == "G":
		return
	var carrier := owner
	for man in sides[1 - carrier.side].on:
		if man.role == "G" or man.busy_until > clock:
			continue
		var apart := man.pos.distance_to(carrier.pos)
		# A stick on the puck: his blade has to hit it, and harder than the carrier's blade is holding it.
		var gap := puck_at() - man.stick
		if not man.bare and gap.length() < MEETS + 0.03 and clock >= man.poke_at and puck.pos.y < 0.2:
			var out := gap.normalized() if gap.length() > 0.01 else man.facing
			var into: float = (man.stick_vel - puck_speed()).dot(out) * OneHand.power(man)
			if into > 0.3:
				man.poke_at = clock + _rng.randf_range(0.45, 0.8)
				stats["poke_tries"] = int(stats.get("poke_tries", 0)) + 1
				# Cupped in his blade it stands a light touch. Loose in front of him it doesn't. A good checker gets more of it.
				var held := (POKE_HOLDS + (carrier.hands - 50.0) * 0.04) * (1.0 - carrier.along * 1.6 if carrier.on_blade else 0.55) * OneHand.control(carrier) * exp(_rng.randfn(0.0, 0.4)) - (man.guard - 60.0) * 0.02
				if into > held:
					var knocked := puck_speed() + out.rotated(_rng.randfn(0.0, 0.3)) * into * _rng.randf_range(0.8, 1.4)
					puck.vel = Vector3(knocked.x, 0, knocked.y)
					_why = "poke"
					_n("poked_" + _bin(carrier))
					carrier.on_blade = false
					_release(carrier, 0.3)
					man.busy_until = clock + 0.2
					_stripped_by = man
					_note("poke", man.side, man)
					return
		# A shoulder into him.
		var closing := (man.vel_in - carrier.vel_in).dot(HitForce.toward(man, carrier))
		if (man.met.has(carrier) or not FIX.has("solid") and apart < APART + 0.05) and closing > HitForce.LEAST and clock >= man.hit_at and HitForce.full(man, carrier) > HitForce.BRUSH:
			man.hit_at = clock + 2.5
			var eager := (0.08 + man.checking * 0.0016 + 0.1 * man.player.tendency("physical")) * 0.5
			if FIX.has("commit"):
				# He made up his mind on the way in, see _body_or_stay.
				eager = 1.0 if man.commits and clock <= man.commits_until and (not FIX.has("turnfirst") or TurnFirst.can_check(man, HitForce.toward(man, carrier))) else 0.0
				man.commits = false
			if _rng.randf() > eager:
				if FIX.has("solid") and closing > RUNS_INTO and man.vel_in.dot(HitForce.toward(man, carrier)) > closing * 0.5:
					# He ran right into him all the same. The bodies have settled that already (see _bodies_meet), and it is a hit.
					stats["hits"][man.side] += 1
					stats["ran_into"] = int(stats.get("ran_into", 0)) + 1
					if AUD:
						_n("ran_" + ("just_got_it" if clock - carrier.got_at < 0.7 else ("behind" if (man.pos - carrier.pos).dot(carrier.facing) < 0.0 else "front")) + ("_staggered" if man.stagger > 0.0 or carrier.stagger > 0.0 else ""))
						_h("ran_want", (man.want - carrier.vel_in).dot(man.pos.direction_to(carrier.pos)))
					var bumped := HitForce.ran_into(man, carrier, closing, _braced(carrier, man))
					stats["hit_" + bumped.kind] = int(stats.get("hit_" + bumped.kind, 0)) + 1
					coach.was_hit(carrier, bumped)
					_note("hit", man.side, man, bumped.note(carrier))
				continue
			# How hard, and everything that comes of it: see HitForce. Ready for it he takes it in his legs. Not having seen it, he takes all of it.
			var braced := _braced(carrier, man)
			var hit := HitForce.check(man, carrier, closing, _rng.randf(), braced)
			carrier.vel += hit.change
			carrier.knock += hit.change
			man.vel += hit.back
			man.knock += hit.back
			if hit.pinned:
				puck.strikes.append({"what": "body", "at": Vector3(carrier.pos.x, 1.2, carrier.pos.y), "speed": hit.change.length()})
			carrier.stagger = maxf(carrier.stagger, hit.stagger * carrier.body.shrugs)
			man.stagger = maxf(man.stagger, hit.bounce)
			stats["hits"][man.side] += 1
			stats["hit_" + hit.kind] = int(stats.get("hit_" + hit.kind, 0)) + 1
			coach.was_hit(carrier, hit)
			_stripped_by = man
			_note("hit", man.side, man, hit.note(carrier))
			if hit.falls:
				stats["down_hits"] = int(stats.get("down_hits", 0)) + 1
				var fall := Contact.fall_time(carrier.vel.length(), hit.force, carrier.body.feet(carrier.skate, carrier.checking))
				carrier.falls += 1
				carrier.fell_force = hit.force
				carrier.fell_way = hit.change.normalized()
				carrier.fell_from = carrier.vel_in
				carrier.down = fall["total"]
				carrier.down_for = fall["total"]
				carrier.up_for = fall["up"]
				stats["falls"] = int(stats.get("falls", 0)) + 1
				_release(carrier, float(fall["total"]))
				return
			# Knocked off the puck, or strong enough to keep it.
			if _rng.randf() < clampf(0.25 + hit.force * 0.09 - (carrier.body.holds(carrier.skate, carrier.checking) - 60.0) * 0.006, 0.08, 0.85):
				_release(carrier, 0.6)
				return


func _note(what: String, side: int, man: Man, more := {}) -> void:
	var event := {"what": what, "time": played, "period": period, "side": side, "player": man.player.id if man else 0}
	if what == "reaches" and man and more.get("move", "") == "save":
		if clock - man.down_at > 0.85:
			man.first_down = clock
		man.down_at = clock
	event.merge(more)
	events.append(event)
