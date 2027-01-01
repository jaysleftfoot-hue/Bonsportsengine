class_name Scorebug
extends BseScorebug
## The score graphics of the TV networks in hockey. The designs and all that they share are in the engine, see BseScorebug,
## and HockeyBug says what hockey shows on them.

## How long a goal is celebrated, in seconds.
const GOAL_TIME := 3.0


## The design for a game. `shown` comes from Networks.plan().
static func create(shown: Dictionary, home: Team, away: Team) -> BseScorebug:
	return make_bug(HockeyBug.new(), shown, home, away)
