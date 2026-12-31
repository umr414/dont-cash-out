extends Page
## A ticket, the die and the receipt share this page. Only this controller
## coordinates their transitions. Game state has already committed at each cut.

enum View { SCRATCH, ROLL, RESULT }
var view := View.SCRATCH
var body := Control.new()
var print_layer := TurnPrint.new()
var tray := Tray.new()
var patch: ScratchPad
var _rolling := false


func build() -> void:
	add_child(body)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_layer.ledger = ledger
	body.add_child(print_layer)
	body.add_child(tray)
	tray.landed.connect(_land)
	tray.impact.connect(func(): cue.emit("land"))
	header(LOGO)
	var roll := button("Roll","ROLL",Ink.RED,44,Callable())
	roll.instant_down = true
	for control: BaseButton in [roll, tray]:
		control.button_down.connect(_down)
		control.button_up.connect(tray.release_hold)
		control.focus_exited.connect(tray.release_hold)
	button("Bank","CASH OUT",Ink.YELLOW,39,_bank).stacked = true
	button("Next","NEXT TICKET",Ink.RED,36,_next)
	for b: Press in [buttons.Roll,buttons.Bank,buttons.Next]:
		b.reparent(body,false)
	if not ledger.card:
		_setup(View.SCRATCH)
	else:
		_setup(View.ROLL if ledger.playing() else View.RESULT)


func layout() -> void:
	header_layout()
	place(body,Rect2(Vector2.ZERO,size))
	place(print_layer,Rect2(Vector2.ZERO,size))
	print_layer.arrange()
	place(tray,print_layer.tray_rect)
	if patch:
		patch.fit(print_layer.ticket_rect)
	var row := print_layer.actions
	var w := (row.size.x - 12) * .5
	place(buttons.Roll,Rect2(row.position, Vector2(w, row.size.y)))
	place(buttons.Bank,Rect2(row.end.x-w, row.position.y, w, row.size.y))
	place(buttons.Next,row)
	buttons.Bank.point_size = mini(39, floori(row.size.y*.51))
	tray.queue_redraw()


func step() -> void:
	print_layer.frame = frame
	print_layer.queue_redraw()
	if patch:
		patch.motion = ledger.motion
		patch.frame = frame
		patch.queue_redraw()
	tray.stage.wobble = ledger.ink_moves() and tray.visible


func _draw() -> void:
	heading()


func _setup(where: View) -> void:
	view = where
	if patch:
		patch.hide()
		patch.queue_free()
		patch = null
	var live := where == View.ROLL
	buttons.Roll.visible = live
	buttons.Bank.visible = live
	tray.visible = live
	tray.stage.wobble = ledger.ink_moves() and live
	buttons.Next.visible = where == View.RESULT
	match where:
		View.SCRATCH:
			patch = ScratchPad.new()
			patch.motion = ledger.motion
			patch.activated.connect(_activate)
			patch.rubbed.connect(func(): cue.emit("scratch"))
			patch.opened.connect(_uncover)
			body.add_child(patch)
		View.ROLL:
			tray.rest(ledger.card.last if ledger.card.last else 1,ledger.ink_moves())
			buttons.Bank.enable(ledger.card.can_cash_out())
		View.RESULT:
			buttons.Next.label("NEXT TICKET" if ledger.tickets > 0 else "GO TO SHOP")
	print_layer.read()
	print_layer.fade_score(1.0)
	layout()
	step()


func _switch(where: View) -> void:
	locked = true
	var t := Ink.transition(self)
	t.tween_property(body,"modulate:a",0.0,.135)
	await t.finished
	_setup(where)
	if where == View.RESULT:
		cue.emit(["", "stamp", "perfect", "bust"][ledger.card.outcome])
	elif where == View.SCRATCH:
		cue.emit("paper")
	var appear := Ink.transition(self,Tween.EASE_OUT)
	if ledger.motion:
		body.position.y = -9 if where == View.RESULT else 8
		appear.tween_property(body,"position:y",0,.245)
		appear.parallel()
	appear.tween_property(body,"modulate:a",1.0,.22)
	if where == View.RESULT:
		await appear.finished
	locked = false


func _activate() -> void:
	if locked or view != View.SCRATCH or not ledger.scratch():
		return
	locked = true
	patch.target = ledger.card.target
	print_layer.spend_ticket()


func _uncover() -> void:
	cue.emit("paper")
	_switch(View.ROLL)


func _notification(what: int) -> void:
	if _rolling and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		tray.release_hold()


func _down() -> void:
	if view != View.ROLL:
		return
	if _rolling:
		tray.boost()
		return
	if locked:
		return
	var face := ledger.roll()
	if face == 0:
		return
	locked = true
	_rolling = true
	buttons.Bank.enable(false)
	cue.emit("dice")
	tray.toss(face,ledger.motion)


func _land() -> void:
	if not _rolling:
		return
	_rolling = false
	if not ledger.playing():
		# Briefly let the player read the last face before applying the stamp.
		await get_tree().create_timer(.19).timeout
		_switch(View.RESULT)
		return
	print_layer.reveal_score()
	buttons.Bank.enable(true)
	locked = false


func _bank() -> void:
	if view == View.ROLL and not _rolling and ledger.cash_out():
		_switch(View.RESULT)


func _next() -> void:
	if view != View.RESULT or not ledger.dismiss_result():
		return
	if ledger.can_play():
		_switch(View.SCRATCH)
	else:
		go("shop")


func back() -> void:
	if view == View.RESULT:
		ledger.dismiss_result()
	go("home")
