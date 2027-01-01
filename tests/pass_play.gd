extends SceneTree
## Deterministic handoffs. Force just the rolled face, never a balance change.

var table := PassTable.new()
var checks := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		push_error(note)
		failed += 1


func _deal(players: int, lives := true, hard := false, goal := 100) -> void:
	table.prepare()
	table.names = PackedStringArray(["Ada","Rey","Noor","Ash"])
	table.count = players
	table.configure(goal,lives,hard)
	check(table.begin() == "", "Begin a local match")
	check(table.goal == goal and table.lives == lives and table.hard == hard,"Apply match settings")
	check(table.id == 1 and table.waiting and table.next_name() == "Rey","First handoff")
	check(table.rows.all(func(r):return r.bucks == 10 and r.tickets == 0 and r.score == 0),"Equal start")


func _open(seat: int, target: int) -> void:
	check(table.id == seat and table.waiting,"Stay in entry order")
	check(not table.hand.scratch() and not table.request_order("buy1"),"Handoff locks spending")
	check(table.acknowledge() and not table.acknowledge(),"One acknowledgement")
	check(not table.request_order("buy5") and not table.hand.buy(5),"Never a bundle")
	if not table.hand.tickets:
		if table.hand.bucks < 10:
			check(table.request_order("trade"),"Exchange before buying")
		check(table.request_order("buy1"),"Buy a single ticket")
	check(not table.request_order("buy1") and table.hand.tickets == 1,"No second purchase")
	table.hand.deck = [target]
	check(table.hand.scratch() and table.hand.card.target == target,"Open a ticket")
	check(not table.advance() and not table.hand.scratch(),"One live ticket")
	check(not table.request_order("buy1") and not table.request_order("trade"),"No mid-run shop")


func _land(pips: int) -> void:
	var hand := table.hand
	check(hand.roll() in range(1,7) and hand.roll() == 0 and not hand.cash_out(),"One pending roll")
	hand.pending = pips
	check(hand.land() and not hand.land(),"Roll lands once")


func _advance() -> void:
	var old := table.hand
	check(table.settled() and not old.dismiss_result(),"Only table can settle a turn")
	check(not old.scratch() and not table.request_order("buy1"),"No purchases on receipt")
	check(table.advance() and not table.advance(),"Advance once")
	check(not old.card and not old.scratch() and not old.buy(1),"Previous seat cannot act")


func _run() -> void:
	root.add_child(table)
	table.prepare("   Ada ")
	table.configure(25,false,true)
	table.configure(525,false,true)
	table.configure(75+3,false,true)
	check(table.goal == 100 and table.lives and not table.hard,"Enforce 50..500 in 25s")
	check(table.begin() != "","Empty name")
	table.names[1] = "aDA"
	check(table.begin() != "","Case-insensitive duplicates")
	table.names[1] = "R!"
	check(table.begin() != "","Invalid name")
	_deal(4,true,false,500)
	for seat in range(1,5):
		_open(seat,17)
		_land(6)
		check(table.hand.cash_out(),"Bank")
		check(table.mine().score == 6 and table.mine().points == 6,"Award once")
		check(table.mine().hearts == 3 and not table.hand.tickets,"Purchasing power includes points")
		_advance()
	_open(1,12)
	check(table.mine().bucks == 2 and table.mine().score == 6 and table.mine().points == 0,"Trade keeps score")
	check(table.rows[1].points == 6 and table.rows[1].bucks == 0,"Isolated wallet")
	_land(6)
	_land(6)
	check(table.mine().score == 30 and table.mine().points == 24,"Perfect pays double")
	check(TableRules.ranked(table.rows)[0].id == 1,"Rank by cumulative points")
	_advance()
	check(table.id == 2 and table.next_name() == "Noor","Wrap around")
	_deal(2,false,true,50)
	_open(1,11)
	_land(5)
	check(table.hand.bank_locked() and not table.hand.cash_out(),"Hard mode locks at exactly six")
	_land(6)
	_advance()
	_open(2,4)
	_land(6)
	check(table.hand.tickets == 1 and table.hand.hearts == 3,"Free replacement without lives")
	_advance()
	_open(1,14)
	_land(6)
	check(not table.hand.bank_locked(),"Can still bank at eight")
	_land(6)
	_land(2)
	check(table.mine().score == 50 and table.winner == 1 and table.mine().points == 28,"Win on total earned")
	_advance()
	check(table.phase == TableSession.Phase.FINAL and not table.acknowledge(),"Final locks board")
	table.prepare("",true)
	check(table.names[1] == "Rey" and table.goal == 50 and not table.lives and table.hard,"Rematch retains options")
	check(not table.winner and table.rows.is_empty(),"Rematch clears results")
	_deal(3)
	for cycle in 3:
		for seat in range(1,4):
			_open(seat,4)
			_land(5 if seat == 1 else 4)
			if seat == 1:
				check(table.hand.hearts == 2-cycle and table.hand.tickets == int(cycle<2),"One heart per rescue")
			_advance()
	check(table.id == 2 and table.next_name() == "Noor","Skip eliminated seats")
	check(table.rows[0].out and table.rows[0].tickets == 0,"Eliminated seat gets no ticket")
	_deal(2)
	for cycle in 3:
		_open(1,4)
		_land(6)
		_advance()
		if cycle < 2:
			_open(2,5)
			_land(5)
			_advance()
	check(table.winner == 2 and table.phase == TableSession.Phase.FINAL,"Last survivor wins")
	check(TableRules.ranked(table.rows)[0].id == 2,"Eliminated players rank last")
	table.leave()
	check(table.rows.is_empty() and not table.hand and table.phase == TableSession.Phase.OFF,"Discard local state")
	print("Pass & Play: %s checks, %s failures" % [checks,failed])
	quit(int(failed > 0))
