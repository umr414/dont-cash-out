class_name ScratchPad
extends Control
## The coating is a small one-channel mask. Interpolated cuts stay continuous
## even with widely separated touch events. A tap makes a short automatic rub.

signal activated
signal rubbed
signal opened

const FOIL := preload("res://art/icons/foil.png")
const SILVER := preload("res://ui/foil.gdshader")
const CARD := preload("res://art/cels/scratch.png")
const ZONE := Rect2(41,66,226,112)
const BRUSH := 27

var frame := 0
var target := 0
var enabled := true
var motion := true
var _coating := TextureRect.new()
var _image := Image.create(226,112,false,Image.FORMAT_L8)
var _mask: ImageTexture
var _down := false
var _opening := false
var _last := Vector2.ZERO
var _length := 0.0
var _brush_sound_at := 0


func fit(area: Rect2) -> void:
	# Keep the art, mask and pointer in one shared local coordinate system.
	size = Vector2(310, 252)
	scale = Vector2.ONE * minf(area.size.x / size.x, area.size.y / size.y)
	position = area.get_center() - size * scale * .5


func _ready() -> void:
	accessibility_name = "Scratch to reveal your target"
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_image.fill(Color.WHITE)
	_mask = ImageTexture.create_from_image(_image)
	_coating.position = ZONE.position
	_coating.texture = FOIL
	_coating.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_coating.size = ZONE.size
	_coating.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var print_material := ShaderMaterial.new()
	print_material.shader = SILVER
	print_material.set_shader_parameter("holes", _mask)
	_coating.material = print_material
	add_child(_coating)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	Ink.cel(self, CARD, Rect2(0,0,310,252), frame)
	if target > 0:
		Ink.words(self, ZONE, str(target), 115)
	if has_focus() and target == 0:
		draw_rect(ZONE.grow(6), Ink.RED, false, 3)


func _has_point(point: Vector2) -> bool:
	return ZONE.grow(7).has_point(point)


func _gui_input(event: InputEvent) -> void:
	if not enabled or _opening:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _down:
			_begin(event.position - ZONE.position)
		elif _down:
			_finish()
		accept_event()
	elif event is InputEventMouseMotion and _down:
		_stroke(event.position - ZONE.position)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		_begin(ZONE.size/2)
		_finish()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _down:
		_finish()


func _begin(point: Vector2) -> void:
	activated.emit()
	if target < 1:
		return
	_down = true
	_last = point.clamp(Vector2.ZERO,ZONE.size)
	_stroke(_last)
	queue_redraw()


func _stroke(point: Vector2) -> void:
	point = point.clamp(-Vector2.ONE*BRUSH,ZONE.size + Vector2.ONE*BRUSH)
	var steps := maxi(1, ceili(point.distance_to(_last) / 5))
	for i in steps:
		var pos := Vector2i(_last.lerp(point, (i+1.0)/steps))
		# A broken, silver edge like the scrape from a coin.
		for j in range(-BRUSH,BRUSH+1):
			var span := floori(sqrt(BRUSH*BRUSH-j*j))
			var x := pos.x - span + (pos.y+j+53) % 4
			_image.fill_rect(Rect2i(x,pos.y+j,span*2+1,1),Color.BLACK)
	_length += point.distance_to(_last)
	_last = point
	_mask.update(_image)
	if Time.get_ticks_msec() >= _brush_sound_at:
		rubbed.emit()
		_brush_sound_at = Time.get_ticks_msec() + 94


func _finish() -> void:
	if not _down or _opening:
		return
	_opening = true
	_down = false
	var reveal := Ink.transition(self)
	if _length < 110 and motion:
		reveal.tween_method(_auto,0.0,1.0,.225)
	reveal.tween_property(_coating, "modulate:a", 0.0, .16)
	reveal.tween_interval(.43)
	reveal.tween_callback(func(): opened.emit())


func _auto(t: float) -> void:
	_stroke(Vector2(5 + t * 216,56 + 20*sin(t * PI * 3)))
