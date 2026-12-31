class_name MatchHand
extends Ledger
## Ticket commands replay on each seat. The host confirms shop orders first.
## A roll has one pending face, even when the player holds or taps to boost.

signal action(command: String)

const COUNT := 5
const DEFAULT_GOAL := 500
const HARD_GOAL := 250
const MIN_GOAL := 50
const MAX_GOAL := 750
const STEP := 25
const LIVES := 3
var hard := false
var lives := true
var goal := DEFAULT_GOAL
var hearts := LIVES
var receipt := ""
var deck: Array[int] = []
var pending := 0
var _targets := RandomNumberGenerator.new()


func deal(deck_seed: int, roll_seed: int, hard_mode: bool, use_lives := true, target := DEFAULT_GOAL) -> void:
	_targets.seed = deck_seed
	rng.seed = roll_seed
	hard = hard_mode
	lives = use_lives
	goal = target
	tickets = COUNT
	_shuffle_targets()


func _shuffle_targets() -> void:
	# Fair batches of targets, shuffled independently of ticket purchases.
	deck.clear()
	while deck.size() < COUNT:
		var value := _targets.randi_range(Ticket.MIN_TARGET, Ticket.MAX_TARGET)
		if value not in deck:
			deck.append(value)
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var value := deck[i]
		deck[i] = deck[j]
		deck[j] = value


func preferences(source: Ledger) -> void:
	wobble = source.wobble
	motion = source.motion
	halftone = source.halftone
	sound = source.sound


func scratch() -> bool:
	if card or tickets == 0 or finished():
		return false
	tickets -= 1
	receipt = ""
	if deck.is_empty():
		_shuffle_targets()
	card = Ticket.new(deck.pop_back())
	action.emit("scratch")
	return true


func roll() -> int:
	if pending or not playing():
		return 0
	pending = rng.randi_range(1, Ticket.SIDES)
	action.emit("spin")
	return pending


func land() -> bool:
	if not pending or not playing():
		return false
	card._apply(pending)
	pending = 0
	_commit_play()
	action.emit("land")
	return true


func cash_out() -> bool:
	if pending or bank_locked() or not super.cash_out():
		return false
	action.emit("bank")
	return true


func _commit_play() -> void:
	super._commit_play()
	# Check the whole spendable balance before issuing a rescue. A busy
	# shop never costs a heart and only the player decides when to trade.
	if not needs_free_ticket() or finished():
		return
	if not lives:
		tickets = 1
		receipt = "ONE FREE TICKET"
	else:
		hearts -= 1
		if hearts == 0:
			receipt = "OUT OF HEARTS"
		else:
			tickets = 1
			receipt = "RESCUE TICKET  −1 HEART"


func can_win_trade() -> bool:
	return not finished() and bucks + points * RATE >= goal


func apply_balance(row: Dictionary) -> void:
	# Only the receipt for our pending order can change this wallet.
	# Other table updates can be behind a locally animated roll.
	points = int(row.points)
	bucks = int(row.bucks)
	tickets = int(row.tickets)
	peak = maxi(peak, bucks)
	receipt = ""
	changed.emit(snapshot())


func free_ticket() -> bool:
	# Rescues happen once, on the last ticket’s settlement.
	return false


func dismiss_result() -> bool:
	if finished() or not super.dismiss_result():
		return false
	action.emit("next")
	return true


func finished() -> bool:
	return bucks >= goal or hearts == 0


func bank_locked() -> bool:
	return hard and playing() and card.gap() <= Ticket.SIDES


func apply_command(command: String) -> bool:
	match command:
		"scratch": return scratch()
		"spin": return roll() != 0
		"land": return land()
		"bank": return cash_out()
		"next": return dismiss_result()
	return false


func update_seat(row: Dictionary) -> void:
	row.merge({
		"points":points, "bucks":bucks, "tickets":tickets, "hearts":hearts,
		"spinning":pending != 0, "last":card.last if card else 0,
		"total":card.total if card else 0, "target":card.target if card else 0,
		"outcome":card.outcome as int if card else 0
	}, true)
