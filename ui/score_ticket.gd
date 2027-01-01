class_name ScoreTicket
extends Control
## One opponent at a time. Seat identity survives every change of rank.

signal standings
signal tapped
var party: TableSession
var moving := true
var frame := 0
var selected := 0
var _rivals: Array = []
var _row := {}
var _at := 0
var _print := Control.new()
var _reels: Array[NumberReel] = []
var _buttons: Array[BaseButton] = []
var _fade: Tween
var _spin_time := 0.0
var _spinning := false
var _switching := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_print)
	_print.mouse_filter = MOUSE_FILTER_IGNORE
	_print.draw.connect(_draw_row)
	for i in 5:
		var reel := NumberReel.new()
		reel.name = ["Bucks", "Points", "Tickets", "Total", "Target"][i]
		if i >= 3:
			reel.digits = 2
			reel.boxes = false
		_print.add_child(reel)
		_reels.append(reel)
	for direction in [-1, 0, 1]:
		var b := BaseButton.new()
		b.name = ["Previous", "Standings", "Following"][direction + 1]
		b.accessibility_name = ["Previous opponent", "Full standings", "Next opponent"][direction + 1]
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.pressed.connect(_press.bind(direction))
		b.mouse_entered.connect(queue_redraw)
		b.mouse_exited.connect(queue_redraw)
		b.focus_entered.connect(queue_redraw)
		b.focus_exited.connect(queue_redraw)
		b.button_down.connect(queue_redraw)
		b.button_up.connect(queue_redraw)
		_buttons.append(b)
		add_child(b)
	party.changed.connect(refresh)
	resized.connect(_layout)
	set_process(false)
	refresh(true)


func _press(direction: int) -> void:
	if direction == 0:
		standings.emit()
		return
	if _rivals.size() <= 1 or _switching:
		return
	tapped.emit()
	_switching = true
	_fade = Ink.transition(self)
	_fade.tween_property(_print, "modulate:a", 0, .075)
	_fade.tween_callback(func():
		_at = posmod(_at + direction, _rivals.size())
		selected = _rivals[_at].id
		_switching = false
		refresh(true))
	_fade.tween_property(_print, "modulate:a", 1, .14)


func refresh(immediate := false) -> void:
	if party.rows.size() < 2:
		return
	_rivals = [party.mine()] if party is PassTable else party.rows.filter(func(row): return row.id != party.id)
	if _switching:
		return
	var row := TableRules.lookup(_rivals, selected)
	if row.is_empty():
		_at = 0
		row = _rivals[0]
		selected = row.id
		immediate = true
	if not row.has("bucks"):
		return
	_row = row
	if immediate or not _spinning:
		_spin_time = 0.0
	_spinning = row.spinning
	set_process(_spinning and moving)
	var numbers := [row.bucks, row.points, row.tickets, row.total, row.target]
	for i in 5:
		_reels[i].visible = i < 3 or (row.target != 0 and not row.out)
		_reels[i].show_number(numbers[i], not immediate and moving)
	_layout()


func step(cel: int, motion: bool) -> void:
	frame = cel
	moving = motion
	set_process(moving and _spinning)
	queue_redraw()
	_print.queue_redraw()


func _process(delta: float) -> void:
	_spin_time += delta
	_print.queue_redraw()


func _layout() -> void:
	if size.x < 1:
		return
	_print.size = size
	var h := size.y
	var w := size.x
	var lanes := (w-40)/3.0
	for i in 3:
		var rect := Rect2(20 + lanes*(i + .31), h*.51, lanes*.62, h*.364)
		_reels[i].position = rect.position
		_reels[i].size = rect.size
	for i in 2:
		_reels[3+i].position = Vector2(w*(.622 + .129*i), h*.065)
		_reels[3+i].size = Vector2(w*.095,h*.39)
	var arrows := _rivals.size() > 1
	for i in 3:
		var box: Rect2 = [Rect2(0,0,49,h),Rect2(49,0,w-98,h),Rect2(w-49,0,49,h)][i]
		if not arrows:
			box = Rect2(Vector2.ZERO,size)
		_buttons[i].visible = arrows or i == 1
		_buttons[i].position = box.position
		_buttons[i].size = box.size
	_print.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if size.x < 20:
		return
	Raffle.ticket(self,Rect2(Vector2.ZERO,size),Ink.BLUE,frame)
	for side in [-1,1]:
		var b := _buttons[side+1]
		if not b.visible:
			continue
		var x := 32.0 if side == -1 else size.x-32
		var center := Vector2(x, size.y * .26)
		if b.is_hovered() or b.has_focus():
			draw_circle(center, 12, Ink.YELLOW, true, -1, true)
		var v := Vector2(4*side,0)
		var offset := Vector2(0,minf(8,size.y*.09))
		draw_polyline(PackedVector2Array([center-v-offset,center+v,center-v+offset]),
				Ink.BLACK, 5.5 if b.is_pressed() else 4.6,true)
	if _buttons[1].has_focus() or _buttons[1].is_hovered():
		draw_line(Vector2(49,4), Vector2(size.x-49,4), Ink.YELLOW, 3, true)


func _draw_row() -> void:
	if _row.is_empty() or size.x < 20:
		return
	var w := size.x
	var h := size.y
	var left := 47 if _rivals.size() > 1 else 23
	var chip := Rect2(w*.385,h*.103,w*.112,h*.31)
	Ink.words(_print, Rect2(left,0,chip.position.x-left-4,h*.52), _row.nick.to_upper(), roundi(h*.286))
	Ink.panel(_print,chip,Ink.PAPER,6,2.0,0,frame)
	var number := "%d/%d" % [_at+1, _rivals.size()]
	if _rivals.size() == 1:
		var order := TableRules.ranked(party.rows)
		var index := order.find(_row)
		if index >= 0:
			number = "#%s" % TableRules.place(order,index)
	Ink.words(_print,chip.grow(-2),number,roundi(h*.21),Ink.BOLD)
	_die(Vector2(w*.557,h*.26),minf(w*.089,h*.36))
	if _reels[3].visible:
		Ink.words(_print,Rect2(w*.714,0,w*.039,h*.52),"/",roundi(h*.264))
	else:
		var state := "OUT" if _row.out else "READY"
		Ink.words(_print,Rect2(w*.612,0,w*.237,h*.52),state,roundi(h*.23))
	var lane := (w-40)/3.0
	for i in 3:
		Ink.icon(_print, ["cash","point","ticket"][i], Vector2(20+lane*(i+.15),h*.69),minf(h*.34,lane*.292))


func _die(center: Vector2, side: float) -> void:
	var face := int(_row.last)
	var squeeze := 1.0
	if _spinning and moving:
		squeeze = maxf(.085,absf(cos(_spin_time*12.0)))
		face = 1 + floori((_spin_time*12+PI*.5)/PI)%6
	_print.draw_set_transform(center,0,Vector2(squeeze,1))
	var rect := Rect2(-side*.5,-side*.5,side,side)
	Ink.panel(_print,rect,Ink.YELLOW,3,2.15,0,frame)
	if not face:
		_print.draw_line(Vector2(-side*.18,0),Vector2(side*.18,0),Ink.BLACK,2.6,true)
	else:
		var pips := [Vector2.ZERO,Vector2(-1,-1),Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,0),Vector2(1,0)]
		for i in range(1 - (face%2), 1 - (face%2) + face):
			_print.draw_circle(pips[i]*side*.258, side*.084, Ink.BLACK, true,-1,true)
	_print.draw_set_transform(Vector2.ZERO)
