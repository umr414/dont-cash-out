extends SceneTree
## Test the actual gameplay code, including interruption and last-good backup recovery.

var failed := 0
var cases := 0


func check(ok: bool, reason: String) -> void:
	cases += 1
	if not ok:
		push_error(reason)
		failed += 1


func _initialize() -> void:
	test_cards()
	test_shop()
	test_saves()
	test_preferences()
	print("%d rule checks, %d failures" % [cases, failed])
	quit(int(failed > 0))


func test_cards() -> void:
	var l := Ledger.new()
	l.rng.seed = 593
	var seen := {}
	var outcomes := {}
	check(not l.cash_out() and l.roll() == 0, "Play needs a ticket")
	for i in 5000:
		l.tickets = 2
		check(l.scratch() and l.tickets == 1, "First stroke spends exactly one")
		var n := l.card.target
		check(n >= 4 and n <= 25 and l.card.total == 0, "Fresh target out of range")
		seen[n] = true
		check(not l.scratch() and l.card.target == n and l.tickets == 1, "Ticket is locked")
		check(not l.cash_out() and not l.dismiss_result(), "Cannot quit at zero")
		var start := l.points
		while l.playing():
			var old := l.card.total
			var face := l.roll()
			check(face >= 1 and face <= 6 and old + face == l.card.total, "Face must match gain")
			check(not l.scratch(), "No overlap, even if there is an extra ticket")
			if i % 2 and l.card.gap() <= 4 and l.playing():
				check(l.cash_out(), "Cash out once")
		var won := l.card.total if l.card.total < n else (n * 2 if l.card.total == n else 0)
		outcomes[l.card.outcome] = true
		check(l.points == start + won and l.earned == l.points, "Wrong payout")
		check(l.rounds() == i + 1, "One entry per ticket")
		check(not l.cash_out() and l.roll() == 0 and l.points == start + won, "Cannot collect twice")
		var loaded := Ledger.restore(l.snapshot())
		check(loaded != null and not loaded.playing() and loaded.points == l.points, "Paid outcome survives reload")
		check(l.dismiss_result() and not l.dismiss_result() and l.card == null, "Clear one receipt")
	check(seen.size() == 22 and outcomes.size() == 3, "Reach all outcomes and all targets")
	check(l.best <= 50 and l.best > 25, "Perfect can beat any regular cash out")
	for target in range(1, 26):
		for total in range(target):
			for face in range(1, 7):
				var t := Ticket.new(target)
				for j in total:
					t._apply(1)
				t._apply(face)
				var expected := Ticket.Outcome.OPEN
				if total + face >= target:
					expected = Ticket.Outcome.PERFECT if total + face == target else Ticket.Outcome.BUST
				check(t.outcome == expected and Ticket.restore(t.snapshot()) != null, "Every possible landing")


func test_shop() -> void:
	var l := Ledger.new()
	check(not l.free_ticket() and not l.buy(1) and l.trade() == 0, "No free inventory while solvent")
	l.tickets = 0
	l.points = 4
	l.earned = 4
	check(l.needs_free_ticket() and l.free_ticket() and l.tickets == 1, "No dead end")
	check(l.scratch() and not l.free_ticket(), "No free card while playing")
	var target := l.card.target
	l.points = 500
	l.earned = 500
	check(l.trade() == 1000 and l.points == 0 and l.bucks == 1000, "Trade all")
	check(l.peak == 1000 and l.trade() == 0, "Milestone saved and trade idempotent")
	check(not l.buy(-1) and not l.buy(0) and not l.buy(99), "Reject invalid amounts")
	check(l.buy(1) and l.buy(5) and l.bucks == 940 and l.tickets == 6, "Shop prices")
	check(l.peak == 1000 and l.card.target == target and not l.scratch(), "Shop cannot reset the active ticket")
	l.card = null
	l.tickets = 0
	l.points = 5
	l.bucks = 0
	check(not l.free_ticket() and l.trade() == 10 and l.buy(1), "Exchange before buying")
	check(not l.buy(5) and l.tickets == 1, "No overdraw")
	l.bucks = 1000
	l.points = 10
	check(l.trade() == 20 and l.peak == 1020 and l.scratch(), "Continue after milestone")


func test_saves() -> void:
	var store := WalletStore.new("user://test-wallet-%d.json" % Time.get_ticks_usec())
	var l := store.open()
	l.rng.seed = 940
	l.toggle_sound()
	check(l.scratch(), "First scratch saved")
	var a := store.open()
	check(a.playing() and a.tickets == 2 and a.card.target == l.card.target and not a.sound, "Save scratch and settings")
	l.roll()
	var b := store.open()
	check(b.snapshot() == l.snapshot(), "Saved before die lands")
	var damage := FileAccess.open(store.path, FileAccess.WRITE)
	damage.store_string('{"v": 1,"bucks":-1}')
	damage.close()
	var restored := store.open()
	check(restored.snapshot() == a.snapshot(), "Fallback on invalid save")
	var snapshot := l.snapshot()
	snapshot.card.target = 26
	check(Ledger.restore(snapshot) == null, "Reject malformed target")
	snapshot = l.snapshot()
	snapshot.card.last = 3.5
	check(Ledger.restore(snapshot) == null, "Reject fractional face")
	for suffix in ["", ".previous"]:
		if FileAccess.file_exists(store.path + suffix):
			DirAccess.remove_absolute(store.path + suffix)


func test_preferences() -> void:
	var store := WalletStore.new("user://test-preferences-%d.json" % Time.get_ticks_usec())
	var l := store.open()
	check(not l.seen_help and l.music == 80 and not l.dark, "Fresh saves use light mode and 80 percent music")
	check(l.halftone, "Fresh saves use full-color halftones")
	l.finish_intro()
	l.earned = 300
	l.best = 20
	l.bucks = 113
	l.peak = 1200
	l.points = 32
	l.cashouts = 16
	l.perfects = 3
	l.busts = 9
	l.scratch()
	l.set_level("effects",55)
	l.set_level("music",13)
	l.set_level("gui_size",110)
	l.toggle_wobble()
	l.toggle_halftone()
	l.toggle_dark()
	var saved := store.open()
	check(saved.snapshot() == l.snapshot(), "Preferences and active ticket survive reload")
	check(saved.motion and not saved.ink_moves(), "The die still rolls when outlines are still")
	var legacy := saved.snapshot()
	for name in ["gui_size","music","effects","wobble","seen_help","halftone","dark"]:
		legacy.erase(name)
	legacy.motion = false
	legacy.sound = false
	var old := Ledger.restore(legacy)
	check(old.halftone, "Existing saves get color printing by default")
	check(not old.dark and saved.dark, "Light fallback without resetting saved dark mode")
	check(old.playing() and old.seen_help and not old.sound and not old.wobble, "Preserve v1 preferences")
	check(old.earned == 300 and old.peak == 1200 and old.gui_size == 100, "Preserve v1 balances")
	var bad := saved.snapshot()
	bad.effects = 700
	bad.music = -3
	bad.gui_size = "large"
	var fixed := Ledger.restore(bad)
	check(fixed.playing() and fixed.gui_size == 100 and fixed.effects == 100 and fixed.music == 0, "Validate preferences independently")
	l.reset_progress()
	var reset := store.open()
	check(not reset.card and reset.earned == 0 and reset.points == 0 and reset.bucks == 0, "Clear wallet and active ticket")
	check(reset.rounds() == 0 and reset.peak == 0 and reset.best == 0 and reset.tickets == 3, "Clear stats and restore three tickets")
	check(reset.gui_size == 110 and reset.music == 13 and reset.effects == 55 and not reset.wobble, "Retain preferences on reset")
	check(not reset.halftone and not saved.halftone, "Keep flat colors after reloading or resetting")
	check(not reset.seen_help, "Reset shows tutorial")
	check(reset.dark, "Reset keeps the local theme")
	var damage := FileAccess.open(store.path, FileAccess.WRITE)
	damage.store_string("{}")
	damage.close()
	check(store.open().snapshot() == reset.snapshot(), "Fallback after reset must never restore deleted progress")
	for suffix in ["", ".previous"]:
		if FileAccess.file_exists(store.path + suffix):
			DirAccess.remove_absolute(store.path + suffix)
