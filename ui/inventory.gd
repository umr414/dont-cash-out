extends Page

var wallet := Wallet.new()


func build() -> void:
	header(preload("res://art/cels/inventory.png"))
	wallet.ledger = ledger
	add_child(wallet)
	button("Shop","SHOP",Ink.YELLOW,30,go.bind("shop"),"shop")


func layout() -> void:
	header_layout()
	place(wallet, Rect2(LEFT, 104 + gap() * .15, WIDTH, 86))
	place(buttons.Shop, Rect2(LEFT, size.y - 90, WIDTH, 65))


func _draw() -> void:
	heading()
	var top := 209 + gap() * .28
	Ink.panel(self, Rect2(LEFT, top, WIDTH, 100), Ink.BLUE, 10, 3.2, 4, frame)
	var reached := ledger.peak >= Ledger.MILESTONE
	var prompt := "1,000 BUCKS WON" if reached else "RACE TO 1,000 BUCKS"
	Ink.words(self, Rect2(36, top+7, 288, 27), prompt, 23)
	var bar := Rect2(39,top+41,282,20)
	Ink.panel(self, bar, Ink.PAPER, 3, 2.4)
	var progress := 1.0 if reached else float(ledger.bucks) / Ledger.MILESTONE
	if progress > 0:
		draw_rect(Rect2(bar.position + Vector2(3,3), Vector2(maxf(2, 276*progress), 14)), Ink.YELLOW)
	Ink.words(self, Rect2(36, top+65, 288, 22), "Best balance  ·  %s bucks" % Ink.number(ledger.peak), 17, Ink.BOLD)
	var y := 326 + gap() * .47
	var pitch := 30.0 + gap() * .076
	Ink.words(self, Rect2(LEFT, y, WIDTH, 28), "ALL-TIME STATS", 24)
	var lines := [
		["Tickets played", ledger.rounds()], ["Perfect hits",ledger.perfects], ["Cash outs",ledger.cashouts],
		["Busts",ledger.busts], ["Best ticket",ledger.best], ["Points earned",ledger.earned]
	]
	for i in lines.size():
		var row := Rect2(32, y + 31 + i * pitch, 296, pitch)
		if i == 0:
			draw_line(row.position, row.position + Vector2(296,0), Ink.BLACK, 2.0, true)
		var suffix := " pts" if i == 4 else ""
		Ink.words(self, row, lines[i][0], 18, Ink.BODY, Ink.BLACK, HORIZONTAL_ALIGNMENT_LEFT)
		Ink.words(self, row, Ink.number(lines[i][1]) + suffix, 19, Ink.BOLD, Ink.BLACK, HORIZONTAL_ALIGNMENT_RIGHT)
