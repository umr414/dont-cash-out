extends SceneTree
## Exercise the play page against a disposable ledger at a fixed 60 Hz.
## A new press can arrive before the previous score has finished fading.

const Play = preload("res://ui/play.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	seed(6554)
	for motion in [true, false]:
		for trial in 10:
			await _trial(motion, trial)
	print("%d roll input checks, %d failures" % [checks, failures])
	quit(int(failures != 0))


func _trial(motion: bool, trial: int) -> void:
	var page := Play.new()
	page.size = Vector2(360, 640 + trial * 20)
	page.ledger = Ledger.new()
	page.ledger.motion = motion
	page.ledger.rng.seed = 565 + trial
	page.ledger.card = Ticket.new(25)
	root.add_child(page)
	await _ticks(1)
	var roll: Press = page.buttons.Roll
	roll.button_down.emit()
	roll.button_up.emit()
	var first := page.ledger.card.total
	await _ticks(4)
	_check(page.print_layer.card.total == 0, "Exposed the first roll early")
	_check(page.locked and page.buttons.Bank.disabled, "Can bank while rolling")
	page.tray.button_down.emit()
	await _ticks(62)
	_check(page._rolling and page.ledger.card.rolls == 1, "Extra press split the throw")
	_check(page.print_layer.card.total == 0, "Extra press exposed the result")
	page.tray.button_up.emit()
	for i in 70:
		await physics_frame
		if not page._rolling:
			break
	_check(not page.locked and not page.buttons.Bank.disabled, "Still locked after landing")

	# Start a new throw on the first available frame and keep the button down.
	roll.button_down.emit()
	_check(page.ledger.card.rolls == 2, "Ignored a new throw during the score fade")
	_check(page.buttons.Bank.disabled, "Can bank during the second throw")
	var second := page.ledger.card.total
	await _ticks(15)
	_check(page.print_layer.card.total == first, "Fade revealed the second throw early")
	_check(page.print_layer.score_alpha > .99, "First score did not fully appear")
	_check(page.ledger.card.total == second, "Hold added another result")
	page.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _ticks(70)
	_check(not page._rolling and not page.locked, "Lost focus left a stuck roll")
	_check(page.print_layer.card.total == second, "Second score never appeared")
	roll.button_up.emit()
	await _ticks(2)
	_check(page.ledger.card.rolls == 2, "Late release triggered another throw")
	page.queue_free()
	await _ticks(1)
