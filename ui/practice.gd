extends Control
## The walkthrough borrows the real play and shop pages, but never the player's
## wallet. Only the example ticket and its two faces are scripted.

signal finished
signal cue(key: String)

const Play := preload("res://ui/play.gd")
const Shop := preload("res://ui/shop.gd")
const Arrow := preload("res://ui/lesson_arrow.gd")
enum Step { SCRATCH, ROLL, CHOOSE, SHOP, TRADE, BUY, DONE }

class Sample extends Ledger:
	func scratch() -> bool:
		if not super.scratch():
			return false
		card.target = 8
		return true

	func roll() -> int:
		if not playing():
			return 0
		card._apply(5 if card.rolls == 0 else 3)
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
var _copy: Rect2


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_sample.tickets = 1
	_sample.motion = preferences.motion
	_sample.wobble = preferences.wobble
	_arrow.motion = preferences.motion
	_arrow.wobble = preferences.ink_moves()
	_skip.label("SKIP")
	_skip.paint = Ink.PAPER
	_skip.point_size = 18
	_skip.pressed.connect(finished.emit)
	add_child(_skip)
	_tips.mouse_filter = MOUSE_FILTER_IGNORE
	_tips.draw.connect(_draw_tips)
	add_child(_tips)
	_tips.add_child(_arrow)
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
		target = Step.DONE if _sample.tickets else (Step.TRADE if _sample.points else Step.BUY)
	if target != _step or _hidden:
		_hidden = false
		_step = target
		if _step == Step.DONE:
			_page.buttons.One.hide()
			_page.buttons.Five.hide()
		_fade_tips(1, true)


func _fade_tips(alpha: float, replace := false) -> void:
	if _fading and _fading.is_valid():
		_fading.kill()
	_fading = Ink.transition(self)
	if replace:
		if _tips.modulate.a > 0:
			_fading.tween_property(_tips,"modulate:a",0,.09)
		_fading.tween_callback(_layout)
	_fading.tween_property(_tips,"modulate:a",alpha,.15 if alpha else .09)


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
	if _step == Step.SCRATCH:
		_scratch(g)
	elif _page is Play:
		_throw(g)
	else:
		_shop(g)
	_tips.accessibility_name = _title + ". " + _line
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
	var foil := Rect2(patch.position + ScratchPad.ZONE.position * patch.scale,
			ScratchPad.ZONE.size * patch.scale)
	_title = "FIND YOUR TARGET"
	_line = "Tap or rub the silver patch."
	if g.wide:
		_copy = Rect2(g.right, g.lane().get_center().y - 82, g.width, 68)
		var tip := Vector2(foil.end.x-9,foil.get_center().y+3)
		_arrow.point(tip,minf(1.15,(g.right-tip.x-10)/77),false,PI*.5)
	else:
		var top := (g.top + foil.position.y - 135) * .5
		_copy = Rect2(g.left,top,g.width,66)
		var offset := minf(15, .07*foil.size.x)
		_arrow.point(foil.position+Vector2(offset,23),minf(1.07,patch.scale.x),true,.39)


func _throw(g: GameLayout) -> void:
	var controls: Rect2 = _page.print_layer.actions
	_prompt(controls,_step == Step.CHOOSE,false,g.compact)
	match _step:
		Step.ROLL:
			_title = "ROLL TOWARD 8"
			_line = "Go over and you get zero."
		Step.CHOOSE:
			_title = "CASH OUT FOR 5"
			_line = "Or roll a 3 for double (16)."
		Step.SHOP:
			_title = "+%d POINTS" % _sample.points
			_line = "Trade them for bucks."


func _prompt(rect: Rect2, right: bool, below: bool, u: float) -> void:
	# Size the entire curl to its gutter, including its moving tip.
	var space := minf(rect.size.x*.31,92)
	var origin := rect.position.x
	_copy = Rect2(origin if right else origin+space,rect.end.y+9*u if below else rect.position.y-87*u,
			rect.size.x-space,78*u)
	var x := rect.end.x-space*.27 if right else origin+space*.27
	var y := rect.end.y+8*u if below else rect.position.y-8*u
	var scale_factor := minf(.94*u,(space*.73-5)/71)
	_arrow.point(Vector2(x,y),scale_factor,right != below,PI if below else 0.0)


func _shop(g: GameLayout) -> void:
	var trade := _page.buttons.Trade.get_rect()
	var buy := _page.buttons.One.get_rect()
	var done := _page.buttons.Play.get_rect()
	match _step:
		Step.TRADE:
			_title = "TRADE YOUR POINTS"
			_line = "Bucks buy your next ticket."
			_prompt(trade,true,true,g.compact)
		Step.BUY:
			_title = "BUY A TICKET"
			_line = "Each one costs 10 bucks."
			_prompt(Rect2(buy.position,Vector2(g.width,buy.size.y)),false,false,g.compact)
		Step.DONE:
			_title = "READY TO PLAY"
			_line = "Aim for 1,000 bucks."
			_copy = Rect2(g.right,done.position.y-153,g.width,66)
			_arrow.point(Vector2(done.get_center().x-17,done.position.y-8),g.compact)


func _draw_tips() -> void:
	var mid := _copy.get_center().y
	var line := Rect2(_copy.position.x,mid-29,_copy.size.x,30)
	Ink.on_paper(_tips,line,_title,23)
	line.position.y += 29
	Ink.on_paper(_tips,line,_line,17,Ink.BODY)
	var g := _page.grid
	if _step == Step.SCRATCH:
		var y := g.lane().get_center().y + 10 if g.wide else g.foot(116)
		Ink.on_paper(_tips,Rect2(g.right,y,g.width,28),"Each ticket hides a number from 4 to 25.",16,Ink.BOLD)
		Ink.on_paper(_tips,Rect2(g.right,y+28,g.width,24),"This one is free.",16,Ink.BODY)
