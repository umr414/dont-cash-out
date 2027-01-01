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
var _match := false
var _pass := false
var _owner: Rect2
var _tenths := 0
var _quoted := 0


func build() -> void:
	header(preload("res://art/cels/shop.png"))
	_match = ledger is MatchHand
	_pass = ledger is PassHand
	if _match:
		party.shop_settled.connect(_settled)
		party.changed.connect(_watch_timer)
		_tenths = ceili(party.shop_wait_ms() / 100.0)
	wallet.ledger = ledger
	add_child(wallet)
	button("Trade", "TRADE ALL", Ink.BLUE, 26, _trade)
	button("One", "BUY 1", Ink.YELLOW, 26, _buy.bind(1), "", "%d BUCKS" % Ledger.PRICE)
	button("Five", "BUY 5", Ink.YELLOW, 26, _buy.bind(5), "", "%d BUCKS" % (Ledger.PRICE * 5))
	button("Free", "FREE TICKET", Ink.YELLOW, 29, _claim, "ticket")
	button("Play", "PLAY", Ink.BLUE if guided else Ink.RED, 32, _play)
	_update()
	_feedback = _default_feedback()


func _play() -> void:
	if not _match:
		go("play")
		return
	if party.shop_pending == "" and ledger.can_play():
		if _pass:
			go("pass_play")
			return
		if ledger.card and not ledger.playing():
			ledger.dismiss_result()
		go("match")


func back() -> void:
	if _pass:
		if ledger.can_play():
			go("pass_play")
		else:
			panel_requested.emit("leave")
	elif not _match:
		super.back()
	elif party.shop_pending == "":
		go("match")


func _process(delta: float) -> void:
	super._process(delta)
	if _match and _tenths:
		_watch_timer()


func _watch_timer() -> void:
	var left := ceili(party.shop_wait_ms() / 100.0)
	if left == _tenths:
		return
	var toggle := not left or not _tenths
	_tenths = left
	if toggle:
		_sync_buttons()
	queue_redraw()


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
		if guided:
			# Reserve room below the exchange for the upward-pointing caption.
			balances = center - 155*u
			rate = balances + 84*u
			trade = rate + 35*u
		var content_height := minf(lane.size.y, 376)
		paint = center - content_height / 2
		buy = center + content_height / 2 - 152*u
	if _pass:
		_owner = Rect2(x,balances-8*u,w,30*u)
		if grid.wide:
			_owner.position.y -= 23*u
		else:
			balances += 25*u
			rate += 25*u
			trade += 25*u
			paint += 25*u
	place(wallet, Rect2(x, balances, w, (78 if guided and grid.wide else 86)*u))
	_exchange = Rect2(x, rate, w, 31*u)
	place(buttons.Trade, Rect2(x, trade, w, 64*u))
	_price = Rect2(right, buy - 42*u, w, 30*u)
	_drawing = Rect2(right + 12, paint, w - 24, _price.position.y - paint - 6*u)
	place(buttons.One, Rect2(right, buy, w if _pass else (w-14)/2, 72*u))
	place(buttons.Five, Rect2(right+(w+14)/2, buy, (w-14)/2, 72*u))
	place(buttons.Free, Rect2(right, buy, w, 72*u))
	place(buttons.Play, Rect2(right, buy + 87*u, w, 65*u))


func _default_feedback() -> String:
	if _pass and ledger.can_play():
		return "One ticket per turn."
	if _match and ledger.can_win_trade():
		return "Trade your points to win."
	if not _match and ledger.needs_free_ticket():
		return "Out of tickets? This one’s free."
	if ledger.tickets == 0 and not ledger.playing():
		if ledger.bucks < Ledger.PRICE:
			return "Trade points to buy a ticket."
		return "Pick up a ticket to play."
	return "1 TICKET  =  %d BUCKS" % Ledger.PRICE


func _sync_buttons() -> void:
	var idle := not _match or party.shop_pending == ""
	var open := idle and _tenths == 0 and (not guided or ledger.tickets == 0)
	if _pass:
		open = open and ledger.open_shop() and ledger.tickets == 0
		idle = idle and ledger.open_shop()
	buttons.One.enable(open and ledger.bucks >= Ledger.PRICE)
	buttons.Five.enable(open and ledger.bucks >= Ledger.PRICE * 5)
	buttons.Trade.enable(idle and ledger.points > 0)
	buttons.Play.enable((idle or _pass) and ledger.can_play())
	if guided:
		# Practice reveals Got It only after the Buy 1 pointer has faded.
		buttons.Play.hide()


func _update(animate := false) -> void:
	var free := not _match and ledger.needs_free_ticket()
	buttons.One.visible = not free
	buttons.Five.visible = not free and not _pass
	buttons.Free.visible = free
	_sync_buttons()
	var trade := "TRADE ALL"
	if ledger.points:
		trade = "GET %s BUCKS" % Ink.number(ledger.points * Ledger.RATE)
	buttons.Trade.label(trade, "", "cash", animate)
	buttons.Play.label("GOT IT" if guided else ("RESUME" if ledger.playing() else "PLAY"))
	queue_redraw()


func _order(verb: String) -> void:
	_quoted = ledger.points * Ledger.RATE
	if party.request_order(verb):
		_sync_buttons()


func _settled(verb: String, accepted: bool) -> void:
	_watch_timer()
	_update(accepted)
	if not accepted:
		_say("Someone bought first. Try again.")
		return
	cue.emit("coin")
	if verb == "trade":
		_say("+%s BUCKS" % Ink.number(_quoted))
	else:
		_say("+1 TICKET" if verb == "buy1" else "+5 TICKETS")


func _trade() -> void:
	if _match:
		_order("trade")
		return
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
	if _match:
		_order("buy1" if quantity == 1 else "buy5")
		return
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
	if _pass:
		Ink.on_paper(self,_owner,"%s    %s / %s PTS" % [party.nick.to_upper(),ledger.earned,party.goal],21)
	Ink.on_paper(self,_exchange,"1 POINT  =  %d BUCKS" % Ledger.RATE,20)
	if guided:
		return
	var scale_factor := 1.0 + (1.0 - _opacity) * .08 if ledger.motion else 1.0
	var ink := Ink.text_color()
	ink.a = _opacity
	var illustration := GRAND if _celebrate else STACK
	var cell := illustration.get_size()/Vector2(3,1)
	var bounds := GameLayout.contain(_drawing, cell.x / cell.y).size * scale_factor
	draw_texture_rect_region(illustration, Rect2(_drawing.get_center() - bounds/2, bounds),
		Rect2(Vector2(frame * cell.x,0), cell).grow(-1), Color(1,1,1,_opacity if _celebrate else 1.0))
	if _match and _tenths:
		var span := _price.size.x * .69
		var origin := _price.get_center() + Vector2(-span * .5, _price.size.y * .55)
		var ratio := minf(1.0, _tenths * 100.0 / maxi(1, party.cooldown_ms))
		draw_line(origin, origin + Vector2(span, 0), Ink.SILVER, 4)
		draw_line(origin, origin + Vector2(span * ratio, 0), Ink.RED, 4)
		Ink.on_paper(self, _price, "BUY IN %.1fs" % (_tenths * .1), 20)
	elif _match and party.shop_pending != "":
		Ink.on_paper(self, _price, "CHECKING WITH HOST", 18)
	else:
		Ink.words(self, _price, _feedback, 20, Ink.DISPLAY, ink)
