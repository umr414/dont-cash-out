extends FormPage
## Everyone signs one ticket. The printed numbers are the turn order.

var table: PassTable
var fields: Array[LineEdit] = []
var _title: Rect2
var _counter: Rect2
var _error := ""


func build() -> void:
	table = party as PassTable
	header(LOGO)
	input_layer()
	for i in TableRules.CAPACITY:
		var field := LineEdit.new()
		_style(field)
		field.name = "Player%s" % (i+1)
		field.placeholder_text = "Player %s" % (i+1)
		field.accessibility_name = field.placeholder_text
		field.max_length = 10
		field.text = table.names[i]
		field.clear_button_enabled = true
		field.add_theme_font_override("font", Ink.DISPLAY)
		field.add_theme_font_size_override("font_size", 23)
		for state in ["normal", "focus", "read_only"]:
			var style := field.get_theme_stylebox(state)
			style.content_margin_left = 57
			style.content_margin_top = 3
			style.content_margin_bottom = 3
		field.draw.connect(_number.bind(field,i))
		field.text_changed.connect(_typed.bind(i))
		field.text_submitted.connect(_submit.bind(i))
		fields.append(field)
		add_child(field)
	button("Less","−",Ink.PAPER,33,_count.bind(-1)).accessibility_name = "Remove player"
	button("More","+",Ink.PAPER,31,_count.bind(1)).accessibility_name = "Add player"
	button("Rules","MATCH SETTINGS",Ink.BLUE,25,panel_requested.emit.bind("options")).ticket_shape = true
	button("Start","START",Ink.RED,42,_start)
	table.changed.connect(_rules)
	_rules()


func _rules() -> void:
	var note := "%s pts   /   %s" % [table.goal, "3 hearts" if table.lives else "No lives limit"]
	if table.hard:
		note += "   /   Hard"
	buttons.Rules.label("MATCH SETTINGS", "First to " + note)


func _editor_title() -> String:
	return "PLAYER %s" % (fields.find(_focus_field)+1)


func _typed(text: String, index: int) -> void:
	table.names[index] = text
	_error = ""
	queue_redraw()


func _submit(_text: String, index: int) -> void:
	if index+1 < table.count:
		fields[index+1].grab_focus()
	else:
		_dismiss_keyboard()


func _count(delta: int) -> void:
	_dismiss_keyboard()
	table.count = clampi(table.count+delta,2,TableRules.CAPACITY)
	_error = ""
	cue.emit("tap")
	layout()
	queue_redraw()


func _start() -> void:
	_dismiss_keyboard()
	_error = table.begin()
	if _error.is_empty():
		go("pass_handoff")
	else:
		cue.emit("paper")
		queue_redraw()


func back() -> void:
	if _focus_field:
		_dismiss_keyboard()
	elif not locked:
		go("home" if TableLink.file_only() else "nearby")


func layout() -> void:
	header_layout()
	keyboard_layout()
	var a := grid.lane()
	var b := grid.lane(true)
	var u := grid.compact
	var w := grid.width
	var center := a.get_center().y
	var top := a.position.y
	var bottom := b.end.y
	if grid.wide:
		top = center - minf(148*u, a.size.y*.5)
		bottom = 2*center-top
	var stretch := 0.0 if grid.wide else minf(1,grid.extra/160.0)
	var start_h := (66 if grid.wide else 76)*u + 10*stretch
	var rules_h := maxf(62, (65 if grid.wide else 75)*u)+14*stretch
	var gap := (10 if grid.wide else (8 if table.count == 4 else 12))*u
	var controls_x := a.position.x if grid.wide else b.position.x
	place(buttons.Start,Rect2(controls_x,bottom-start_h,w,start_h))
	var controls_y := bottom-start_h-rules_h-gap
	place(buttons.Rules,Rect2(controls_x,controls_y,w,rules_h))
	_title = Rect2(a.position.x,top+8*stretch,w,64*u+13*stretch)
	var y := _title.end.y+gap
	_counter = Rect2(a.position.x,y,w,62*u+11*stretch)
	if grid.wide:
		_counter.size.y = minf(64*u,controls_y-y-gap)
	var side := maxf(41, minf(47, _counter.size.y-11))
	for i in 2:
		var press: Press = buttons.Less if i == 0 else buttons.More
		var x := _counter.position.x+13 if i == 0 else _counter.end.x-13-side
		place(press,Rect2(x,_counter.get_center().y-side*.5,side,side))
		press.enable(table.count > 2 if i == 0 else table.count < TableRules.CAPACITY)
	var start := b.position.y if grid.wide else _counter.end.y+gap
	var end := b.end.y if grid.wide else controls_y-gap
	var slot := minf(74+11*stretch, (end-start+gap)/table.count)
	var h := minf(60+6*stretch,slot-gap)
	start += (end-start-slot*table.count+gap)*.5
	for i in fields.size():
		var field := fields[i]
		field.visible = i < table.count
		if not field.visible:
			continue
		var editing := _raised and _focus_field == field
		field.z_index = 5 if editing else 0
		field.add_theme_font_size_override("font_size",clampi(roundi(h*.54),19,28))
		var rect := Rect2(b.position.x,start+i*slot,w,h)
		if editing:
			rect.position = Vector2((size.x-w)*.5,69)
		place(field,rect)
		field.queue_redraw()


func _number(field: LineEdit, index: int) -> void:
	var center := Vector2(28,field.size.y*.5)
	var radius := minf(18,field.size.y*.36)
	field.draw_circle(center,radius,Ink.BLACK,true,-1,true)
	field.draw_circle(center,radius-2.4,Ink.YELLOW,true,-1,true)
	Ink.words(field,Rect2(center-Vector2(13,14),Vector2(26,28)),str(index+1),roundi(radius*1.35))


func _draw() -> void:
	heading()
	var caption := Rect2(_title.position.x,_title.position.y+_title.size.y*.63,_title.size.x,_title.size.y*.37)
	Ink.on_paper(self, Rect2(_title.position,_title.size*Vector2(1,.63)), "PASS & PLAY",roundi(_title.size.y*.66))
	if _error:
		Ink.panel(self,caption,Ink.YELLOW,5,2,0,frame)
		Ink.words(self,caption.grow_individual(-7,0,-7,0),_error,16,Ink.BOLD)
	else:
		Ink.on_paper(self,caption,"One phone. One ticket each turn.",18,Ink.BOLD)
	Raffle.ticket(self,_counter,Ink.YELLOW,frame,false)
	Ink.words(self,_counter.grow_individual(-66,0,-66,0),"%s PLAYERS" % table.count,30)
