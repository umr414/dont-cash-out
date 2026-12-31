extends Control
## A folded rules slip over the current page. No navigation or active-ticket changes.

signal done

var ledger: Ledger
var ok := Press.new()
var motion := Press.new()


func _ready() -> void:
	add_child(ok)
	add_child(motion)
	ok.label("GOT IT")
	ok.point_size = 29
	ok.paint = Ink.YELLOW
	ok.pressed.connect(func(): done.emit())
	motion.paint = Ink.BLUE
	motion.point_size = 19
	motion.label("MOTION ON" if ledger.motion else "MOTION OFF")
	motion.pressed.connect(func():
		ledger.toggle_motion()
		motion.label("MOTION ON" if ledger.motion else "MOTION OFF", "", "", true)
	)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var y := size.y / 2 + 148
	ok.position = Vector2(190, y)
	ok.size = Vector2(123, 68)
	motion.position = Vector2(47, y)
	motion.size = Vector2(132, 68)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0,0,0,.55))
	var top := size.y / 2 - 241
	Ink.panel(self, Rect2(26, top, 308, 482), Ink.PAPER, 12, 3.5, 5)
	Ink.cel(self, preload("res://art/cels/rules.png"), Rect2(60, top+9, 240, 90), 0)
	for i in 4:
		var y := top + 107 + i * 66
		var pair: Array = [
			["SCRATCH", "Reveal a target from 1 to 25."],
			["ROLL", "Each roll adds 1 to 6. Don’t go over."],
			["CASH OUT", "Keep your total as points."],
			["EXACT HIT", "Get double. Go over and get zero."]
		][i]
		Ink.words(self, Rect2(42, y, 276, 26), pair[0], 24)
		Ink.words(self, Rect2(39, y + 24, 282, 23), pair[1], 17, Ink.BODY)
	Ink.words(self, Rect2(42, top + 352, 276, 24), "Trade points for bucks in the shop.", 16, Ink.BOLD)
