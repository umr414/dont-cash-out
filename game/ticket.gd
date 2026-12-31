class_name Ticket
extends RefCounted
## One scratch card. Only the ledger can issue a ticket or pay a result.

enum Outcome { OPEN, CASHED, PERFECT, BUST }
const MIN_TARGET := 4
const MAX_TARGET := 25
const SIDES := 6

var target: int
var total := 0
var last := 0
var rolls := 0
var outcome := Outcome.OPEN


func _init(number: int) -> void:
	target = number


func gap() -> int:
	return target - total


func can_cash_out() -> bool:
	return outcome == Outcome.OPEN and total > 0


func payout() -> int:
	match outcome:
		Outcome.PERFECT:
			return target * 2
		Outcome.CASHED:
			return total
	return 0


func _apply(face: int) -> void:
	last = face
	rolls += 1
	total += face
	if total == target:
		outcome = Outcome.PERFECT
	elif total > target:
		outcome = Outcome.BUST


func snapshot() -> Dictionary:
	return {"target": target, "total": total, "last": last, "rolls": rolls, "outcome": outcome}


static func restore(data: Dictionary) -> Ticket:
	for key in ["target", "total", "last", "rolls", "outcome"]:
		var v = data.get(key)
		if not (v is int or v is float) or v < 0 or v > MAX_TARGET + SIDES or int(v) != v:
			return null
	if data.target < 1 or data.target > MAX_TARGET or data.last > SIDES:
		return null
	if data.rolls == 0:
		return Ticket.new(int(data.target)) if data.total == 0 and data.last == 0 and data.outcome == 0 else null
	var before := int(data.total) - int(data.last)
	if data.last < 1 or before >= data.target or before < data.rolls - 1 or before > (data.rolls - 1) * SIDES:
		return null
	var card := Ticket.new(int(data.target))
	card.total = before
	card.rolls = int(data.rolls) - 1
	card._apply(int(data.last))
	if data.outcome == Outcome.CASHED and card.can_cash_out():
		card.outcome = Outcome.CASHED
	return card if card.outcome == data.outcome else null
