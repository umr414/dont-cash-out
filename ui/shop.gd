extends Page
## The shop never issues a new target. Even a free replacement stays unscratched.

const STACK := preload("res://art/cels/ticketstack.png")
const GRAND := preload("res://art/cels/grand.png")

var wallet := Wallet.new()
var _feedback := ""
var _opacity := 1.0
var _notice: Tween
var _celebrate := false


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
	place(wallet, Rect2(LEFT, 102 + gap() * .14, WIDTH, 86))
	place(buttons.Trade, Rect2(LEFT, 228 + gap() * .23, WIDTH, 64))
	place(buttons.One, Rect2(LEFT, size.y - 177, 150, 72))
	place(buttons.Five, Rect2(187, size.y - 177, 150, 72))
	place(buttons.Free, Rect2(LEFT, size.y - 177, WIDTH, 72))
	place(buttons.Play, Rect2(LEFT, size.y - 90, WIDTH, 65))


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
	Ink.words(self,Rect2(LEFT,192+gap()*.22,WIDTH,31),"1 POINT  =  %d BUCKS" % Ledger.RATE,20)
	var center_y := 359 + gap() * .59
	var height := 94 + gap() * .21
	var scale_factor := 1.0 + (1.0 - _opacity) * .08 if ledger.motion else 1.0
	var ink := Ink.BLACK
	ink.a = _opacity
	var illustration := GRAND if _celebrate else STACK
	var w := height * (1.71 if _celebrate else 1.96)
	var cell := illustration.get_size()/Vector2(3,1)
	var bounds := Vector2(w,height) * scale_factor
	draw_texture_rect_region(illustration, Rect2(Vector2(180,center_y) - bounds/2, bounds),
		Rect2(Vector2(frame * cell.x,0), cell).grow(-1), Color(1,1,1,_opacity if _celebrate else 1.0))
	Ink.words(self, Rect2(LEFT, size.y - 219, WIDTH, 30), _feedback, 20, Ink.DISPLAY, ink)
