extends Page

const COVER := preload("res://art/cels/cover.png")


func build() -> void:
	audio_button()
	button("Help","How to play", Ink.PAPER, 0, _help, "help", "", true)
	var call_to_play := "RESUME" if ledger.playing() else "PLAY"
	if not ledger.can_play():
		call_to_play = "GET TICKETS"
	button("Play", call_to_play, Ink.RED, 45, go.bind("play" if ledger.can_play() else "shop"))
	button("Shop", "SHOP", Ink.YELLOW, 26, go.bind("shop"), "shop")
	button("Inventory", "INVENTORY", Ink.BLUE, 22, go.bind("inventory"), "inventory")


func layout() -> void:
	var y := 15 + gap() * .04
	place(buttons.Audio, Rect2(14, y, 52, 52))
	place(buttons.Help, Rect2(294, y, 52, 52))
	place(buttons.Play, Rect2(LEFT, size.y - 177, WIDTH, 78))
	place(buttons.Shop, Rect2(LEFT, size.y - 85, 130, 61))
	place(buttons.Inventory, Rect2(165, size.y - 85, 172, 61))


func _draw() -> void:
	var y := 37 + gap() * .04
	var text := Ink.number(ledger.tickets)
	text += " TICKET" if ledger.tickets == 1 else " TICKETS"
	var span := minf(170, Ink.BOLD.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	Ink.icon(self, "ticket", Vector2(180 - span/2 - 4, y), 35)
	Ink.words(self, Rect2(197-span/2, y-13, span + 1, 26), text, 16, Ink.BOLD)
	Ink.cel(self, LOGO, Rect2(19, 58 + gap() * .16, 322, 153), frame)
	var w := 277 + gap() * .18
	Ink.cel(self, COVER, Rect2(180 - w/2, 216 + gap() * .44, w, w*.7), frame)
	var line := "CAN YOU WIN 1,000 BUCKS?!"
	if ledger.peak >= Ledger.MILESTONE:
		line = "BEST  ·  %s BUCKS" % Ink.number(ledger.peak)
	var bottom := size.y - 220 - gap() * .11
	Ink.words(self, Rect2(LEFT, bottom, WIDTH, 30), line, 23)
