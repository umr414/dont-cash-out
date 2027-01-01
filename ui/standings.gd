class_name Standings
extends Control
## Reorder the same player rows, retaining the identity of the three counters.

var party: TableSession
var moving := true
var frame := 0
var _order := []
var _seats := {}
var _slides := {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	party.changed.connect(refresh)
	resized.connect(_layout)
	refresh()


func refresh() -> void:
	if not party.at_stakes():
		return
	_order = TableRules.ranked(party.rows)
	for row: Dictionary in _order:
		var seat: Control = _seats.get(row.id)
		if not seat:
			seat = Control.new()
			seat.mouse_filter = MOUSE_FILTER_IGNORE
			seat.draw.connect(_draw_seat.bind(seat,row.id))
			add_child(seat)
			_seats[row.id] = seat
			for i in 3:
				seat.add_child(NumberReel.new())
		for i in 3:
			var reel: NumberReel = seat.get_child(i)
			reel.show_number([row.bucks,row.get("score",row.points),row.tickets][i],moving)
	_layout(true)


func _layout(slide := false) -> void:
	if size.x < 1 or _order.is_empty():
		return
	var slots := _order.size() if party is PassTable and party.phase == TableSession.Phase.FINAL else 4
	var h := (size.y-31)/slots
	for i in _order.size():
		var id: int = _order[i].id
		var seat: Control = _seats[id]
		var destination := 30 + i*h
		var travel := slide and moving and seat.size.y != 0
		if _slides.has(id) and _slides[id].is_valid():
			_slides[id].kill()
		if travel and not is_equal_approx(seat.position.y,destination):
			var t := Ink.transition(seat)
			t.tween_property(seat,"position:y",destination,.235)
			_slides[id] = t
		else:
			seat.position.y = destination
		seat.size = Vector2(size.x,h-3)
		for j in 3:
			var reel: NumberReel = seat.get_child(j)
			reel.size = Vector2(size.x*.17,minf(h*.61,29))
			reel.position = Vector2(size.x*(.424+j*.188),(seat.size.y-reel.size.y)*.5)
		seat.queue_redraw()
	queue_redraw()


func _draw() -> void:
	Ink.on_paper(self,Rect2(7,0,size.x*.39,28),"PLAYER",16,Ink.BOLD,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		Ink.icon(self,["cash","point","ticket"][i],Vector2(size.x*(.509+i*.188),14),24)


func _draw_seat(seat: Control, player: int) -> void:
	var row := TableRules.lookup(_order,player)
	if row.is_empty():
		return
	var h := seat.size.y
	var area := Rect2(Vector2.ZERO,seat.size)
	var me := player == (party.winner if party.phase == TableSession.Phase.FINAL and party is PassTable else party.id)
	var fill := Ink.YELLOW if me else Ink.BLUE
	if row.out:
		fill = Ink.SILVER
	Ink.panel(seat,area,fill,6,2.45,0,frame)
	var place := TableRules.place(_order,_order.find(row))
	Ink.words(seat,Rect2(5,0,21,h),str(place),21)
	var w := area.size.x*.416-29
	var text: String = row.nick.to_upper()
	if me and party.phase != TableSession.Phase.FINAL and not party is PassTable:
		text = "YOU"
	var single := not party.lives
	Ink.words(seat,Rect2(28,0,w,h if single else h*.57),text,19,Ink.DISPLAY,Ink.BLACK,HORIZONTAL_ALIGNMENT_LEFT)
	if row.out:
		Ink.words(seat,Rect2(28,h*.5,w,h*.42),"OUT",14,Ink.BOLD,Ink.BLACK,HORIZONTAL_ALIGNMENT_LEFT)
	elif not single:
		for i in 3:
			Raffle.heart(seat,Vector2(35+17*i,h*.72),minf(h*.305,14),i<row.hearts)
