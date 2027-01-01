extends SceneTree
## Check both hands-on paths at 60Hz. Every resize uses the same live lesson,
## so a layout pass cannot re-deal a ticket, repeat a trade or skip a step.

const Guide := preload("res://ui/guide.gd")
const Lesson := preload("res://ui/practice.gd")
const SIZES := [Vector2(320,568),Vector2(360,800), Vector2(390,844), Vector2(630,646),
		Vector2(900,900), Vector2(800,360), Vector2(915,412), Vector2(1920,1080),
		Vector2(412,915),Vector2(810,1080),Vector2(1050,730),Vector2(280,884),
		Vector2(1440,2960),Vector2(1024,768),Vector2(3440,1440),Vector2(393,852),
		Vector2(320,320),Vector2(319,320),Vector2(280,640),Vector2(320,240)]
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


func bounds_in_lesson(lesson: Lesson, item: Control, area: Rect2) -> Rect2:
	return (lesson.get_global_transform().affine_inverse() * item.get_global_transform()) * area


func inspect_cue(lesson: Lesson, step: Lesson.Step, label: String) -> void:
	var page := lesson._page
	var box := lesson._copy
	var shadow := box.expand(box.end + Vector2(4,5)*page.grid.compact)
	var board := Rect2(Vector2.ONE*9, lesson.size - Vector2.ONE*18)
	var arrow := lesson._arrow
	var tail := arrow.spine[0]
	var tip := arrow.head[0]
	var room := Rect2(tail, Vector2.ZERO)
	for p in arrow.spine:
		room = room.expand(p)
	var ink := room.grow(10.3 * page.grid.compact)
	for p in arrow.head:
		ink = ink.merge(Rect2(p,Vector2.ZERO).grow(6 * page.grid.compact))

	check(board.encloses(shadow) and board.encloses(ink), "Clipped caption or arrow " + label)
	check(box.grow(.1).has_point(tail) and not box.grow(-.1).has_point(tail),
			"Arrow must start on the edge of the caption " + label)
	check(not box.has_point(tip), "Arrow ends in its own text " + label)
	check(lesson._tips.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Blocked input " + label)
	check(lesson.size == page.size, "Lesson failed to reflow " + label)
	if lesson._skip.visible:
		check(not shadow.intersects(lesson._skip.get_rect()), "Caption on Skip " + label)
		check(not ink.intersects(lesson._skip.get_rect()), "Arrow on Skip " + label)

	# Get the actual tap area through the live scene tree. This intentionally
	# does not use the caption layout's row or the arrow's stored destination.
	var target: Rect2
	var button: Press
	if step == Lesson.Step.SCRATCH:
		target = bounds_in_lesson(lesson, page.patch, ScratchPad.ZONE)
		check(not shadow.intersects(page.print_layer.ticket_rect), "Caption on ticket " + label)
		check(absf(tip.y - target.get_center().y) < .2, "Missed foil centerline " + label)
	else:
		var key: String = ["", "Roll", "Bank", "Next", "Trade", "One", "Play"][step]
		button = page.buttons[key]
		check(button.visible and not button.disabled, "Target disabled or hidden " + label)
		target = bounds_in_lesson(lesson, button, Rect2(Vector2.ZERO,button.size))
		check(absf(tip.x - target.get_center().x) < .2, "Missed button centerline " + label)
		check(not target.grow(-8).has_point(tip), "Tip aimed through the label " + label)
	check(target.has_point(tip), "Arrow missed target " + label + str(tip) + str(target))
	var heading := (tip - arrow.head[2]).normalized()
	var tangent := (arrow.spine[-1] - arrow.spine[-2]).normalized()
	check(heading.dot((target.get_center() - tip).normalized()) > .999,
			"Arrow faces away from the target " + label)
	check(heading.dot(tangent) > .95, "Arrowhead does not follow shaft " + label)
	check(Geometry2D.is_point_in_polygon(arrow.spine[-1],arrow.head),
			"Arrowhead detached from shaft " + label)

	var avoid: Array[Rect2] = []
	if step in [Lesson.Step.ROLL,Lesson.Step.CHOOSE,Lesson.Step.SHOP]:
		avoid.assign([page.print_layer.tray_rect, page.print_layer.score_rect, page.print_layer.target_rect])
	elif step >= Lesson.Step.TRADE:
		avoid.assign([page.wallet.get_rect(),page._exchange,lesson._art])
	for bounds in avoid:
		if bounds.has_area():
			check(not shadow.intersects(bounds), "Caption covers artwork " + label)
			check(not ink.intersects(bounds), "Arrow covers artwork " + label)
	for b: Press in page.buttons.values():
		if b.visible:
			var rect := bounds_in_lesson(lesson, b, Rect2(Vector2.ZERO,b.size))
			check(not shadow.intersects(rect), "Caption on %s, " % b.name + label)
			if b != button:
				check(not ink.intersects(rect), "Arrow on %s, " % b.name + label)
		if b.plain:
			check(not b.visible, "Hiding regular navigation " + label)


func sizes(guide: Guide, step: Lesson.Step) -> void:
	var lesson := guide._lesson
	check(lesson._step == step, "Expected step %d, got %d" % [step,lesson._step])
	for zoom in [80,100,115]:
		guide.ledger.gui_size = zoom
		for bounds: Vector2 in SIZES:
			guide.fit(Rect2(Vector2.ZERO,bounds))
			var label := "%s at %d%%, stage %d" % [bounds,zoom,step]
			inspect_cue(lesson, step, label)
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
	var still := lesson._arrow.spine.duplicate()
	var head := lesson._arrow.head.duplicate()
	await frames(47)
	check(lesson._arrow.spine == still and lesson._arrow.head == head, "Guide must stay still between taps")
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
	var payout := lesson._title
	play.buttons.Next.pressed.emit()
	guide.fit(Rect2(0,0,808,360))
	check(lesson._title == payout, "Payout changed mid-fade")
	guide.fit(Rect2(0,0,360,800))
	await frames(45)
	sizes(guide,Lesson.Step.TRADE)
	var shop := lesson._page
	check(shop.buttons.One.disabled and not shop.buttons.Trade.disabled, "Trade before buying")
	var previous_art := lesson._art
	shop.buttons.Trade.pressed.emit()
	await frames(3)
	check(lesson._art == previous_art and lesson._tips.modulate.a > 0, "Trade art moved under a visible caption")
	await frames(33)
	sizes(guide,Lesson.Step.BUY)
	check(shop.ledger.bucks == 2*pay and shop.ledger.points == 0, "Practice trade")
	shop.buttons.One.pressed.emit()
	await frames(3)
	check(shop.buttons.One.visible and not shop.buttons.Play.visible, "Buy target left before its arrow")
	await frames(33)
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
