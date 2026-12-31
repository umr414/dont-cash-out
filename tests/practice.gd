extends SceneTree
## Check both hands-on paths at 60Hz. Every resize uses the same live lesson,
## so a layout pass cannot re-deal a ticket, repeat a trade or skip a step.

const Guide := preload("res://ui/guide.gd")
const Lesson := preload("res://ui/practice.gd")
const SIZES := [Vector2(320,568),Vector2(360,800), Vector2(390,844), Vector2(630,646),
		Vector2(900,900), Vector2(800,360), Vector2(915,412), Vector2(1920,1080),
		Vector2(412,915),Vector2(810,1080),Vector2(1050,730),Vector2(280,884),
		Vector2(1440,2960),Vector2(1024,768),Vector2(3440,1440),Vector2(393,852)]
var checks := 0
var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors < 15:
			push_error(why)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func sizes(guide: Guide, step: Lesson.Step) -> void:
	var lesson := guide._lesson
	check(lesson._step == step, "Expected step %d, got %d" % [step,lesson._step])
	for zoom in [80,100,115]:
		guide.ledger.gui_size = zoom
		for bounds: Vector2 in SIZES:
			guide.fit(Rect2(Vector2.ZERO,bounds))
			var copy := lesson._copy
			var board := Rect2(Vector2.ZERO,lesson.size)
			var tip := lesson._arrow._tip
			var label := "%s at %d%%, stage %d" % [bounds,zoom,step]
			check(board.encloses(copy), "Text clipped " + label)
			check(board.has_point(tip), "Arrow off screen " + label)
			var ink := lesson._arrow.sweep()
			check(board.encloses(ink), "Moving arrow clips at edge " + label + str(ink))
			check(not copy.intersects(ink), "Moving arrow on message " + label + str(ink) + str(copy))
			check(lesson._page.size == lesson.size, "Lesson failed to reflow " + label)
			for b: Press in lesson._page.buttons.values():
				if b.visible:
					check(not copy.intersects(b.get_rect()), "Text under %s, " % b.name + label)
					check(not ink.intersects(b.get_rect().grow(-1)), "Arrow on %s, " % b.name + label)
				if b.plain:
					check(not b.visible, "Hiding regular navigation " + label)
			check(lesson._step == step, "Resizing replayed an action " + label)
	guide.ledger.gui_size = 100
	guide.fit(Rect2(0,0,360,800))


func path(exact: bool) -> void:
	var wallet := Ledger.new()
	wallet.tickets = 42
	wallet.points = 177
	wallet.bucks = 7
	wallet.motion = exact
	wallet.wobble = exact
	wallet.scratch()
	var saved := wallet.snapshot()
	var seed_before := wallet.rng.state
	var guide := Guide.new()
	guide.ledger = wallet
	guide.auto_practice = exact
	guide.fit(Rect2(0,0,360,800))
	root.add_child(guide)
	if not exact:
		check(guide._try.paint == Ink.YELLOW and guide._ok.paint == Ink.BLUE, "Tutorial button priorities")
		guide._try.pressed.emit()
	await frames(25)
	var lesson := guide._lesson
	if not lesson:
		check(false,"Practice did not open")
		return
	sizes(guide,Lesson.Step.SCRATCH)
	var play := lesson._page
	play.patch._begin(Vector2(50,50))
	play.patch._finish()
	await frames(108)
	sizes(guide,Lesson.Step.ROLL)
	play.buttons.Roll.button_down.emit()
	play.buttons.Roll.button_up.emit()
	await frames(155)
	sizes(guide,Lesson.Step.CHOOSE)
	check(play.ledger.card.total == 5 and play.ledger.card.target == 8, "Read the first roll")
	if exact:
		play.buttons.Roll.button_down.emit()
		play.buttons.Roll.button_up.emit()
	else:
		play.buttons.Bank.pressed.emit()
	await frames(174)
	sizes(guide,Lesson.Step.SHOP)
	var pay := 16 if exact else 5
	check(play.ledger.points == pay and play.ledger.bucks == 0, "Prize stays in points")
	play.buttons.Next.pressed.emit()
	await frames(45)
	sizes(guide,Lesson.Step.TRADE)
	var shop := lesson._page
	check(shop.buttons.One.disabled and not shop.buttons.Trade.disabled, "Trade before buying")
	shop.buttons.Trade.pressed.emit()
	await frames(36)
	sizes(guide,Lesson.Step.BUY)
	check(shop.ledger.bucks == 2*pay and shop.ledger.points == 0, "Practice trade")
	shop.buttons.One.pressed.emit()
	await frames(36)
	sizes(guide,Lesson.Step.DONE)
	check(shop.ledger.bucks == 2*pay-10 and shop.ledger.tickets == 1, "Purchase price")
	check(not shop.buttons.One.visible and shop.buttons.Play.title == "GOT IT", "Conclude the practice")
	var done := []
	guide.done.connect(func(): done.append(1))
	shop.buttons.Play.pressed.emit()
	check(done.size() == 1, "Finish practice")
	check(wallet.snapshot() == saved and wallet.rng.state == seed_before, "Player wallet and current card preserved")
	guide.queue_free()
	await frames(3)


func run() -> void:
	await path(true)
	await path(false)
	print("%d practice checks, %d failures" % [checks,errors])
	quit(int(errors != 0))
