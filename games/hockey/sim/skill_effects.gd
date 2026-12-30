class_name SkillEffects
extends RefCounted
## What the parts of a skater's ratings (Skills) do in a game, for GameSim. How good he is as a whole comes from the averages. This is
## about what he is better or worse at than those say, so it is exactly 1.0, or 0 points, for a player who is as good at
## everything, and a league keeps its averages. None of it draws luck of its own.

## Places in Skater.knack and Bench.knack, where 1 is twenty points.
enum {PROTECTION, GAP, BLOCKING, LANES}

## How far each part usually is from the average it is compared with, so that a usual player gets nothing. Measured over the regulars of
## new leagues. What isn't here is 0.
const USUAL := {
	"F": {"toughness": -1.7, "edge_work": -0.1},
	"D": {"toughness": -4.5, "edge_work": 0.0, "wrist_accuracy": -3.3, "slap_accuracy": -3.2, "quick_release": -3.4, "slap_power": 9.8},
}

## One against one (PuckBattle), in its points for twenty points of rating.
const PROTECTS := 3.5
const HOLDS_GAP := 4.0
const DEKES := 3.0
const EDGES := 1.6
const STANDS := 1.6
const STICK := 1.6
## Protecting the puck makes a defender reach: how much more often it is a penalty.
const DRAWS := 0.35
## For everyone on the ice together: losing the puck in the other end, getting over the blue line and rushes against them,
## shots they block, how good the ones are that get past them, and what a stick in the lane does to every chance.
const KEEPS := -0.09
const ENTRIES := -0.04
const RUSHES := -0.10
const BLOCKS := 0.24
const SCREENS := -0.02
const CLOSES := -0.035
## Rating points he brings his line.
const SEES := 1.6
const HITS_STICKS := 1.2
const STRETCHES := 1.2
const COVERS := 2.0
const WINS_PUCKS := 1.6
## How much better his shot is, by where it is from, and how much more often he misses or has it blocked.
const SHOT := {
	"crease": {"wrist_accuracy": 0.035, "quick_release": 0.035, "offensive_stick": 0.045, "shot_vision": 0.03, "strength": 0.02},
	"slot": {"wrist_accuracy": 0.05, "wrist_power": 0.035, "quick_release": 0.035, "shot_vision": 0.035},
	"outside": {"wrist_accuracy": 0.05, "wrist_power": 0.05, "quick_release": 0.02, "shot_vision": 0.035},
	"point": {"slap_accuracy": 0.06, "slap_power": 0.07, "shot_vision": 0.035},
}
const MISSES := -0.10
const GETS_THROUGH := {"quick_release": -0.10, "shot_decisions": -0.08}
## Poor hands lose pucks nobody took.
const FUMBLES := -0.18
## Net-front hands: how much more often the chance in close is his, and how much better it is.
const NET_FINDS := 1.25
const NET_FINISH := 1.12
## How often someone gets hurt and for how long, for twenty points of durability, and how much of a small injury a tough one sits out.
const HURTS := -0.42
const HEALS := -0.22
const SHRUGS := -0.45


## How much better he is at a part than the rest of him says, where 1 is twenty points.
static func edge(player: Player, key: String) -> float:
	return _edge(player, key, _base(player, key))


static func _edge(player: Player, key: String, base: float) -> float:
	return clampf((player.rating(key) - base - float((USUAL[player.group()] as Dictionary).get(key, 0.0))) / 20.0, -1.5, 1.5)


## What a part is compared with. Edge work, balance and toughness follow from more than one of the others, see Skills.
static func _base(player: Player, key: String) -> float:
	match key:
		"edge_work":
			return player.legs()
		"balance":
			return (player.rating("checking") + player.legs()) / 2.0
		"toughness":
			return player.rating("checking") * 0.4 + player.overall() * 0.6
	return player.rating(Skills.FALLBACK[key])


## Gets a skater ready.
static func apply(skater: GameSim.Skater) -> void:
	var player := skater.player
	if not Skills.is_split(player):
		skater.net_hands = SubSkills.has_trait(player, "net_front_hands")
		return
	var at := {}
	var bases := {}
	for key: String in Skills.FALLBACK:
		var group: String = key if key in ["edge_work", "balance", "toughness"] else Skills.FALLBACK[key]
		if not bases.has(group):
			bases[group] = _base(player, key)
		at[key] = _edge(player, key, bases[group])
	skater.knack = Vector4(at["puck_protection"], at["gap_control"], at["shot_blocking"], (at["defensive_stick"] + at["defensive_pass_vision"]) / 2.0)
	skater.net_hands = SubSkills.has_trait(player, "net_front_hands")
	skater.create += SEES * at["pass_vision"] + HITS_STICKS * at["pass_accuracy"]
	skater.move += STRETCHES * at["pass_power"] + EDGES * at["edge_work"]
	skater.guard += COVERS * at["defensive_positioning"]
	skater.press += WINS_PUCKS * (at["checking_power"] + at["strength"]) + 0.6 * at["toughness"]
	skater.duel += Vector4(DEKES * at["deking"] + EDGES * at["edge_work"] + STANDS * at["balance"], STICK * at["defensive_stick"], 0, 0)
	skater.fumbling = exp(FUMBLES * at["puck_control"])
	skater.shot_through = exp(GETS_THROUGH["quick_release"] * at["quick_release"] + GETS_THROUGH["shot_decisions"] * at["shot_decisions"])
	for kind: String in SHOT:
		var better := 0.0
		for key: String in SHOT[kind]:
			better += float(SHOT[kind][key]) * float(at[key])
		skater.shots[kind] = Vector2(exp(better), exp(MISSES * float(at["slap_accuracy" if kind == "point" else "wrist_accuracy"])))
	var weights := skater.weights
	weights[GameSim.SLOT] *= exp(0.22 * at["offensive_positioning"])
	weights[GameSim.CREASE] *= exp(0.22 * at["offensive_positioning"] + 0.12 * at["offensive_stick"])
	weights[GameSim.CHECK] *= exp(0.25 * at["checking_accuracy"] + 0.15 * at["checking_power"])
	weights[GameSim.FOUL] *= exp(-0.40 * at["checking_accuracy"])
	weights[GameSim.STEAL] *= exp(0.45 * at["takeaways"] + 0.20 * at["defensive_stick"])
	weights[GameSim.BLOCK] *= exp(0.45 * at["shot_blocking"])
	weights[GameSim.FIGHT] *= exp(0.40 * at["toughness"])
	skater.for_kill += 2.0 * (at["gap_control"] + at["shot_blocking"])
	skater.for_point += 2.0 * (at["slap_power"] + at["slap_accuracy"])
	if skater.net_hands:
		weights[GameSim.CREASE] *= NET_FINDS
		skater.for_power += 2.0
	skater.weights = weights


## Points for the carrier's hands, less those for the defender's stick.
static func in_battle(carrier: GameSim.Skater, defender: GameSim.Skater, where: int) -> float:
	return -HOLDS_GAP * defender.knack[GAP] if where == PuckBattle.ENTRY else PROTECTS * carrier.knack[PROTECTION]


static func draws(carrier: GameSim.Skater) -> float:
	return exp(DRAWS * carrier.knack[PROTECTION])


static func losses(us: GameSim.Bench) -> float:
	return exp(KEEPS * us.knack[PROTECTION])


static func entry(them: GameSim.Bench) -> float:
	return exp(ENTRIES * them.knack[GAP])


static func rush(them: GameSim.Bench) -> float:
	return exp(RUSHES * them.knack[GAP])


static func blocks(shooter: GameSim.Skater, them: GameSim.Bench) -> float:
	return exp(BLOCKS * them.knack[BLOCKING]) * shooter.shot_through


## How good a chance is.
static func danger(shooter: GameSim.Skater, them: GameSim.Bench, kind: String) -> float:
	return exp(SCREENS * them.knack[BLOCKING] + CLOSES * them.knack[LANES]) * (NET_FINISH if shooter.net_hands and kind == "crease" else 1.0) \
		* (shooter.shots[kind] as Vector2).x


static func misses(shooter: GameSim.Skater, kind: String) -> float:
	return (shooter.shots[kind] as Vector2).y


## How often he gets hurt, and how long he is out for the same injury.
static func hurts(player: Player) -> float:
	return exp(HURTS * _durable(player))


static func days_out(player: Player, days: int) -> int:
	var out := days * exp(HEALS * _durable(player))
	if days <= 9 and not player.is_goalie() and Skills.is_split(player):
		out *= exp(SHRUGS * edge(player, "toughness"))
	return maxi(roundi(out), 1)


static func _durable(player: Player) -> float:
	return (float(player.ratings.get(Skills.DURABILITY, Skills.USUAL_DURABILITY)) - Skills.USUAL_DURABILITY) / 20.0
