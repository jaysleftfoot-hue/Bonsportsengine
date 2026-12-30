class_name Injuries
extends RefCounted
## Players sometimes get hurt in games. The "injuries" rule sets how often: 1 is normal, 0 is never.

const KINDS: Array[String] = [
	"Bruised ribs", "Sprained ankle", "Pulled groin", "Shoulder injury", "Knee injury", "Broken finger", "Back spasms", "Wrist injury",
]


## How rare a long injury is after the lightest blow and after the hardest. The bigger, the rarer.
const LIGHT := 5.0
const HEAVY := 1.4


## Decides how bad an injury is: { player, kind, days }. Most are short. A few last months.
## `severity`, from 0 to 1, is how hard the blow was. Left out, it is an ordinary one.
static func roll(player: Player, rng: RandomNumberGenerator, severity := -1.0) -> Dictionary:
	var rare := 3.0 if severity < 0.0 else lerpf(LIGHT, HEAVY, severity)
	return {"player": player, "days": SkillEffects.days_out(player, 3 + int(75.0 * pow(rng.randf(), rare))), "kind": KINDS[rng.randi() % KINDS.size()]}


static func apply(league: League, team: Team, hurt: Dictionary) -> void:
	var player: Player = hurt["player"]
	player.injury_days = hurt["days"]
	player.injury = hurt["kind"]
	if player.injury_days >= 30 or team == league.user_team:
		league.add_news("%s (%s) is out for %d days: %s." % [player.full_name(), team.name, player.injury_days, player.injury.to_lower()], [team])