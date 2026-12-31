class_name TableRules
extends RefCounted
## Host state. The match protocol never needs to hold a player's private dare.

const CAPACITY := 4
const HOST := 1
var rows: Array[Dictionary] = []
var hands := {}
var deals := {}
var hard := false
var lives := true
var goal := MatchHand.DEFAULT_GOAL
var revision := 0
var started := false
var finished := false
var winner := 0
var started_at := 0
var elapsed := 0
var eliminated := 0


static func lookup(list: Array, seat: int) -> Dictionary:
	for row: Dictionary in list:
		if row.id == seat:
			return row
	return {}


static func ranked(list: Array) -> Array:
	var ordered := list.duplicate()
	ordered.sort_custom(func(a, b):
		if a.out != b.out:
			return a.out == 0 or b.out != 0 and a.out > b.out
		return a.bucks > b.bucks if a.bucks != b.bucks else a.id < b.id)
	return ordered


static func place(ordered: Array, index: int) -> int:
	var row: Dictionary = ordered[index]
	while index > 0 and not row.out and ordered[index-1].bucks == row.bucks:
		index -= 1
	return index + 1


static func dare_recipients(list: Array, winning_seat: int) -> PackedStringArray:
	# An elimination changes the standings, not who takes the dare.
	var names := PackedStringArray()
	if lookup(list, winning_seat).is_empty():
		return names
	for row: Dictionary in list:
		if row.id != winning_seat:
			names.append(row.nick)
	return names


func join(seat: int, nickname: String) -> String:
	if started:
		return "The match has already started."
	if rows.size() == CAPACITY:
		return "That table is full."
	if seat <= 0 or not lookup(rows, seat).is_empty():
		return "That seat is taken."
	var error := Stakes.name_error(nickname)
	if error:
		return error
	for row in rows:
		if row.nick.to_lower() == nickname.to_lower():
			return "That name is taken. Try another."
	rows.append({"id":seat, "nick":nickname, "ready":false, "out":0})
	return ""


func remove(seat: int) -> void:
	rows.erase(lookup(rows, seat))


static func valid_goal(value: Variant) -> bool:
	return _whole(value, MatchHand.MAX_GOAL) and value >= MatchHand.MIN_GOAL and int(value) % MatchHand.STEP == 0


func configure(target: int, use_lives: bool, hard_mode: bool) -> void:
	if started or not valid_goal(target) or (target == goal and hard_mode == hard and use_lives == lives):
		return
	hard = hard_mode
	goal = target
	lives = use_lives
	revision += 1
	for row in rows:
		row.ready = false


func ready(seat: int, value: bool) -> bool:
	var row := lookup(rows, seat)
	if row.is_empty() or started:
		return false
	row.ready = value
	return true


func can_deal() -> bool:
	return not started and rows.size() >= 2 and rows.all(func(r): return r.ready)


func start() -> bool:
	if not can_deal():
		return false
	started = true
	started_at = Time.get_ticks_msec()
	var deck_seed := randi()
	for row in rows:
		var roll_seed := randi()
		var hand := MatchHand.new()
		hand.deal(deck_seed, roll_seed, hard, lives, goal)
		hands[row.id] = hand
		hand.update_seat(row)
		deals[row.id] = {"deck":deck_seed, "seed":roll_seed}
	return true


func command(seat: int, verb: String) -> bool:
	if not started or finished or not hands.has(seat):
		return false
	var hand: MatchHand = hands[seat]
	if hand.finished() or not hand.apply_command(verb):
		return false
	var row := lookup(rows, seat)
	hand.update_seat(row)
	if hand.hearts == 0:
		eliminated += 1
		row.out = eliminated
	# First bank or exact hit at or above the goal, or last survivor.
	if hand.bucks >= goal or rows.size() - eliminated == 1:
		finished = true
		winner = ranked(rows)[0].id
		elapsed = maxi(1, ceili((Time.get_ticks_msec()-started_at)*.001))
		deals.clear()
	return true


func snapshot() -> Dictionary:
	return {
		"kind":"table", "rows":rows.duplicate(true), "started":started,
		"finished":finished, "winner":winner, "elapsed":elapsed, "hard":hard,
		"lives":lives, "goal":goal, "revision":revision
	}


static func _whole(value: Variant, limit: int) -> bool:
	return (value is int or value is float) and value >= 0 and value <= limit and int(value) == value


static func valid_deal(deal: Dictionary) -> bool:
	return _whole(deal.get("seed"), 4294967295) and _whole(deal.get("deck"), 4294967295)


static func valid_table(data: Dictionary, my_id: int) -> bool:
	if not data.get("rows") is Array or data.rows.size() < 1 or data.rows.size() > CAPACITY:
		return false
	if not data.get("lives") is bool or not valid_goal(data.get("goal")) or not _whole(data.get("revision"), 1000000):
		return false
	if not data.get("started") is bool or not data.get("finished") is bool \
			or not data.get("hard") is bool or not _whole(data.get("winner"), 0x7fffffff) \
			or not _whole(data.get("elapsed"), 604800):
		return false
	if data.started and data.rows.size() < 2 or data.finished and not data.started:
		return false
	var ids := []
	for row in data.rows:
		if not row is Dictionary or not _whole(row.get("id"), 0x7fffffff) or row.id < 1 \
				or int(row.id) in ids or not row.get("nick") is String or row.nick.length() > 10 \
				or Stakes.name_error(row.nick) != "" or not row.get("ready") is bool:
			return false
		ids.append(int(row.id))
		if data.started:
			if not row.get("spinning") is bool:
				return false
			const LIMITS := {"points":999999, "bucks":849, "tickets":5, "last":6, "target":25,
					"total":30, "outcome":3, "hearts":3, "out":3}
			for key: String in LIMITS:
				if not _whole(row.get(key), LIMITS[key]):
					return false
			if row.bucks > row.points * Ledger.RATE or (row.out > 0) != (row.hearts == 0) \
					or row.bucks >= data.goal and data.winner != row.id:
				return false
	if data.winner != 0:
		if not data.finished or int(data.winner) not in ids or data.elapsed == 0:
			return false
		var best: Dictionary = ranked(data.rows)[0]
		if best.id != data.winner or best.out or (best.bucks < data.goal \
				and data.rows.filter(func(r): return r.hearts > 0).size() != 1):
			return false
	elif data.finished or data.elapsed != 0:
		return false
	return HOST in ids and my_id in ids
