extends Page
## A ticket, the die and the receipt share this page. Only this controller
## coordinates their transitions. Game state has already committed at each cut.

enum View { SCRATCH, ROLL, RESULT }
var view := View.SCRATCH
var body := Control.new()
var print_layer := TurnPrint.new()
var tray := Tray.new()
var patch: ScratchPad
var _held := false
var _rolling := false


func build() -> void:
	add_child(body)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_layer.ledger = ledger
	body.add_child(print_layer)
	body.add_child(tray)
	tray.pressed.connect(_tap_die)
	tray.landed.connect(_land)
	tray.impact.connect(func(): cue.emit("land"))
	header(LOGO,true)
	var roll := button("Roll","ROLL",Ink.RED,44,Callable())
	roll.button_down.connect(_down)
	roll.button_up.connect(_up)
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
	place(tray,print_layer.tray_rect)
	if patch:
		place(patch,Rect2(25,232 + gap()*.48,310,252))
	var y := size.y - 116
	place(buttons.Roll,Rect2(LEFT,y,151,90))
	place(buttons.Bank,Rect2(186,y,151,90))
	place(buttons.Next,Rect2(LEFT,y,WIDTH,90))


func step() -> void:
	print_layer.frame = frame
	print_layer.queue_redraw()
	if patch:
		patch.motion = ledger.motion
		patch.frame = frame
		patch.queue_redraw()
	tray.stage.wobble = ledger.motion and tray.visible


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
	tray.stage.wobble = ledger.motion and live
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
			tray.rest(ledger.card.last if ledger.card.last else 1,ledger.motion)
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
	if locked or _modal or view != View.SCRATCH or not ledger.scratch():
		return
	locked = true
	patch.target = ledger.card.target
	print_layer.spend_ticket()


func _uncover() -> void:
	cue.emit("paper")
	_switch(View.ROLL)


func _down() -> void:
	if locked or _modal or _rolling or view != View.ROLL:
		return
	_held = true
	_throw()


func _up() -> void:
	_held = false


func _tap_die() -> void:
	if not locked and not _modal and not _rolling and view == View.ROLL:
		_throw()


func _throw() -> void:
	var face := ledger.roll()
	if face == 0:
		return
	locked = true
	_rolling = true
	cue.emit("dice")
	tray.toss(face,ledger.motion)


func _land() -> void:
	if not _rolling:
		return
	_rolling = false
	if not ledger.playing():
		_held = false
		# Briefly let the player read the last face before applying the stamp.
		await get_tree().create_timer(.19).timeout
		_switch(View.RESULT)
		return
	var change := Ink.transition(self)
	change.tween_method(print_layer.fade_score,1.0,0.0,.085)
	change.tween_callback(print_layer.read)
	change.tween_method(print_layer.fade_score,0.0,1.0,.13)
	await change.finished
	buttons.Bank.enable(true)
	if _held and ledger.card.gap() >= Ticket.SIDES and buttons.Roll.is_pressed():
		_throw()
		return
	_held = false
	locked = false


func _bank() -> void:
	if view == View.ROLL and not _rolling and ledger.cash_out():
		_held = false
		_switch(View.RESULT)


func _next() -> void:
	if view != View.RESULT or not ledger.dismiss_result():
		return
	if ledger.can_play():
		_switch(View.SCRATCH)
	else:
		go("shop")


func back() -> void:
	if _modal:
		super.back()
		return
	if view == View.RESULT:
		ledger.dismiss_result()
	go("home")
