class_name Tray
extends BaseButton
## The printed shadow is flat. The die itself lives in an isolated 3D viewport.

signal landed
signal impact

const SHADOW := preload("res://art/icons/shadow.png")
var stage := DieView.new(Ink.YELLOW, -1)
var _keyboard := false
var _still_face := 0
var _wait := 0.0


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(stage)
	stage.landed.connect(_settled)
	stage.body.impact.connect(impact.emit)
	accessibility_name = "Roll the die"
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	set_process(false)


func rest(face: int, motion: bool) -> void:
	stage.wobble = motion and is_visible_in_tree()
	stage.show_face(face)
	queue_redraw()


func toss(face: int, motion: bool) -> void:
	if motion:
		stage.roll(face)
	else:
		# Reduced motion keeps the previous face until the gesture finishes.
		_still_face = face
		_wait = ThrowBody.TAP_DRIVE
	stage.body.held = true
	set_process(true)


func boost() -> void:
	if _still_face:
		_wait = ThrowBody.TAP_DRIVE
		stage.body.held = true
	elif stage.body.boost():
		stage.body.held = true


func release_hold() -> void:
	stage.body.held = false


func _process(delta: float) -> void:
	if _still_face:
		_wait -= delta
		if stage.body.held or _wait > 0.0:
			return
		rest(_still_face, false)
		_still_face = 0
		impact.emit()
		_settled()
		return
	queue_redraw()


func _settled() -> void:
	set_process(false)
	queue_redraw()
	landed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_keyboard = false
	elif event is InputEventKey:
		_keyboard = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER:
		_keyboard = not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


static func fit(box: Vector2, elevation: float) -> Rect2:
	# Pull back slightly as the body rises to keep the rotating corners in frame.
	var flight := smoothstep(.5, .95, elevation)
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
	# The plate is monochrome. Tint it in the same canvas pass as the UI.
	draw_texture_rect(stage.get_texture(), area, false, stage.paint)
	if _keyboard and has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), Ink.BLACK, false, 2.0)
