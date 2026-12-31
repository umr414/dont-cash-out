class_name Raffle
extends RefCounted
## A notched paper edge, two tear lines and the same three ink cels as the die.

static func ticket(canvas: CanvasItem, area: Rect2, ink: Color, frame: int, perforate := true) -> void:
	var box := area.grow(-1.45)
	var w := box.size.x
	var h := box.size.y
	var notch := minf(10.5, h * .115)
	var edge := PackedVector2Array()
	# Walk around the ticket, cutting out the corners and both thumb notches.
	for side in 2:
		var axis := 1 if side == 0 else -1
		var start := box.position if side == 0 else box.end
		for i in 21:
			var k := sin(i*1.4 + frame*2.1 + side*3.3) * .34
			edge.append(start + Vector2(lerpf(notch, w - notch, i/20.0), k) * axis)
		for i in range(1, 7):
			var offset := Vector2(w,0) + Vector2.from_angle(PI - i*PI/12.0) * notch
			edge.append(start + offset * axis)
		for i in 13:
			var offset := Vector2(w, h*.5) + Vector2.from_angle(-PI*.5 - i*PI/12.0) * notch
			edge.append(start + offset * axis)
		for i in 6:
			var offset := Vector2(w,h) + Vector2.from_angle(-PI*.5 - i*PI/12.0) * notch
			edge.append(start + offset * axis)
	canvas.draw_colored_polygon(edge, ink)
	edge.append(edge[0])
	canvas.draw_polyline(edge, Ink.BLACK, 2.85, true)
	if perforate:
		for end in [box.position.x + 15, box.end.x - 15]:
			var a := Vector2(end,box.position.y+1)
			canvas.draw_dashed_line(a, a+Vector2(0,h-2), Ink.BLACK, 1.55, 4.5, true, true)


static func heart(canvas: CanvasItem, at: Vector2, size: float, alive := true) -> void:
	var outline := PackedVector2Array()
	for i in 33:
		var t := TAU * i / 32.0
		var xx := sin(t)
		var yy := -13*cos(t) + 5*cos(2*t) + 2*cos(3*t) + cos(4*t)
		outline.append(at + Vector2(16*xx*xx*xx, yy-2.35)*size/32.0)
	canvas.draw_colored_polygon(outline, Ink.RED if alive else Ink.PAPER)
	canvas.draw_polyline(outline, Ink.BLACK, maxf(1.25, size*.105), true)


static func lock(canvas: CanvasItem, center: Vector2, side: float, opacity := 1.0) -> void:
	var unit := side / 32
	var ink := Color(0,0,0,opacity)
	var hinge := center - Vector2(0,4.5) * unit
	canvas.draw_arc(hinge, unit*8, PI, TAU, 28, ink, 4*unit, true)
	for x in [-8,8]:
		var start := hinge + Vector2(x,0)*unit
		canvas.draw_line(start, start+Vector2(0,5)*unit, ink, 4*unit, true)
	var body := Rect2(center+Vector2(-12,-2)*unit, Vector2(24,16)*unit)
	canvas.draw_rect(body, ink)
	var hole := center + Vector2(0,4.6)*unit
	var cut := Color(Ink.PAPER,opacity)
	canvas.draw_circle(hole,2.6*unit,cut,true,-1,true)
	canvas.draw_line(hole, hole+Vector2(0,5)*unit,cut,3*unit,true)


static func banner(canvas: CanvasItem, box: Rect2, title: String, frame: int, color := Ink.RED) -> void:
	var points := PackedVector2Array()
	var mid := box.get_center()
	var half := box.size * .5
	for side in [1,-1]:
		for i in 21:
			var x := i * .1 - 1
			var bow := 1.0 - x*x
			var drift := .55 * sin(i * 1.45 + frame * 2.1)
			var pos := Vector2(x * half.x, -half.y - (6 if side == 1 else -6)*bow + drift)
			points.append(mid + pos * side)
		points.append(mid+Vector2(half.x-11,0)*side)
	canvas.draw_colored_polygon(points,color)
	points.append(points[0])
	canvas.draw_polyline(points, Ink.BLACK, 3.2, true)
	Ink.words(canvas, box.grow_individual(-18, 1, -18, -9),title, roundi(box.size.y*.78))
