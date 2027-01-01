extends SceneTree
## Rules, input constraints, and a real host with three local WebSocket clients.

var issues := 0
var checks := 0
var seats: Array[TableSession] = []
var relay := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		issues += 1
		push_error(why)


func wait_for(condition: Callable, why: String, seconds := 3.0) -> bool:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while not condition.call() and Time.get_ticks_msec() < limit:
		await process_frame
	var ok := bool(condition.call())
	check(ok, why)
	return ok


func rules() -> void:
	for attempt in 20:
		var room := RoomCode.web_code()
		check(RoomCode.is_browser_code(room) and not RoomCode.is_tab_code(room)
				and RoomCode.address_for(room).is_empty(), "Unambiguous web room")
		check(RoomCode.is_tab_code(RoomCode.web_code(true)), "Test tabs use their own format")
	check(not RoomCode.is_browser_code("??A3245") and not RoomCode.is_browser_code("AAAAAAA1"), "Invalid web ID")
	check(RoomCode.invitation_parts("ABC234") == {"code":"ABC234","nick":""}, "Scan must prompt for a name")
	check(RoomCode.invitation_parts("ABC234.Mia%20J") == {"code":"ABC234","nick":"Mia J"}, "Browser hand-off preserves a typed name")
	for ip in ["192.168.2.30","192.168.0.1","10.3.19.27","172.16.8.4","172.31.255.255","100.80.2.5","169.254.2.4"]:
		for salt in [0, 243, 16383, 4294967295]:
			var code := RoomCode.for_ip(ip, salt)
			check(not code.contains(" ") and RoomCode.address_for(RoomCode.compact(code.to_lower())) == ip, ip)
	check(RoomCode.compact(" abc 2-34 ") == "ABC234", "Accept a copied legacy code without displaying spaces")
	for address in ["","::1","8.8.8.8","100.128.1.1","172.32.1.1","172.15.1.1","192.169.1.1"]:
		check(RoomCode.for_ip(address, 8).is_empty(), "Refuse non-local address")
	for code in ["0", "OI0-123", "1234", "192.168.0.1", "GOOGLE"]:
		check(RoomCode.address_for(code).is_empty(), "Malformed code")
	for proposal in ["kiss the air", "Give a smooch", "Sing like a bass player!", "Pass the class.","Do five push-ups.", "Laugh at midnight", "Spin around"]:
		check(Stakes.check(proposal) == "", "Unexpected filter for " + proposal)
	for proposal in ["", "x ", "nudes please", "f.u.c.k around", "Go f u c k", "SEXXX please", "DRINK BLEACH", "kill yourself", "try sh1t", "x ".repeat(40), "dance ".repeat(30), "try sh!t", "try f*ck", "try shit!!!", "go WWW.example.org"]:
		check(Stakes.check(proposal) != "", "Missing filter for " + proposal)
	check(Stakes.check("do ".repeat(39).strip_edges()) == "", "Allow 39 words")
	check(Stakes.check("f*ck") == Stakes.CLEANER, "Single blocked words get the filter message")
	check(Stakes.name_error("slim_shady") == "" and Stakes.name_error("abcdefghijk") != "", "Name boundary")
	for value in [9.0, 9.5, 10.0, 99.0, 99.5, 100.0]:
		check(is_equal_approx(NumberReel.rotation_at(value,100),clampf(value-99,0,1)), "Carry hundreds")
		check(is_equal_approx(NumberReel.rotation_at(value,10),clampf(value-9,0,1) if value < 99 else value-90), "Carry tens")
	var test_rules := TableRules.new()
	check(test_rules.join(1, "Mia") == "" and test_rules.join(7,"Ace") == "", "First two seats")
	check(test_rules.join(4,"ace") != "", "Reject duplicate name")
	check(test_rules.ready(1, true) and not test_rules.start(), "Wait for all")
	check(not test_rules.ready(999, true), "Unknown seat")
	check(test_rules.ready(7, true) and test_rules.start(), "Start ready table")
	check(TableRules.place(TableRules.ranked(test_rules.rows),1) == 1, "Shared position on tied balances")
	check(not test_rules.command(7,"bank") and not test_rules.command(7, "land"), "Bank and settle need a roll")
	check(test_rules.command(7, "scratch") and test_rules.command(7, "spin"), "Start roll")
	var during := TableRules.lookup(test_rules.snapshot().rows, 7)
	check(during.spinning and during.total == 0 and during.last == 0, "No early score")
	check(not test_rules.command(7, "spin") and not test_rules.command(7, "bank"), "Lock active roll")
	check(test_rules.command(7,"land") and not test_rules.command(7,"land"), "One settle")
	check(TableRules.valid_table(test_rules.snapshot(), 1), "Valid packet")
	check(not TableRules.valid_table({"rows":[1]}, 1), "Malformed packet")
	var bad := test_rules.snapshot()
	bad.rows[0].bucks = 3000000
	check(not TableRules.valid_table(bad, 1), "Over-limit counter")
	check(not TableRules.valid_deal({"deck":-1,"seed":5}), "Reject invalid deck")
	for hard in [false, true]:
		for gap in range(1, 9):
			var sample := MatchHand.new()
			sample.deal(14, 42, hard)
			sample.scratch()
			sample.card.target = 12
			sample.card.total = 12 - gap
			sample.card.last = 1
			sample.card.rolls = 3
			var blocked: bool = hard and gap <= 6
			check(sample.bank_locked() == blocked, "Lock gap " + str(gap))
			check(sample.cash_out() != blocked, "Enforce lock on all commands")
	var hard_hand := MatchHand.new()
	hard_hand.deal(1, 3, true)
	hard_hand.scratch()
	hard_hand.card.target = 5
	check(hard_hand.bank_locked(), "Lock short targets immediately")
	check(not test_rules.command(7,"finish"), "Can't submit a win directly")
	for id in [1,7]:
		var hand: MatchHand = test_rules.hands[id]
		hand.points = 0
		hand.bucks = 496
		hand.card = Ticket.new(16)
		hand.card.total = 3
	check(test_rules.command(7,"bank") and not test_rules.finished, "Pending points do not win")
	check(test_rules.order(7,"trade",1), "Trade over the goal")
	check(test_rules.winner == 7 and test_rules.elapsed >= 1, "First to cross wins")
	check(TableRules.dare_recipients(test_rules.rows,7) == PackedStringArray(["Mia"]), "Two seats, one dare recipient")
	check(not test_rules.command(1, "bank"), "Late score must not change winner")
	check(TableRules.valid_table(test_rules.snapshot(), 1), "A score above 500 is valid")
	rescue_rules()
	custom_rules()
	shop_rules()


func custom_rules() -> void:
	var rule := TableRules.new()
	for id in [1,2]:
		rule.join(id, "Seat" + str(id))
		rule.ready(id, true)
	for goal in [0, 49, 51, 751]:
		rule.configure(goal, false, true)
		check(rule.goal == 500 and rule.revision == 0, "Invalid goals ignored")
	rule.configure(100, false, false)
	check(not rule.start(), "Rule change requires a new vote")
	rule.ready(1,true)
	rule.ready(2,true)
	rule.ready(1,false)
	check(not rule.start(), "Can't start during an edit")
	rule.ready(1,true)
	check(rule.start(), "Change stakes and deal")
	rule.configure(500, true, true)
	var hand: MatchHand = rule.hands[2]
	check(not hand.hard and not hand.lives and rule.goal == 100, "Settings locked during the race")
	hand.tickets = 1
	for rescue in 5:
		check(rule.command(2,"scratch") and rule.command(2,"spin"), "Another rescue")
		hand.card.target = 4
		hand.pending = 5
		check(rule.command(2,"land") and hand.tickets == 1 and hand.hearts == 3 and not rule.finished,
				"Lives off always grants one ticket")
		rule.command(2,"next")
	hand.points = 0
	hand.bucks = 94
	rule.command(2,"scratch")
	hand.card.total = 3
	check(rule.command(2,"bank") and hand.can_win_trade() and not rule.finished, "Offer trade to win")
	check(rule.order(2,"trade",1) and rule.finished and rule.winner == 2 and hand.bucks == 100
			and hand.tickets == 0, "Exact goal wins on a manual trade")
	check(not rule.order(2,"buy1",2), "Can't spend after the win")


func rescue_rules() -> void:
	var rule := TableRules.new()
	for n in [1,2,3]:
		rule.join(n, "P" + str(n))
		rule.ready(n, true)
	rule.start()
	var paid: MatchHand = rule.hands[1]
	paid.bucks = 6
	paid.points = 0
	paid.tickets = 0
	paid.card = Ticket.new(7)
	paid.card.total = 2
	check(rule.command(1,"bank") and paid.bucks == 6 and paid.points == 2 and paid.hearts == 3 and paid.tickets == 0,
			"Funds sufficient after a trade preserve the heart and wait for the shop")
	check(not rule.order(1,"buy1",1) and paid.bucks == 6 and paid.points == 2,
			"Do not spend points directly")
	check(rule.order(1,"trade",2) and paid.bucks == 10 and paid.points == 0, "Exchange all points")
	check(rule.order(1,"buy1",3) and paid.bucks == 0 and paid.tickets == 1, "Buy one ticket manually")
	for n in [2,3]:
		var hand: MatchHand = rule.hands[n]
		hand.bucks = 4
		hand.points = 2
		hand.tickets = 1
		for h in [2,1,0]:
			check(rule.command(n,"scratch") and rule.command(n,"spin"), "Use last ticket")
			hand.card.target = 1
			hand.pending = 4
			check(rule.command(n,"land") and hand.hearts == h and hand.bucks == 4, "One heart per rescue")
			check(hand.tickets == int(h>0), "Exactly one ticket while alive")
			if h > 0:
				check(rule.command(n,"next") and not rule.command(n,"next"), "No duplicate rescue")
		check(not rule.command(n,"next") and not rule.command(n,"scratch"), "Out means out")
		check(not rule.order(n,"trade",1), "Eliminated players cannot trade")
		check(rule.finished == (n == 3), "Continue while two players remain")
	check(rule.winner == 1, "Last survivor wins")
	check(TableRules.dare_recipients(rule.rows,rule.winner) == PackedStringArray(["P2","P3"]), "Eliminated seats take the same dare")
	check(TableRules.ranked(rule.rows)[-1].id == 2, "First elimination is last")
	check(TableRules.place(TableRules.ranked(rule.rows),2) == 3, "Eliminated players cannot tie the survivor")
	check(TableRules.valid_table(rule.snapshot(), 1), "Complete elimination packet")


func shop_rules() -> void:
	for wait in [0, 500, 1000, 5000]:
		var rule := TableRules.new()
		check(rule.cooldown_ms == 1000, "One second default")
		for n in [1, 2, 3]:
			rule.join(n, "P" + str(n))
			rule.ready(n,true)
		for invalid in [-1, 25, 6500]:
			rule.configure(500, true, false, invalid)
			check(rule.revision == 0 and rule.can_deal(), "Invalid pause ignored")
		rule.configure(500, true, false, wait)
		check(rule.can_deal() == (wait == 1000), "Changing only cooldown resets votes")
		for n in [1,2,3]:
			rule.ready(n,true)
		rule.start()
		var now := Time.get_ticks_msec()
		var host: MatchHand = rule.hands[1]
		var guest: MatchHand = rule.hands[2]
		host.points = 30
		guest.points = 5
		check(rule.order(1, "trade", 1, now) and rule.remaining_ms(now) == 0, "Trade cannot close shop")
		check(not rule.order(1, "buy2", 2, now) and not rule.order(1, "buy1", 3, now), "Reject invented or skipped orders")
		check(rule.order(1,"buy5",2,now) and host.bucks == 10 and host.tickets == 10, "One group of five")
		check(not rule.order(1,"buy5",2,now) and rule.purchases == 1, "One charge per serial")
		check(rule.remaining_ms(now) == wait, "Full cooldown after purchase")
		check(rule.order(2,"trade",1,now) and guest.points == 0 and guest.bucks == 10, "Can trade during cooldown")
		check(rule.order(2,"buy1",2,now) == (wait == 0), "Simultaneous guest order")
		if wait:
			check(guest.bucks == 10 and guest.tickets == 5, "Rejected guest loses nothing")
			check(not rule.order(1,"buy1",3,now+wait-1) and host.bucks == 10, "Host also has to wait")
			check(rule.remaining_ms(now+wait-1) == 1, "Rejects never extend cooldown")
			check(rule.order(2,"buy1",3,now+wait), "Client may buy at the boundary")
		check(guest.bucks == 0 and guest.tickets == 6 and rule.purchases == 2, "One purchase by each")
		var malformed := rule.snapshot()
		malformed.remaining = wait + 1
		check(not TableRules.valid_table(malformed, 1), "Reject corrupt timer")
		var third: MatchHand = rule.hands[3]
		third.tickets = 1
		rule.command(3,"scratch")
		rule.command(3,"spin")
		third.card.target = 5
		third.pending = 5
		check(not rule.order(3,"trade",1), "Cannot trade before landing")
		rule.command(3,"land")
		check(third.points == 10 and third.bucks == 0 and third.hearts == 3 and third.tickets == 0,
				"Exact hit leaves points unspent even if shop is busy")


func _host(s: TableSession, nick: String) -> bool:
	if not relay:
		return s.host(nick, "127.0.0.1") == ""
	if s.host(nick, "", true) != "":
		return false
	return await wait_for(func(): return s.phase == TableSession.Phase.LOBBY, "Relay connected")


func match_over_loopback() -> void:
	var h := seats[0]
	check(await _host(h, "Ace"), "Host loopback")
	var names := ["Ace", "Mia", "Sol", "Max"]
	for i in range(1,4):
		check(seats[i].join(names[i], h.code, true) == "", "Join queue")
	if not await wait_for(func(): return seats.all(func(s): return s.rows.size() == 4), "Four seats connected"):
		return
	for s in seats:
		check(s.propose("Sing for " + s.nick) == "", "Submit stakes")
	if not await wait_for(h.ready_to_start, "Host ready"):
		return
	h.configure(500, true, true, 0)
	if not await wait_for(func(): return seats.all(func(s): return s.hard and s.cooldown_ms == 0 and not s.mine().ready), "Rules reset readiness"):
		return
	seats[2].configure(50, false, false)
	check(seats[2].hard and h.hard, "Guests can't switch mode")
	for s in seats:
		check(s.propose("Sing for " + s.nick) == "", "Reconfirm changed rules")
	if not await wait_for(h.ready_to_start, "Host ready in Hard Mode"):
		return
	seed(12345)
	check(h.start(), "Start table")
	if not await wait_for(func(): return seats.all(func(s): return s.phase == TableSession.Phase.PLAYING), "Deal delivered"):
		return
	var targets := h.hand.deck.duplicate()
	targets.sort()
	for s in seats:
		var sorted := s.hand.deck.duplicate()
		sorted.sort()
		check(sorted == targets, "Everyone received the same five targets")
		check(s.reveals.is_empty() and not "Sing for" in JSON.stringify(h._rules.snapshot()), "No proposal in public state")
	var player := seats[1]
	player.link.send(1, {"kind":"reveal", "line":"A premature reveal"})
	player.link.send(1, {"kind":"act","verb":"bank","points":200,"bucks":999})
	player.hand.scratch()
	player.hand.roll()
	if not await wait_for(func(): return TableRules.lookup(h.rows, player.id).spinning, "Other seat sees spin"):
		return
	var row := TableRules.lookup(h.rows, player.id)
	check(h.reveals.is_empty(), "Reject early reveals")
	check(row.points == 0 and row.total == 0 and row.tickets == 4, "Reject forged score")
	player.hand.land()
	var actual := player.hand
	check(actual.hard, "Hand uses host setting")
	var guard := 0
	while not actual.finished() and guard < 4000:
		guard += 1
		if relay:
			# Stay under the production relay's burst limit while testing.
			await create_timer(0.13).timeout
			if not player.at_stakes():
				check(false, "Disconnected during relay race")
				return
		if not actual.playing() and (actual.tickets == 0 or actual.can_win_trade()):
			var order := "trade" if actual.points else "buy1"
			if not player.request_order(order) or not await wait_for(func(): return player.shop_pending == "", "Shop receipt"):
				check(false, "Order confirmation failed")
				return
			continue
		if not actual.card:
			actual.scratch()
		if not actual.playing():
			actual.dismiss_result()
		elif actual.card.total and not actual.bank_locked() and actual.card.gap() <= 10:
			actual.cash_out()
		else:
			actual.roll()
			actual.land()
		if guard % 8 == 0:
			await process_frame
	check(actual.bucks >= 500 and actual.rounds() > MatchHand.COUNT, "Buy tickets until 500")
	if actual.bucks < 500:
		print("Race ended with ",actual.points, " points, ",actual.bucks," bucks, ",actual.hearts, " hearts")
		return
	if not await wait_for(func(): return seats.all(func(s): return s.phase == TableSession.Phase.FINAL), "Results delivered"):
		return
	await wait_for(func(): return seats.all(func(s): return s.reveals.size() == 4), "Postgame exchange")
	for s in seats:
		check(s.rows == h.rows and s.elapsed == h.elapsed, "Consistent ranking and time")
		check(s.mine().points == s.hand.points and s.mine().bucks == s.hand.bucks, "Host replay matched")
		check(s.winner == player.id and TableRules.lookup(s.rows,player.id).bucks >= 500, "First over 500")
		check(s.reveals.get(s.winner) == "Sing for Mia", "Winning reveal")
		var recipients := TableRules.dare_recipients(s.rows,s.winner)
		recipients.sort()
		check(recipients == PackedStringArray(["Ace","Max","Sol"]), "Every nonwinner gets the dare")
		check(s.reveals.get(1) == "Sing for Ace", "Losing reveal")
	h.leave()
	await wait_for(func(): return not player.link.is_processing(), "Guest releases socket after finish")
	check(player.phase == TableSession.Phase.FINAL and player.reveals.size() == 4, "Read results after host leaves")
	print("Four peers. Hard Mode. First to 500 confirmed after %d tickets." % actual.rounds())


func simultaneous_shoppers() -> void:
	# Deterministic funds, real ordered WebSocket delivery and host decisions.
	var host := seats[0]
	var a := seats[1]
	var b := seats[2]
	var table := [host,a,b]
	check(await _host(host, "Host"), "Open a shared shop")
	a.join("Jin",host.code,true)
	b.join("Lou",host.code,true)
	if not await wait_for(func(): return table.all(func(s): return s.rows.size() == 3), "Shop lobby"):
		return
	for seat: TableSession in table:
		seat.propose("Draw a star")
	if not await wait_for(host.ready_to_start, "Buyers ready") or not host.start():
		return
	if not await wait_for(func(): return table.all(func(s): return s.at_stakes()), "Shop players seated"):
		return
	for seat: TableSession in table:
		seat.hand.bucks = 60
		seat.hand.points = 5
		var authoritative: MatchHand = host._rules.hands[seat.id]
		authoritative.bucks = 60
		authoritative.points = 5
		authoritative.update_seat(TableRules.lookup(host._rules.rows,seat.id))
	var receipts := []
	for buyer: TableSession in [a,b]:
		buyer.shop_settled.connect(func(verb,ok): receipts.append([verb,ok]))
	check(a.request_order("buy5") and b.request_order("buy5"), "Simultaneous unconfirmed buys")
	check(not a.request_order("buy5") and a.hand.bucks == 60, "Double tap has no speculative charge")
	if not await wait_for(func(): return receipts.size() == 2, "Both buyers get receipts"):
		return
	check(receipts.count(["buy5",true]) == 1 and receipts.count(["buy5",false]) == 1, "Exactly one accepted")
	check(host._rules.purchases == 1 and a.hand.bucks+b.hand.bucks == 70, "Only one debit")
	check(a.hand.tickets+b.hand.tickets == 15, "Only five new tickets")
	for seat: TableSession in table:
		check(seat.shop_wait_ms() > 0 and not seat.request_order("buy1"), "Shop paused across all seats")
		check(seat.hand.tickets == seat.mine().tickets and seat.hand.bucks == seat.mine().bucks, "Wallet confirmed")
	check(a.request_order("trade"), "A guest can exchange points while tickets are locked")
	await wait_for(func(): return a.shop_pending == "", "Trade receipt during pause")
	check(a.hand.points == 0 and a.hand.bucks in [20,70], "Trade charged once")
	check(host.request_order("trade") and host.hand.bucks == 70, "Immediate host receipt")
	var opened_at := host._opens_at
	host.hand.scratch()
	check(opened_at >= host._opens_at and host._rules.purchases == 1, "Unrelated updates don't extend waits")
	await wait_for(func(): return table.all(func(s): return s.shop_wait_ms() == 0), "No update needed to reopen")
	check(host.request_order("buy1") and host.hand.tickets == 5, "Host buys when timer ends")
	await wait_for(func(): return a._sales == 2 and b._sales == 2, "Second sale reaches all guests")
	check(host.hand.playing() and host.hand.card.total == 0, "Keep active ticket through a purchase")
	for seat: TableSession in table:
		seat.leave()
	await process_frame
	check(host.shop_wait_ms() == 0 and a.shop_pending == "", "Fresh room starts with a fresh timer")


func drops() -> void:
	var host := seats[0]
	var guest := seats[1]
	check(await _host(host, "A"), "Reopen socket")
	guest.join("B", host.code, true)
	if not await wait_for(func(): return guest.phase == TableSession.Phase.LOBBY, "Guest joined"):
		return
	guest.leave()
	if not await wait_for(func(): return host.rows.size() == 1, "Lobby seat freed"):
		return
	guest.join("B", host.code, true)
	if not await wait_for(func(): return guest.phase == TableSession.Phase.LOBBY, "Rejoin"):
		return
	host.propose("Draw a cat")
	guest.propose("Draw a dog")
	if not await wait_for(host.ready_to_start, "Ready after rejoin"):
		return
	host.start()
	if not await wait_for(func(): return guest.at_stakes(), "Start after rejoin"):
		return
	guest.leave()
	await wait_for(func(): return host.phase == TableSession.Phase.OFF and host.reveals.is_empty(), "Drop cancels match without dare")


func run() -> void:
	relay = "--relay" in OS.get_cmdline_user_args()
	if relay:
		ProjectSettings.set_setting(RoomRelay.SETTING, "ws://127.0.0.1:8797")
	rules()
	for i in 4:
		var s := TableSession.new()
		seats.append(s)
		root.add_child(s)
	await match_over_loopback()
	for s in seats:
		s.leave()
	await process_frame
	await simultaneous_shoppers()
	await drops()
	for s in seats:
		s.leave()
		s.queue_free()
	await process_frame
	print("%d multiplayer checks, %d failures" % [checks, issues])
	quit(int(issues > 0))
