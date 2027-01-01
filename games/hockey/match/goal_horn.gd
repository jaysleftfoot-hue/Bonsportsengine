class_name GoalHorn
extends RefCounted
## Every home team has its own goal horn, out of res://assets/hockey/pro/sounds/goal. They are cut by tools/cut_horns.js.

const FOLDER := "res://assets/hockey/pro/sounds/goal/"
## All the horns. A team that is not in OF gets one of these by its id, always the same one.
const ALL: Array[String] = ["harbour", "cruise", "foundry", "gulf", "express", "lighthouse", "queen", "privateer", "ironclad", "trucks", "air", "freight", "commuter",
		"motor", "lake", "juggernaut", "prairie", "summit", "falcon", "aurora", "foothills", "voyageur", "mile_high", "norse", "surge", "rig", "desert", "gold_rush",
		"vancouver", "sound", "pacific", "neon", "islanders", "niagara", "glades", "cape", "ferry", "docks", "cannon"]
## Whose horn is whose, by the team's id. The second half is for a league with the real teams.
const OF := {
	"HFX": "harbour", "QUE": "cruise", "HFD": "foundry", "TPA": "gulf", "MTL": "express", "BOS": "lighthouse", "NYC": "queen", "PHI": "privateer",
	"CLE": "ironclad", "MAD": "trucks", "IND": "air", "KCS": "freight", "TOR": "commuter", "DET": "motor", "CHI": "lake", "PIT": "juggernaut",
	"SAS": "prairie", "BOI": "summit", "SPO": "falcon", "ANC": "aurora", "CGY": "foothills", "WPG": "voyageur", "DEN": "mile_high", "MIN": "norse",
	"SDS": "surge", "HOU": "rig", "ABQ": "desert", "SAC": "gold_rush", "VAN": "vancouver", "SEA": "sound", "LAC": "pacific", "LVN": "neon",
	"NYI": "islanders", "NYR": "queen", "BUF": "niagara", "FLA": "glades", "OTT": "cruise", "TBL": "gulf", "CAR": "cape", "CBJ": "cannon", "NJD": "ferry",
	"WSH": "docks", "COL": "mile_high", "DAL": "rig", "NSH": "freight", "STL": "trucks", "UTA": "desert", "ANA": "surge", "EDM": "prairie", "LAK": "pacific",
	"SJS": "ironclad", "VGK": "neon",
}


static func of(team: Team) -> String:
	return OF[team.id] if OF.has(team.id) else ALL[posmod(team.id.hash(), ALL.size())]


## The horn itself, or null when its file is missing.
static func sound(team: Team) -> AudioStream:
	var path := FOLDER + of(team) + ".ogg"
	return load(path) if ResourceLoader.exists(path) else null
