class_name Scout
extends Learner
## Looks for prospects for the user. How good he is shows in his level, from 1 to 50, and the user decides what he learns with
## every level. What it does is in AmateurScouts.

## The region he comes from, the players he knows best ("F", "D" or "G"), and the region he is in now.
var home := ""
var knack := ""
var region := ""


func tree() -> String:
	return "scout"


func to_dict() -> Dictionary:
	return {"name": name, "age": age, "xp": xp, "favorite": favorite, "skills": skills, "home": home, "knack": knack, "region": region}


static func from_dict(data: Dictionary) -> Scout:
	var scout := Scout.new()
	scout.name = str(data["name"])
	scout.age = int(data["age"])
	scout.home = str(data["home"])
	scout.knack = str(data["knack"])
	scout.region = str(data["region"])
	# Older saves say how good his eye is, from 45 to 95, where 70 was the average.
	scout.xp = int(data["xp"]) if data.has("xp") else Staff.xp_for(roundi(AmateurScouts.NEW_LEVEL + (int(data.get("eye", 70)) - 70) * 0.5))
	scout.favorite = str(data.get("favorite", ""))
	for id: String in data.get("skills", {}):
		scout.skills[id] = int(data["skills"][id])
	return scout
