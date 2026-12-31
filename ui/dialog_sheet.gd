class_name DialogSheet
extends Control
## A full-viewport input shield with its own fit calculation. The game behind
## it can be resized without sliding controls away from a dragging finger.

signal done
signal reset_requested
signal cue(key: String)

var ledger: Ledger
var content := Control.new()
var wide := false
var busy := false
var _frame := 0
var _seconds := 0.0
var _safe: Rect2
var _tall_size := Vector2(324, 516)
var _wide_size := Vector2(568, 326)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(content)
	content.mouse_filter = MOUSE_FILTER_STOP
	build()
	fit(_safe if _safe.has_area() else Rect2(Vector2.ZERO, size))


func build() -> void:
	pass


func arrange() -> void:
	pass


func _process(delta: float) -> void:
	if ledger.ink_moves():
		_seconds += delta
		if _seconds < Ink.INTERVAL:
			return
		_frame = (_frame + floori(_seconds / Ink.INTERVAL)) % 3
		_seconds = fmod(_seconds, Ink.INTERVAL)
	else:
		_seconds = 0.0
		if _frame == 0:
			return
		_frame = 0
	# Only redraw the printed artwork. Slider geometry and hit areas stay fixed.
	for item in content.get_children():
		if item is Press or item is ScratchPad:
			item.frame = _frame
			item.queue_redraw()
	content.queue_redraw()


func fit(safe: Rect2) -> void:
	_safe = safe
	if not safe.has_area() or not content.is_inside_tree():
		return
	wide = safe.size.x >= safe.size.y * 1.12
	var dimensions := _wide_size if wide else _tall_size
	var room := safe.size / (dimensions + Vector2(28, 30))
	var scale_to_fit := minf(room.x, room.y)
	# Don't blow up the paper slip just because a tablet has extra width.
	var fit_limit := minf(safe.size.x / 360, safe.size.y / 640)
	if wide:
		fit_limit = minf(safe.size.x / 704, safe.size.y / 410)
	scale_to_fit = minf(scale_to_fit, fit_limit * (1.08 if wide else 1.0))
	if not wide and safe.size.x / safe.size.y > .62:
		scale_to_fit = minf(safe.size.x / (dimensions.x+36), safe.size.y / (dimensions.y + 45))
	content.size = dimensions
	content.scale = Vector2.ONE * scale_to_fit
	content.position = safe.get_center() - dimensions * scale_to_fit * .5
	arrange()
	content.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0,0,0,.56))
	draw_set_transform(content.position, 0.0, content.scale)
	Ink.panel(self, Rect2(Vector2.ZERO, content.size), Ink.sheet(), 13, 3.6, 5)
	draw_set_transform(Vector2.ZERO)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		back()
		accept_event()


func back() -> void:
	if not busy:
		done.emit()


func make_button(text: String, color: Color, px: int, action: Callable) -> Press:
	var button := Press.new()
	button.label(text)
	button.paint = color
	button.point_size = px
	button.pressed.connect(func():
		if not busy:
			action.call()
	)
	content.add_child(button)
	return button


func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func replace_page(update: Callable) -> void:
	if busy:
		return
	busy = true
	content.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	var fade := Ink.transition(self)
	fade.tween_property(content, "modulate:a", 0, .09)
	await fade.finished
	update.call()
	arrange()
	content.queue_redraw()
	content.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	var reveal := Ink.transition(self, Tween.EASE_OUT)
	reveal.tween_property(content, "modulate:a", 1, .15)
	await reveal.finished
	busy = false
