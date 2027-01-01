extends Page

const COVER := preload("res://art/cels/cover.png")
var _logo: Rect2
var _art: Rect2
var _prompt: Rect2


func build() -> void:
	header()
	var call_to_play := "RESUME" if ledger.playing() else "PLAY SOLO"
	if not ledger.can_play():
		call_to_play = "GET TICKETS"
	var shared := TableLink.file_only()
	button("Nearby","PASS & PLAY" if shared else "MULTIPLAYER",Ink.BLUE,29,
			go.bind("pass_setup" if shared else "nearby"),"people")
	button("Play", call_to_play, Ink.RED, 40, go.bind("play" if ledger.can_play() else "shop"), "offline")
	button("Shop", "SHOP", Ink.YELLOW, 26, go.bind("shop"), "shop")
	button("Inventory", "INVENTORY", Ink.BLUE, 22, go.bind("inventory"), "inventory")


func layout() -> void:
	header_layout()
	var u := grid.compact
	var w := grid.width
	var start := grid.foot(237)
	var title_top := grid.y(62, .12)
	var split := grid.y(191, .33)
	var line := start - 43*u - grid.extra * .09
	if grid.wide:
		var lane := grid.lane()
		var height := minf(lane.size.y, w * 1.15)
		title_top = lane.get_center().y - height/2 - 4
		split = title_top + height * .432
		line = title_top + height
		start = lane.get_center().y - 85 * u
		_prompt = Rect2(grid.right, start - 44 * u, w, 34 * u)
	else:
		_prompt = Rect2(grid.left, line, w, 30 * u)
	var x := grid.first_center()
	_logo = GameLayout.contain(Rect2(x - w/2 - 4, title_top, w+8, split-title_top), 320.0/152)
	_art = GameLayout.contain(Rect2(x - w/2, split + 3, w, line - split - 10), 1.0/.7)
	var shop := (w - 12) * .43
	place(buttons.Nearby, Rect2(grid.right, start, w, 55*u))
	place(buttons.Play, Rect2(grid.right, start + 66*u, w, 78*u))
	place(buttons.Shop, Rect2(grid.right, start + 156*u, shop, 59*u))
	place(buttons.Inventory, Rect2(grid.right + shop + 12, start + 156*u, w-shop-12, 59*u))


func _draw() -> void:
	var center := header_center()
	var text := Ink.number(ledger.tickets)
	text += " TICKET" if ledger.tickets == 1 else " TICKETS"
	var room := buttons.Settings.position.x - buttons.Audio.get_rect().end.x - 44
	var span := minf(room, Ink.BOLD.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	Ink.icon(self, "ticket", Vector2(center.x - span/2 - 4, center.y), 35, header_alpha)
	Ink.words(self, Rect2(center.x + 17 - span/2, center.y-13, span+1, 26), text, 16, Ink.BOLD, Ink.text_color(header_alpha))
	Ink.cel(self, LOGO, _logo, frame)
	Ink.cel(self, COVER, _art, frame)
	var line := "CAN YOU WIN 1,000 BUCKS?!"
	if ledger.peak >= Ledger.MILESTONE:
		line = "BEST  ·  %s BUCKS" % Ink.number(ledger.peak)
	Ink.on_paper(self, _prompt, line, 23)
