class_name TurnPrint
extends Control
## A fixed ink layer, independent of the moving die. During a throw the reader
## still sees the previous total. Swap the figures only while they are clear.

const BUST := preload("res://art/cels/bust.png")
const PERFECT := preload("res://art/cels/perfect.png")
const CASHED := preload("res://art/cels/cashed.png")

var ledger: Ledger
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
	var g := size.y - 640
	target_rect = Rect2(77, 115+g*.13,206,38+g*.027)
	score_rect = Rect2(36, target_rect.end.y + 10 + g*.036, 288, 89+g*.103)
	distance_rect = Rect2(89,size.y - 211,182,41)
	tray_rect = Rect2(55,score_rect.end.y + 3,250,distance_rect.position.y-score_rect.end.y-7)
	queue_redraw()


func fade_score(value: float) -> void:
	score_alpha = value
	queue_redraw()


func _draw() -> void:
	if not card:
		_scratch()
		return
	Ink.panel(self, target_rect, Ink.BLUE, 7, 3.25, 0, frame)
	Ink.words(self,target_rect,"TARGET %s" % card.target,30)
	var fill := Ink.YELLOW if card.outcome == Ticket.Outcome.PERFECT else Ink.PAPER
	Ink.panel(self,score_rect,fill,14,3.6,0,frame)
	var live := card.outcome == Ticket.Outcome.OPEN
	var ink := Ink.BLACK
	ink.a = score_alpha
	if live:
		Ink.words(self,score_rect,str(card.total),int(score_rect.size.y * 1.015),Ink.DISPLAY,ink)
		_rays(score_rect.get_center(),82)
		_live(ink)
	else:
		var both := "%s / %s" % [card.total,card.target]
		Ink.words(self,score_rect.grow(-8),both,int(score_rect.size.y*.86))
		_result()


func _scratch() -> void:
	var g := size.y - 640
	var top := 121 + g * .18
	Ink.words(self,Rect2(23,top,314,34),"HOW CLOSE CAN YOU GET?",24)
	Ink.words(self,Rect2(23,top+35,314,25),"Match the target for double points.",18,Ink.BODY)
	Ink.words(self,Rect2(23,top+59,314,25),"Go over and you get nothing.",18,Ink.BODY)
	var y := size.y - 127 - g * .12
	Ink.words(self,Rect2(23,y,314,32),"Swipe or tap the silver patch.",20,Ink.BOLD)
	var count := _stock
	var plural := "TICKET" if count == 1 else "TICKETS"
	Ink.words(self,Rect2(23,size.y-74,314,29),"%s %s LEFT" % [Ink.number(count),plural],18,Ink.DISPLAY,Color(0,0,0,_stock_alpha))


func _live(ink: Color) -> void:
	Ink.panel(self,distance_rect,Ink.PAPER,10,3.2,0,frame)
	Ink.words(self,distance_rect,"%d TO GO" % card.gap(),30,Ink.DISPLAY,ink)
	_rays(distance_rect.get_center(),109,.77)
	var hint := "Hold or tap to keep it spinning."
	if not ledger.motion:
		hint = "Tap ROLL or the die."
	var gap := card.gap()
	if gap == 6:
		hint = "6 wins %d pts. No risk yet." % (card.target*2)
	elif gap < 6:
		var loss := "6 busts." if gap == 5 else "%d–6 bust." % (gap+1)
		hint = "Hit %d for %d pts.  %s" % [gap,card.target*2,loss]
	Ink.words(self,Rect2(21,size.y-164,318,32),hint,18,Ink.BOLD,ink)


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
	var w := minf(304,tray_rect.size.y * 1.74)
	var dims := Vector2(w,w*180/308)
	var loc := tray_rect.get_center()
	if card.outcome == Ticket.Outcome.PERFECT:
		dims *= minf(1.0, (tray_rect.size.y - 31) / dims.y)
		loc.y += clampf((49 - tray_rect.size.y + dims.y) / 2, 0.0, 9.0)
		_fan(Vector2(180, loc.y - dims.y * .395), -PI/2, .89)
	Ink.cel(self,art,Rect2(loc - dims/2,dims),frame)
	Ink.words(self,Rect2(26,distance_rect.position.y-4,308,52),copy,40)
	var n := ledger.tickets
	var next := "1 TICKET LEFT" if n == 1 else "%s TICKETS LEFT" % Ink.number(n)
	if n == 0:
		next = "Out of tickets"
	Ink.words(self,Rect2(22,size.y-161,316,30),next,18,Ink.BOLD)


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
