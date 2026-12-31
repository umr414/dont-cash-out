extends SceneTree
## Exercise the multiplayer controls at phone, tablet and desktop aspect ratios.
const Lobby := preload("res://ui/lobby.gd")
const Play := preload("res://ui/play.gd")
const Shop := preload("res://ui/shop.gd")
const Results := preload("res://ui/results.gd")
const Options := preload("res://ui/match_options.gd")
const Sheet := preload("res://ui/table_sheet.gd")

var cases := 0
var errors := 0
var views := 0
var device: Vector2
var zoom := 100
var party := TableSession.new()
var wallet := Ledger.new()


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, why: String) -> void:
	cases += 1
	if not ok:
		if errors < 12:
			push_error("%s %d%% %s" % [device,zoom,why])
		errors += 1


func _page(script: GDScript, book: Ledger) -> Page:
	var page: Page = script.new()
	page.ledger = book
	page.party = party
	page.size = GameLayout.PHONE
	root.add_child(page)
	return page


func _buttons(page: Page, bounds: Rect2) -> void:
	page.size = bounds.size
	var used: Array[Rect2] = []
	for button: Press in page.buttons.values():
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_rect()
		check(bounds.encloses(rect), "Cropped " + button.name)
		for earlier in used:
			check(not earlier.grow(-.01).intersects(rect), "Button overlap " + button.name)
		used.append(rect)


func _dare_copy(poster: FinalePrint) -> void:
	var line := "Give the room a weather report."
	for copy: String in [line, "Do it.", "W".repeat(Stakes.MAX_CHARS),
			"Make a wish. ".repeat(12), "Try a café in Zürich.", "No dare received."]:
		poster.typeset(copy)
		var body := poster._body
		check(body.get_line_count() >= 1, "Blank dare")
		check(body.get_line_count()*poster._leading <= FinalePrint.TYPE_AREA.size.y, "Dare too tall")
		for i in body.get_line_count():
			check(body.get_line_size(i).x <= FinalePrint.TYPE_AREA.size.x + .1, "Dare exceeds paper")
		if copy == line:
			check(body.get_line_count() == 4, "Reference dare should fill four lines")
		if copy.length() == Stakes.MAX_CHARS:
			check(body.get_line_count() > 4, "Long word has to wrap")


func _final_pages(page: Results, bounds: Rect2) -> void:
	page.size = bounds.size
	page.buttons.Next.show()
	for beat in [Results.Beat.STAKES,Results.Beat.CRASH]:
		page.beat = beat
		page.layout()
		var image := page._content
		if beat == Results.Beat.STAKES:
			# Include the projecting corners of the rotated sheet.
			var rotation := Transform2D(FinalePrint.INCLINE,image.get_center())
			image = rotation * Rect2(-image.size*.5,image.size)
		var button := page.buttons.Next.get_rect()
		check(bounds.encloses(image), "Cropped print")
		check(bounds.encloses(button.grow(5)), "Cropped finale button")
		check(button.size.y >= 60, "Small finale button")
		check(not image.intersects(button.grow(5)), "Print touches finale button")


func _run() -> void:
	root.add_child(party)
	var entry: Lobby = _page(Lobby,wallet)
	var join: Lobby = _page(Lobby,wallet)
	join.screen = Lobby.Screen.JOIN
	join._sync()
	join.code.text = " ab c 23 4"
	join._compact_code(join.code.text)
	check(join.code.text == "ABC234", "No spaces in entered code")
	var rule := TableRules.new()
	for i in range(1,5):
		rule.join(i,"WWWWWWWWW" + str(i))
	party.id = 1
	party.address = "192.168.1.16"
	party.code = RoomCode.for_ip(party.address,100)
	party.web_available = true
	party._rules = rule
	party._refresh(rule.snapshot())
	var lobby: Lobby = _page(Lobby,wallet)
	check(lobby.buttons.Invite.title == party.code and not lobby.buttons.Invite.title.contains(" "), "No spaces in lobby code")
	var settings := Options.new()
	settings.ledger = wallet
	settings.party = party
	root.add_child(settings)
	check(settings._delay.editable and settings._delay.value == 1 and settings._delay.step == .5
			and settings._delay.min_value == 0 and settings._delay.max_value == 5, "Host cooldown control")
	settings._delay.value = 5
	check(rule.cooldown_ms == 1000, "Settings wait for Save")
	party.id = 2
	var guest := Options.new()
	guest.party = party
	guest.ledger = wallet
	root.add_child(guest)
	party.id = 1
	check(not guest._delay.editable, "Read-only cooldown for a guest")
	rule.configure(500,true,false,5000)
	party._refresh(rule.snapshot())
	check(guest._delay.value == 5, "An open guest panel tracks the host")
	var invite := Sheet.new()
	invite.ledger = wallet
	invite.party = party
	invite.kind = "invite"
	root.add_child(invite)
	for i in range(1,5):
		rule.ready(i,true)
	rule.start()
	party.hand = rule.hands[1]
	party._refresh(rule.snapshot())
	var empty := MatchHand.new()
	empty.deal(9,7,false)
	var scratch: Play = _page(Play,empty)
	var hand := party.hand
	hand.hard = true
	hand.scratch()
	hand.card.target = 25
	hand.card.total = 19
	hand.card.last = 4
	hand.card.rolls = 4
	var play: Play = _page(Play,hand)
	var shop: Shop = _page(Shop,hand)
	check(not shop.buttons.Free.visible and shop.buttons.Play.title == "RESUME", "Shop retains an active ticket")
	var board := Sheet.new()
	board.ledger = wallet
	board.party = party
	board.kind = "standings"
	root.add_child(board)
	party.winner = 1
	var finale: Results = _page(Results,wallet)
	finale._scroll.kill()
	_dare_copy(finale._print)
	await create_timer(.26).timeout
	check(play.buttons.Bank.disabled and play.buttons.Bank.badge == "lock","Locked at six to go")
	hand.card.total = 18
	play._sync_bank()
	await create_timer(.26).timeout
	check(not play.buttons.Bank.disabled and play.buttons.Bank.badge.is_empty(), "Open at seven to go")
	var ticket := play.opponent
	for id in [3,4,2]:
		ticket._press(1)
		await create_timer(.25).timeout
		check(ticket.selected == id, "Cycle all rivals")
	ticket._press(-1)
	await create_timer(.25).timeout
	check(ticket.selected == 4,"Reverse wrap")
	for window: Vector2 in [
		Vector2(240,320), Vector2(280,653), Vector2(320,568), Vector2(360,640),
		Vector2(360,800), Vector2(430,932), Vector2(440,1240), Vector2(768,1024),
		Vector2(600,602), Vector2(600,600), Vector2(620,600), Vector2(640,570),
		Vector2(568,320), Vector2(744,320), Vector2(812,375), Vector2(1024,768),
		Vector2(1366,768), Vector2(1920,1080), Vector2(3440,1440), Vector2(3840,1080)
	]:
		device = window
		for level in [80,90,100,110,115]:
			zoom = level
			views += 1
			var fit := GameLayout.fit(window,level)
			var bounds := Rect2(Vector2.ZERO,Vector2(fit.x,fit.y))
			for page in [entry,join,lobby,play,scratch,shop]:
				_buttons(page,bounds)
			check(play.buttons.Shop.visible and play.buttons.Shop.get_rect().size.x >= 44, "Shop touch area")
			check(not play._title_rect.intersects(play.buttons.Shop.get_rect()), "Shop hits title")
			check(not play._title_rect.intersects(play.buttons.Settings.get_rect()), "Title hits settings")
			check(not shop._price.intersects(shop.buttons.One.get_rect()), "Countdown hits buying controls")
			_final_pages(finale,bounds)
			check(not join.nickname.get_rect().intersects(join.code.get_rect()), "Code covers name")
			check(not join.code.get_rect().intersects(join.buttons.Join.get_rect()), "Join covers code")
			check(not entry.nickname.get_rect().intersects(entry.buttons.Host.get_rect()), "Host covers name")
			check(lobby._paper.size.y >= 70 and bounds.encloses(lobby._paper), "Dare entry area")
			check(not lobby._paper.intersects(lobby.buttons.Ready.get_rect()),"Ready covers dare")
			check(not lobby._list.intersects(lobby._paper), "Roster covers dare")
			var ink := play.print_layer
			for rect: Rect2 in [ink.opponent_rect,ink.tray_rect,ink.target_rect,ink.score_rect,
					ink.distance_rect,ink.ticket_rect,ink.actions]:
				check(rect.has_area() and bounds.encloses(rect),"Cropped game artwork")
			for rect: Rect2 in [ink.tray_rect,ink.target_rect,ink.score_rect,ink.ticket_rect]:
				check(not ink.opponent_rect.intersects(rect), "Receipt covers game")
			check(ticket.get_rect().is_equal_approx(ink.opponent_rect), "Opponent touch region")
			check(not ink.tray_rect.intersects(ink.distance_rect), "Die covers hint")
			check(not ink._hint.intersects(ink.actions), "Hint covers controls")
			for b in ticket._buttons:
				check(Rect2(Vector2.ZERO,ticket.size).encloses(b.get_rect()),"Receipt buttons clipped")
			for r in ticket._reels:
				check(Rect2(Vector2.ZERO,ticket.size).encloses(r.get_rect()),"Counter clipped")
			var safe := Rect2(Vector2(8,15),window - Vector2(27,38))
			for dialog: DialogSheet in [settings,guest,invite,board]:
				dialog.fit(safe)
				var shown := Rect2(dialog.content.position,dialog.content.size * dialog.content.scale)
				check(safe.encloses(shown), "Dialog cropped")
				for item: Control in dialog.content.get_children():
					if item.visible:
						check(Rect2(Vector2.ZERO,dialog.content.size).encloses(item.get_rect()),"Dialog control cropped")
	print("%d multiplayer layouts, %d checks, %d failures" % [views,cases,errors])
	quit(int(errors > 0))
