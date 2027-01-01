class_name PassHand
extends MatchHand
## This wallet belongs to one seat on one device. It never touches the save.
## Only the player holding the device may spend or scratch.

var active := false


func open_shop() -> bool:
	return active and not card and not finished()


func buy(quantity: int) -> bool:
	return quantity == 1 and tickets == 0 and open_shop() and super.buy(quantity)


func trade() -> int:
	return super.trade() if open_shop() else 0


func scratch() -> bool:
	return active and super.scratch()


func roll() -> int:
	return super.roll() if active else 0


func land() -> bool:
	return active and super.land()


func cash_out() -> bool:
	return active and super.cash_out()


func dismiss_result() -> bool:
	# Only the table may clear a result when the handoff is covered.
	return false


func finished() -> bool:
	return earned >= goal or hearts == 0


func can_win_trade() -> bool:
	return false


func update_seat(row: Dictionary) -> void:
	super.update_seat(row)
	row.score = earned
