extends SceneTree
## Planning estimates, not telemetry. Vary only the rule and player count.
## Allow 3.25 s per ticket for scratch, reading and navigation, plus 1.35 s
## per roll, 2.0 s to open the shop and trade, 1.0 s to buy a bundle.
## No holds or interruptions. Excludes contested purchases.

const SAMPLES := 500


func _initialize() -> void:
	seed(233816)
	for hard in [false,true]:
		for players in [2,4]:
			var goal := MatchHand.HARD_GOAL if hard else MatchHand.DEFAULT_GOAL
			var times: Array[float] = []
			for trial in SAMPLES:
				var deck_seed := randi()
				var races: Array = []
				for i in players:
					races.append(_race(deck_seed,randi(),hard,goal))
				races.sort_custom(func(a,b): return a.seconds < b.seconds)
				var alive: int = players
				for run in races:
					if run.out:
						alive -= 1
					if not run.out or alive == 1:
						times.append(run.seconds)
						break
			times.sort()
			print("players=%d hard=%s goal=%d   25/50/75 percentiles in seconds: %d / %d / %d" % [
				players, hard, goal, times[125], times[250], times[375]])
	quit()


func _race(deck_seed: int, roll_seed: int, hard: bool, goal: int) -> Dictionary:
	var hand := MatchHand.new()
	hand.deal(deck_seed, roll_seed, hard, true, goal)
	var seconds := 0.0
	while not hand.finished() and seconds < 3600:
		hand.scratch()
		seconds += 3.25
		while hand.playing():
			if hand.card.total > 0 and not hand.bank_locked() and hand.card.gap() <= (10 if hard else 4):
				hand.cash_out()
				break
			hand.roll()
			hand.land()
			seconds += 1.35
		if not hand.finished() and (hand.tickets == 0 or hand.can_win_trade()):
			hand.trade()
			seconds += 2.0
			if not hand.finished():
				hand.buy(5 if hand.bucks >= Ledger.PRICE * 5 else 1)
				seconds += 1.0
		hand.dismiss_result()
	return {"seconds":seconds,"out":hand.hearts == 0}
