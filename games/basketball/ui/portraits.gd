class_name Portraits
extends Node
## Takes pictures of the players for the menus: the same faces, builds and uniforms as in 3D. Pictures are taken one at a
## time in the background and kept, so a screen never waits for them. FaceView and Headshot show them.

## BUST is head and shoulders. It is the only one for now.
enum Kind { BUST }

const SIZE := Vector2i(432, 288)
const MOST_KEPT := 220
## Frames to wait after a page asks for pictures, so that the page itself is drawn first.
const PAGE_FIRST := 3
## Seconds without work before the studio is put away.
const PUT_AWAY := 20.0
## Ways to look into the camera: where it is from his head.
const ANGLES: Array[Vector3] = [Vector3(-0.45, 0.10, 2.6), Vector3(0.40, 0.08, 2.6), Vector3(-0.15, 0.10, 2.65), Vector3(-0.75, 0.10, 2.5)]

static var _studio: Portraits
## Finished pictures by key, the oldest first.
static var _kept := {}

## { key, player, team, wanted (Callables that take the texture) }, the next one last.
var _jobs: Array[Dictionary] = []
var _job := {}
var _step := 0
var _idle := 0.0
var _wait := 0
var _view: PlayerStage
var _figure: PlayerFigure


func _enter_tree() -> void:
	_studio = self


func _exit_tree() -> void:
	if _studio == self:
		_studio = null


## The picture if there is one already. If not, null, and `when_ready` is called with it later.
## That must be a method, not a lambda, so that it can be told when its owner is gone.
static func ask(player: Player, team: Team, _kind := Kind.BUST, when_ready := Callable(), _urgent := true) -> Texture2D:
	var key := _key(player, team)
	if _kept.has(key):
		var picture: Texture2D = _kept[key]
		# The ones used last are thrown away last.
		_kept.erase(key)
		_kept[key] = picture
		return picture
	if _studio:
		_studio._add_job(key, player, team, when_ready)
	return null


## The picture if it has been taken already. Nothing is asked for.
static func kept(player: Player, team: Team, _kind := Kind.BUST) -> Texture2D:
	return _kept.get(_key(player, team))


static func forget() -> void:
	_kept.clear()
	if _studio:
		_studio._put_away()


static func _key(player: Player, team: Team) -> String:
	return "%d/%s/%d/%d/%s/%s" % [player.id, player.full_name(), player.age, player.number, team.id if team else "", hash([player.looks, player.gear, player.height, player.weight])]


func _add_job(key: String, player: Player, team: Team, when_ready: Callable) -> void:
	# Without a screen, as in tests, there are no pictures.
	if DisplayServer.get_name() == "headless":
		return
	var job := {"key": key, "player": player, "team": team, "wanted": [] as Array[Callable]}
	if _job.get("key") == key:
		job = _job
	else:
		for one in _jobs:
			if one["key"] == key:
				job = one
				_jobs.erase(one)
				break
		_wait = PAGE_FIRST
		_jobs.append(job)
	if when_ready.is_valid():
		(job["wanted"] as Array[Callable]).append(when_ready)
	set_process(true)


## One small step a frame, so that the menus stay smooth.
func _process(delta: float) -> void:
	if _wait > 0:
		_wait -= 1
		return
	if _view == null:
		if _jobs.is_empty():
			_idle_for(delta)
			return
		_view = PlayerStage.new()
		_view.size = SIZE
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_view)
		_figure = PlayerFigure.new()
		_view.add_child(_figure)
		return
	match _step:
		0:
			_job = _next_job()
			if _job.is_empty():
				_idle_for(delta)
				return
			_idle = 0.0
			_pose()
			_step = 1
		1:
			_aim()
			_view.render_target_update_mode = SubViewport.UPDATE_ONCE
			_step = 2
		2:
			_step = 3
		3:
			_finish(_view.get_texture().get_image())
			_job = {}
			_step = 0


func _idle_for(delta: float) -> void:
	_idle += delta
	if _idle > PUT_AWAY:
		_put_away()
		set_process(false)


func _put_away() -> void:
	if _view:
		_view.queue_free()
		_view = null
		_figure = null
	_step = 0
	if not _job.is_empty():
		_jobs.append(_job)
		_job = {}


## The newest job that somebody still waits for.
func _next_job() -> Dictionary:
	while not _jobs.is_empty():
		var job: Dictionary = _jobs.pop_back()
		if (job["wanted"] as Array[Callable]).any(func(one: Callable) -> bool: return one.is_valid()):
			return job
	return {}


func _pose() -> void:
	var player: Player = _job["player"]
	_figure.wear(player, _job["team"], "home")
	_figure.hold("photo_hips" if player.id % 3 == 0 else "stand", 0.4)


func _aim() -> void:
	var player: Player = _job["player"]
	var head := PlayerStage.head_of(_figure)
	_view.aim(head + ANGLES[player.id % ANGLES.size()], head + Vector3(0, 0.025, 0), 10.4)


func _finish(picture: Image) -> void:
	if picture == null or picture.is_empty():
		return
	picture.generate_mipmaps()
	var texture := ImageTexture.create_from_image(picture)
	_kept[_job["key"]] = texture
	while _kept.size() > MOST_KEPT:
		_kept.erase(_kept.keys()[0])
	for one: Callable in _job["wanted"]:
		if one.is_valid():
			one.call(texture)
