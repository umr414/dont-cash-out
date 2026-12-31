class_name Ledger
extends RefCounted
## A single transaction boundary for the shop, player records and the active card.
## Each accepted action commits once, before its visual feedback starts.

signal changed(record: Dictionary)

const PRICE := 10
const RATE := 2
const MILESTONE := 1000
const START := 3

var points := 0
var bucks := 0
var tickets := START
var card: Ticket
var earned := 0
var peak := 0
var best := 0
var perfects := 0
var busts := 0
var cashouts := 0
var sound := true
var motion := true
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func playing() -> bool:
	return card != null and card.outcome == Ticket.Outcome.OPEN


func rounds() -> int:
	return perfects + busts + cashouts


func can_play() -> bool:
	return playing() or tickets > 0


func needs_free_ticket() -> bool:
	return not playing() and tickets == 0 and bucks + points * RATE < PRICE


func scratch() -> bool:
	if card != null or tickets == 0:
		return false
	tickets -= 1
	card = Ticket.new(rng.randi_range(1, Ticket.MAX_TARGET))
	changed.emit(snapshot())
	return true


func roll() -> int:
	if not playing():
		return 0
	card._apply(rng.randi_range(1, Ticket.SIDES))
	_commit_play()
	return card.last


func cash_out() -> bool:
	if not playing() or not card.can_cash_out():
		return false
	card.outcome = Ticket.Outcome.CASHED
	_commit_play()
	return true


func _commit_play() -> void:
	match card.outcome:
		Ticket.Outcome.PERFECT:
			perfects += 1
		Ticket.Outcome.CASHED:
			cashouts += 1
		Ticket.Outcome.BUST:
			busts += 1
	var gain := card.payout()
	points += gain
	earned += gain
	best = maxi(best, gain)
	changed.emit(snapshot())


func dismiss_result() -> bool:
	if playing() or not card:
		return false
	card = null
	changed.emit(snapshot())
	return true


func trade() -> int:
	if points == 0:
		return 0
	var amount := points * RATE
	bucks += amount
	peak = maxi(peak, bucks)
	points = 0
	changed.emit(snapshot())
	return amount


func buy(quantity: int) -> bool:
	if quantity not in [1, 5] or bucks < quantity * PRICE:
		return false
	bucks -= quantity * PRICE
	tickets += quantity
	changed.emit(snapshot())
	return true


func free_ticket() -> bool:
	if not needs_free_ticket():
		return false
	tickets += 1
	changed.emit(snapshot())
	return true


func toggle_sound() -> void:
	sound = not sound
	changed.emit(snapshot())


func toggle_motion() -> void:
	motion = not motion
	changed.emit(snapshot())


func snapshot() -> Dictionary:
	return {
		"v": 1, "points": points, "bucks": bucks, "tickets": tickets,
		"card": card.snapshot() if card else {}, "sound": sound, "motion": motion,
		"earned": earned, "peak": peak, "best": best,
		"perfects": perfects, "busts": busts, "cashouts": cashouts
	}


static func restore(data: Dictionary) -> Ledger:
	if data.get("v") != 1 or not data.get("card") is Dictionary:
		return null
	var ledger := Ledger.new()
	for name in ["points", "bucks", "tickets", "earned", "peak", "best", "perfects", "busts", "cashouts"]:
		var number = data.get(name)
		if not (number is int or number is float) or number < 0 or number > 9e15 or int(number) != number:
			return null
		ledger.set(name, int(number))
	if ledger.earned < ledger.points or ledger.peak < ledger.bucks or ledger.best > Ticket.MAX_TARGET * 2:
		return null
	if data.get("sound") is bool:
		ledger.sound = data.sound
	if data.get("motion") is bool:
		ledger.motion = data.motion
	if not data.card.is_empty():
		ledger.card = Ticket.restore(data.card)
		if not ledger.card:
			return null
	return ledger
