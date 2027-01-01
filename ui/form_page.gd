class_name FormPage
extends Page
## One editor at a time gets a clear area above the mobile keyboard.

var _focus_field: Control
var _veil := Control.new()
var _keyboard_space := 0.0
var _browser: JavaScriptObject
var _raised := false


func input_layer() -> void:
	_veil.visible = false
	_veil.z_index = 4
	_veil.draw.connect(_draw_input_backdrop)
	_veil.gui_input.connect(_gui_input)
	add_child(_veil)
	if OS.has_feature("web"):
		_browser = JavaScriptBridge.get_interface("cashNearby")
	var finish := button("Finish","DONE",Ink.YELLOW,18,_dismiss_keyboard)
	finish.hide()
	finish.focus_mode = FOCUS_NONE
	finish.z_index = 6


func _style(field: Control) -> void:
	field.add_theme_font_override("font",Ink.BOLD)
	field.add_theme_font_size_override("font_size",18 if field is TextEdit else 23)
	for key in ["font_color","font_readonly_color","font_uneditable_color","caret_color"]:
		field.add_theme_color_override(key,Ink.BLACK)
	field.add_theme_color_override("font_placeholder_color",Color("645f56"))
	field.add_theme_color_override("selection_color",Ink.BLUE)
	field.add_theme_color_override("font_selected_color",Ink.BLACK)
	field.add_theme_color_override("clear_button_color",Ink.BLACK)
	field.add_theme_color_override("clear_button_color_pressed",Ink.RED)
	for state in ["normal","focus","read_only"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Ink.PAPER
		style.set_corner_radius_all(8)
		style.set_border_width_all(3)
		style.border_color = Ink.RED if state == "focus" else Ink.BLACK
		style.set_content_margin_all(7)
		field.add_theme_stylebox_override(state,style)
	field.focus_entered.connect(_begin_input.bind(field))
	field.focus_exited.connect(_end_input.bind(field))


func _begin_input(field: Control) -> void:
	if field is TextEdit and not field.editable:
		return
	_focus_field = field


func _process(delta: float) -> void:
	super._process(delta)
	if not _focus_field:
		return
	var ratio := 0.0
	if _browser:
		ratio = _browser.keyboardInset()
	elif OS.has_feature("android") or OS.has_feature("ios"):
		ratio = float(DisplayServer.virtual_keyboard_get_height()) / maxf(1,DisplayServer.window_get_size().y)
	var available := size.y * (1.0-ratio)
	if (_raised != (ratio > .17)) or (_raised and absf(available-_keyboard_space) > 3.0):
		_raised = ratio > .17
		_keyboard_space = available
		if _raised:
			# Input follows tree order, independently of canvas z_index.
			_veil.move_to_front()
			var editor := _focus_field.get_parent() as Control if _focus_field is TextEdit else _focus_field
			editor.move_to_front()
			buttons.Finish.move_to_front()
		layout()


func _dismiss_keyboard() -> void:
	if _focus_field:
		_focus_field.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _end_input(field: Control) -> void:
	if _focus_field == field:
		_focus_field = null
		_raised = false
		layout()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _focus_field:
		_dismiss_keyboard()


func keyboard_layout() -> void:
	_veil.visible = _raised
	buttons.Finish.visible = _raised
	if _raised:
		place(_veil,Rect2(Vector2.ZERO,size))
		place(buttons.Finish,Rect2(size.x-108,16,87,44))
		_veil.queue_redraw()


func _draw_input_backdrop() -> void:
	if not _raised:
		return
	_veil.draw_rect(Rect2(10,10,size.x-20,size.y-20),Ink.sheet())
	var heading_text := _editor_title()
	Ink.on_paper(_veil,Rect2(24,17,size.x-147,42),heading_text,21,Ink.DISPLAY,HORIZONTAL_ALIGNMENT_LEFT)


func _editor_title() -> String:
	return "YOUR NAME"
