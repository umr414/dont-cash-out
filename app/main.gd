extends Control
## One portrait page inside a safe area. The paper bleeds underneath system insets.

const HOME := preload("res://ui/home.gd")
const SHOP := preload("res://ui/shop.gd")
const INVENTORY := preload("res://ui/inventory.gd")
const PLAY := preload("res://ui/play.gd")
const DOTS := preload("res://art/icons/dots.png")

var store := WalletStore.new()
var ledger: Ledger
var page: Page
var audio := Foley.new()
var paper := Control.new()
var changing := false
var _reveal: Tween
var current := ""


func _ready() -> void:
	get_tree().quit_on_go_back = false
	ledger = store.open()
	store.unavailable.connect(_warn)
	add_child(audio)
	paper.name = "Paper"
	paper.clip_contents = true
	add_child(paper)
	resized.connect(_arrange)
	_arrange()
	_change("play" if ledger.card else "home")


func _draw() -> void:
	if not is_instance_valid(paper):
		return
	var wide := size.x / maxf(size.y, 1) > .65
	draw_rect(Rect2(Vector2.ZERO, size), Ink.BLUE if wide else Ink.PAPER)
	draw_set_transform(paper.position, 0.0, paper.scale)
	var h := paper.size.y
	if wide:
		draw_rect(Rect2(3,4,360,h), Ink.BLACK)
	draw_rect(Rect2(0,0,360,h), Ink.PAPER)
	Ink.panel(self, Rect2(6,6,348,h-12), Ink.PAPER, 5, 3.5)
	draw_texture_rect(DOTS, Rect2(10,10,65,52), false)
	draw_set_transform(paper.position + Vector2(350,10) * paper.scale, 0, paper.scale * Vector2(-1,1))
	draw_texture_rect(DOTS, Rect2(0,0,65,52), false)


func _arrange() -> void:
	var safe := Rect2(Vector2.ZERO,size)
	if OS.has_feature("android") or OS.has_feature("ios"):
		var bounds := Rect2(DisplayServer.get_display_safe_area())
		var window := Vector2(DisplayServer.window_get_size())
		if bounds.has_area() and window.x > 0 and window.y > 0:
			safe = Rect2(bounds.position * size / window, bounds.size * size / window)
	if OS.has_feature("web"):
		var insets = JavaScriptBridge.eval("window.cashInsets ? window.cashInsets() : ''", true)
		if insets is String:
			var margins := String(insets).split_floats(",")
			if margins.size() == 4:
				safe = safe.grow_individual(-size.x * margins[3], -size.y * margins[0],
						-size.x * margins[1], -size.y * margins[2])
	var unit := minf(safe.size.x / 360, safe.size.y / 640)
	if unit <= 0:
		return
	paper.scale = Vector2.ONE * unit
	paper.size = Vector2(360, clampf(safe.size.y / unit,640,860))
	paper.position = safe.get_center() - paper.size * unit * .5
	if is_instance_valid(page):
		page.size = paper.size
	queue_redraw()


func _change(where: String) -> void:
	if changing:
		return
	changing = true
	if page:
		if _reveal and _reveal.is_valid():
			_reveal.kill()
		page.locked = true
		var fade := Ink.transition(page)
		fade.tween_property(page,"modulate:a",0.0,.145)
		await fade.finished
		paper.remove_child(page)
		page.queue_free()
	if where == "play" and not ledger.card and not ledger.can_play():
		where = "shop"
	current = where
	match where:
		"shop": page = SHOP.new()
		"inventory": page = INVENTORY.new()
		"play": page = PLAY.new()
		_: page = HOME.new()
	page.name = where.capitalize()
	page.ledger = ledger
	page.size = paper.size
	page.modulate.a = 0
	page.travel.connect(_change)
	page.cue.connect(_cue)
	paper.add_child(page)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(window.cashReady){window.cashReady(); window.cashReady=null}", true)
	# The incoming page owns its own action locks. A tap on a visible patch
	# may already have started a scratch by the time the fade finishes.
	changing = false
	_reveal = Ink.transition(page)
	_reveal.tween_property(page,"modulate:a",1.0,.205)


func _cue(key: String) -> void:
	if ledger.sound:
		audio.play(key)


func _warn() -> void:
	var message := Label.new()
	message.text = "Storage unavailable. This session may not save."
	message.add_theme_font_override("font", Ink.BOLD)
	message.add_theme_font_size_override("font_size", 14)
	var background := StyleBoxFlat.new()
	background.bg_color = Ink.BLACK
	background.set_content_margin_all(6)
	message.add_theme_stylebox_override("normal", background)
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(message)
	message.position = Vector2(180 - message.get_combined_minimum_size().x/2, 12)
	var t := Ink.transition(message)
	t.tween_interval(3)
	t.tween_property(message, "modulate:a", 0.0, .2)
	t.tween_callback(message.queue_free)


func _unhandled_key_input(event: InputEvent) -> void:
	if changing or not page or page.locked:
		return
	if event.is_action_pressed("ui_cancel") and (current != "home" or page._modal):
		page.back()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not changing and page:
		if current == "home" and not page._modal:
			get_tree().quit()
		elif not page.locked:
			page.back()
