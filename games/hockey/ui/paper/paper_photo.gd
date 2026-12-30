class_name PaperPhoto
extends Control
## The picture on a newspaper page: a player's portrait as the game already makes it, or his team's crest until it is
## ready and when there is no player, printed in dots like a newspaper photograph.

var _picture: Texture2D
var _crest: Texture2D
var _asked := ""
## The key of the posed picture this shows, and how many people are in it. Empty for a portrait.
var scene := ""
var people := 0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = PaperLook.halftone()


func show_subject(player: Player, team: Team) -> void:
	_crest = UiKit.team_picture(team, 96) if team else null
	_asked = str(player.id) if player else ""
	_picture = Portraits.ask(player, team, Portraits.Kind.BUST, _arrive.bind(_asked)) if player else null
	queue_redraw()


## A posed picture from PaperStudio. The frame is there at once and the picture when it is ready.
func show_scene(key: String, plan: Dictionary, team: Team) -> void:
	_crest = UiKit.team_picture(team, 96) if team else null
	_asked = key
	scene = key
	people = (plan["people"] as Array).size()
	_picture = PaperStudio.shoot(self, key, plan, _arrive.bind(key))
	queue_redraw()


func _arrive(picture: Texture2D, wanted: String) -> void:
	if wanted == _asked:
		_picture = picture
		queue_redraw()


func _draw() -> void:
	# A plain backdrop: light at the top, darker behind the shoulders, so that hair and jersey both stand out.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.5, 0.5))
	draw_rect(Rect2(0, size.y * 0.62, size.x, size.y * 0.38), Color(0.36, 0.36, 0.36))
	var shown := _picture if _picture else _crest
	if shown == null:
		return
	var from := shown.get_size()
	if _picture:
		var zoom := maxf(size.x / from.x, size.y / from.y)
		draw_texture_rect(shown, Rect2(Vector2((size.x - from.x * zoom) / 2, size.y - from.y * zoom), from * zoom), false)
		if scene != "":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.1), false, 2.0)
	else:
		var across := size.y * 0.8
		draw_texture_rect(shown, Rect2((size - Vector2(across, across)) / 2, Vector2(across, across)), false)
