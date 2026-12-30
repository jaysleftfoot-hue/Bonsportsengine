class_name Learner
extends RefCounted
## Someone who gains experience at work and learns skills with it: a Coach or a Scout. See Staff for the levels and SkillTree
## for the skills.

var name := ""
var age := 0
## Experience, or -1 before he has a past, the branch of his tree he believes in, and skill id -> steps.
var xp := -1
var favorite := ""
var skills := {}


## Which of the trees in SkillTree is his.
func tree() -> String:
	return "coach"
