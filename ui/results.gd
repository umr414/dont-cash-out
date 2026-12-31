extends Page
## A short curtain call. A single confirmed clock and ranking drive every
## device, but players can read the reveals at their own pace.

enum Beat { SPOTLIGHT, SCORES, CLOSE_CALL, STAKES, CRASH }
var beat := Beat.SPOTLIGHT
var _order := []
var _loser := 1
var _recipients := ""
var _stage := Control.new()
var _plate := Control.new()
var _content: Rect2
var _words := [0.0,0.0,0.0]
var _scroll: Tween
var _end := false
var _ready_at := 0


func build() -> void:
	_order = TableRules.ranked(party.rows)
	_recipients = " + ".join(TableRules.dare_recipients(_order,party.winner)).to_upper()
	add_child(_stage)
	_stage.add_child(_plate)
	for layer in [_stage,_plate]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.draw.connect(_background)
	_plate.draw.connect(_art)
	button("Next","NEXT",Ink.PAPER,29,_advance)
	buttons.Next.hide()
	_ready_at = Time.get_ticks_msec()
	_enter()


func layout() -> void:
	place(_stage,Rect2(Vector2.ZERO,size))
	place(_plate,Rect2(Vector2.ZERO,size))
	var width := minf(size.x - 56,320)
	var height := 78.0 if beat == Beat.CRASH else 65.0
	var b := Rect2((size.x-width)*.5,size.y-46*grid.compact-height,width,height)
	if grid.wide:
		b.size.x = minf(grid.width,274)
		b.position = Vector2(grid.second_center()-b.size.x*.5, size.y*.5+52*grid.compact)
		_content = Rect2(grid.left,26,grid.width,size.y-52)
	else:
		_content = Rect2(17,30,size.x-34,b.position.y-48)
	place(buttons.Next,b)
	_stage.queue_redraw()
	_plate.queue_redraw()


func step() -> void:
	_plate.queue_redraw()


func _enter() -> void:
	layout()
	_plate.modulate.a = 0
	buttons.Next.visible = beat not in [Beat.SPOTLIGHT,Beat.CRASH]
	buttons.Next.modulate.a = 0
	buttons.Next.paint = Ink.RED if beat == Beat.CRASH else Ink.PAPER
	buttons.Next.label("OKAY." if beat == Beat.CRASH else "NEXT","!@#$" if beat == Beat.CRASH else "")
	buttons.Next.point_size = 37 if beat == Beat.CRASH else 30
	if beat == Beat.CRASH:
		_slam()
		return
	locked = true
	cue.emit("perfect" if beat == Beat.SPOTLIGHT else ("bust" if beat == Beat.STAKES else "paper"))
	_scroll = Ink.transition(self,Tween.EASE_OUT)
	if ledger.motion:
		_plate.position.y = 13
		_scroll.tween_property(_plate,"position:y",0,.32)
		_scroll.parallel()
	_scroll.tween_property(_plate,"modulate:a",1,.31)
	_scroll.parallel().tween_property(buttons.Next,"modulate:a",1,.31)
	_scroll.tween_callback(func(): locked = false)
	if beat == Beat.SPOTLIGHT:
		_scroll.tween_interval(2.1)
		_scroll.tween_callback(_advance)


func _advance() -> void:
	if locked or _end:
		return
	if beat == Beat.CRASH:
		_close()
		return
	locked = true
	if _scroll and _scroll.is_valid():
		_scroll.kill()
	var next := beat + 1
	var next_seat := _loser
	if beat == Beat.CLOSE_CALL and _loser < _order.size()-1:
		next = Beat.CLOSE_CALL
		next_seat += 1
	var fade := Ink.transition(self)
	fade.tween_property(_plate,"modulate:a",0,.19)
	fade.parallel().tween_property(buttons.Next,"modulate:a",0,.19)
	if next != Beat.SCORES and next != Beat.CLOSE_CALL or beat == Beat.SCORES:
		fade.parallel().tween_property(_stage,"modulate:a",0,.20)
	await fade.finished
	_loser = next_seat
	beat = next as Beat
	if beat in [Beat.CLOSE_CALL,Beat.STAKES]:
		var seat: int = _order[_loser if beat == Beat.CLOSE_CALL else 0].id
		# No indefinite wait for a phone that went away after the finish.
		while not party.reveals.has(seat) and Time.get_ticks_msec()-_ready_at < 6000:
			await get_tree().create_timer(.1).timeout
	_stage.queue_redraw()
	Ink.transition(self).tween_property(_stage,"modulate:a",1,.20)
	_enter()


func _slam() -> void:
	locked = true
	_plate.modulate.a = 1
	_scroll = Ink.transition(self,Tween.EASE_OUT)
	_scroll.tween_interval(.11)
	for i in 3:
		_scroll.tween_callback(cue.emit.bind("stamp"))
		_scroll.tween_method(_strike.bind(i), 0.0, 1.0, .195)
		_scroll.tween_interval(.16 if i < 2 else .32)
	_scroll.tween_callback(buttons.Next.show)
	_scroll.tween_property(buttons.Next,"modulate:a",1,.24)
	_scroll.tween_callback(func(): locked = false)


func _strike(value: float, i: int) -> void:
	_words[i] = value
	_plate.queue_redraw()


func _close() -> void:
	_end = true
	locked = true
	buttons.Next.mouse_filter = MOUSE_FILTER_IGNORE
	buttons.Next.release_focus()
	buttons.Next.focus_mode = FOCUS_NONE
	cue.emit("bleep")
	var fade := Ink.transition(self)
	fade.tween_property(_stage,"modulate:a",0,.34)
	fade.tween_interval(.30)
	fade.tween_property(buttons.Next,"modulate:a",0,.66)
	await fade.finished
	party.leave()
	travel.emit("home")


func back() -> void:
	if beat != Beat.CRASH:
		advance_if_visible()


func advance_if_visible() -> void:
	if not locked and not _end:
		_advance()


func _gui_input(event: InputEvent) -> void:
	if beat == Beat.SPOTLIGHT and event is InputEventMouseButton and event.pressed:
		advance_if_visible()
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Ink.BLACK)


func _background() -> void:
	var box := Rect2(Vector2.ZERO,size)
	if beat in [Beat.SPOTLIGHT,Beat.SCORES]:
		_spotlight()
	elif beat == Beat.STAKES:
		_stage.draw_rect(box,Ink.RED)
		for i in 4:
			var origin := Vector2(0 if i%2==0 else size.x,0 if i<2 else size.y)
			var sign_v := Vector2(1 if i%2==0 else -1, 1 if i<2 else -1)
			for j in 5:
				var dir := Vector2.from_angle(.18+j*.283)*sign_v
				var edge := dir.orthogonal()*(5 if j%2 else 8)
				var length := (115 if j%2 else 78)*grid.compact
				_stage.draw_colored_polygon(PackedVector2Array([origin+edge,origin-edge,origin+dir*length]),Ink.BLACK)
	else:
		_stage.draw_rect(box,Ink.sheet())
		var dots := preload("res://art/icons/dots.png")
		for i in 4:
			_stage.draw_set_transform(Vector2(0 if i%2==0 else size.x,0 if i<2 else size.y),
					0,Vector2(1 if i%2==0 else -1,1 if i<2 else -1))
			_stage.draw_texture_rect(dots,Rect2(0,0,74,62),false)
		_stage.draw_set_transform(Vector2.ZERO)


func _spotlight() -> void:
	var x := size.x*.5
	var y := size.y*.884
	var r := size.x*.48
	var narrow := size.x*.144
	var wide := r*1.26
	_stage.draw_colored_polygon(PackedVector2Array([Vector2(x-narrow,0),Vector2(x+narrow,0),
		Vector2(x+wide,y),Vector2(x-wide,y)]),Ink.YELLOW)
	var pool := PackedVector2Array()
	for i in 101:
		pool.append(Vector2(x,y)+Vector2.from_angle(TAU*i/100.0)*Vector2(r,size.y*.083))
	_stage.draw_colored_polygon(pool,Ink.YELLOW)
	_stage.draw_polyline(pool,Ink.BLACK,2.8,true)
	for side in [-1,1]:
		for i in 3:
			var t := .122+i*.139
			var edge := lerpf(narrow,wide,t)
			var space := x - edge
			if space > 26:
				Ink.icon(_stage,"point",Vector2(x+side*(edge+space*.55),t*y),22+i*3)
		for index in range(0,ceili(y/6.0)):
			var at := index*6.0
			var reach := lerpf(narrow,wide,at/y)
			for band in 4:
				var dx := (band+1)*4 + (index%2)*2
				_stage.draw_circle(Vector2(x+side*(reach-dx),at),1.65-band*.38,Ink.BLACK)


func _art() -> void:
	if _order.is_empty():
		return
	match beat:
		Beat.SPOTLIGHT: _champion()
		Beat.SCORES: _scores()
		Beat.CLOSE_CALL, Beat.STAKES: _dare()
		Beat.CRASH: _punchline()


func _champion() -> void:
	var center := size*.5
	var u := minf(size.y/610.0, size.x/352.0)
	var w := minf(size.x*.76,448)
	var x := center.x-w/2
	var y := center.y-150*u
	var crown := PackedVector2Array()
	for p: Vector2 in [Vector2(-36,13),Vector2(-47,-29),Vector2(-20,-12),Vector2(0,-42),
			Vector2(20,-12),Vector2(47,-29),Vector2(36,13),Vector2(0,8),Vector2(-36,13)]:
		crown.append(Vector2(center.x,y+37*u)+p*u)
	_plate.draw_colored_polygon(crown, Ink.YELLOW)
	_plate.draw_polyline(crown,Ink.BLACK,5*u,true)
	for i in [1,3,5]:
		_plate.draw_circle(crown[i],7*u,Ink.BLACK,true,-1,true)
		_plate.draw_circle(crown[i],3*u,Ink.YELLOW,true,-1,true)
	Ink.words(_plate, Rect2(x,y+49*u,w,103*u),_order[0].nick.to_upper(),roundi(103*u))
	Raffle.banner(_plate,Rect2(x+5,y+163*u,w-10,68*u),"WINS",frame)
	var slip := Rect2(center.x-w*.36,y+250*u,w*.72,57*u)
	Raffle.ticket(_plate,slip,Ink.PAPER,frame,false)
	var duration := "%02d:%02d" % [floori(party.elapsed/60.0),party.elapsed%60]
	Ink.words(_plate,slip.grow(-6),duration,roundi(40*u))


func _scores() -> void:
	var box := _content
	var spacing := minf(73, (box.size.y-99)/_order.size())
	var h := 90 + spacing*_order.size()
	var ticket := Rect2(box.position.x,box.get_center().y-h/2,box.size.x,h)
	Raffle.ticket(_plate,ticket,Ink.PAPER,frame,false)
	Raffle.banner(_plate,Rect2(ticket.position+Vector2(16,18),Vector2(box.size.x-32,46)),"FINAL SCORES",frame)
	for i in _order.size():
		var row: Dictionary = _order[i]
		var rank := TableRules.place(_order,i)
		var area := Rect2(ticket.position+Vector2(16,77+i*spacing),Vector2(box.size.x-32,spacing-6))
		Ink.panel(_plate,area,Ink.YELLOW if i==0 else Ink.BLUE,7,2.5,0,frame)
		var x := area.position.x
		var y := area.position.y
		var height := area.size.y
		Ink.words(_plate,Rect2(x+4,y,30,height),str(rank),25)
		Ink.words(_plate,Rect2(x+38,y,area.size.x-135,height),row.nick.to_upper(),28,Ink.DISPLAY,Ink.BLACK,HORIZONTAL_ALIGNMENT_LEFT)
		var points := Rect2(area.end.x-83,y+5,76,height-10)
		Ink.panel(_plate,points,Ink.PAPER,4,2)
		Ink.words(_plate,points.grow(-3),"$"+str(row.bucks),mini(26,roundi(height*.55)))


func _dare() -> void:
	var winning := beat == Beat.STAKES
	var author: Dictionary = _order[0 if winning else _loser]
	var copy: String = party.reveals.get(author.id,"No dare received.")
	var body := _content
	if not winning:
		Raffle.banner(_plate,Rect2(body.position.x+9,body.position.y+19,body.size.x-18,49),"CLOSE CALLS",frame,Ink.YELLOW)
		body = body.grow_side(SIDE_TOP,-88)
	var height := minf(body.size.y-42,winning_height(copy,body.size.x))
	var rect := Rect2(body.position.x,body.get_center().y-height*.5-16,body.size.x,height)
	Raffle.ticket(_plate,rect,Ink.PAPER if winning else Ink.BLUE,frame,not winning)
	var left := rect.position.x + 24
	var w := rect.size.x - 48
	var heading_h := minf(65, height*.255)
	var line := rect.position.y + heading_h
	Ink.words(_plate,Rect2(left,rect.position.y+3,w,heading_h-4),author.nick.to_upper()+"’S DARE",29)
	_plate.draw_line(Vector2(left,line),Vector2(left+w,line),Ink.BLACK,2.7,true)
	var bottom := 61.0 if winning else 12.0
	var area := Rect2(left,line+9,w,height-heading_h-9-bottom)
	_quote(area,copy.to_upper())
	if winning:
		var y := rect.end.y-55
		_plate.draw_line(Vector2(left,y),Vector2(left+w,y),Ink.BLACK,2.6,true)
		var label := "FOR " + _recipients
		if Ink.DISPLAY.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x > w:
			label = "EVERYONE BUT " + author.nick.to_upper()
		Ink.words(_plate,Rect2(left,y+3,w,25),label,20)
		Ink.words(_plate,Rect2(left,y+27,w,20),"Anyone can pass.",15,Ink.BOLD)
	else:
		Ink.on_paper(_plate,Rect2(body.position.x,rect.end.y+5,body.size.x,35),"You got lucky.",23,Ink.BOLD)


func winning_height(copy: String, width: float) -> float:
	return clampf(width*.78+copy.length()*1.35,248,454)


func _quote(box: Rect2, value: String) -> void:
	var px := 40
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var extent: Vector2
	while px >= 9:
		extent = Ink.DISPLAY.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,px,-1,flags)
		if extent.y <= box.size.y:
			break
		px -= 1
	var pos := Vector2(box.position.x,box.get_center().y-extent.y*.5+Ink.DISPLAY.get_ascent(px))
	_plate.draw_multiline_string(Ink.DISPLAY,pos,value,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,px,-1,Ink.BLACK,flags)


func _punchline() -> void:
	var lines := ["DON’T","CRASH","OUT!"]
	var box := _content.grow(-6)
	var step_y := minf(box.size.x*.45,box.size.y*.302)
	for i in 3:
		var progress: float = _words[i]
		if progress < .01:
			continue
		var px := 106
		var span := Ink.DISPLAY.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var stretch := Vector2(box.size.x*.935/span,step_y/85.0)
		var center := box.get_center()+Vector2(0,(i-1)*step_y)
		var scale_to := lerpf(1.47,1.0,progress) if ledger.motion else 1.0
		_plate.draw_set_transform(center,-.092 + .023 * i,stretch*scale_to)
		var base := Vector2(-span*.5,35)
		var opacity := minf(1,progress*2)
		var black := Color(Ink.BLACK,opacity)
		_plate.draw_string_outline(Ink.DISPLAY,base+Vector2(0,7),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px,6,black)
		_plate.draw_string(Ink.DISPLAY,base+Vector2(0,7),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px,black)
		_plate.draw_string_outline(Ink.DISPLAY,base,lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,black)
		_plate.draw_string(Ink.DISPLAY,base,lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(Ink.RED,opacity))
	_plate.draw_set_transform(Vector2.ZERO)
