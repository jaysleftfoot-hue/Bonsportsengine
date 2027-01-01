class_name FranchiseBug
extends BseBugSport
## What the sports of this game bring to the TV graphics that all sports share, and the graphics for one of its games. Each
## sport has a class of its own that extends this. In them side 0 is the home team, while box scores have the away team first.

## The edition's sport, one of those in Sport.
var kind := ""

static var _logos := {}


static func of(sport: String) -> FranchiseBug:
	var made: FranchiseBug = {Sport.BASEBALL: BaseballBug, Sport.FOOTBALL: FootballBug, Sport.BASKETBALL: ProBasketballBug}[sport].new()
	made.kind = sport
	made.keeps_words_in = true
	return made


## The score graphic for a game. `shown` comes from Networks.plan().
static func bug(sport: String, shown: Dictionary, game: Dictionary) -> BseScorebug:
	return BseScorebug.make_bug(of(sport), shown, game["home"], game["away"])


static func third(sport: String, shown: Dictionary, game: Dictionary, by: BseScorebug = null) -> BseLowerThird:
	return BseLowerThird.make_third(of(sport), shown, game["home"], game["away"], by)


## The state of a game that is over, from its box score.
static func final(sport: String, game: Dictionary) -> BseBugState:
	var state := BseBugState.new()
	state.points.assign([int(game["home_score"]), int(game["away_score"])])
	state.finished = true
	state.winner = 0 if state.points[0] > state.points[1] else 1
	state.clock = "FINAL"
	state.period = ""
	state.share = 0.0
	if game.has("box"):
		of(sport).read_box(state, game)
	return state


## Fills in the numbers of the teams and overtime.
func read_box(_state: BseBugState, _game: Dictionary) -> void:
	pass


## The network's logo for a page, at a height in pixels.
static func logo(sport: String, network: Dictionary, height := 32) -> Texture2D:
	var key := [sport, network["id"], network["short"], network["mark"], network["colors"], network["pictures"], height]
	if not _logos.has(key):
		_logos[key] = BseNetworkMark.of(network, height, of(sport))
	return _logos[key]


## The logos in a mod can have changed.
static func forget() -> void:
	_logos.clear()


## Puts a score graphic on a page, as large as fits into an area and in the middle of its height.
static func put(on: Control, bug: BseScorebug, area: Rect2) -> void:
	on.add_child(bug)
	bug.place = BseScorebug.Place.TOP_LEFT
	bug.set_anchors_preset(Control.PRESET_TOP_LEFT)
	# The ribbon is as wide as what it is on. This is enough for what it says about a game that is over.
	var is_ribbon: bool = bug.plan["design"] == "ribbon"
	bug.size = Vector2(690, 200) if is_ribbon else Vector2(1152, 648)
	var whole := Vector2(690, bug.box.y) if is_ribbon else bug.box
	var zoom := minf(minf(area.size.x / whole.x, area.size.y / whole.y), 1.2)
	bug.scale = Vector2(zoom, zoom)
	bug.position = area.position + Vector2(0, (area.size.y - whole.y * zoom) / 2.0) - bug.origin() * zoom


## Draws the network's logo on a small plate of its color, in the middle of a place. Returns the plate.
static func sign_on(to: CanvasItem, sport: String, network: Dictionary, middle: Vector2, high: float) -> Rect2:
	var picture := logo(sport, network, ceili(high * 0.68))
	var size := picture.get_size() * high * 0.68 / picture.get_height()
	size *= minf(1.0, high * 3.2 / size.x)
	var plate := Rect2(middle - Vector2(size.x + high * 0.5, high) / 2.0, Vector2(size.x + high * 0.5, high))
	to.draw_rect(plate, network["colors"]["main"])
	to.draw_texture_rect(picture, Rect2(plate.get_center() - size / 2.0, size), false)
	return plate


## The seed in the playoffs, else the place in the top 25.
func rank(bug: BseScorebug, side: int) -> String:
	var club: Club = bug.teams[side]
	var number := int((bug.plan["seeds"] as Dictionary).get(club, 0)) if bug.plan.has("seeds") else (club.rank if bug.plan.get("ranked", true) else 0)
	return str(number) if number > 0 else ""


func has_records(teams: Array) -> bool:
	return teams[0].won + teams[0].lost + teams[1].won + teams[1].lost > 0


func motion() -> bool:
	return not Motion.still


func crest(team: Object) -> Texture2D:
	return EmblemPicture.of(team, kind)


func load_picture(path: String) -> Texture2D:
	return BseMods._load(path)
