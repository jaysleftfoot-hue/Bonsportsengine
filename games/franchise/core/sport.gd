class_name Sport
extends RefCounted
## What the three sports are made of: positions, how many a team has, body sizes and ratings.

const BASEBALL := "baseball"
const FOOTBALL := "football"
const BASKETBALL := "basketball"

## Position: [pro roster, college roster, height, weight, spread of weight, long name].
const PLACES := {
	BASEBALL: {
		"SP": [5, 4, 75, 215, 14, "Starting pitcher"], "RP": [8, 10, 75, 212, 14, "Relief pitcher"], "C": [2, 3, 73, 215, 10, "Catcher"],
		"1B": [2, 2, 75, 226, 12, "First base"], "2B": [1, 2, 71, 190, 9, "Second base"], "3B": [1, 2, 73, 210, 10, "Third base"], "SS": [2, 2, 73, 194, 9, "Shortstop"],
		"LF": [1, 2, 73, 206, 11, "Left field"], "CF": [2, 2, 73, 194, 9, "Center field"], "RF": [1, 2, 74, 212, 11, "Right field"], "DH": [1, 1, 75, 230, 13, "Designated hitter"],
	},
	FOOTBALL: {
		"QB": [3, 5, 75, 220, 9, "Quarterback"], "HB": [4, 6, 70, 212, 10, "Halfback"], "FB": [1, 1, 72, 242, 7, "Fullback"], "WR": [5, 11, 73, 200, 11, "Wide receiver"], "TE": [3, 5, 77, 250, 8, "Tight end"],
		"LT": [2, 3, 78, 316, 9, "Left tackle"], "LG": [2, 3, 76, 314, 9, "Left guard"], "C": [2, 3, 75, 306, 8, "Center"], "RG": [2, 3, 76, 316, 9, "Right guard"], "RT": [2, 3, 77, 318, 9, "Right tackle"],
		"LE": [2, 4, 77, 272, 10, "Left end"], "DT": [4, 7, 75, 312, 12, "Defensive tackle"], "RE": [2, 4, 77, 268, 10, "Right end"],
		"LOLB": [2, 3, 75, 246, 8, "Left outside linebacker"], "MLB": [3, 5, 73, 238, 7, "Middle linebacker"], "ROLB": [2, 3, 75, 246, 8, "Right outside linebacker"],
		"CB": [6, 9, 71, 194, 8, "Cornerback"], "FS": [2, 3, 72, 202, 7, "Free safety"], "SS": [2, 3, 73, 210, 7, "Strong safety"],
		"K": [1, 1, 72, 198, 9, "Kicker"], "P": [1, 1, 74, 208, 9, "Punter"],
	},
	BASKETBALL: {
		"PG": [3, 3, 75, 192, 9, "Point guard"], "SG": [3, 3, 77, 204, 9, "Shooting guard"], "SF": [3, 3, 79, 218, 10, "Small forward"], "PF": [3, 3, 81, 234, 11, "Power forward"], "C": [3, 3, 83, 252, 13, "Center"],
	},
}
## The ratings of each kind of player, grouped. In football IQ is always one of them and always counts most.
## Baseball has the ratings of MLB The Show, see Ballplayer.
const RATINGS := {
	"hitter": {"Hitting": ["Contact vs R", "Contact vs L", "Power vs R", "Power vs L", "Plate vision", "Plate discipline", "Batting clutch"], "Fielding": ["Fielding", "Reaction", "Arm strength", "Arm accuracy"], "Running": ["Speed", "Stealing", "Baserunning"], "Bunting": ["Bunting", "Drag bunting"], "Body": ["Durability"]},
	"backstop": {"Hitting": ["Contact vs R", "Contact vs L", "Power vs R", "Power vs L", "Plate vision", "Plate discipline", "Batting clutch"], "Fielding": ["Fielding", "Reaction", "Arm strength", "Arm accuracy", "Blocking", "Pop time"], "Running": ["Speed", "Stealing", "Baserunning"], "Bunting": ["Bunting", "Drag bunting"], "Body": ["Durability"]},
	"pitcher": {"Results": ["H/9 vs R", "H/9 vs L", "K/9 vs R", "K/9 vs L", "BB/9", "HR/9", "Pitching clutch"], "Stuff": ["Velocity", "Control", "Break"], "Body": ["Stamina", "Durability"]},
	"passer": {"Arm": ["Throw power", "Short accuracy", "Deep accuracy", "On the run"], "Legs": ["Speed"], "Mental": ["Reading defenses", "Pocket sense", "Offensive IQ"]},
	"runner": {"Legs": ["Speed", "Acceleration", "Elusiveness"], "Power": ["Break tackle", "Carrying"], "Hands": ["Catching"], "Mental": ["Vision", "Offensive IQ"]},
	"catcher": {"Legs": ["Speed", "Acceleration"], "Hands": ["Catching", "In traffic"], "Routes": ["Route running", "Release"], "Mental": ["Finding space", "Offensive IQ"]},
	"blocker": {"Power": ["Strength", "Run block"], "Technique": ["Pass block", "Footwork", "Hand use"], "Body": ["Stamina"], "Mental": ["Assignments", "Offensive IQ"]},
	"rusher": {"Power": ["Strength", "Power moves"], "Quickness": ["Finesse moves", "First step"], "Tackling": ["Tackling", "Run defense"], "Mental": ["Play recognition", "Defensive IQ"]},
	"backer": {"Legs": ["Speed"], "Tackling": ["Tackling", "Hit power", "Shed blocks"], "Coverage": ["Zone coverage", "Blitzing"], "Mental": ["Play recognition", "Defensive IQ"]},
	"cover": {"Legs": ["Speed", "Acceleration"], "Coverage": ["Man coverage", "Zone coverage", "Press"], "Tackling": ["Tackling"], "Mental": ["Ball skills", "Defensive IQ"]},
	"kicker": {"Leg": ["Kick power", "Kick accuracy", "Hang time"], "Body": ["Stamina", "Durability"], "Mental": ["Composure", "Bad weather", "Football IQ"]},
	"hooper": {"Mental": ["Offensive IQ", "Defensive IQ"], "Finishing": ["Layup", "Dunk", "Post moves"], "Shooting": ["Mid-range", "Three-point", "Free throw"], "Playmaking": ["Ball handling", "Passing"], "Defense": ["Perimeter defense", "Interior defense", "Steal", "Block"], "Rebounding": ["Offensive rebound", "Defensive rebound"], "Physicals": ["Speed", "Strength", "Vertical", "Stamina", "Durability"]},
}
## What recruiters see of somebody still in high school.
const KEYS := {
	"hitter": ["Contact vs R", "Power vs R", "Plate vision", "Fielding"], "pitcher": ["Velocity", "Control", "Break", "K/9 vs R"],
	"passer": ["Throw power", "Short accuracy", "Speed", "Reading defenses"], "runner": ["Speed", "Elusiveness", "Break tackle", "Vision"],
	"catcher": ["Speed", "Catching", "Route running", "Finding space"], "blocker": ["Strength", "Run block", "Pass block", "Assignments"],
	"rusher": ["Strength", "Finesse moves", "Run defense", "Play recognition"], "backer": ["Speed", "Tackling", "Zone coverage", "Play recognition"],
	"cover": ["Speed", "Man coverage", "Zone coverage", "Ball skills"], "kicker": ["Kick power", "Kick accuracy", "Hang time", "Composure"],
}
const KINDS := {
	"SP": "pitcher", "RP": "pitcher", "QB": "passer", "HB": "runner", "FB": "runner", "WR": "catcher", "TE": "catcher", "LT": "blocker", "LG": "blocker", "RG": "blocker", "RT": "blocker",
	"LE": "rusher", "DT": "rusher", "RE": "rusher", "LOLB": "backer", "MLB": "backer", "ROLB": "backer", "CB": "cover", "FS": "cover", "K": "kicker", "P": "kicker",
}
const OFFENSE: Array[String] = ["QB", "HB", "FB", "WR", "TE", "LT", "LG", "C", "RG", "RT"]
const DEFENSE: Array[String] = ["LE", "DT", "RE", "LOLB", "MLB", "ROLB", "CB", "FS", "SS"]


static func kind(sport: String, place: String) -> String:
	if sport == BASKETBALL:
		return "hooper"
	if place == "C":
		return "blocker" if sport == FOOTBALL else "hitter"
	if place == "SS":
		return "cover" if sport == FOOTBALL else "hitter"
	return KINDS.get(place, "hitter")


## His ratings in their groups. A catcher has two more than other hitters.
static func groups(sport: String, place: String) -> Dictionary:
	return RATINGS["backstop" if sport == BASEBALL and place == "C" else kind(sport, place)]


static func long_name(sport: String, place: String) -> String:
	return PLACES[sport][place][5]


static func rating_names(sport: String, place: String) -> Array[String]:
	var names: Array[String] = []
	for group: Array in groups(sport, place).values():
		names.append_array(group)
	return names


## The columns of the main numbers for a position: [key, heading].
static func stat_columns(sport: String, place: String) -> Array:
	if sport == BASEBALL:
		if kind(sport, place) == "pitcher":
			return [["W-L", "W-L"], ["ERA", "ERA"], ["IP", "Innings"], ["K", "Strikeouts"], ["BB", "Walks"], ["WHIP", "WHIP"], ["SV", "Saves"]]
		return [["AVG", "Average"], ["HR", "Homers"], ["RBI", "RBI"], ["OPS", "OPS"], ["R", "Runs"], ["SB", "Steals"]]
	if sport == BASKETBALL:
		return [["PTS", "Points"], ["REB", "Rebounds"], ["AST", "Assists"], ["FG%", "Shooting"], ["3P%", "Threes"], ["MIN", "Minutes"]]
	match kind(sport, place):
		"passer": return [["YDS", "Yards"], ["TD", "Touchdowns"], ["INT", "Intercepted"], ["PCT", "Completed"], ["RTG", "Passer rating"]]
		"runner": return [["YDS", "Yards"], ["ATT", "Carries"], ["AVG", "Per carry"], ["TD", "Touchdowns"], ["REC", "Catches"]]
		"catcher": return [["REC", "Catches"], ["YDS", "Yards"], ["AVG", "Per catch"], ["TD", "Touchdowns"], ["DROP", "Drops"]]
		"blocker": return [["GS", "Starts"]]
		"kicker": return [["FGM", "Made"], ["PCT", "Percent"], ["LONG", "Longest"], ["PTS", "Points"]]
	return [["TKL", "Tackles"], ["SACK", "Sacks"], ["TFL", "For loss"], ["INT", "Interceptions"], ["PD", "Passes defended"]]
