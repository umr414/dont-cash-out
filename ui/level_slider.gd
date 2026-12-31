class_name LevelSlider
extends HSlider
## Keep Godot's native drag capture, focus navigation and range semantics.
## The overlay owns the label so changing the value never moves this rail.

const KNOB := preload("res://art/icons/knob.png")
var _keyboard := false


func _init() -> void:
	step = 1
	scrollable = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var print := ImageTexture.create_from_image(KNOB.get_image())
	print.set_size_override(Vector2i(30, 30))
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(state, print)
	add_theme_stylebox_override("slider", _rail(Ink.PAPER))
	add_theme_stylebox_override("grabber_area", _rail(Ink.BLUE))
	add_theme_stylebox_override("grabber_area_highlight", _rail(Ink.YELLOW))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	drag_started.connect(func(): _keyboard = false; queue_redraw())


func _rail(color: Color) -> StyleBoxFlat:
	var bar := StyleBoxFlat.new()
	bar.bg_color = color
	bar.border_color = Ink.BLACK
	bar.set_border_width_all(3)
	bar.set_corner_radius_all(6)
	bar.content_margin_bottom = 6
	bar.content_margin_top = 6
	return bar


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER:
		_keyboard = not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_keyboard = true
		queue_redraw()


func _draw() -> void:
	if has_focus() and _keyboard:
		draw_rect(Rect2(Vector2(0,2),size-Vector2(0,4)), Ink.BLACK, false, 2)
