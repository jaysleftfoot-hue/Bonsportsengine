class_name LiveCores
extends RefCounted
## Works out the bodies of one picture on all cores of the computer. Who touches somebody, and everybody near the ball, goes one after
## the other in the order they were always in, so nobody stands any different from how he would on a single core.
## While that goes on a body reads and writes only what is its own, and reads the parts of those in its group. What all of them share
## nobody may write. Two cores at the same body don't only give a wrong pose, they crash the game.

## Off for tests that compare the two.
static var on := true


## All of them, in groups that have nothing to do with each other. The first one is everybody whom the ball concerns and who stands next
## to one of them, and so on, and may be empty. Nobody is in two groups.
static func groups_of(bodies: Array[LiveBody]) -> Array:
	var beside := {}
	for body in bodies:
		beside[body.solid] = body.solid.near.duplicate()
	for body in bodies:
		# Somebody who just got up may still know one who doesn't know him.
		for other in body.solid.near:
			if beside.has(other) and not beside[other].has(body.solid):
				beside[other].append(body.solid)
	var group_of := {}
	var groups: Array = [[] as Array[LiveBody]]
	for body in bodies:
		if body.minds_ball():
			_reach(body.solid, beside, group_of, 0)
	for body in bodies:
		if not group_of.has(body.solid):
			groups.append([] as Array[LiveBody])
			_reach(body.solid, beside, group_of, groups.size() - 1)
		groups[group_of[body.solid]].append(body)
	return groups


## Puts somebody and everybody he is connected with into a group, unless he is in one already.
static func _reach(first: BseParts, beside: Dictionary, group_of: Dictionary, group: int) -> void:
	var next: Array[BseParts] = [first]
	while next:
		var one: BseParts = next.pop_back()
		if group_of.has(one):
			continue
		group_of[one] = group
		next.append_array(beside.get(one, []))


## Works out all groups for this picture: this core takes the first one, the others take the rest. Does nothing when somebody has to
## wait for the engine, then it works them out itself.
static func work_out(groups: Array) -> void:
	for group: Array[LiveBody] in groups:
		for body in group:
			if not body.gets_ready():
				return
	var rest := groups.slice(1)
	# The long ones first, or the last core to finish has one of them.
	rest.sort_custom(func(one: Array, two: Array) -> bool: return one.size() > two.size())
	var work := func(number: int) -> void:
		for body: LiveBody in rest[number]:
			body.work_ahead()
	var task := WorkerThreadPool.add_group_task(work, rest.size(), -1, true) if rest else -1
	for body: LiveBody in groups[0]:
		body.work_ahead()
	if rest:
		WorkerThreadPool.wait_for_group_task_completion(task)
