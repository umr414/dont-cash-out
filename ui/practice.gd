extends Control
## The walkthrough borrows the real play and shop pages, but never the player's
## wallet. Only the example ticket and its two faces are scripted.

signal finished
signal cue(key: String)

const Play := preload("res://ui/play.gd")
const Shop := preload("res://ui/shop.gd")
const Arrow := preload("res://ui/lesson_arrow.gd")
const HEADLINE := preload("res://art/fonts/Barlow-BlackItalic.ttf")
const LETTERING := preload("res://art/fonts/Barlow-BoldItalic.ttf")
enum Step { SCRATCH, ROLL, CHOOSE, SHOP, TRADE, BUY, DONE }

class Sample extends Ledger:
	const TARGET := 8
	const FIRST := 5

	func scratch() -> bool:
		if not super.scratch():
			return false
		card.target = TARGET
		return true

	func roll() -> int:
		if not playing():
			return 0
		card._apply(FIRST if card.rolls == 0 else TARGET - FIRST)
		_commit_play()
		return card.last


var preferences: Ledger
var _sample := Sample.new()
var _page: Page
var _skip := Press.new()
var _tips := Control.new()
var _arrow := Arrow.new()
var _step := Step.SCRATCH
var _turning := false
var _hidden := false
var _fading: Tween
var _title := ""
var _line := ""
var _extra := ""
var _copy: Rect2
var _art: Rect2
var _frame := -1


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_sample.tickets = 1
	_sample.motion = preferences.motion
	_sample.wobble = preferences.wobble
	_skip.label("SKIP")
	_skip.paint = Ink.PAPER
	_skip.point_size = 18
	_skip.pressed.connect(finished.emit)
	add_child(_skip)
	_tips.mouse_filter = MOUSE_FILTER_IGNORE
	_tips.draw.connect(_draw_tips)
	add_child(_tips)
	resized.connect(_layout)
	_open(Play.new())


func _open(page: Page) -> void:
	if _page:
		remove_child(_page)
		_page.queue_free()
	_page = page
	_page.guided = true
	_page.ledger = _sample
	_page.size = size
	_page.cue.connect(cue.emit)
	_page.travel.connect(_travel)
	add_child(_page)
	move_child(_page, 0)
	_layout()


func _travel(where: String) -> void:
	if _turning:
		return
	if where == "play" and _step == Step.DONE:
		finished.emit()
	elif where == "shop" and _step == Step.SHOP:
		_turning = true
		_page.locked = true
		var fade := Ink.transition(self)
		fade.tween_property(_page,"modulate:a",0,.14)
		fade.parallel().tween_property(_tips,"modulate:a",0,.11)
		await fade.finished
		_step = Step.TRADE
		_open(Shop.new())
		_page.modulate.a = 0
		var reveal := Ink.transition(self,Tween.EASE_OUT)
		reveal.tween_property(_page,"modulate:a",1,.21)
		reveal.parallel().tween_property(_tips,"modulate:a",1,.21)
		_turning = false


func _process(_delta: float) -> void:
	if _turning:
		return
	var target := _step
	if _page is Play:
		if _page.locked:
			if not _hidden:
				_hidden = true
				_fade_tips(0)
			return
		if _page.view == Play.View.ROLL:
			target = Step.CHOOSE if _sample.card.total else Step.ROLL
		elif _page.view == Play.View.RESULT:
			target = Step.SHOP
	else:
		if _frame != _page.frame:
			_frame = _page.frame
			_tips.queue_redraw()
		target = Step.DONE if _sample.tickets else (Step.TRADE if _sample.points else Step.BUY)
	if target != _step or _hidden:
		_hidden = false
		_step = target
		_fade_tips(1, true)


func _fade_tips(alpha: float, replace := false) -> void:
	if _fading and _fading.is_valid():
		_fading.kill()
	_fading = Ink.transition(self)
	if replace:
		if _tips.modulate.a > 0:
			_fading.tween_property(_tips,"modulate:a",0,.09)
			if _step == Step.DONE:
				for b: Press in [_page.buttons.One, _page.buttons.Five]:
					_fading.parallel().tween_property(b,"modulate:a",0,.09)
		_fading.tween_callback(_layout)
	_fading.tween_property(_tips,"modulate:a",alpha,.15 if alpha else .09)
	if _step == Step.DONE:
		_fading.parallel().tween_property(_page.buttons.Play,"modulate:a",1,.15).from(0)


func _layout() -> void:
	if not _page or size.x < 1 or size.y < 1:
		return
	_page.size = size
	_tips.size = size
	var g := _page.grid
	var y := g.y(45,.05)
	_skip.position = Vector2(g.right+g.width-81, y-23)
	_skip.size = Vector2(81,47)
	_skip.visible = _step != Step.DONE
	_extra = ""
	if _step == Step.SCRATCH:
		_scratch(g)
	elif _page is Play:
		_throw(g)
	else:
		_shop(g)
	_tips.accessibility_name = (_title + ". " + _line + " " + _extra).strip_edges()
	queue_redraw()
	_tips.queue_redraw()


func _draw() -> void:
	if not _page or not size.x:
		return
	var g := _page.grid
	var y := g.y(45,.05)
	var w := minf(219,g.right+g.width-g.left-90)
	Ink.on_paper(self, Rect2(g.left,y-22,w,28),"FREE PRACTICE",22,Ink.DISPLAY,HORIZONTAL_ALIGNMENT_LEFT)
	var width := (w - 6*5) / 7.0
	for i in 7:
		var color := Ink.RED if i <= _step else Ink.PAPER
		Ink.panel(self, Rect2(g.left+i*(width+5),y+10,width,8),color,3,1.8)


func _scratch(g: GameLayout) -> void:
	var patch: ScratchPad = _page.patch
	if not patch:
		return
	var foil := patch.get_transform() * ScratchPad.ZONE
	_title = "SCRATCH TO START"
	_line = "Tap or rub the silver patch."
	_extra = "It hides a target from 4 to 25."
	var u := g.compact
	var width := minf(278, g.width - (22 if g.wide else 68)*u)
	var height := 93*u
	if g.wide:
		_copy = Rect2(g.second_center() - width/2, foil.get_center().y - 94*u, width, height)
	else:
		var top: float = _page.print_layer.ticket_rect.position.y
		var gap := 61*u + minf(18, g.extra * .06)
		_copy = Rect2(g.left + g.width - width, top - gap - height, width, height)
	_arrow.scratch(_copy, foil, g.wide, u)


func _throw(g: GameLayout) -> void:
	match _step:
		Step.ROLL:
			_title = "ROLL TOWARD %d" % Sample.TARGET
			_line = "Go over and score zero."
			_pair(_page.buttons.Roll, false, g)
		Step.CHOOSE:
			_title = "CASH OUT FOR %d" % Sample.FIRST
			_line = "Or roll a %d for double." % (Sample.TARGET - Sample.FIRST)
			_pair(_page.buttons.Bank, true, g)
		Step.SHOP:
			_title = "+%d POINTS" % _sample.points
			# The card is already gone if the phone rotates during the shop fade.
			if _sample.perfects:
				_title = "%d × 2 = %d POINTS" % [Sample.TARGET, _sample.points]
			_line = "Trade them for bucks."
			_full(_page.buttons.Next, false, g)


func _shop(g: GameLayout) -> void:
	match _step:
		Step.TRADE:
			_title = "TRADE YOUR POINTS"
			_line = "Get %d bucks to buy tickets." % (_sample.points * Ledger.RATE)
			_full(_page.buttons.Trade, true, g)
		Step.BUY:
			_title = "BUY A TICKET"
			_line = "Each costs %d bucks." % Ledger.PRICE
			_pair(_page.buttons.One, false, g)
		Step.DONE:
			_page.buttons.One.hide()
			_page.buttons.Five.hide()
			_page.buttons.Play.show()
			_title = "READY TO PLAY"
			_line = "Aim for %s bucks." % Ink.number(Ledger.MILESTONE)
			_full(_page.buttons.Play, false, g)
	# Move the illustration only at the invisible point of the caption fade.
	# The ledger changes immediately, before its wallet finishes animating.
	var top := g.lane().position.y if g.wide else _page.buttons.Trade.get_rect().end.y + 8*g.compact
	var bottom := _copy.position.y
	if _step == Step.TRADE:
		if not g.wide:
			top = _copy.end.y + 10*g.compact
		bottom = _page.buttons.One.position.y
	_art = Rect2()
	if bottom - top >= 59:
		var area := Rect2(g.right + 12, top, g.width - 24, bottom - top).grow(-7)
		var cell := Shop.STACK.get_size() / Vector2(3,1)
		_art = GameLayout.contain(area, cell.x/cell.y)


func _pair(button: Press, right: bool, g: GameLayout) -> void:
	var target := button.get_rect()
	var u := g.compact
	var width := minf(231, g.width * .618)
	var x := target.end.x - g.width if right else target.position.x + g.width - width
	_copy = Rect2(x, target.position.y - 89*u, width, 69*u)
	_arrow.hook(_copy, target, right, u)


func _full(button: Press, below: bool, g: GameLayout) -> void:
	var target := button.get_rect()
	var u := g.compact
	var width := minf(258, target.size.x - 25*u)
	var y := target.end.y + 50*u if below else target.position.y - 119*u
	_copy = Rect2(target.get_center().x - width/2, y, width, 69*u)
	_arrow.sweep(_copy, target, below, u)


func _draw_tips() -> void:
	if not _copy.has_area():
		return
	if _art.has_area():
		Ink.cel(_tips, Shop.STACK, _art, _page.frame)
	_arrow.draw(_tips)
	var u := _page.grid.compact
	var shadow := Rect2(_copy.position + Vector2(4,5)*u, _copy.size)
	Ink.panel(_tips, shadow, Ink.BLACK, 2, 3)
	Ink.panel(_tips, _copy, Ink.YELLOW, 2, 3.3)
	var line := Rect2(_copy.position + Vector2(10, 8)*u, Vector2(_copy.size.x - 20*u, 28*u))
	Ink.words(_tips, line, _title, roundi(24*u), HEADLINE)
	line.position.y += 25*u
	Ink.words(_tips, line, _line, roundi(18*u), LETTERING)
	if not _extra.is_empty():
		line.position.y += 21*u
		Ink.words(_tips, line, _extra, roundi(18*u), LETTERING)
