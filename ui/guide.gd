extends DialogSheet
## Practice is deliberately isolated. It never rolls the wallet's random
## generator, consumes a ticket, or pays into real balances.

const RULES := preload("res://art/cels/rules.png")
const INTRO := [
	["SCRATCH", "Reveal a target from 4 to 25."],
	["ROLL", "Add 1 to 6. Stop before you go over."],
	["CASH OUT", "Keep your total as points."],
	["EXACT HIT", "Hit it for double. Go over for zero."]
]
enum Step { RULES, SCRATCH, FIRST, CHOICE, PAID, EXACT }
var _mode := Step.RULES
var _try: Press
var nearby := false
var _switch: Press
var _ok: Press
var _skip: Press
var _roll: Press
var _cash: Press
var _patch: ScratchPad
var _tray: Tray
var _rolling := false


func build() -> void:
	_tall_size = Vector2(324, 490)
	_wide_size = Vector2(598, 320)
	content.draw.connect(_draw_page)
	_try = make_button("TRY IT", Ink.BLUE, 24, _begin)
	_switch = make_button("", Ink.BLUE, 18, _toggle_mode)
	_ok = make_button("GOT IT", Ink.YELLOW, 25, back)
	_skip = make_button("SKIP", Ink.PAPER, 18, back)


func _toggle_mode() -> void:
	cue.emit("paper")
	replace_page(func(): nearby = not nearby)


func _begin() -> void:
	cue.emit("paper")
	replace_page(func():
		_mode = Step.SCRATCH
		_patch = ScratchPad.new()
		_patch.motion = ledger.motion
		_patch.activated.connect(func(): _patch.target = 8)
		_patch.rubbed.connect(func(): cue.emit("scratch"))
		_patch.opened.connect(_revealed)
		content.add_child(_patch)
	)


func _revealed() -> void:
	if busy:
		return
	cue.emit("paper")
	replace_page(func():
		_patch.queue_free()
		_patch = null
		_mode = Step.FIRST
		_tray = Tray.new()
		content.add_child(_tray)
		_tray.rest(1, ledger.ink_moves())
		_tray.landed.connect(_land)
		_tray.impact.connect(func(): cue.emit("land"))
		_roll = make_button("ROLL", Ink.RED, 26, func(): pass)
		_roll.instant_down = true
		_cash = make_button("CASH OUT", Ink.YELLOW, 22, _bank)
		_cash.enable(false)
		for control: BaseButton in [_tray, _roll]:
			control.button_down.connect(_down)
			control.button_up.connect(_tray.release_hold)
			control.focus_exited.connect(_tray.release_hold)
	)


func _down() -> void:
	if busy or _mode not in [Step.FIRST, Step.CHOICE]:
		return
	if _rolling:
		_tray.boost()
		return
	_rolling = true
	_cash.enable(false)
	cue.emit("dice")
	_tray.toss(5 if _mode == Step.FIRST else 3, ledger.motion)


func _land() -> void:
	if not _rolling or busy:
		return
	# Give the last face a beat to read before changing the explanation.
	await get_tree().create_timer(.18).timeout
	if busy:
		return
	_rolling = false
	if _mode == Step.FIRST:
		replace_page(func():
			_mode = Step.CHOICE
			_cash.enable(true)
		)
	else:
		cue.emit("perfect")
		replace_page(func(): _mode = Step.EXACT)


func _bank() -> void:
	if _mode == Step.CHOICE and not _rolling:
		cue.emit("stamp")
		replace_page(func(): _mode = Step.PAID)


func _notification(what: int) -> void:
	if _rolling and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_tray.release_hold()


func arrange() -> void:
	var rules := _mode == Step.RULES
	var flying := _mode == Step.FIRST or _mode == Step.CHOICE
	var final := _mode == Step.PAID or _mode == Step.EXACT
	_try.visible = rules and not nearby
	_switch.visible = rules
	_ok.visible = rules or final
	_skip.visible = not rules and not final
	if rules:
		_switch.label("SOLO RULES" if nearby else "MULTIPLAYER")
		place(_try, Rect2(80,245,113,56) if wide else Rect2(17,406,80,62))
		place(_switch, Rect2(202,245,169,56) if wide else Rect2(105,406,112,62))
		if nearby:
			place(_switch, Rect2(154,245,138,56) if wide else Rect2(21,406,135,62))
		place(_ok, Rect2(383,245,115,56) if wide else Rect2(225,406,82,62))
		if nearby:
			place(_ok, Rect2(306,245,138,56) if wide else Rect2(168,406,135,62))
	else:
		place(_ok, Rect2(343,216,214,60) if wide else Rect2(51,393,222,65))
		place(_skip, Rect2(487,16,88,46) if wide else Rect2(218,13,86,45))
	if _patch:
		_patch.fit(Rect2(20,43,265,234) if wide else Rect2(21,135,282,233))
	if _tray:
		_tray.visible = flying
		_tray.stage.wobble = flying and ledger.ink_moves()
		_roll.visible = flying
		_cash.visible = flying
		place(_tray, Rect2(24,28,257,260) if wide else Rect2(42,116,240,173))
		place(_roll, Rect2(310,229,124,62) if wide else Rect2(21,403,135,65))
		place(_cash, Rect2(445,229,132,62) if wide else Rect2(168,403,135,65))
		_tray.queue_redraw()


func _draw_page() -> void:
	if _mode == Step.RULES:
		_draw_rules()
		return
	if _mode == Step.PAID or _mode == Step.EXACT:
		_draw_end()
		return
	var x := 306 if wide else 18
	Ink.on_paper(content,Rect2(x,18,175,32),"FREE PRACTICE",21, Ink.DISPLAY, HORIZONTAL_ALIGNMENT_LEFT)
	var center := 444 if wide else 162
	if _mode == Step.SCRATCH:
		Ink.on_paper(content,Rect2(center-139,94 if wide else 78,278,35),"SCRATCH THE TICKET",26)
		_lines(center,145 if wide else 389,"Rub or tap the silver patch.","This one won’t cost a ticket.")
		return
	var goal := Rect2(center-128,69 if wide else 65,256,44)
	Ink.panel(content,goal,Ink.BLUE,8,3,0,_frame)
	var first := _mode == Step.FIRST
	Ink.words(content, goal, "TARGET  8     TOTAL  %d" % (0 if first else 5),23)
	var y := 131 if wide else 306
	if first:
		var hint := "Hold to keep this throw spinning." if ledger.motion else "Hold and release to see your roll."
		_lines(center,y,"Tap Roll to add up the pips.",hint)
	else:
		_lines(center,y,"Take 5 points or risk another roll.","A 3 pays 16. A 4, 5 or 6 busts.")


func _lines(center: int, y: int, a: String, b: String) -> void:
	Ink.on_paper(content,Rect2(center-138,y,276,30),a,18,Ink.BOLD)
	Ink.on_paper(content,Rect2(center-138,y+30,276,30),b,17,Ink.BODY)


func _draw_rules() -> void:
	if nearby:
		_draw_nearby()
		return
	Ink.cel(content, RULES, Rect2(205,2,188,70) if wide else Rect2(42,7,240,90), _frame)
	for i in 4:
		var x := (16 + (i%2)*291) if wide else 20
		var y := (72 + floori(i/2.0)*67) if wide else (103 + i*64)
		Ink.on_paper(content,Rect2(x,y,280,28),INTRO[i][0],24)
		Ink.on_paper(content,Rect2(x,y+26,280,24),INTRO[i][1],17,Ink.BODY)
	Ink.on_paper(content,Rect2(18,204 if wide else 364,content.size.x-36,28),
			"Trade points for bucks in the shop.",16,Ink.BOLD)


func _draw_nearby() -> void:
	var mid := content.size.x*.5
	Raffle.banner(content,Rect2(mid-122,20,244,43),"MULTIPLAYER",_frame)
	var rules := [
		["JOIN A TABLE", "Web room or Android on the same Wi-Fi.", "2–4 players. Enter a code and a dare."],
		["RACE FOR BUCKS", "1 point pays 2 bucks. First to the goal", "wins. A new ticket costs 10 bucks."],
		["THREE HEARTS", "Short on bucks? One heart buys a ticket.", "At zero you’re out. Last survivor wins."],
		["HARD MODE", "If enabled, Cash Out locks with 6 or", "less to go. Roll until you hit or bust."]
	]
	for i in 4:
		var x := (14 + (i%2)*291) if wide else 18
		var y := (73 + floori(i/2.0)*70) if wide else (79+i*74)
		Ink.on_paper(content,Rect2(x,y,284,24),rules[i][0],21)
		for j in 2:
			Ink.on_paper(content,Rect2(x,y+23+j*19,284,20),rules[i][j+1],15,Ink.BODY)
	Ink.on_paper(content,Rect2(15,214 if wide else 373,content.size.x-30,22),
		"The winner sets a dare for everyone else.",15,Ink.BOLD)


func _draw_end() -> void:
	var exact := _mode == Step.EXACT
	var area := Rect2(25,73,257,158) if wide else Rect2(28,48,268,162)
	Ink.cel(content, TurnPrint.PERFECT if exact else TurnPrint.CASHED, GameLayout.contain(area,308.0/180), _frame)
	var mid := 449 if wide else 162
	Ink.on_paper(content,Rect2(mid-140,57 if wide else 218,280,46),"8 / 8" if exact else "5 / 8",40)
	_lines(mid,113 if wide else 276,"Exact hit. That’s 16 points." if exact else "You kept 5 points.",
		"Practice over. No tickets spent.")
