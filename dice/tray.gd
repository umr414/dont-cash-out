class_name Tray
extends BaseButton
## The printed shadow is flat. The die itself lives in an isolated 3D viewport.

signal landed
signal impact

const SHADOW := preload("res://art/icons/shadow.png")
var stage := DieView.new(Ink.YELLOW, -1)
var _impact := false
var _tracking := false
var _start := Vector2.ZERO
var _keyboard := false


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(stage)
	stage.landed.connect(_settled)
	accessibility_name = "Roll the die"
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	set_process(false)


func rest(face: int, motion: bool) -> void:
	stage.wobble = motion and is_visible_in_tree()
	stage.show_face(face)
	queue_redraw()


func toss(face: int, motion: bool) -> void:
	if not motion:
		rest(face, false)
		impact.emit()
		get_tree().create_timer(.13).timeout.connect(_settled)
		return
	_impact = false
	stage.roll(face)
	set_process(true)


func _process(_delta: float) -> void:
	if stage.body.elapsed >= .49 and not _impact:
		_impact = true
		impact.emit()
	queue_redraw()


func _settled() -> void:
	set_process(false)
	queue_redraw()
	landed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_keyboard = false
		if event.pressed:
			_start = event.position
			_tracking = true
		elif _tracking:
			_tracking = false
			var outside := not Rect2(Vector2.ZERO,size).has_point(event.position)
			if outside and _start.y - event.position.y >= 24:
				pressed.emit()
				accept_event()
	elif event is InputEventKey:
		_keyboard = true


static func fit(box: Vector2, elevation: float) -> Rect2:
	# Pull back slightly as the body rises to keep the rotating corners in frame.
	var flight := smoothstep(.52, 1.05, elevation)
	var unit := minf(154.0, (box.y - 10.0) / lerpf(1.64, 2.32, flight))
	var center := box * .5 - Vector2(0, unit * lerpf(.063,-.02,flight))
	var side := Vector2.ONE * unit * DieView.VIEW_SIZE
	return Rect2(center - side * .5, side)


func _draw() -> void:
	if not stage or not stage.is_node_ready():
		return
	var area := fit(size, stage.body.position.y if stage.body.rolling else .5)
	var pos := stage.body.position
	var unit := minf(154, (size.y - 10.0)/1.64)
	var center := size * .5 + Vector2(unit * (pos.x+.21), unit * (.55 + pos.z * .9))
	var shadow := Vector2(1.28,.34) * unit * (1 - .25 * (pos.y - .5))
	draw_texture_rect(SHADOW,Rect2(center - shadow * .5, shadow), false)
	draw_texture_rect(stage.get_texture(),area,false)
	if _keyboard and has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), Ink.BLACK, false, 2.0)
