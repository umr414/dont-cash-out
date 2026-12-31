class_name Wallet
extends Control
## The same three balances appear in the shop and the inventory.

var ledger: Ledger
var shown: Array[int]
var _fade: Tween
var _alpha := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	read()
	ledger.changed.connect(_changed)


func read() -> void:
	shown = [ledger.points, ledger.bucks, ledger.tickets]
	queue_redraw()


func _changed(_record: Dictionary) -> void:
	if shown == [ledger.points, ledger.bucks, ledger.tickets]:
		return
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = Ink.transition(self)
	_fade.tween_method(_show, _alpha, 0.0, .095)
	_fade.tween_callback(read)
	_fade.tween_method(_show, 0.0, 1.0, .14)


func _show(a: float) -> void:
	_alpha = a
	queue_redraw()


func _draw() -> void:
	var col := size.x/3
	var u := size.y / 86
	var ink := Ink.text_color()
	ink.a = _alpha
	for i in 3:
		var x := col * (i + .5)
		if i > 0:
			draw_line(Vector2(col*i, 10), Vector2(col*i, size.y - 10), Ink.BLACK, 2.0, true)
		Ink.icon(self, ["point","cash","ticket"][i], Vector2(x, 16*u), (37 if i == 2 else 30)*u)
		Ink.words(self, Rect2(x-col/2+3, 32*u, col-6, 33*u), Ink.number(shown[i]), roundi(31*u), Ink.DISPLAY, ink)
		Ink.on_paper(self, Rect2(x-col/2, 63*u, col, 20*u), ["POINTS","BUCKS","TICKETS"][i], 14, Ink.BOLD)
