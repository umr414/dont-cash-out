class_name Page
extends Control
## Pages send navigation requests. They own no persistence or global UI state.

signal travel(where: String)
signal cue(key: String)

const LEFT := 23.0
const WIDTH := 314.0
const LOGO := preload("res://art/cels/logo.png")

var ledger: Ledger
var locked := false
var frame := 0
var buttons: Dictionary[String, Press] = {}
var _clock := 0.0
var _heading: Texture2D
var _modal: Control


func _ready() -> void:
	build()
	resized.connect(_resize)
	_resize()


func _resize() -> void:
	layout()
	queue_redraw()


func gap() -> float:
	return size.y - 640.0


func build() -> void:
	pass


func layout() -> void:
	pass


func step() -> void:
	pass


func _process(delta: float) -> void:
	if not ledger.motion:
		return
	_clock += delta
	if _clock >= Ink.INTERVAL:
		frame = (frame + floori(_clock / Ink.INTERVAL)) % 3
		_clock = fmod(_clock, Ink.INTERVAL)
		for b: Press in buttons.values():
			if b.visible and not b.plain:
				b.frame = frame
				b.queue_redraw()
		step()
		queue_redraw()


func go(where: String) -> void:
	if not locked:
		cue.emit("tap")
		travel.emit(where)


func back() -> void:
	if _modal:
		_close_help()
	else:
		go("home")


func button(key: String, text: String, color: Color, px: int, action: Callable,
		badge := "", sub := "", plain := false) -> Press:
	var b := Press.new()
	b.name = key
	b.plain = plain
	b.paint = color
	b.point_size = px
	b.label(text, sub, badge)
	b.pressed.connect(func():
		if not locked and not _modal and action.is_valid():
			action.call()
	)
	buttons[key] = b
	add_child(b)
	return b


func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size


func header(title: Texture2D, with_help := false) -> void:
	_heading = title
	button("Back", "Back", Ink.PAPER, 0, back, "back", "", true)
	if with_help:
		button("Help", "How to play", Ink.PAPER, 0, _help, "help", "", true)
	else:
		audio_button()


func audio_button() -> void:
	button("Audio", "Mute" if ledger.sound else "Enable sound", Ink.PAPER, 0, audio,
		"sound" if ledger.sound else "silent", "", true)


func audio() -> void:
	ledger.toggle_sound()
	cue.emit("tap")
	buttons.Audio.label("Mute" if ledger.sound else "Enable sound", "",
		"sound" if ledger.sound else "silent", true)


func heading() -> void:
	var y := 10.0 + gap() * .045
	var logo := _heading == LOGO
	var w := 222.0 if logo else 219.0
	var h := w * (152.0/320.0 if logo else 98.0/260.0)
	Ink.cel(self, _heading, Rect2(180 - w/2, y, w, h), frame)


func header_layout() -> void:
	var y := (39.0 if _heading == LOGO else 28.0) + gap() * .045
	place(buttons.Back, Rect2(12, y, 52, 52))
	place(buttons.Help if buttons.has("Help") else buttons.Audio, Rect2(296, y, 52, 52))


func _help() -> void:
	if locked or _modal:
		return
	cue.emit("tap")
	_modal = preload("res://ui/guide.gd").new()
	_modal.ledger = ledger
	_modal.done.connect(_close_help)
	add_child(_modal)
	_modal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for b: Press in buttons.values():
		b.focus_mode = Control.FOCUS_NONE
	_modal.modulate.a = 0
	Ink.transition(_modal).tween_property(_modal, "modulate:a", 1, .2)


func _close_help() -> void:
	if not _modal or locked:
		return
	locked = true
	cue.emit("tap")
	var t := Ink.transition(_modal)
	t.tween_property(_modal, "modulate:a", 0, .16)
	await t.finished
	_modal.queue_free()
	_modal = null
	for b: Press in buttons.values():
		b.focus_mode = Control.FOCUS_ALL
	locked = false
	step()
	queue_redraw()
