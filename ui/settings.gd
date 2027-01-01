extends DialogSheet
## Levels preview immediately. One save at the end of each drag.
const BANNER := preload("res://art/cels/settings.png")
const TICKETS := preload("res://art/cels/ticketstack.png")
const KEYS := [&"effects", &"music", &"gui_size"]
const LABELS := ["Sound effects", "Music", "Interface size"]
const SWITCHES := [&"wobble", &"halftone", &"motion", &"dark"]
const NAMES := ["Line wobble", "Color halftone", "Roll animation", "Dark mode"]

var _levels: Array[LevelSlider] = []
var _switches: Array[Press] = []
var _reset: Press
var solo := true
var imported: Ledger
var _saves: Press
var _pocket: JavaScriptObject
var _on_backup: JavaScriptObject
var _candidate: Ledger
var _ok: Press
var _cancel: Press
var _erase: Press
var _confirm := false
var _dirty := false
var _previewed_at := 0


func build() -> void:
	_tall_size = Vector2(324, 612)
	_wide_size = Vector2(586, 367)
	content.draw.connect(_draw_page)
	for key in KEYS:
		var slider := LevelSlider.new()
		slider.name = key
		slider.accessibility_name = LABELS[_levels.size()]
		if key == &"gui_size":
			slider.min_value = Ledger.MIN_SCALE
			slider.max_value = Ledger.MAX_SCALE
		slider.value = ledger.get(key) if ledger.sound or key == &"gui_size" else 0
		content.add_child(slider)
		_levels.append(slider)
		slider.value_changed.connect(_set_level.bind(key, slider))
		slider.drag_ended.connect(func(_changed: bool): _save())
	for i in SWITCHES.size():
		_switches.append(make_button("", Ink.BLUE, 20, _toggle.bind(i)))
		_display_switch(i)
	if solo and OS.has_feature("web"):
		_pocket = JavaScriptBridge.get_interface("cashPocket")
	if _pocket:
		_saves = make_button("SAVES", Ink.BLUE, 20, _manage_saves)
		_on_backup = JavaScriptBridge.create_callback(_backup_action)
	_reset = make_button("RESET" if _saves else "RESET PROGRESS", Ink.PAPER, 18, _ask_reset.bind(true))
	_reset.visible = solo
	_ok = make_button("DONE", Ink.YELLOW, 23, back)
	_cancel = make_button("CANCEL", Ink.YELLOW, 21, _ask_reset.bind(false))
	_erase = make_button("RESET", Ink.RED, 22, _confirm_reset)
	_cancel.hide()
	_erase.hide()


func arrange() -> void:
	if _confirm:
		var x := 290 if wide else 23
		var y := 222 if wide else 468
		place(_cancel, Rect2(x, y, 133, 60))
		place(_erase, Rect2(x+145, y, 133, 60))
		return
	var x := 307 if wide else 21
	var w := 255 if wide else 282
	for i in 3:
		var y := (76 + 84*i) if wide else (120 + 70*i)
		place(_levels[i], Rect2(22,y,255 if wide else 280,44))
	for i in SWITCHES.size():
		var y := (80 + 50*i) if wide else (317 + 54*i)
		place(_switches[i], Rect2(x + w - 86,y,86,45 if wide else 47))
	var bottom := 285 if wide else 534
	if _saves:
		var width := floorf((w-20)/3.0)
		place(_reset, Rect2(x,bottom,width,57))
		place(_saves, Rect2(x+width+10,bottom,width,57))
		place(_ok, Rect2(x+2*width+20,bottom,w-2*width-20,57))
		return
	var split := floorf(w * .605)
	place(_reset, Rect2(x,bottom,split,57))
	place(_ok, Rect2(x+split+10,bottom,w-split-10,57) if solo else Rect2(x, bottom, w, 57))


func _manage_saves() -> void:
	if busy or _confirm or not solo or not _pocket:
		return
	_save()
	_candidate = null
	cue.emit("tap")
	busy = _pocket.manage(JSON.stringify(ledger.snapshot()), _on_backup)


func _backup_action(args: Array) -> void:
	if not busy or not is_inside_tree() or not solo or args.is_empty():
		return
	if args[0] == "review" and args.size() == 2 and args[1] is String:
		_candidate = WalletStore.decode(args[1])
		_pocket.review(JSON.stringify(_candidate.snapshot()) if _candidate else "")
	elif args[0] == "apply" and _candidate:
		imported = _candidate
		busy = false
		done.emit()
	elif args[0] == "close":
		busy = false
		_candidate = null


func _set_level(value: float, key: StringName, slider: LevelSlider) -> void:
	if busy or _confirm:
		return
	if not ledger.sound and value > 0 and key != &"gui_size":
		# Adjusting an audible level also releases the title screen's quick mute.
		ledger.sound = true
		for i in 2:
			_levels[i].set_value_no_signal(ledger.get(KEYS[i]))
		slider.set_value_no_signal(value)
	ledger.set_level(key, roundi(value), false)
	_dirty = true
	content.queue_redraw()
	if key == &"effects" and Time.get_ticks_msec() - _previewed_at > 110:
		_previewed_at = Time.get_ticks_msec()
		cue.emit("tap")
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_save()


func _save() -> void:
	if _dirty:
		_dirty = false
		ledger.changed.emit(ledger.snapshot())


func _toggle(i: int) -> void:
	match SWITCHES[i]:
		&"wobble": ledger.toggle_wobble()
		&"halftone": ledger.toggle_halftone()
		&"motion": ledger.toggle_motion()
		&"dark": ledger.toggle_dark()
	_display_switch(i, true)
	cue.emit("tap")


func _display_switch(i: int, animate := false) -> void:
	var enabled: bool = ledger.get(SWITCHES[i])
	var btn := _switches[i]
	btn.paint = Ink.BLUE if enabled else Ink.SILVER
	btn.label("ON" if enabled else "OFF", "", "", animate)
	btn.accessibility_name = NAMES[i] + (" on" if enabled else " off")


func _ask_reset(confirm: bool) -> void:
	_save()
	cue.emit("tap")
	var focus := get_viewport().gui_get_focus_owner()
	var keyboard: bool = focus is Press and focus.keyboard_focus()
	replace_page(func():
		_confirm = confirm
		if _saves:
			_saves.visible = not _confirm
		for button in [_reset, _ok] + _switches + _levels:
			button.visible = not _confirm
		_cancel.visible = _confirm
		_erase.visible = _confirm
		if keyboard:
			var selected := _cancel if _confirm else _reset
			selected.grab_focus.call_deferred()
	)


func _confirm_reset() -> void:
	if _confirm and not busy:
		reset_requested.emit()


func back() -> void:
	if busy:
		return
	_save()
	if _confirm:
		_ask_reset(false)
	else:
		done.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_save()


func _draw_page() -> void:
	if _confirm:
		_draw_confirm()
		return
	var banner := Rect2(337,1,194,73) if wide else Rect2(50,5,224,84)
	Ink.cel(content, BANNER, banner, _frame)
	if wide:
		content.draw_line(Vector2(292,22), Vector2(292,300), Ink.BLACK, 2)
	for i in 3:
		var slider := _levels[i]
		var y := slider.position.y - 22
		var width := slider.size.x
		Ink.on_paper(content,Rect2(24,y,width-60,24), LABELS[i],20,Ink.BOLD,HORIZONTAL_ALIGNMENT_LEFT)
		Ink.on_paper(content,Rect2(22+width-62,y,60,24), "%d%%" % slider.value,20,Ink.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	if not wide:
		content.draw_line(Vector2(22,310),Vector2(302,310), Ink.BLACK,2)
	for i in SWITCHES.size():
		var btn := _switches[i]
		var x := 307 if wide else 23
		Ink.on_paper(content, Rect2(x,btn.position.y,btn.position.x-x-5,42), NAMES[i],20,Ink.BOLD,HORIZONTAL_ALIGNMENT_LEFT)


func _draw_confirm() -> void:
	var x := 290 if wide else 23
	var y := 80 if wide else 288
	var art := Rect2(26,92,235,138) if wide else Rect2(40,99,244,166)
	Ink.cel(content, TICKETS, GameLayout.contain(art,TICKETS.get_size().aspect()/3), _frame)
	Ink.on_paper(content,Rect2(x,23 if wide else 32,278,45),"RESET PROGRESS?",32)
	for i in 4:
		var line: String = ["This clears your run, points, bucks,", "tickets and all stats.", "Start again with 3 tickets.", "Your settings stay the same."][i]
		var top := y + 26*i + (14 if i >= 2 else 0)
		Ink.on_paper(content,Rect2(x,top,278,25),line,18,Ink.BOLD if i == 2 else Ink.BODY)
