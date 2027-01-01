class_name TurnPrint
extends Control
## A fixed ink layer, independent of the moving die. During a throw the reader
## still sees the previous total. Swap the figures only while they are clear.

const BUST := preload("res://art/cels/bust.png")
const PERFECT := preload("res://art/cels/perfect.png")
const CASHED := preload("res://art/cels/cashed.png")

var ledger: Ledger
var guided := false
var _stock := 0
var _stock_alpha := 1.0
var frame := 0
var card: Ticket
var score_alpha := 1.0
var _score_change: Tween
var score_rect: Rect2
var target_rect: Rect2
var tray_rect: Rect2
var distance_rect: Rect2
var ticket_rect: Rect2
var opponent_rect: Rect2
var next_up := ""
var actions: Rect2
var _hint: Rect2
var _layout: GameLayout


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(arrange)
	arrange()


func read() -> void:
	if _score_change and _score_change.is_valid():
		_score_change.kill()
	_stock = ledger.tickets
	_stock_alpha = 1.0
	card = Ticket.restore(ledger.card.snapshot()) if ledger.card else null
	queue_redraw()


func reveal_score() -> void:
	# A new throw is already allowed. Capture only the one that just landed.
	var result := Ticket.restore(ledger.card.snapshot())
	if _score_change and _score_change.is_valid():
		_score_change.kill()
	_score_change = Ink.transition(self)
	_score_change.tween_method(fade_score, score_alpha, 0.0, .065)
	_score_change.tween_callback(func(): card = result)
	_score_change.tween_method(fade_score, 0.0, 1.0, .115)


func spend_ticket() -> void:
	var fade := Ink.transition(self)
	fade.tween_method(_fade_stock, 1.0, 0.0, .09)
	fade.tween_callback(func(): _stock = ledger.tickets)
	fade.tween_method(_fade_stock, 0.0, 1.0, .15)


func _fade_stock(value: float) -> void:
	_stock_alpha = value
	queue_redraw()


func arrange() -> void:
	_layout = GameLayout.new(size)
	var g := _layout
	var u := g.compact
	var center := g.second_center()
	var w := g.width
	var target_y := g.y(115,.13)
	var target_height := g.y(38,.027)
	var score_h := g.y(89,.103)
	var gap := g.y(10,.036)
	var action_y := g.foot(116)
	var distance := action_y - 95*u
	var lane := g.lane()
	var multiplayer_hand := ledger is MatchHand
	if multiplayer_hand:
		var width := w if g.wide else minf(size.x-28,440)
		var lead := g.y(26,.025) if ledger is PassHand else 0.0
		opponent_rect = Rect2(g.first_center()-width*.5,g.top+lead,width,g.y(82,.055))
		if g.wide:
			lane = lane.grow_side(SIDE_TOP,-opponent_rect.size.y-7*u-lead)
		else:
			target_y = opponent_rect.end.y + g.y(10,.04)
			target_height = g.y(33,.035)
			score_h = g.y(66,.115)
			gap = g.y(7,.024)
			action_y = g.foot(107)
			distance = action_y - 83*u
	if g.wide:
		# All interactive decisions share the right column. Keep the entire
		# throw, including the ink shadow, within the left column.
		var content := minf(g.lane().size.y, 402)
		target_y = g.lane().get_center().y - content * .5
		target_height = 35*u
		score_h = content * .27
		if guided:
			score_h = minf(score_h, content - 244*u)
		gap = 8*u
		action_y = target_y + content - 75*u
		distance = action_y - 78*u
		tray_rect = Rect2(lane.position, Vector2(w, minf(lane.size.y, 342)))
		tray_rect.position.y = lane.get_center().y - tray_rect.size.y/2
		ticket_rect = GameLayout.contain(lane, 310.0/252)
	else:
		var top := g.y(221,.19)
		var bottom := g.foot(135) - g.extra * .12
		if multiplayer_hand:
			top = target_y + 74*u
			bottom = g.foot(112) - g.extra*.12
		ticket_rect = GameLayout.contain(Rect2(g.left, top, w, bottom - top), 310.0/252)
		if guided:
			# Leave a clear path down the left side, outside the ticket's print.
			var ticket_w := minf(w - 28*u, 336*u)
			var ticket_h := ticket_w * 252.0 / 310
			var ticket_y := g.y(394,.54) - maxf(0,314 - w)*.31
			ticket_rect = Rect2(g.left + w - ticket_w, ticket_y - ticket_h/2, ticket_w, ticket_h)
			distance = action_y - 127*u
	actions = Rect2(g.right, action_y, w, (75 if g.wide else (84 if multiplayer_hand else 90))*u)
	target_rect = Rect2(center-103, target_y, 206, target_height)
	if multiplayer_hand:
		var span := minf(157,w*.505)
		target_rect = Rect2(center-span/2,target_y,span,target_height)
	var score_width := minf(w, maxf(270, w-26))
	score_rect = Rect2(center - score_width/2, target_rect.end.y + gap, score_width, score_h)
	distance_rect = Rect2(center-91, distance, 182, (37 if g.wide else 41)*u)
	_hint = Rect2(g.right-3, distance_rect.end.y + 4*u, w+6, 31*u)
	if not g.wide:
		var tray_w := minf(300,w-38)
		tray_rect = Rect2(center - tray_w/2, score_rect.end.y + 3*u, tray_w, distance - score_rect.end.y - 7*u)
		if ledger is PassHand and card and card.outcome == Ticket.Outcome.OPEN:
			var top := target_rect.end.y + gap
			var span := distance - top - 7*u
			var side := minf(w*.385,span*.87)
			score_rect = Rect2(g.left,top+(span-side)/2,side,side)
			# The 3D tray projects relative to its height. Cap the short side
			# too, or the rolling die and its printed shadow cross the frame.
			var throw_width := w-side-6
			var throw_height := minf(span,throw_width)
			tray_rect = Rect2(score_rect.end.x+6,top+(span-throw_height)*.5,throw_width,throw_height)
	queue_redraw()


func fade_score(value: float) -> void:
	score_alpha = value
	queue_redraw()


func _draw() -> void:
	if ledger is PassHand:
		var next := "NEXT   " + next_up.to_upper() if next_up else "MATCH OVER"
		var heading := Rect2(opponent_rect.position.x,_layout.top-2,opponent_rect.size.x,opponent_rect.position.y-_layout.top)
		Ink.on_paper(self,heading,next,roundi(21*_layout.compact))
	if not card:
		if not guided:
			_scratch()
		return
	Ink.panel(self, target_rect, Ink.BLUE, 7, 3.25, 0, frame)
	Ink.words(self,target_rect.grow(-4),"TARGET %s" % card.target,roundi((25 if ledger is MatchHand else 30)*_layout.compact))
	if ledger is MatchHand:
		_wallet(target_rect)
	var fill := Ink.YELLOW if card.outcome == Ticket.Outcome.PERFECT else Ink.sheet()
	Ink.panel(self,score_rect,fill,14,3.6,0,frame)
	var live := card.outcome == Ticket.Outcome.OPEN
	var ink := Ink.text_color()
	ink.a = score_alpha
	if live:
		var paired := ledger is PassHand and not _layout.wide
		var area := score_rect.grow(-8) if paired else score_rect
		Ink.words(self,area,str(card.total),int(score_rect.size.y * (.86 if paired else 1.015)),Ink.DISPLAY,ink)
		if not paired:
			_rays(score_rect.get_center(),82)
		if not guided:
			_live(ink)
	else:
		var both := "%s / %s" % [card.total,card.target]
		Ink.words(self,score_rect.grow(-8),both,int(score_rect.size.y*.86),Ink.DISPLAY,
			Ink.BLACK if card.outcome == Ticket.Outcome.PERFECT else Ink.text_color())
		_result()


func _scratch() -> void:
	var g := _layout
	var u := g.compact
	var x := g.right
	var w := g.width
	var top := g.y(121,.18)
	var lower := g.foot(127) - g.extra * .12
	var stock := g.foot(74)
	if g.wide:
		top = g.lane().get_center().y - 103*u
		lower = top + 133*u
		stock = lower + 46*u
	if ledger is MatchHand:
		if not g.wide:
			top = target_rect.position.y
			lower = g.foot(100) - g.extra*.105
			stock = lower + 40*u
		var info := target_rect
		info.position.y = top
		_wallet(info)
		var unit := " PTS" if ledger is PassHand else ""
		Ink.on_paper(self,info,"FIRST TO %s%s" % [ledger.goal,unit],23)
		var hint := "Hard Mode locks banking at 6 to go." if ledger.hard else "Hit the target for double points."
		if ledger.points and not ledger is PassHand:
			hint = "Trade in the shop to win." if ledger.can_win_trade() else "Trade your points in the shop."
		Ink.on_paper(self,Rect2(x,top+info.size.y+3*u,w,28*u),hint,16,Ink.BOLD)
	else:
		Ink.on_paper(self,Rect2(x,top,w,34*u),"HOW CLOSE CAN YOU GET?",24)
		Ink.on_paper(self,Rect2(x,top+35*u,w,25*u),"Match the target for double points.",18,Ink.BODY)
		Ink.on_paper(self,Rect2(x,top+59*u,w,25*u),"Go over and you get nothing.",18,Ink.BODY)
	Ink.on_paper(self,Rect2(x,lower,w,32*u),"Swipe or tap the silver patch.",20,Ink.BOLD)
	var plural := "TICKET" if _stock == 1 else "TICKETS"
	var count := "%s %s LEFT" % [Ink.number(_stock),plural]
	if ledger is PassHand:
		count = "Tap the blue ticket for standings."
	elif ledger is MatchHand:
		count = "%s PTS  ·  " % Ink.number(ledger.points) + count
	Ink.words(self,Rect2(x,stock,w,29*u),count,18,Ink.DISPLAY,Ink.text_color(_stock_alpha))


func _wallet(box: Rect2) -> void:
	var span := box.position.x - _layout.right
	var y := box.get_center().y
	var local := ledger is PassHand
	Ink.icon(self,"point" if local else "cash",Vector2(_layout.right+11,y),21)
	var amount := str(ledger.bucks)
	if local:
		amount = "%s/%s" % [ledger.earned,ledger.goal] if card else str(ledger.earned)
	Ink.on_paper(self,Rect2(_layout.right+24,y-13,span-28,26),amount,22)
	if ledger.lives:
		for i in 3:
			Raffle.heart(self,Vector2(box.end.x+span*(i+.59)/3.0,y),minf(19,span*.268),i<ledger.hearts)
	else:
		Ink.on_paper(self,Rect2(box.end.x+6,y-13,span-9,26),"UNLIMITED",14,Ink.BOLD)


func _live(ink: Color) -> void:
	Ink.panel(self,distance_rect,Ink.sheet(),10,3.2,0,frame)
	Ink.words(self,distance_rect,"%d TO GO" % card.gap(),roundi(30*_layout.compact),Ink.DISPLAY,ink)
	_rays(distance_rect.get_center(),104,.69)
	var hint := "Hold or tap to keep it spinning."
	if not ledger.motion:
		hint = "Tap ROLL or the die."
	var gap := card.gap()
	if gap == 6:
		hint = "6 wins %d pts. No risk yet." % (card.target*2)
	elif gap < 6:
		var loss := "6 busts." if gap == 5 else "%d–6 bust." % (gap+1)
		hint = "Hit %d for %d pts.  %s" % [gap,card.target*2,loss]
	if ledger is MatchHand and ledger.hard and gap <= Ticket.SIDES:
		hint = "Hard Mode  ·  Roll a %d to win." % gap
	Ink.words(self,_hint,hint,18,Ink.BOLD,ink)


func _result() -> void:
	var art := PERFECT
	var copy := "+%d POINTS" % card.payout()
	match card.outcome:
		Ticket.Outcome.CASHED:
			art = CASHED
			if card.payout()==1:
				copy = "+1 POINT"
		Ticket.Outcome.BUST:
			art = BUST
			copy = "0 POINTS"
	var w := minf(_layout.width-5,tray_rect.size.y * 1.70)
	var dims := Vector2(w,w*180/308)
	var loc := tray_rect.get_center()
	if card.outcome == Ticket.Outcome.PERFECT:
		dims *= minf(1.0, (tray_rect.size.y - 31) / dims.y)
		loc.y += clampf((49 - tray_rect.size.y + dims.y) / 2, 0.0, 9.0)
		_fan(Vector2(loc.x, loc.y - dims.y * .395), -PI/2, .89)
	Ink.cel(self,art,Rect2(loc - dims/2,dims),frame)
	if guided:
		return
	Ink.on_paper(self,Rect2(_layout.right, distance_rect.position.y-4, _layout.width, distance_rect.size.y+4),copy,roundi(38*_layout.compact))
	var n := ledger.tickets
	var next := "1 TICKET LEFT" if n == 1 else "%s TICKETS LEFT" % Ink.number(n)
	if n == 0:
		next = "Out of tickets"
	if ledger is PassHand:
		next = ledger.receipt if ledger.receipt else "%s / %s PTS" % [ledger.earned,ledger.goal]
	elif ledger is MatchHand:
		if ledger.bucks >= ledger.goal:
			next = "Goal reached"
		elif ledger.receipt != "":
			next = ledger.receipt
		elif ledger.can_win_trade():
			next = "Trade for %s bucks to win." % Ink.number(ledger.points * Ledger.RATE)
		else:
			next = "%s PTS  ·  " % Ink.number(ledger.points) + next
	Ink.on_paper(self,_hint,next,18,Ink.BOLD)


func _rays(center: Vector2, x: float, scale_factor := 1.0) -> void:
	for side in [-1,1]:
		var k: float = [0.0,.038,-.026][frame]
		_fan(center + Vector2(side*x,0), side*k + (PI if side == -1 else 0.0), scale_factor)


func _fan(at: Vector2, rotation_angle: float, factor: float) -> void:
	draw_set_transform(at, rotation_angle, Vector2.ONE * factor)
	for angle in [-.52,0,.52]:
		var dir := Vector2.from_angle(angle)
		var norm := dir.orthogonal()
		var base := dir * 10
		var end := dir * 30
		var corners := PackedVector2Array([
			base + norm*1.6, end + norm*3.4, end - norm*3.4, base - norm*1.6
		])
		draw_colored_polygon(corners,Ink.RED)
		corners.append(corners[0])
		draw_polyline(corners,Ink.RED,1,true)
	draw_set_transform(Vector2.ZERO)
