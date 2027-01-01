class_name Press
extends BaseButton
## Thumb-sized button. Only the printed face moves, keeping the touch region fixed.

var title := ""
var sub := ""
var badge := ""
var paint := Ink.YELLOW
var plain := false
var text_link := false
var ticket_shape := false
var point_size := 30
var corner_radius := 0.0
var outline_width := 3.5
var stacked := false
var instant_down := false
var frame := 0
var _depth := 0.0
var _hover := false
var _keyboard := false
var _move: Tween
var _swap: Tween
var _opacity := 1.0


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): _hover = true; _animate())
	mouse_exited.connect(func(): _hover = false; _animate())
	button_down.connect(func(): _animate(1.0))
	button_up.connect(_animate)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_keyboard = false
	elif event is InputEventKey:
		_keyboard = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER:
		_keyboard = not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func keyboard_focus() -> bool:
	return has_focus() and _keyboard


func _animate(pressed_amount := 0.0) -> void:
	if _move and _move.is_valid():
		_move.kill()
	if instant_down and pressed_amount > 0.0:
		_depth = 1.0
		queue_redraw()
		return
	var dest := pressed_amount if pressed_amount else (-.38 if _hover and not disabled else 0.0)
	_move = Ink.transition(self, Tween.EASE_OUT)
	_move.tween_method(func(d: float): _depth = d; queue_redraw(), _depth, dest, .105)


func label(text: String, subtitle := "", with_icon := "", tween := false) -> void:
	# Announce the new action immediately. A delayed ink swap must not
	# overwrite a more descriptive name supplied by a switch or icon.
	accessibility_name = (text + " " + subtitle).strip_edges()
	if _swap and _swap.is_valid():
		_swap.kill()
	if title == text and sub == subtitle and badge == with_icon:
		_fade(1)
		return
	if tween:
		_swap = Ink.transition(self)
		_swap.tween_method(_fade, _opacity, 0.0, .09)
		_swap.tween_callback(_label.bind(text, subtitle, with_icon))
		_swap.tween_method(_fade, 0.0, 1.0, .14)
	else:
		_fade(1)
		_label(text, subtitle, with_icon)


func _label(text: String, subtitle: String, with_icon: String) -> void:
	title = text
	sub = subtitle
	badge = with_icon
	queue_redraw()


func _fade(amount: float) -> void:
	_opacity = amount
	queue_redraw()


func enable(enabled: bool) -> void:
	disabled = not enabled
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	queue_redraw()


func _draw() -> void:
	var surface := Rect2(0, 0, size.x, size.y - 5)
	var focus := keyboard_focus()
	var depth := 0.0 if disabled else _depth
	surface.position.y = 4.5 * depth
	var center := surface.get_center()
	if text_link:
		var high := focus or _hover or depth > .05
		var ink := Color.WHITE if Ink.dark else Ink.BLACK
		var length := minf(surface.size.x-29, Ink.BOLD.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
		var left := center.x-length*.5-12
		if high:
			Ink.panel(self,Rect2(left-7,center.y-15,length+37,31),Ink.YELLOW,7,2.0,0,frame)
			ink = Ink.BLACK
		Ink.words(self,Rect2(left,center.y-13,length,25),title,16,Ink.BOLD,ink)
		var mark := Vector2(left+length+15,center.y)
		draw_arc(mark,8.5,0,TAU,22,ink,2.0,true)
		Ink.words(self,Rect2(mark.x-7,mark.y-9,14,18),"?",15,Ink.DISPLAY,ink)
		return
	if not plain:
		var fill := Ink.SILVER if disabled else paint
		var radius := corner_radius if corner_radius > 0 else minf(14, size.y * .17)
		if ticket_shape:
			Raffle.ticket(self, Rect2(0,5,surface.size.x,surface.size.y), Ink.BLACK, frame, false)
			Raffle.ticket(self, surface, fill, frame)
		else:
			Ink.panel(self, surface, fill, radius, outline_width, 5.0 - surface.position.y, frame)
	else:
		var active := focus or (_hover and not disabled) or depth > .05
		draw_circle(center, 20.0, Ink.YELLOW if active else Ink.PAPER, true, -1, true)
	if focus:
		draw_rect(Rect2(Vector2(-3, -4), size + Vector2(6, 8)), Ink.BLACK, false, 2)
	var label_ink := Ink.BLACK
	label_ink.a = _opacity
	draw_set_transform(center)
	if badge == "lock":
		Raffle.lock(self, Vector2.ZERO, minf(surface.size.y*.65,48), _opacity)
		return
	if plain:
		draw_set_transform(center, 0, Vector2.ONE * (1.0 - depth * .09))
		var icon: Texture2D = Ink.ICONS[badge]
		draw_texture_rect(icon, Rect2(-15.5,-15.5,31,31), false, Color(1,1,1,_opacity))
		return
	var width := size.x - (43 if ticket_shape else 15)
	var shift := 0.0
	if not badge.is_empty():
		var side := minf(32, point_size + 6.0)
		var w := Ink.DISPLAY.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x
		var x := maxf(-width / 2, -(w + side + 6) / 2)
		Ink.icon(self, badge, Vector2(x + side * .5, 0), side)
		shift = (side + 6) / 2
		width -= shift * 2
	if stacked:
		var lines := title.split(" ",false,1)
		for i in lines.size():
			var step := minf(34.0, surface.size.y * .415)
			Ink.words(self, Rect2(-width/2, -step+step*i, width, step), lines[i], point_size, Ink.DISPLAY, label_ink)
	elif sub.is_empty():
		Ink.words(self, Rect2(-width/2 + shift, -24, width, 48), title, point_size, Ink.DISPLAY, label_ink)
	elif sub == "!@#$":
		var h := surface.size.y
		Ink.words(self,Rect2(-width/2,-.405*h,width,.595*h),title,point_size,Ink.DISPLAY,label_ink)
		Ink.words(self,Rect2(-width/2,.167*h,width,.24*h),sub,roundi(h*.19),Ink.BOLD,Color(label_ink,.78*_opacity))
	else:
		Ink.words(self, Rect2(-width/2, -29, width, 35), title, point_size, Ink.DISPLAY, label_ink)
		Ink.words(self, Rect2(-width/2, 4, width, 23), sub, 16, Ink.BOLD, label_ink)
