class_name WallBoard
extends Node3D
## A plain scoreboard with lights for the numbers, for schools without a jumbotron.

var _view: SubViewport
var _board: ScoreBoard


static func make(data: Dictionary, color: Color, size: Vector2) -> WallBoard:
	var made := WallBoard.new()
	made._view = SubViewport.new()
	made._view.size = Vector2i(900, 440)
	made._view.disable_3d = true
	made._view.render_target_update_mode = SubViewport.UPDATE_ONCE
	made._board = ScoreBoard.new()
	made._board.kind = ScoreBoard.Kind.PLAIN
	made._board.size = Vector2(900, 440)
	made._board.data = data
	made._view.add_child(made._board)
	made.add_child(made._view)
	Build.box(made, Vector3(size.x + 0.16, size.y + 0.16, 0.22), Vector3(0, 0, -0.12), Build.paint(color, 0.5))
	var look := ShaderMaterial.new()
	look.shader = load("res://court/led.gdshader")
	look.set_shader_parameter("picture", made._view.get_texture())
	look.set_shader_parameter("lights", Vector2(450, 220))
	look.set_shader_parameter("power", 1.3)
	look.set_shader_parameter("runs", 0.0)
	var quad := QuadMesh.new()
	quad.size = size
	Build.mesh(made, quad, Vector3.ZERO, look).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


func show_data(data: Dictionary) -> void:
	_board.data = data
	_board.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
