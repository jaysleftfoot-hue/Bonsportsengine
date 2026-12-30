class_name FaceView
extends TextureRect
## A player's face. The picture comes in as soon as it has been taken.

## Only this part of the picture, or all of it.
var _part := Rect2()


static func make(parent: Node, player: Player, team: Team, wide: float, tall: float, part := Rect2()) -> FaceView:
	var face := FaceView.new()
	face._part = part
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if part.has_area() else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(wide, tall)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(face)
	var picture := Portraits.ask(player, team, Portraits.Kind.BUST, face._arrive)
	if picture:
		face._arrive(picture)
	return face


func _arrive(picture: Texture2D) -> void:
	if not _part.has_area():
		texture = picture
		return
	var cut := AtlasTexture.new()
	cut.atlas = picture
	cut.region = _part
	texture = cut
