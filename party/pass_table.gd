class_name PassTable
extends TableSession
## A table with no sockets. The array stays in entry order even when ranks change.
## A turn crosses three gates: handoff, one live ticket, then a settled result.

const TARGET := 100
const LIMIT := 500
var names := PackedStringArray(["", "", "", ""])
var count := 2
var waiting := false
var _hands: Array[PassHand] = []
var _eliminations := 0
var _started := 0


func prepare(first_name := "", rematch := false) -> void:
	leave()
	if not rematch:
		count = 2
		names = PackedStringArray([first_name, "", "", ""])
		goal = TARGET
		lives = true
		hard = false
	cooldown_ms = 0
	phase = Phase.LOBBY


func hosting() -> bool:
	return phase == Phase.LOBBY


func configure(target: int, use_lives: bool, hard_mode: bool, _delay_ms := 0) -> void:
	if phase != Phase.LOBBY or not TableRules.valid_goal(target) or target > LIMIT:
		return
	goal = target
	lives = use_lives
	hard = hard_mode
	changed.emit()


func begin() -> String:
	if phase != Phase.LOBBY or count < 2 or count > TableRules.CAPACITY or names.size() < count:
		return "Choose 2 to 4 players."
	var seats := TableRules.new()
	for i in count:
		var cleaned := Stakes.clean(names[i])
		if cleaned.is_empty():
			return "Enter a name for player %s." % (i+1)
		var error := seats.join(i+1, cleaned)
		if error:
			return error
		names[i] = cleaned
	rows = seats.rows
	var deck_seed := randi()
	for row: Dictionary in rows:
		var wallet := PassHand.new()
		wallet.deal(deck_seed, randi(), hard, lives, goal)
		wallet.bucks = Ledger.PRICE
		wallet.peak = Ledger.PRICE
		wallet.tickets = 0
		wallet.action.connect(_sync_hand)
		wallet.update_seat(row)
		_hands.append(wallet)
	phase = Phase.PLAYING
	_started = Time.get_ticks_msec()
	_select(1)
	return ""


func _select(seat_id: int) -> void:
	id = seat_id
	nick = names[id-1]
	hand = _hands[id-1]
	waiting = true
	changed.emit()


func acknowledge() -> bool:
	if phase != Phase.PLAYING or not waiting:
		return false
	waiting = false
	_hands[id-1].active = true
	return true


func request_order(verb: String) -> bool:
	if phase != Phase.PLAYING or waiting or winner or verb not in ["trade", "buy1"]:
		return false
	var sold := hand.buy(1) if verb == "buy1" else hand.trade() > 0
	if sold:
		_sync_hand(verb)
		shop_settled.emit(verb, true)
	return sold


func _sync_hand(_verb: String) -> void:
	var row := mine()
	hand.update_seat(row)
	if hand.hearts == 0 and not row.out:
		_eliminations += 1
		row.out = _eliminations
	if hand.earned >= goal:
		winner = id
	elif rows.size() - _eliminations == 1:
		winner = _following()
	if winner:
		elapsed = maxi(1,ceili((Time.get_ticks_msec() - _started)*.001))
	changed.emit()


func _following() -> int:
	for offset in rows.size()-1:
		var index := (id + offset) % rows.size()
		if not rows[index].out:
			return index+1
	return 0


func next_name() -> String:
	var next := _following() if not winner and id else 0
	return names[next-1] if next else ""


func settled() -> bool:
	return phase == Phase.PLAYING and not waiting and hand.card != null and not hand.playing()


func advance() -> bool:
	if not settled():
		return false
	_hands[id-1].active = false
	hand.card = null
	hand.update_seat(mine())
	if winner:
		phase = Phase.FINAL
		changed.emit()
	else:
		_select(_following())
	return true


func leave() -> void:
	for wallet in _hands:
		wallet.active = false
		wallet.action.disconnect(_sync_hand)
	_hands.clear()
	_eliminations = 0
	waiting = false
	rows = []
	id = 0
	nick = ""
	hand = null
	phase = Phase.OFF
	winner = 0
	elapsed = 0
