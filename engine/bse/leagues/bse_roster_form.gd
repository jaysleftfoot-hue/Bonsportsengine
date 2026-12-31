class_name BseRosterForm
extends RefCounted
## What a game's roster files look like: its positions, columns and ratings, and the other names people use for them.
## BseRosterFile reads and writes files with it. Names are compared in lower case without spaces or punctuation.

## Position -> other names. A name listed at several positions goes to the one the team has fewest of.
var positions := {}
## The columns in the order they are written.
var columns: Array[String] = []
## Column -> other names.
var also := {}
## Column -> [lowest, highest]. Whole numbers, except those in `fractions`.
var numbers := {}
var fractions: Array[String] = []
## Columns with a length such as 6'4" or 6-4, kept in inches. They are in `numbers` too.
var lengths: Array[String] = []
## Column -> { what is kept: [other names] }.
var choices := {}
## Column -> { letter: number }, for columns where a letter grade is as good as a number.
var grades := {}
## Columns with free words, such as a home town.
var words: Array[String] = []
## Rating -> title. The file may use either.
var ratings := {}
## Rating -> other names.
var ratings_also := {}
var rating_limits: Array = [1, 99]
## Position -> the ratings somebody there has. A position that isn't listed has all.
var ratings_at := {}
## Words in the "squad" column for those who aren't with the first team.
const SPARE: Array[String] = ["reserves", "reserve", "prospect", "prospects", "minors", "minor", "farm", "pool", "development", "practice", "practicesquad"]
const COMMON := {
	"team": ["team", "teamid", "teamname", "club", "school", "college"],
	"squad": ["squad", "roster", "status"],
	"first_name": ["firstname", "first", "givenname", "forename"],
	"last_name": ["lastname", "last", "surname", "familyname"],
	"name": ["name", "player", "playername", "fullname"],
	"position": ["position", "pos"],
	"number": ["number", "no", "num", "jersey", "jerseynumber", "shirtnumber"],
	"age": ["age"], "height": ["height", "ht"], "weight": ["weight", "wt", "lbs", "pounds"],
	"overall": ["overall", "ovr", "rating"], "potential": ["potential", "pot"],
	"salary": ["salary", "caphit", "aav", "pay", "wage"], "contract_years": ["contractyears", "yearsleft", "contract", "contractlength", "term"],
	"hometown": ["hometown", "town", "from"], "state": ["state", "homestate"],
}


func rating_keys(position: String) -> Array:
	return ratings_at.get(position, ratings.keys())


## The column that a heading in a file means, or "". Ratings come back as they are called in the game.
func column(heading: String) -> String:
	if heading.strip_edges() == "#":
		return "number"
	var plain := simplify(heading)
	if plain == "":
		return ""
	for source: Dictionary in [also, COMMON]:
		for key: String in source:
			if plain == simplify(key) or plain in source[key]:
				return key
	for key: String in ratings:
		if plain == simplify(key) or plain == simplify(ratings[key]) or plain in ratings_also.get(key, []):
			return key
	return ""


## Lower case letters and digits only, so that "First Name" and "first_name" are the same.
static func simplify(text: String) -> String:
	var plain := ""
	for character in text.to_lower():
		if character.is_valid_int() or character.to_upper() != character:
			plain += character
	return plain
