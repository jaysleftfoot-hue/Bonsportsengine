class_name Learner
extends RefCounted
## Someone who gains experience at work and learns skills with it: a Coach or a Scout. See Staff for the levels and SkillTree
## for the skills. Everything about that is in his book, which is how the engine's BseCoachTree knows a coach.

var book := {"name": "", "age": 0, "face": 0, "xp": -1, "kind": "", "second": "", "nature": "", "talent": 1.0, "seat": 0, "owned": {}, "opened": [],
	"deeds": {}, "lost": 0, "restarted": false, "years": 0, "won": 0, "beaten": 0}
## What he learned in a save from before there were kinds of coaches, until SkillTree.convert() has seen it.
var old_skills := {}

var name: String:
	get: return book["name"]
	set(value): book["name"] = value
var age: int:
	get: return book["age"]
	set(value): book["age"] = value
## Experience, or -1 before he has a past.
var xp: int:
	get: return book["xp"]
	set(value): book["xp"] = value
## The kind of his tree he believes in.
var favorite: String:
	get: return book["kind"]
	set(value): book["kind"] = value
## Skill id -> steps.
var skills: Dictionary:
	get: return book["owned"]
	set(value): book["owned"] = value


## Which of the trees in SkillTree is his.
func tree() -> String:
	return "coach"


## What a save keeps of his book. "tree" says that the skills are those of today.
func book_to_dict() -> Dictionary:
	var saved := book.duplicate(true)
	saved["favorite"] = saved["kind"]
	saved["skills"] = saved["owned"]
	saved.erase("kind")
	saved.erase("owned")
	if old_skills.is_empty():
		saved["tree"] = 2
	else:
		saved["skills"] = old_skills.duplicate()
	return saved


## Reads his book, from any save there has been. What is missing comes from SkillTree.round_out().
func read_book(data: Dictionary) -> void:
	for key: String in ["face", "seat", "lost", "years", "won", "beaten"]:
		book[key] = int(data.get(key, 0))
	book["name"] = str(data.get("name", ""))
	book["age"] = int(data.get("age", 0))
	book["xp"] = int(data.get("xp", -1))
	book["kind"] = str(data.get("favorite", ""))
	book["second"] = str(data.get("second", ""))
	book["nature"] = str(data.get("nature", ""))
	book["talent"] = float(data.get("talent", 1.0))
	book["restarted"] = bool(data.get("restarted", false))
	for id: Variant in data["opened"] if data.get("opened") is Array else []:
		book["opened"].append(str(id))
	var into: Dictionary = book["owned"] if data.has("tree") else old_skills
	for id: String in data["skills"] if data.get("skills") is Dictionary else {}:
		into[id] = int(data["skills"][id])
	for deed: String in data["deeds"] if data.get("deeds") is Dictionary else {}:
		book["deeds"][deed] = int(data["deeds"][deed])
