extends Page

var wallet := Wallet.new()
var _milestone: Rect2
var _list: Rect2


func build() -> void:
	header(preload("res://art/cels/inventory.png"))
	wallet.ledger = ledger
	add_child(wallet)
	button("Shop","SHOP",Ink.YELLOW,30,go.bind("shop"),"shop")


func layout() -> void:
	header_layout()
	var u := grid.compact
	var x := grid.left
	var w := grid.width
	var first := grid.y(104, .15)
	var goal := grid.y(209, .28)
	var bottom := grid.foot(90)
	var stats := grid.y(326, .47)
	var end := bottom - 14*u
	if grid.wide:
		var lane := grid.lane()
		var h := minf(333, lane.size.y)
		first = lane.get_center().y - h/2
		goal = first + h * .35
		bottom = first + h - 65*u
		stats = first
		end = first + h
	place(wallet, Rect2(x, first, w, 86*u))
	_milestone = Rect2(x, goal, w, 100*u)
	_list = Rect2(grid.right + 7, stats, w - 14, end - stats)
	place(buttons.Shop, Rect2(x, bottom, w, 65*u))


func _draw() -> void:
	heading()
	var u := grid.compact
	var x := _milestone.position.x
	var y := _milestone.position.y
	var w := _milestone.size.x
	Ink.panel(self, _milestone, Ink.BLUE, 10, 3.2, 4, frame)
	var reached := ledger.peak >= Ledger.MILESTONE
	var prompt := "1,000 BUCKS WON" if reached else "RACE TO 1,000 BUCKS"
	Ink.words(self, Rect2(x+13, y+7*u, w-26, 27*u), prompt, roundi(23*u))
	var bar := Rect2(x+16,y+41*u,w-32,20*u)
	Ink.panel(self, bar, Ink.PAPER, 3, 2.4)
	var progress := 1.0 if reached else float(ledger.bucks) / Ledger.MILESTONE
	if progress > 0:
		draw_rect(Rect2(bar.position + Vector2(3,3), Vector2(maxf(2, (bar.size.x-6)*progress), bar.size.y-6)), Ink.YELLOW)
	Ink.words(self, Rect2(x+12, y+65*u, w-24, 22*u), "Best balance  ·  %s bucks" % Ink.number(ledger.peak), 17, Ink.BOLD)
	var lines := [
		["Tickets played", ledger.rounds()], ["Perfect hits",ledger.perfects], ["Cash outs",ledger.cashouts],
		["Busts",ledger.busts], ["Best ticket",ledger.best], ["Points earned",ledger.earned]
	]
	x = _list.position.x
	y = _list.position.y
	w = _list.size.x
	var pitch := (_list.size.y - 33) / lines.size()
	Ink.words(self, Rect2(x,y,w,28), "ALL-TIME STATS", 24)
	draw_line(Vector2(x, y+31), Vector2(x+w, y+31), Ink.BLACK, 2, true)
	for i in lines.size():
		y = _list.position.y + 33 + i * pitch
		var suffix := " pts" if i == 4 else ""
		Ink.words(self, Rect2(x, y, w*.51, pitch), lines[i][0], 18, Ink.BODY, Ink.BLACK, HORIZONTAL_ALIGNMENT_LEFT)
		Ink.words(self, Rect2(x+w*.51, y, w*.49, pitch), Ink.number(lines[i][1]) + suffix, 19, Ink.BOLD, Ink.BLACK, HORIZONTAL_ALIGNMENT_RIGHT)
