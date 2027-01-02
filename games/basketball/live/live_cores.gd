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


## What is left to do in a picture. Every core takes the next group as soon as it is done with one.
class Work:
	var groups: Array = []
	var done := Semaphore.new()
	var _next := 0
	var _lock := Mutex.new()

	## Works out the next group, or returns false when somebody has each of them.
	func takes_one() -> bool:
		_lock.lock()
		var number := _next
		_next += 1
		_lock.unlock()
		if number >= groups.size():
			return false
		for body: LiveBody in groups[number]:
			body.work_ahead()
		return true

	func helps(_number: int) -> void:
		while takes_one():
			done.post()


## Helpers of the last pictures who haven't been let go yet. One who comes late finds nothing left to do.
static var _helpers: Array[int] = []


## Lets go of all helpers who are done, or waits for all of them when nothing more is to come.
static func let_go(all := false) -> void:
	for i in range(_helpers.size() - 1, -1, -1):
		if all or WorkerThreadPool.is_group_task_completed(_helpers[i]):
			WorkerThreadPool.wait_for_group_task_completion(_helpers[i])
			_helpers.remove_at(i)


## Works out all groups for this picture: this core the first one, and then it shares the rest with the others. It only waits for groups
## another core has begun, never for a core that is busy with something else. Does nothing when somebody has to wait for the engine,
## then that works them out itself.
static func work_out(groups: Array) -> void:
	for group: Array[LiveBody] in groups:
		for body in group:
			if not body.gets_ready():
				return
	let_go()
	var work := Work.new()
	work.groups = groups.slice(1)
	# The long ones first, or the last core to finish has one of them.
	work.groups.sort_custom(func(one: Array, two: Array) -> bool: return one.size() > two.size())
	var left := work.groups.size()
	var cores := mini(left, OS.get_processor_count() - 1)
	# When the others didn't even get to the last two pictures, they are busy, and this one does it alone.
	if cores > 0 and _helpers.size() < 2:
		_helpers.append(WorkerThreadPool.add_group_task(work.helps, cores, cores, true))
	for body: LiveBody in groups[0]:
		body.work_ahead()
	while work.takes_one():
		left -= 1
	for group in left:
		work.done.wait()
