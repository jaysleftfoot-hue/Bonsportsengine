class_name BseSideCamera
extends Camera3D
## Stands beside the lanes of a trial and keeps everybody in the picture. `points` are on the floor, as x and z.

var _middle := Vector3.ZERO
var _wide := 10.0
var _is_new := true


func follow(points: Array[Vector2], delta: float) -> void:
	if points.is_empty():
		return
	var box := Rect2(points[0], Vector2.ZERO)
	for point in points:
		box = box.expand(point)
	var ease := 1.0 if _is_new else 1.0 - exp(-delta * 4.0)
	_is_new = false
	var middle := box.get_center()
	_middle = _middle.lerp(Vector3(middle.x, 1.0, middle.y), ease)
	_wide = lerpf(_wide, maxf(box.size.x + 6.0, 11.0), ease)
	fov = 40.0
	var back := _wide * 0.5 / tan(deg_to_rad(fov * 0.5)) / 1.6 + box.size.y * 0.5
	position = _middle + Vector3(0, back * 0.42, back * 0.91)
	# A little over their heads, so that they are in the lower part of the picture, under the table.
	look_at(_middle + Vector3(0, back * 0.17, 0))
