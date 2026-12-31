extends Page
## The shop never issues a new target. Even a free replacement stays unscratched.

const STACK := preload("res://art/cels/ticketstack.png")
const GRAND := preload("res://art/cels/grand.png")

var wallet := Wallet.new()
var _feedback := ""
var _opacity := 1.0
var _notice: Tween
var _celebrate := false
var _exchange: Rect2
var _drawing: Rect2
var _price: Rect2


func build() -> void:
	header(preload("res://art/cels/shop.png"))
	wallet.ledger = ledger
	add_child(wallet)
	button("Trade", "TRADE ALL", Ink.BLUE, 26, _trade)
	button("One", "BUY 1", Ink.YELLOW, 26, _buy.bind(1), "", "%d BUCKS" % Ledger.PRICE)
	button("Five", "BUY 5", Ink.YELLOW, 26, _buy.bind(5), "", "%d BUCKS" % (Ledger.PRICE * 5))
	button("Free", "FREE TICKET", Ink.YELLOW, 29, _claim, "ticket")
	button("Play", "PLAY", Ink.RED, 32, go.bind("play"))
	_update()
	_feedback = _default_feedback()


func layout() -> void:
	header_layout()
	var u := grid.compact
	var x := grid.left
	var right := grid.right
	var w := grid.width
	var balances := grid.y(102, .14)
	var rate := grid.y(192, .22)
	var trade := grid.y(228, .23)
	var paint := trade + 72 * u
	var buy := grid.foot(177)
	if grid.wide:
		var lane := grid.lane()
		var center := lane.get_center().y
		balances = center - 102*u
		rate = center - 5*u
		trade = center + 36*u
		var content_height := minf(lane.size.y, 376)
		paint = center - content_height / 2
		buy = center + content_height / 2 - 152*u
	place(wallet, Rect2(x, balances, w, 86*u))
	_exchange = Rect2(x, rate, w, 31*u)
	place(buttons.Trade, Rect2(x, trade, w, 64*u))
	_price = Rect2(right, buy - 42*u, w, 30*u)
	_drawing = Rect2(right + 12, paint, w - 24, _price.position.y - paint - 6*u)
	place(buttons.One, Rect2(right, buy, (w-14)/2, 72*u))
	place(buttons.Five, Rect2(right+(w+14)/2, buy, (w-14)/2, 72*u))
	place(buttons.Free, Rect2(right, buy, w, 72*u))
	place(buttons.Play, Rect2(right, buy + 87*u, w, 65*u))


func _default_feedback() -> String:
	if ledger.needs_free_ticket():
		return "Out of tickets? This one’s free."
	if ledger.tickets == 0 and not ledger.playing():
		if ledger.bucks < Ledger.PRICE:
			return "Trade points to buy a ticket."
		return "Pick up a ticket to play."
	return "1 TICKET  =  %d BUCKS" % Ledger.PRICE


func _update(animate := false) -> void:
	var free := ledger.needs_free_ticket()
	buttons.One.visible = not free
	buttons.Five.visible = not free
	buttons.Free.visible = free
	buttons.One.enable(ledger.bucks >= Ledger.PRICE)
	buttons.Five.enable(ledger.bucks >= Ledger.PRICE * 5)
	buttons.Trade.enable(ledger.points > 0)
	var trade := "TRADE ALL"
	if ledger.points:
		trade = "GET %s BUCKS" % Ink.number(ledger.points * Ledger.RATE)
	buttons.Trade.label(trade, "", "cash", animate)
	buttons.Play.enable(ledger.can_play())
	buttons.Play.label("RESUME" if ledger.playing() else "PLAY")
	queue_redraw()


func _trade() -> void:
	var before := ledger.peak
	var bucks := ledger.trade()
	if bucks == 0:
		return
	_update(true)
	var crossed := before < Ledger.MILESTONE and ledger.peak >= Ledger.MILESTONE
	cue.emit("perfect" if crossed else "coin")
	_say("YOU WON 1,000 BUCKS!" if crossed else "+%s BUCKS" % Ink.number(bucks), crossed)


func _claim() -> void:
	if ledger.free_ticket():
		cue.emit("stamp")
		_update(true)
		_say("+1 TICKET")


func _buy(quantity: int) -> void:
	if ledger.buy(quantity):
		cue.emit("coin")
		_update(true)
		_say("+1 TICKET" if quantity == 1 else "+5 TICKETS")


func _say(line: String, celebrate := false) -> void:
	if _notice and _notice.is_valid():
		_notice.kill()
	_notice = Ink.transition(self)
	_notice.tween_method(_fade, _opacity, 0.0, .09)
	_notice.tween_callback(_set_line.bind(line, celebrate))
	_notice.tween_method(_fade, 0.0, 1.0, .17)
	_notice.tween_interval(3.3 if celebrate else 1.1)
	_notice.tween_method(_fade, 1.0, 0.0, .12)
	_notice.tween_callback(_set_line.bind(_default_feedback(), false))
	_notice.tween_method(_fade, 0.0, 1.0, .16)


func _set_line(text: String, grand: bool) -> void:
	_feedback = text
	_celebrate = grand


func _fade(alpha: float) -> void:
	_opacity = alpha
	queue_redraw()


func _draw() -> void:
	heading()
	Ink.on_paper(self,_exchange,"1 POINT  =  %d BUCKS" % Ledger.RATE,20)
	var scale_factor := 1.0 + (1.0 - _opacity) * .08 if ledger.motion else 1.0
	var ink := Ink.text_color()
	ink.a = _opacity
	var illustration := GRAND if _celebrate else STACK
	var cell := illustration.get_size()/Vector2(3,1)
	var bounds := GameLayout.contain(_drawing, cell.x / cell.y).size * scale_factor
	draw_texture_rect_region(illustration, Rect2(_drawing.get_center() - bounds/2, bounds),
		Rect2(Vector2(frame * cell.x,0), cell).grow(-1), Color(1,1,1,_opacity if _celebrate else 1.0))
	Ink.words(self, _price, _feedback, 20, Ink.DISPLAY, ink)
