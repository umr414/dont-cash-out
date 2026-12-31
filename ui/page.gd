class_name Page
extends Control
## Pages own their controls. The app owns navigation, overlays and persistence.

signal travel(where: String)
signal cue(key: String)
signal panel_requested(kind: String)

const LOGO := preload("res://art/cels/logo.png")

var ledger: Ledger
var party: TableSession
var locked := false
var guided := false
var frame := 0
var buttons: Dictionary[String, Press] = {}
var grid: GameLayout
var header_alpha := 1.0
var _clock := 0.0
var _heading: Texture2D
var _title_rect: Rect2


func _ready() -> void:
	grid = GameLayout.new(size)
	build()
	resized.connect(_resize)
	_resize()


func _resize() -> void:
	grid = GameLayout.new(size)
	layout()
	queue_redraw()


func build() -> void:
	pass


func layout() -> void:
	pass


func step() -> void:
	pass


func refresh_ink() -> void:
	if not ledger.ink_moves():
		frame = 0
		_clock = 0
	for b: Press in buttons.values():
		b.frame = frame
		b.queue_redraw()
	step()
	queue_redraw()


func _process(delta: float) -> void:
	if not ledger.ink_moves():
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
		if not locked and action.is_valid():
			action.call()
	)
	buttons[key] = b
	add_child(b)
	return b


func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size


func header(title: Texture2D = null) -> void:
	_heading = title
	if title:
		button("Back", "Back", Ink.PAPER, 0, back, "back", "", true)
	else:
		button("Audio", "Mute" if ledger.sound else "Enable sound", Ink.PAPER, 0, audio,
			"sound" if ledger.sound else "silent", "", true)
	button("Settings", "Settings", Ink.PAPER, 0, panel_requested.emit.bind("settings"), "settings", "", true)
	button("Help", "How to play", Ink.PAPER, 0, panel_requested.emit.bind("help"), "help", "", true)


func audio() -> void:
	ledger.toggle_sound()
	cue.emit("tap")


func sync_mute() -> void:
	if not buttons.has("Audio"):
		return
	buttons.Audio.label("Mute" if ledger.sound else "Enable sound", "",
		"sound" if ledger.sound else "silent", true)


func heading() -> void:
	if not guided:
		Ink.cel(self, _heading, _title_rect, frame, header_alpha)


func header_center() -> Vector2:
	var centered := grid.wide or (_heading != null and buttons.has("Shop"))
	return Vector2(size.x * .5 - (0 if centered else 25), buttons.Settings.get_rect().get_center().y)


func header_layout() -> void:
	var center := grid.y(41, .04)
	if _heading:
		center = grid.y(54, .05)
	if grid.wide:
		center = grid.y(48, .065)
	var inset := clampf(grid.pad - 11, 10, 24)
	var button_side := 50.0
	place(buttons.Back if _heading else buttons.Audio, Rect2(inset, center - 25, button_side, 50))
	place(buttons.Settings, Rect2(size.x - inset - 100, center - 25, button_side, 50))
	place(buttons.Help, Rect2(size.x - inset - 50, center - 25, button_side, 50))
	if guided:
		for key in ["Back", "Settings", "Help"]:
			buttons[key].hide()
		return
	if not _heading:
		return
	var ratio := 320.0 / 152 if _heading == LOGO else 260.0 / 98
	var limit := grid.y(68, .095) if grid.wide else grid.y(89 if _heading == LOGO else 78, .04)
	var middle := header_center().x
	var room := size.x - 2 * inset - 158
	if buttons.has("Shop"):
		place(buttons.Shop, Rect2(inset + button_side, center - 25, button_side, 50))
		room -= button_side
	var available := minf(240, room)
	_title_rect = GameLayout.contain(Rect2(middle - available/2, center - limit/2, available, limit), ratio)
