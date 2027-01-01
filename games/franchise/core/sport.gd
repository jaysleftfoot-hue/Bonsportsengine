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
## Baseball has the ratings of MLB The Show, see Ballplayer. Football has those of Madden and EA College Football, see Gridder.
const RATINGS := {
	"hitter": {"Hitting": ["Contact vs R", "Contact vs L", "Power vs R", "Power vs L", "Plate vision", "Plate discipline", "Batting clutch"], "Fielding": ["Fielding", "Reaction", "Arm strength", "Arm accuracy"], "Running": ["Speed", "Stealing", "Baserunning"], "Bunting": ["Bunting", "Drag bunting"], "Body": ["Durability"]},
	"backstop": {"Hitting": ["Contact vs R", "Contact vs L", "Power vs R", "Power vs L", "Plate vision", "Plate discipline", "Batting clutch"], "Fielding": ["Fielding", "Reaction", "Arm strength", "Arm accuracy", "Blocking", "Pop time"], "Running": ["Speed", "Stealing", "Baserunning"], "Bunting": ["Bunting", "Drag bunting"], "Body": ["Durability"]},
	"pitcher": {"Results": ["H/9 vs R", "H/9 vs L", "K/9 vs R", "K/9 vs L", "BB/9", "HR/9", "Pitching clutch"], "Stuff": ["Velocity", "Control", "Break"], "Body": ["Stamina", "Durability"]},
	"passer": {"Passing": ["Throw power", "Short throw accuracy", "Medium throw accuracy", "Deep throw accuracy", "Throw on the run", "Throw under pressure", "Play action", "Break sack"], "Mental": ["Awareness", "Discipline"], "Athletic": ["Speed", "Acceleration", "Agility", "Change of direction"], "Body": ["Stamina", "Injury", "Toughness"]},
	"runner": {"Running": ["Ball carrier vision", "Break tackle", "Trucking", "Stiff arm", "Juke move", "Spin move", "Carrying"], "Hands and blocking": ["Catching", "Short route running", "Pass block"], "Mental": ["Awareness", "Discipline"], "Athletic": ["Speed", "Acceleration", "Agility", "Change of direction", "Strength"], "Body": ["Stamina", "Injury", "Toughness"]},
	"lead": {"Blocking": ["Lead block", "Run block", "Impact block", "Pass block"], "With the ball": ["Trucking", "Break tackle", "Carrying", "Catching"], "Mental": ["Awareness", "Discipline"], "Athletic": ["Speed", "Acceleration", "Agility", "Strength"], "Body": ["Stamina", "Injury", "Toughness"]},
	"catcher": {"Hands": ["Catching", "Catch in traffic", "Spectacular catch"], "Routes": ["Short route running", "Medium route running", "Deep route running", "Release"], "Mental": ["Awareness", "Discipline"], "Athletic": ["Speed", "Acceleration", "Agility", "Change of direction", "Jumping", "Strength"], "Blocking": ["Run block"], "Body": ["Stamina", "Injury", "Toughness"]},
	"tight": {"Hands": ["Catching", "Catch in traffic", "Spectacular catch"], "Routes": ["Short route running", "Medium route running", "Deep route running", "Release"], "Mental": ["Awareness", "Discipline"], "Blocking": ["Run block", "Pass block"], "Athletic": ["Speed", "Acceleration", "Agility", "Jumping", "Strength"], "Body": ["Stamina", "Injury", "Toughness"]},
	"blocker": {"Pass blocking": ["Pass block", "Pass block power", "Pass block finesse"], "Run blocking": ["Run block", "Run block power", "Run block finesse", "Lead block", "Impact block"], "Mental": ["Awareness", "Discipline"], "Athletic": ["Strength", "Speed", "Acceleration", "Agility"], "Body": ["Stamina", "Injury", "Toughness"]},
	"rusher": {"At the line": ["Block shedding", "Power moves", "Finesse moves"], "Tackling": ["Tackle", "Hit power", "Pursuit"], "Mental": ["Play recognition", "Awareness", "Discipline"], "Athletic": ["Strength", "Speed", "Acceleration", "Agility"], "Body": ["Stamina", "Injury", "Toughness"]},
	"backer": {"Tackling": ["Tackle", "Hit power", "Pursuit"], "At the line": ["Block shedding", "Power moves", "Finesse moves"], "Coverage": ["Zone coverage", "Man coverage"], "Mental": ["Play recognition", "Awareness", "Discipline"], "Athletic": ["Speed", "Acceleration", "Agility", "Strength"], "Body": ["Stamina", "Injury", "Toughness"]},
	"corner": {"Coverage": ["Man coverage", "Zone coverage", "Press", "Catching"], "Mental": ["Play recognition", "Awareness", "Discipline"], "Tackling": ["Tackle", "Hit power", "Pursuit"], "Athletic": ["Speed", "Acceleration", "Agility", "Change of direction", "Jumping"], "Body": ["Stamina", "Injury", "Toughness"]},
	"safety": {"Coverage": ["Zone coverage", "Man coverage", "Catching"], "Mental": ["Play recognition", "Awareness", "Discipline"], "Tackling": ["Tackle", "Hit power", "Pursuit"], "Athletic": ["Speed", "Acceleration", "Agility", "Change of direction", "Jumping"], "Body": ["Stamina", "Injury", "Toughness"]},
	"kicker": {"Kicking": ["Kick power", "Kick accuracy"], "Mental": ["Awareness", "Discipline"], "Athletic": ["Speed", "Strength"], "Body": ["Stamina", "Injury", "Toughness"]},
	"hooper": {"Mental": ["Offensive IQ", "Defensive IQ", "Discipline"], "Finishing": ["Layup", "Dunk", "Post moves"], "Shooting": ["Mid-range", "Three-point", "Free throw"], "Playmaking": ["Ball handling", "Passing"], "Defense": ["Perimeter defense", "Interior defense", "Steal", "Block"], "Rebounding": ["Offensive rebound", "Defensive rebound"], "Physicals": ["Speed", "Strength", "Vertical", "Stamina", "Durability"]},
}
## What a scouting report on somebody in high school is about.
const REPORT := {
	"hitter": ["Contact vs R", "Contact vs L", "Power vs R", "Power vs L", "Plate vision", "Plate discipline", "Fielding", "Reaction", "Arm strength", "Speed"],
	"pitcher": ["Velocity", "Control", "Break", "K/9 vs R", "K/9 vs L", "H/9 vs R", "H/9 vs L", "BB/9", "HR/9", "Stamina"],
	"passer": ["Awareness", "Throw power", "Short throw accuracy", "Medium throw accuracy", "Deep throw accuracy", "Throw under pressure", "Throw on the run", "Play action", "Speed", "Agility"],
	"runner": ["Awareness", "Ball carrier vision", "Speed", "Acceleration", "Change of direction", "Break tackle", "Trucking", "Juke move", "Carrying", "Catching"],
	"lead": ["Awareness", "Lead block", "Run block", "Impact block", "Pass block", "Strength", "Trucking", "Carrying", "Catching", "Speed"],
	"catcher": ["Awareness", "Catching", "Catch in traffic", "Short route running", "Medium route running", "Deep route running", "Release", "Speed", "Acceleration", "Jumping"],
	"tight": ["Awareness", "Catching", "Catch in traffic", "Short route running", "Medium route running", "Run block", "Pass block", "Speed", "Acceleration", "Strength"],
	"blocker": ["Awareness", "Strength", "Pass block", "Pass block power", "Pass block finesse", "Run block", "Run block power", "Run block finesse", "Impact block", "Agility"],
	"rusher": ["Awareness", "Play recognition", "Block shedding", "Power moves", "Finesse moves", "Strength", "Tackle", "Pursuit", "Speed", "Acceleration"],
	"backer": ["Awareness", "Play recognition", "Tackle", "Pursuit", "Block shedding", "Hit power", "Zone coverage", "Man coverage", "Speed", "Acceleration"],
	"corner": ["Awareness", "Play recognition", "Man coverage", "Zone coverage", "Press", "Speed", "Acceleration", "Change of direction", "Jumping", "Tackle"],
	"safety": ["Awareness", "Play recognition", "Zone coverage", "Man coverage", "Tackle", "Hit power", "Pursuit", "Speed", "Acceleration", "Catching"],
	"kicker": ["Awareness", "Kick power", "Kick accuracy", "Speed", "Strength", "Stamina", "Injury", "Toughness"],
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
	return RATINGS[Gridder.kind(place) if sport == FOOTBALL else ("backstop" if sport == BASEBALL and place == "C" else kind(sport, place))]


## What a scouting report at his position is about.
static func report(sport: String, place: String) -> Array:
	return REPORT[Gridder.kind(place) if sport == FOOTBALL else kind(sport, place)]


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
		"passer": return [["YDS", "Yards"], ["TD", "Touchdowns"], ["INT", "Intercepted"], ["PCT", "Completed"], ["RTG", "Passer rating"], ["PEN", "Flags"]]
		"runner": return [["YDS", "Yards"], ["ATT", "Carries"], ["AVG", "Per carry"], ["TD", "Touchdowns"], ["REC", "Catches"], ["PEN", "Flags"]]
		"catcher": return [["REC", "Catches"], ["YDS", "Yards"], ["AVG", "Per catch"], ["TD", "Touchdowns"], ["DROP", "Drops"], ["PEN", "Flags"]]
		"blocker": return [["GS", "Starts"], ["PEN", "Flags"]]
		"kicker": return [["FGM", "Made"], ["PCT", "Percent"], ["LONG", "Longest"], ["PTS", "Points"]]
	return [["TKL", "Tackles"], ["SACK", "Sacks"], ["TFL", "For loss"], ["INT", "Interceptions"], ["PD", "Passes defended"], ["PEN", "Flags"]]
