extends Page
## No tap-through. Cover the wallet and wait until the next player is ready.

var table: PassTable
var _center: Vector2
var _strip: Vector2
var _title: Rect2
var _next: Rect2


func build() -> void:
	table = party as PassTable
	button("Ready","I’M READY",Ink.YELLOW,40,_take_turn)


func _take_turn() -> void:
	if table.acknowledge():
		go("pass_play" if table.hand.tickets else "pass_shop")


func back() -> void:
	panel_requested.emit("leave")


func header_center() -> Vector2:
	return _title.get_center()


func layout() -> void:
	var u := grid.compact
	var lane := grid.lane()
	var b := grid.lane(true)
	if grid.wide:
		_center = Vector2(lane.get_center().x,size.y*.53)
		_strip = Vector2(lane.size.x, minf(size.y*.32,155))
		_title = Rect2(lane.position.x,_center.y-_strip.y*.5-82*u,lane.size.x,46*u)
		_next = Rect2(b.position.x,size.y*.5-108*u,b.size.x,58*u)
		place(buttons.Ready,Rect2(b.position.x,size.y*.5+3*u,b.size.x,85*u))
	else:
		_center = Vector2(size.x*.5,size.y*.435)
		_strip = Vector2(size.x-49, minf(size.y*.215,190))
		var edge := _center.y-_strip.y*.5-_strip.x*.058
		var top := minf(size.y*.194,edge-12-size.y*.105)
		_title = Rect2(lane.position.x,top,lane.size.x,size.y*.105)
		_next = Rect2(lane.position.x,size.y*.644,lane.size.x,43*u)
		place(buttons.Ready,Rect2(b.position.x, grid.foot(117)-grid.extra*.07,b.size.x,88*u))


func _draw() -> void:
	var u := grid.compact
	Ink.words(self,_title,"PASS TO",roundi((48 if grid.wide else 63)*u))
	Ink.words(self,_next,"Next up   " + table.next_name(),roundi(28*u),Ink.BOLD)
	var edge := _strip.y*.5
	var rays := [1] if grid.wide else [-1,1]
	for side in rays:
		var y := _title.position.y-16*u if side < 0 else _center.y+edge+19*u
		for i in range(-2,3):
			var start := Vector2(_center.x+i*21*u, y+abs(i)*side*2)
			var end := start+Vector2(i*8*u, (32-abs(i)*6)*u*side)
			draw_line(start,end,Ink.BLACK,3.7,true)
			draw_circle(end,1.85,Ink.BLACK)
	draw_set_transform(_center,-.115)
	# The same torn paper in three cels. Short jitter stays off the letters.
	var contour := PackedVector2Array()
	var a := -_strip*.5
	for sign_ in [1,-1]:
		for i in 64:
			var y := sin(1.78*i+sign_)*1.2+sin(i*9.1+frame*2.2)*.62
			contour.append((a+Vector2(i*_strip.x/64.0,y))*sign_)
		for i in 24:
			var x := sin(1.79*i)*1.9+sin(i*3.7+frame*2.1)*1.4
			contour.append((a+Vector2(_strip.x+x,i*_strip.y/24.0))*sign_)
	draw_set_transform(_center+Vector2(1,7),-.115)
	draw_colored_polygon(contour,Ink.BLACK)
	draw_set_transform(_center,-.115)
	draw_colored_polygon(contour,Ink.PAPER)
	contour.append(contour[0])
	draw_polyline(contour,Ink.BLACK,3.7,true)
	Ink.words(self,Rect2(a,_strip).grow(-15),table.nick.to_upper(),roundi(_strip.y*.83))
