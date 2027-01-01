extends Control
## The game and its dialogs share a safe area but have independent scale factors.

const HOME := preload("res://ui/home.gd")
const SHOP := preload("res://ui/shop.gd")
const SETTINGS := preload("res://ui/settings.gd")
const INVENTORY := preload("res://ui/inventory.gd")
const PLAY := preload("res://ui/play.gd")
const LOBBY := preload("res://ui/lobby.gd")
const RESULTS := preload("res://ui/results.gd")
const TABLE_SHEET := preload("res://ui/table_sheet.gd")
const MATCH_SETTINGS := preload("res://ui/match_options.gd")
const DOTS := preload("res://art/icons/dots.png")

var store := WalletStore.new()
var party := TableSession.new()
var pass_table := PassTable.new()
var ledger: Ledger
var page: Page
var audio := Foley.new()
var music := TableMusic.new()
var dialog: DialogSheet
var _safe: Rect2
var _scale := 100
var _return_focus: Control
var _last_ink := true
var _last_motion := true
var _last_sound := true
var _dialog_fade: Tween
var _warning: Label
var paper := Control.new()
var changing := false
var _reveal: Tween
var current := ""


func _ready() -> void:
	get_tree().quit_on_go_back = false
	ledger = store.open()
	store.unavailable.connect(_warn)
	add_child(audio)
	add_child(music)
	add_child(party)
	add_child(pass_table)
	party.changed.connect(_route_table)
	party.stopped.connect(_table_closed)
	set_process(false)
	ledger.preferences_changed.connect(_preferences)
	_preferences()
	paper.name = "Paper"
	paper.clip_contents = true
	add_child(paper)
	resized.connect(_arrange)
	_arrange()
	var invited := false
	if OS.has_feature("web"):
		var guest := JavaScriptBridge.get_interface("cashNearby")
		invited = guest and (not str(guest.invitation()).is_empty() or not str(guest.guestAddress()).is_empty())
	_change("nearby" if invited else ("play" if ledger.card else "home"))


func _route_table() -> void:
	if party.at_stakes():
		set_process(true)


func _table_closed(reason: String) -> void:
	if current == "nearby" and page.screen != LOBBY.Screen.TABLE and not changing and not page.locked:
		page._refused(reason)
		return
	party.last_message = reason
	set_process(true)


func _process(_delta: float) -> void:
	if changing:
		return
	var destination := current
	match party.phase:
		TableSession.Phase.OFF: destination = "nearby" if party.last_message != "" else "home"
		TableSession.Phase.PLAYING: destination = "match_shop" if current == "match_shop" else "match"
		TableSession.Phase.FINAL: destination = "results"
	# A host can leave while everyone else is still writing a dare. Rebuild
	# the lobby even if the destination has the same page name.
	if destination != current or (destination == "nearby" and party.last_message != ""):
		if dialog:
			_close_dialog()
			return
		if current == "match" and page._rolling:
			page.tray.release_hold()
		_change(destination)
	set_process(false)


func _draw() -> void:
	if not is_instance_valid(paper):
		return
	var wide := paper.position.x - _safe.position.x > 5 or paper.position.y - _safe.position.y > 5
	if current == "results":
		draw_rect(Rect2(Vector2.ZERO, size), Ink.BLACK)
		return
	if current == "pass_handoff":
		draw_rect(Rect2(Vector2.ZERO,size),Ink.RED)
		draw_set_transform(paper.position,0.0,paper.scale)
		Ink.panel(self,Rect2(Vector2(8,8),paper.size-Vector2(16,16)),Ink.RED,7,3.5)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Ink.BLUE if wide else Ink.sheet())
	draw_set_transform(paper.position, 0.0, paper.scale)
	var h := paper.size.y
	if wide:
		draw_rect(Rect2(3,4,paper.size.x,h), Ink.BLACK)
	draw_rect(Rect2(0,0,paper.size.x,h), Ink.sheet())
	Ink.panel(self, Rect2(6,6,paper.size.x-12,h-12), Ink.sheet(), 5, 3.5)
	draw_texture_rect(DOTS, Rect2(10,10,65,52), false)
	draw_set_transform(paper.position + Vector2(paper.size.x-10,10) * paper.scale, 0, paper.scale * Vector2(-1,1))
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
	if not safe.has_area():
		return
	_safe = safe
	var fitted := GameLayout.fit(safe.size, _scale)
	paper.scale = Vector2.ONE * fitted.z
	paper.size = Vector2(fitted.x, fitted.y)
	paper.position = safe.get_center() - paper.size * fitted.z * .5
	if is_instance_valid(page):
		page.size = paper.size
		_place_warning()
	if is_instance_valid(dialog):
		dialog.fit(_safe)
	queue_redraw()


func _preferences() -> void:
	if Ink.dark != ledger.dark:
		Ink.dark = ledger.dark
		_reprint(self)
	if party.hand:
		party.hand.preferences(ledger)
	if pass_table.hand:
		pass_table.hand.preferences(ledger)
	$Halftone.visible = ledger.halftone
	audio.set_level(ledger.effects * .01 if ledger.sound else 0.0)
	music.set_level(ledger.music * .01 if ledger.sound else 0.0)
	if _last_sound != ledger.sound:
		_last_sound = ledger.sound
		if is_instance_valid(page):
			page.sync_mute()
	if _scale != ledger.gui_size:
		_scale = ledger.gui_size
		if paper.is_inside_tree():
			_arrange()
	if _last_ink != ledger.wobble or _last_motion != ledger.motion:
		_last_ink = ledger.wobble
		_last_motion = ledger.motion
		if is_instance_valid(page):
			page.refresh_ink()


func _reprint(node: Node) -> void:
	if node is Control:
		node.queue_redraw()
	for child in node.get_children():
		if child is Control:
			_reprint(child)


func _poster_ink(enabled: bool) -> void:
	Ink.print_style($Halftone.material, enabled)


func _change(where: String) -> void:
	if changing:
		return
	if where == "pass_next" and not pass_table.settled():
		return
	changing = true
	var cover: ColorRect
	var curtain := current == "results"
	if page:
		if _reveal and _reveal.is_valid():
			_reveal.kill()
		page.locked = true
		var fade := Ink.transition(page)
		if where in ["pass_handoff","pass_next"] or current == "pass_handoff":
			cover = ColorRect.new()
			cover.color = Color.WHITE if current == "pass_handoff" and where != "home" else Ink.BLACK
			cover.modulate.a = 0.0
			add_child(cover)
			cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			fade.tween_property(cover,"modulate:a",1.0,.28 if ledger.motion else .13)
		else:
			fade.tween_property(page,"modulate:a",0.0,.145)
		await fade.finished
		paper.remove_child(page)
		page.queue_free()
	if where == "pass_next":
		pass_table.advance()
		where = "pass_final" if pass_table.winner else "pass_handoff"
	elif where == "pass_setup":
		pass_table.prepare(party.nick,current == "pass_final")
	elif current.begins_with("pass_") and not where.begins_with("pass_"):
		pass_table.leave()
	if where == "play" and not ledger.card and not ledger.can_play():
		where = "shop"
	if where in ["match", "match_shop"] and not party.hand:
		where = "nearby"
	current = where
	queue_redraw()
	if current == "results" or curtain:
		music.cover(current == "results")
	if curtain:
		_poster_ink(false)
	match where:
		"shop", "match_shop", "pass_shop": page = SHOP.new()
		"inventory": page = INVENTORY.new()
		"play", "pass_play": page = PLAY.new()
		"nearby": page = LOBBY.new()
		"pass_setup": page = preload("res://ui/pass_setup.gd").new()
		"pass_handoff": page = preload("res://ui/handoff.gd").new()
		"pass_final": page = preload("res://ui/pass_final.gd").new()
		"match":
			party.hand.preferences(ledger)
			page = PLAY.new()
		"results":
			var results := RESULTS.new()
			results.poster_changed.connect(_poster_ink)
			page = results
		_: page = HOME.new()
	page.name = where.capitalize()
	page.party = pass_table if where.begins_with("pass_") else party
	page.ledger = ledger
	if where in ["match","match_shop","pass_play","pass_shop"]:
		page.party.hand.preferences(ledger)
		page.ledger = page.party.hand
	page.size = paper.size
	page.modulate.a = 0
	page.travel.connect(_change)
	page.panel_requested.connect(_open_dialog)
	page.cue.connect(_cue)
	paper.add_child(page)
	if cover:
		page.modulate.a = 1.0
		page.locked = true
		var uncover := Ink.transition(cover,Tween.EASE_OUT)
		uncover.tween_property(cover,"modulate:a",0.0,.42 if ledger.motion else .18)
		await uncover.finished
		cover.queue_free()
		page.locked = false
	if curtain:
		var black := ColorRect.new()
		add_child(black)
		black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		black.color = Ink.BLACK
		var open := Ink.transition(black)
		open.tween_property(black,"modulate:a",0,.56)
		open.tween_callback(black.queue_free)
	_place_warning()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(window.cashReady){window.cashReady(); window.cashReady=null}", true)
	# The incoming page owns its own action locks. A tap on a visible patch
	# may already have started a scratch by the time the fade finishes.
	changing = false
	_reveal = Ink.transition(page)
	_reveal.tween_property(page,"modulate:a",1.0,.50 if curtain else .205)
	if current == "home" and not ledger.seen_help and not curtain:
		_open_dialog("practice")


func _cue(key: String) -> void:
	if ledger.sound:
		audio.play(key)


func _warn() -> void:
	_warning = Label.new()
	_warning.text = "Storage unavailable.\nProgress may be lost."
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning.add_theme_font_override("font", Ink.BOLD)
	_warning.add_theme_font_size_override("font_size", 13)
	_warning.add_theme_color_override("font_color", Ink.PAPER)
	_warning.add_theme_constant_override("line_spacing", 0)
	var background := StyleBoxFlat.new()
	background.bg_color = Ink.BLACK
	background.set_corner_radius_all(4)
	background.set_content_margin_all(4)
	_warning.add_theme_stylebox_override("normal", background)
	_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warning.z_index = 1
	_warning.modulate.a = 0
	paper.add_child(_warning)
	_place_warning()
	var t := Ink.transition(_warning)
	t.tween_method(_fade_warning, 0.0, 1.0, .18)
	t.tween_interval(3)
	t.tween_method(_fade_warning, 1.0, 0.0, .2)
	t.tween_callback(_warning.queue_free)


func _fade_warning(alpha: float) -> void:
	_warning.modulate.a = alpha
	page.header_alpha = 1.0 - alpha
	page.queue_redraw()


func _place_warning() -> void:
	if is_instance_valid(_warning):
		_warning.position = page.header_center() - _warning.get_combined_minimum_size() * .5
		_fade_warning(_warning.modulate.a)


func _open_dialog(kind: String) -> void:
	if changing or dialog or page.locked:
		return
	var focused := get_viewport().gui_get_focus_owner()
	_return_focus = focused if focused is Press and focused.keyboard_focus() else null
	page.locked = true
	page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	if kind == "settings":
		dialog = SETTINGS.new()
		dialog.solo = current not in ["match","match_shop","results","nearby"] and not page.party is PassTable
	elif kind == "options":
		dialog = MATCH_SETTINGS.new()
		dialog.party = page.party
	elif kind == "offline" or (kind == "help" and page.party is PassTable):
		dialog = preload("res://ui/offline_guide.gd").new()
		if page.party is PassTable:
			dialog.local_table = pass_table
	elif kind in ["invite", "standings", "leave"]:
		dialog = TABLE_SHEET.new()
		dialog.kind = kind
		dialog.party = page.party
	else:
		dialog = preload("res://ui/guide.gd").new()
		dialog.auto_practice = kind == "practice"
		dialog.nearby = current in ["match", "match_shop", "nearby", "results"]
	dialog.ledger = ledger
	dialog.cue.connect(_cue)
	dialog.done.connect(_close_dialog)
	dialog.reset_requested.connect(_close_dialog.bind(true))
	dialog.modulate.a = 0
	dialog.fit(_safe)
	add_child(dialog)
	music.cover(true)
	if ledger.seen_help:
		_cue("tap")
	_dialog_fade = Ink.transition(dialog, Tween.EASE_OUT)
	_dialog_fade.tween_property(dialog,"modulate:a",1.0,.20)


func _close_dialog(reset := false) -> void:
	if not dialog or dialog.busy:
		return
	dialog.busy = true
	if _dialog_fade and _dialog_fade.is_valid():
		_dialog_fade.kill()
	dialog.content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	dialog.content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_cue("stamp" if reset else "tap")
	if not reset:
		ledger.finish_intro()
		music.cover(false)
	var fade := Ink.transition(dialog)
	fade.tween_property(dialog, "modulate:a", 0, .16)
	await fade.finished
	var leave: bool = dialog is TABLE_SHEET and dialog.leaving
	var imported: Ledger = dialog.imported if dialog is SETTINGS else null
	dialog.queue_free()
	dialog = null
	if imported:
		ledger.replace_with(imported)
		_change("play" if ledger.card else "home")
		return
	if leave:
		if page.party == party:
			party.leave()
		_change("home")
		return
	if reset:
		ledger.reset_progress()
		_change("home")
		return
	page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	page.locked = false
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()


func _back() -> void:
	if changing or not page:
		return
	if dialog:
		dialog.back()
	elif not page.locked and current != "home":
		page.back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (current != "home" or dialog):
		_back()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not changing and page:
		if current == "home" and not dialog:
			get_tree().quit()
		else:
			_back()
