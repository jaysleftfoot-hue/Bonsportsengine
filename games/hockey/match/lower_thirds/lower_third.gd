class_name LowerThird
extends BseLowerThird
## The graphics near the bottom of the picture in hockey: who scored, who sits in the box or how a player is doing. The
## designs are in the engine, see BseLowerThird. TvFacts makes what it says, and TvDesk decides when.


## The lower third for a game. `on_tv` comes from Networks.plan().
static func make(on_tv: Dictionary, home: Team, away: Team, bug: BseScorebug = null) -> BseLowerThird:
	return make_third(HockeyBug.new(), on_tv, home, away, bug)
