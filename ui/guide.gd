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
const Practice := preload("res://ui/practice.gd")
var nearby := false
var auto_practice := false
var _lesson: Practice
var _try: Press
var _switch: Press
var _ok: Press


func build() -> void:
	_tall_size = Vector2(324, 490)
	_wide_size = Vector2(598, 320)
	content.draw.connect(_draw_page)
	_try = make_button("TRY IT", Ink.YELLOW, 24, _begin)
	_switch = make_button("", Ink.BLUE, 18, _toggle_mode)
	_ok = make_button("GOT IT", Ink.BLUE, 25, back)
	if auto_practice:
		_add_lesson()


func _toggle_mode() -> void:
	cue.emit("paper")
	replace_page(func(): nearby = not nearby)


func _begin() -> void:
	cue.emit("paper")
	replace_page(_add_lesson)


func _add_lesson() -> void:
	for control in [_try, _switch, _ok]:
		control.hide()
	_lesson = Practice.new()
	_lesson.preferences = ledger
	_lesson.size = GameLayout.PHONE
	_lesson.cue.connect(cue.emit)
	_lesson.finished.connect(back)
	content.add_child(_lesson)
	if _safe.has_area():
		fit(_safe)


func fit(safe: Rect2) -> void:
	if not _lesson:
		super.fit(safe)
		return
	_safe = safe
	if not safe.has_area() or not content.is_inside_tree():
		return
	# Practice uses the same phone/spread breakpoints as a real ticket.
	var fitted := GameLayout.fit(safe.size, ledger.gui_size)
	content.scale = Vector2.ONE * fitted.z
	content.size = Vector2(fitted.x, fitted.y)
	content.position = safe.get_center() - content.size * fitted.z * .5
	wide = content.size.x > GameLayout.PHONE_LIMIT.x + 1
	arrange()
	queue_redraw()


func _draw() -> void:
	if not _lesson:
		super._draw()
		return
	draw_rect(Rect2(Vector2.ZERO,size), Ink.BLUE)
	draw_set_transform(content.position, 0.0, content.scale)
	draw_rect(Rect2(Vector2.ZERO,content.size), Ink.sheet())
	Ink.panel(self,Rect2(Vector2.ONE * 6,content.size - Vector2.ONE * 12),Ink.sheet(),6,3.5)
	draw_set_transform(Vector2.ZERO)


func _gui_input(event: InputEvent) -> void:
	# Only Skip, Back, and the final button can leave a practice ticket.
	if not _lesson:
		super._gui_input(event)


func arrange() -> void:
	if _lesson:
		_lesson.size = content.size
		return
	_try.visible = not nearby
	_switch.label("SOLO RULES" if nearby else "MULTIPLAYER")
	place(_try, Rect2(80,245,113,56) if wide else Rect2(17,406,80,62))
	place(_switch, Rect2(202,245,169,56) if wide else Rect2(105,406,112,62))
	place(_ok, Rect2(383,245,115,56) if wide else Rect2(225,406,82,62))
	if nearby:
		place(_switch, Rect2(154,245,138,56) if wide else Rect2(21,406,135,62))
		place(_ok, Rect2(306,245,138,56) if wide else Rect2(168,406,135,62))


func _draw_page() -> void:
	if not _lesson:
		_draw_rules()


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
		["JOIN A TABLE", "Play online or use an Android hotspot.", "2–4 players. Enter a code and a dare."],
		["RACE FOR BUCKS", "Trade points in the shop to win.", "A purchase can pause sales for all."],
		["PASS & PLAY", "Share one phone. One run each turn.", "Race for points. Trading keeps your score."],
		["OPTIONAL RULES", "A rescue costs a heart with Lives on.", "Hard Mode locks Cash Out at 6 or less."]
	]
	for i in 4:
		var x := (14 + (i%2)*291) if wide else 18
		var y := (73 + floori(i/2.0)*70) if wide else (79+i*74)
		Ink.on_paper(content,Rect2(x,y,284,24),rules[i][0],21)
		for j in 2:
			Ink.on_paper(content,Rect2(x,y+23+j*19,284,20),rules[i][j+1],15,Ink.BODY)
	Ink.on_paper(content,Rect2(15,214 if wide else 373,content.size.x-30,22),
		"At a table, everyone else does the winner’s dare.",15,Ink.BOLD)
