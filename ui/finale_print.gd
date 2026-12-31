class_name FinalePrint
extends RefCounted
## Artwork and live typesetting for the two last pages of a table.
## Coordinates in the paper drawing are independent of device resolution.

const PAPER_SIZE := Vector2(360,450)
const INCLINE := -.038
const TYPE_AREA := Rect2(48,127,264,210)
const WORD_TOP := [55,199,360]
const TITLE_SIZE := Vector2(400,540)

# Load the large cels only while a result is being shown.
var _paper: Texture2D = load("res://art/cels/final_paper.png")
var _strips: Array[Texture2D] = [
	load("res://art/cels/final_dont.png"),
	load("res://art/cels/final_crash.png"),
	load("res://art/cels/final_out.png")
]
var _message := ""
var _body := TextParagraph.new()
var _leading := 0.0


static func action_rect(grid: GameLayout, crash: bool) -> Rect2:
	var page := grid.size
	var width := minf(page.x * (.748 if crash else .65), 364)
	var height := minf(page.y * .125, width * .348)
	if grid.wide:
		width = minf(grid.width * .86, 277)
		height = minf(width * .34, page.y * .22)
		return Rect2(Vector2(grid.second_center(),page.y*.5) - Vector2(width,height)*.5,Vector2(width,height))
	return Rect2((page.x - width)*.5,page.y*.948-height,width,height)


static func illustration_rect(grid: GameLayout, crash: bool) -> Rect2:
	var action := action_rect(grid,crash)
	var page := grid.size
	var center := Vector2(page.x*.5, action.position.y*(.539 if crash else .553))
	var room := Vector2(page.x, action.position.y*(.86 if crash else .738))
	if grid.wide:
		center = Vector2(grid.first_center(),page.y*.5)
		room = Vector2(grid.width+14,page.y*.904)
	# A little longitudinal stretch is part of the headline. Keep both
	# the em and the margin around the tilted scrap on very narrow screens.
	var width := minf(room.x * (1.0 if crash else .914), room.y * .94)
	var height := minf(room.y, width*(1.53 if crash else 1.39))
	return Rect2(center-Vector2(width,height)*.5,Vector2(width,height))


static func battle_lines(canvas: CanvasItem, bounds: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO,bounds),Ink.RED)
	var scale := minf(bounds.x,bounds.y)/400.0
	# Sharp, asymmetric cuts from outside the trim, leaving the paper clear.
	const CUTS := [
		[Vector2(6,-5),Vector2(23,-5),Vector2(77,90)],
		[Vector2(44,-5),Vector2(60,-5),Vector2(76,51)],
		[Vector2(67,-5),Vector2(80,-5),Vector2(95,61)],
		[Vector2(-4,50),Vector2(-4,68),Vector2(69,112)],
		[Vector2(-4,89),Vector2(-4,101),Vector2(45,120)]
	]
	for corner in 4:
		var sign_v := Vector2(1 if corner%2==0 else -1,1 if corner<2 else -1)
		var origin := Vector2(0 if corner%2==0 else bounds.x,0 if corner<2 else bounds.y)
		var skew := Vector2([1.0,.84,.83,.72][corner],[.97,1.1,1.06,.91][corner])
		for cut: Array in CUTS:
			var points := PackedVector2Array()
			for point: Vector2 in cut:
				points.append(origin+point*sign_v*skew*scale)
			canvas.draw_colored_polygon(points,Ink.BLACK)


func typeset(value: String) -> void:
	var copy := value.to_upper()
	if copy == _message:
		return
	_message = copy
	_body = TextParagraph.new()
	_leading = 0.0
	# Start with whole words. A long single word still fits by allowing
	# grapheme breaks at small sizes. Shape once per message, never per cel.
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_TRIM_START_EDGE_SPACES | TextServer.BREAK_TRIM_END_EDGE_SPACES
	var cap_only := copy.to_utf8_buffer().size() == copy.length()
	var low := 8
	var high := 94
	while low <= high:
		var px := (low+high) >> 1
		var layout := TextParagraph.new()
		layout.width = TYPE_AREA.size.x
		layout.break_flags = flags | (TextServer.BREAK_ADAPTIVE if px <= 23 else 0)
		layout.add_string(copy,Ink.DISPLAY,px)
		var pitch := ceilf(px * (.862 if cap_only else 1.05))
		var fits := layout.get_line_count()*pitch <= TYPE_AREA.size.y
		for i in layout.get_line_count():
			if layout.get_line_size(i).x > TYPE_AREA.size.x + .1:
				fits = false
				break
		if fits:
			_body = layout
			_leading = pitch
			low = px+1
		else:
			high = px-1


func winning(canvas: CanvasItem, rect: Rect2, author: String, text: String, recipients: String, cel: int) -> void:
	typeset(text)
	var factor := rect.size / PAPER_SIZE
	var origin := rect.get_center()-(rect.size*.5).rotated(INCLINE)
	canvas.draw_set_transform(origin,INCLINE,factor)
	Ink.cel(canvas,_paper,Rect2(Vector2.ZERO,PAPER_SIZE),cel)
	Ink.words(canvas,Rect2(36,40,288,58),author.to_upper()+"’S DARE",46)
	var n := _body.get_line_count()
	var start := TYPE_AREA.get_center().y-_leading*n*.5
	for i in n:
		var center := Vector2(TYPE_AREA.get_center().x,start+(i+.5)*_leading)
		_body.draw_line(canvas.get_canvas_item(),center-_body.get_line_size(i)*.5,i,Ink.BLACK)
	var label := "FOR " + recipients
	if Ink.DISPLAY.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x > 275:
		label = "EVERYONE BUT " + author.to_upper()
	Ink.words(canvas,Rect2(43,362,274,30),label,26)
	Ink.words(canvas,Rect2(46,389,268,22),"ANYONE CAN PASS.",17,Ink.BOLD)
	canvas.draw_set_transform(Vector2.ZERO)


func shout(canvas: CanvasItem, rect: Rect2, words: Array, cel: int, motion: bool) -> void:
	var ratio := rect.size/TITLE_SIZE
	for i in _strips.size():
		var progress: float = words[i]
		if progress < .001:
			continue
		# The stamp grows through its resting size and settles. Limit the
		# overshoot to 1.4% so the margin marks never cross the page edge.
		var scale := 1.0
		if motion:
			scale = lerpf(.76,1.0,progress)+.385*progress*(1.0-progress)
		# All plates are in page coordinates, each pivot sits on its own word.
		var dest := Rect2(rect.position+Vector2(0,WORD_TOP[i]-65)*ratio,Vector2(400,246)*ratio)
		var center := dest.get_center()
		var enlarged := dest.size*scale
		Ink.cel(canvas,_strips[i],Rect2(center-enlarged*.5,enlarged),cel,minf(1,progress*1.7))
