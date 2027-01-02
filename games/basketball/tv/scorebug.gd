class_name Scorebug
extends BseScorebug
## The score graphics of the TV networks in college basketball. The designs and all that they share are in the engine, see
## BseScorebug, and BasketballBug says what basketball shows on them.

## How long a big basket is celebrated, in seconds.
const GOAL_TIME := 2.4


## The design for a game. `shown` comes from Networks.plan().
static func create(shown: Dictionary, home: Team, away: Team, rules: GameRules = null) -> BseScorebug:
	return make_bug(BasketballBug.new(rules), shown, home, away)
