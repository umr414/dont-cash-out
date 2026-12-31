extends Control
## Three ink poses share a fixed tip. Only this decoration bobs, never the
## pointer target or the printed instructions behind it.

var motion := true
var wobble := true
var _time := 0.0
var _cel := -1
var _tip := Vector2.ZERO
var _unit := 1.0
var _angle := 0.0
var _mirror := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func point(at: Vector2, factor: float, mirror := false, angle := 0.0) -> void:
	_tip = at
	_unit = factor
	_mirror = mirror
	_angle = angle
	_position_tip()
	queue_redraw()


func sweep() -> Rect2:
	# Conservative bounds for all three ink poses, the outer keyline and
	# the full three-pixel bob in each direction, in the parent’s space.
	var transform := Transform2D(_angle,Vector2(-_unit if _mirror else _unit,_unit),0,_tip)
	return transform * Rect2(-14,-77,85,85)


func _position_tip() -> void:
	var bob := 3.0 * cos(_time * TAU / 1.35) if motion else 0.0
	position = _tip + Vector2(0,bob * _unit).rotated(_angle)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time = fmod(_time + delta, 10.8)
	var cel := floori(_time / Ink.INTERVAL) % 3 if wobble else 0
	if cel != _cel:
		_cel = cel
		queue_redraw()
	if motion:
		_position_tip()


func _draw() -> void:
	var pose: float = [0.0, 1.0, -1.0][maxi(0, _cel)]
	var knots := [
		Vector2(64,-66), Vector2(23+pose,-68), Vector2(9,-40), Vector2(26,-28+pose),
		Vector2(47,-13), Vector2(61+pose,-49), Vector2(37,-47+pose),
		Vector2(16,-46), Vector2(4+pose,-25), Vector2(2,-9)
	]
	var spine := PackedVector2Array([knots[0]])
	for i in [0,3,6]:
		var from: Vector2 = knots[i]
		for j in range(1,17):
			spine.append(from.bezier_interpolate(knots[i+1],knots[i+2],knots[i+3],j/16.0))
	var head := PackedVector2Array([Vector2(-10,-19+pose),Vector2(2,-14),
		Vector2(17,-17),Vector2(0,1),Vector2(-10,-19+pose)])
	draw_set_transform(Vector2.ZERO,_angle,Vector2(-_unit if _mirror else _unit,_unit))
	for layer in 3:
		var shade: Color = [Ink.PAPER, Ink.BLACK, Ink.RED][layer]
		draw_polyline(spine,shade,[11.5,8.0,5.5][layer],true)
		draw_circle(knots[0],[5.75,4.0,2.75][layer],shade,true,-1,true)
		draw_colored_polygon(head.slice(0,4),shade)
		draw_polyline(head,shade,[7.0,4.0,1.25][layer],true)
	draw_set_transform(Vector2.ZERO)
