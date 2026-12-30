class_name PaperWriter
extends RefCounted
## Something that turns a fact sheet (see GameFacts and WeekFacts) into an article:
## { headline, subhead, paragraphs, by } plus "notes" for a game and "briefs" for a week.
## ProceduralWriter is the game's writer.


func write(_facts: Dictionary) -> Dictionary:
	return {}


## The article's own luck. It depends on nothing but the sheet, so the league's luck is never touched.
static func seed_of(facts: Dictionary) -> int:
	var parts: Array = [facts.get("kind", "game"), int(facts.get("year", 0)), int(facts.get("day", 0)), facts.get("league", "")]
	for team: Dictionary in facts.get("teams", []):
		parts.append(str(team["id"]))
	for goals: Variant in facts.get("goals", []):
		parts.append(int(goals))
	return hash(parts)
