extends RefCounted
## A still, inked arrow drawn in the same coordinate system as the caption.
## Build it only when the layout changes. The last tangent aims into the
## control, so the point stays on the label's centerline at any aspect ratio.

var spine := PackedVector2Array()
var head := PackedVector2Array()
var tip: Vector2
var direction: Vector2
var _unit: float


func _begin(from: Vector2, to: Vector2, towards: Vector2, unit: float) -> void:
	_unit = unit
	tip = to
	direction = towards
	spine = PackedVector2Array([from])
	var normal := direction.orthogonal()
	var base := tip - direction * 26 * unit
	head = PackedVector2Array([tip, base + normal * 19 * unit,
		base + direction * 6 * unit, base - normal * 19 * unit, tip])


func _curve(a: Vector2, b: Vector2, end: Vector2) -> void:
	var start := spine[-1]
	for i in range(1, 25):
		spine.append(start.bezier_interpolate(a, b, end, i / 24.0))


func hook(box: Rect2, button: Rect2, right: bool, unit: float) -> void:
	# Roll and Cash Out are separate controls. Reach across the open gutter
	# from the side of the caption, then turn straight down into one button.
	var start := Vector2(box.end.x if right else box.position.x, box.position.y + box.size.y * .32)
	var end := Vector2(button.get_center().x, button.position.y + unit)
	_begin(start, end, Vector2.DOWN, unit)
	var neck := tip - direction * 16 * unit
	var bow := Vector2(1 if right else -1, 0) * maxf(44 * unit, absf(start.x - end.x) * .94)
	_curve(start + bow, neck - direction * 27 * unit, neck)


func sweep(box: Rect2, button: Rect2, below: bool, unit: float) -> void:
	# Full-width controls have room for a longer sweep. Account for the
	# button's black bottom shadow when pointing up at the exchange.
	var start := Vector2(box.get_center().x + box.size.x * (.28 if below else -.28),
			box.position.y if below else box.end.y)
	var end := Vector2(button.get_center().x, button.end.y - 7 if below else button.position.y + 2 * unit)
	_begin(start, end, Vector2.UP if below else Vector2.DOWN, unit)
	var neck := tip - direction * 16 * unit
	_curve(start + direction * 23 * unit, neck - direction * 23 * unit, neck)


func scratch(box: Rect2, foil: Rect2, wide: bool, unit: float) -> void:
	var start := Vector2(box.position.x, box.get_center().y)
	var end := Vector2(foil.end.x - 2 * unit if wide else foil.position.x + 2 * unit, foil.get_center().y)
	_begin(start, end, Vector2.LEFT if wide else Vector2.RIGHT, unit)
	var neck := tip - direction * 16 * unit
	if wide:
		_curve(start + Vector2(-52, 0) * unit, neck + Vector2(48, 0) * unit, neck)
		return
	# The only loop sits in the empty paper above the ticket. Pass through
	# the side notch so the printed title and scratch text stay unobstructed.
	var cross := start + Vector2(-43, 77) * unit
	_curve(start + Vector2(-58, -3) * unit, cross + Vector2(-35, -30) * unit, cross)
	_curve(cross + Vector2(60, 53) * unit, cross + Vector2(61, -52) * unit, cross)
	_curve(cross + Vector2(-31, 27) * unit, neck - direction * 52 * unit, neck)


func draw(canvas: CanvasItem) -> void:
	# Print a single silhouette so there is no black seam across the neck.
	for layer in 3:
		var ink: Color = [Ink.PAPER, Ink.BLACK, Ink.RED][layer]
		var edge: float = [8.0, 4.8, .8][layer] * _unit
		var width := 12.5 * _unit + edge
		canvas.draw_circle(spine[0], width/2, ink, true, -1, true)
		canvas.draw_polyline(spine, ink, width, true)
		canvas.draw_colored_polygon(head.slice(0, 4), ink)
		canvas.draw_polyline(head, ink, edge, true)
