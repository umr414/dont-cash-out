extends Page
## Shared-device results name the winner even when the last player went out.

var _board := Standings.new()
var _hero: Rect2
var _winner: Dictionary


func build() -> void:
	_winner = TableRules.lookup(party.rows,party.winner)
	_board.party = party
	_board.moving = false
	add_child(_board)
	button("Home","HOME",Ink.BLUE,25,back)
	button("Again","PLAY AGAIN",Ink.RED,27,go.bind("pass_setup"))


func layout() -> void:
	var u := grid.compact
	var a := grid.lane()
	var b := grid.lane(true)
	var hit := 69*u
	var bottom := grid.foot(28)
	var width := grid.width
	if grid.wide:
		bottom = size.y*.5 + minf(151*u,size.y*.4)
		_hero = Rect2(a.position.x,size.y-bottom,width,bottom*2-size.y-hit-10*u)
		var height := minf(bottom*2-size.y,31+party.rows.size()*84)
		place(_board, Rect2(b.position.x,(size.y-height)*.5,width,height))
	else:
		var top := grid.y(49,.15)
		var h := grid.y(203,.2)
		_hero = Rect2(a.position.x,top,width,h)
		var y := _hero.end.y+22*u
		var room := bottom-y-hit-19*u
		var height := minf(room,minf(330,31+party.rows.size()*88))
		var spare := room-height
		_hero.position.y += spare*.25
		place(_board, Rect2(a.position.x,y+spare*.55,width,height))
	place(buttons.Home, Rect2(a.position.x,bottom-hit,width*.365,hit))
	place(buttons.Again, Rect2(a.position.x+width*.365+11,bottom-hit,width*.635-11,hit))


func step() -> void:
	_board.frame = frame
	for row in _board.get_children():
		row.queue_redraw()


func back() -> void:
	go("home")


func header_center() -> Vector2:
	return _hero.get_center()


func _draw() -> void:
	var x := _hero.position.x
	var y := _hero.position.y
	var w := _hero.size.x
	var h := _hero.size.y
	var u := grid.compact
	var ribbon := Rect2(x,y+h*.225,w,h*.43)
	var time := "%02d:%02d" % [floori(party.elapsed/60.0),party.elapsed%60]
	Ink.on_paper(self,Rect2(x,y,w,h*.20),"WINNER",roundi(33*u))
	Raffle.ticket(self,ribbon,Ink.YELLOW,frame)
	Ink.words(self,ribbon.grow_individual(-22,0,-22,0),_winner.nick.to_upper(),roundi(h*.31))
	var victory := "%s POINTS" % _winner.score if _winner.score >= party.goal else "LAST ONE STANDING"
	Ink.on_paper(self,Rect2(x,ribbon.end.y+6*u,w,h*.18),victory+"   /   "+time,roundi(23*u))
	Ink.on_paper(self,Rect2(x,y+h*.86,w,h*.14),"Stars show total points.",16,Ink.BOLD)
