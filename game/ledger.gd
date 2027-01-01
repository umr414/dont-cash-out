class_name Ledger
extends RefCounted
## A single transaction boundary for the shop, player records and the active card.
## Each accepted action commits once, before its visual feedback starts.

signal changed(record: Dictionary)
signal preferences_changed
signal progress_cleared

const PRICE := 10
const RATE := 2
const MILESTONE := 1000
const START := 3
const MIN_SCALE := 80
const MAX_SCALE := 115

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
var wobble := true
var halftone := true
var dark := false
var effects := 80
var music := 80
var gui_size := 100
var seen_help := false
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
	card = Ticket.new(rng.randi_range(Ticket.MIN_TARGET, Ticket.MAX_TARGET))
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
	preferences_changed.emit()
	changed.emit(snapshot())


func toggle_motion() -> void:
	motion = not motion
	preferences_changed.emit()
	changed.emit(snapshot())


func toggle_wobble() -> void:
	wobble = not wobble
	preferences_changed.emit()
	changed.emit(snapshot())


func toggle_halftone() -> void:
	halftone = not halftone
	preferences_changed.emit()
	changed.emit(snapshot())


func toggle_dark() -> void:
	dark = not dark
	preferences_changed.emit()
	changed.emit(snapshot())


func ink_moves() -> bool:
	return wobble


func finish_intro() -> void:
	if not seen_help:
		seen_help = true
		changed.emit(snapshot())


func set_level(key: StringName, value: int, save := true) -> void:
	match key:
		&"effects": effects = clampi(value, 0, 100)
		&"music": music = clampi(value, 0, 100)
		&"gui_size": gui_size = clampi(value, MIN_SCALE, MAX_SCALE)
		_: return
	preferences_changed.emit()
	if save:
		changed.emit(snapshot())


func reset_progress() -> void:
	card = null
	seen_help = false
	points = 0
	bucks = 0
	tickets = START
	earned = 0
	peak = 0
	best = 0
	perfects = 0
	busts = 0
	cashouts = 0
	progress_cleared.emit()
	changed.emit(snapshot())


func snapshot() -> Dictionary:
	return {
		"v": 1, "points": points, "bucks": bucks, "tickets": tickets,
		"card": card.snapshot() if card else {}, "sound": sound, "motion": motion,
		"effects": effects, "music": music, "gui_size": gui_size, "wobble": wobble,
		"seen_help": seen_help, "halftone": halftone, "dark": dark,
		"earned": earned, "peak": peak, "best": best,
		"perfects": perfects, "busts": busts, "cashouts": cashouts
	}


func replace_with(other: Ledger) -> void:
	# Keep our existing save and preference signal connections. Iterate only
	# the keys produced by a validated ledger, never user-provided field names.
	var data := other.snapshot()
	for key in data:
		if key != "v" and key != "card":
			set(key, data[key])
	card = Ticket.restore(data.card) if other.card else null
	preferences_changed.emit()
	changed.emit(snapshot())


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
	ledger.wobble = data.wobble if data.get("wobble") is bool else ledger.motion
	if data.get("halftone") is bool:
		ledger.halftone = data.halftone
	if data.get("dark") is bool:
		ledger.dark = data.dark
	# Existing v1 players have already played and shouldn't lose their place.
	ledger.seen_help = data.seen_help if data.get("seen_help") is bool else true
	# New preferences are optional in v1. A bad slider value must never cost a ticket.
	for setting in [&"effects", &"music", &"gui_size"]:
		var level = data.get(setting)
		if (level is int or level is float) and is_finite(level):
			ledger.set_level(setting, roundi(level), false)
	if not data.card.is_empty():
		ledger.card = Ticket.restore(data.card)
		if not ledger.card:
			return null
	return ledger
