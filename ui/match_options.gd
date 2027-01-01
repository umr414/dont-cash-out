extends DialogSheet
## Stage lobby edits until Save. A new rule set clears the old ready votes.

var party: TableSession
var _goal := LevelSlider.new()
var _delay := LevelSlider.new()
var _lives: Press
var _hard: Press
var _apply: Press
var _cancel: Press
var _use_lives := true
var _difficult := false
var _confirm := false
var _host := false
var _custom_target := false


func build() -> void:
	_tall_size = Vector2(324, 546)
	_wide_size = Vector2(576, 350)
	content.draw.connect(_draw_page)
	_host = party.hosting() and party.phase == TableSession.Phase.LOBBY
	_use_lives = party.lives
	_difficult = party.hard
	_goal.min_value = MatchHand.MIN_GOAL
	_goal.max_value = PassTable.LIMIT if party is PassTable else MatchHand.MAX_GOAL
	_goal.step = MatchHand.STEP
	_goal.value = party.goal
	_custom_target = party is PassTable or party.goal != (MatchHand.HARD_GOAL if party.hard else MatchHand.DEFAULT_GOAL)
	_goal.editable = _host
	_goal.accessibility_name = "Points to win" if party is PassTable else "Bucks to win"
	_goal.value_changed.connect(func(_value): _custom_target = true; content.queue_redraw())
	content.add_child(_goal)
	_delay.max_value = TableRules.MAX_COOLDOWN / 1000.0
	_delay.step = TableRules.COOLDOWN_STEP / 1000.0
	_delay.value = party.cooldown_ms / 1000.0
	_delay.editable = _host
	_delay.accessibility_name = "Shared shop cooldown in seconds"
	_delay.value_changed.connect(func(_value): content.queue_redraw())
	content.add_child(_delay)
	_lives = make_button("", Ink.YELLOW, 23, _toggle_hearts)
	_hard = make_button("", Ink.YELLOW, 23, _explain.bind(true))
	_apply = make_button("", Ink.RED, 24, _accept)
	_cancel = make_button("CANCEL", Ink.PAPER, 20, back)
	_sync()
	if not _host:
		party.changed.connect(_read_rules)


func _read_rules() -> void:
	if party.phase != TableSession.Phase.LOBBY or busy:
		return
	_goal.set_value_no_signal(party.goal)
	_delay.set_value_no_signal(party.cooldown_ms / 1000.0)
	_use_lives = party.lives
	_difficult = party.hard
	_sync()


func _sync() -> void:
	for toggle: Press in [_lives,_hard]:
		var on := _use_lives if toggle == _lives else _difficult
		toggle.label("ON" if on else "OFF")
		toggle.paint = Ink.YELLOW if on else Ink.BLUE
		toggle.enable(_host)
		toggle.accessibility_name = ("Lives " if toggle == _lives else "Hard mode ") + toggle.title
		toggle.queue_redraw()
	_apply.label(("TURN OFF" if _difficult else "TURN ON") if _confirm else ("SAVE" if _host else "GOT IT"))
	_cancel.visible = _host
	content.queue_redraw()


func arrange() -> void:
	for item in [_goal, _delay, _lives, _hard]:
		item.visible = not _confirm
	if party is PassTable:
		_delay.hide()
	if wide:
		place(_goal, Rect2(25,100,244,43))
		place(_delay, Rect2(25,192,244,43))
		place(_lives, Rect2(459,88,88,52))
		place(_hard, Rect2(459,168,88,52))
	else:
		place(_goal, Rect2(27,107,270,43))
		place(_delay, Rect2(27,202,270,43))
		place(_lives, Rect2(205,282,91,52))
		place(_hard, Rect2(205,356,91,52))
	var x := 149 if wide else 22
	var y := 271 if wide else 462
	place(_cancel, Rect2(x,y,119,59))
	place(_apply, Rect2(x+131,y,148,59) if _host else Rect2(x,y,279,59))


func _toggle_hearts() -> void:
	if _host:
		_use_lives = not _use_lives
		cue.emit("tap")
		_sync()


func _explain(showing: bool) -> void:
	if not _host:
		return
	cue.emit("paper")
	replace_page(func():
		_confirm = showing
		_sync())


func back() -> void:
	if _confirm:
		_explain(false)
	else:
		super.back()


func _accept() -> void:
	if _confirm:
		_difficult = not _difficult
		if not _custom_target:
			_goal.set_value_no_signal(MatchHand.HARD_GOAL if _difficult else MatchHand.DEFAULT_GOAL)
		_explain(false)
		return
	if _host:
		party.configure(int(_goal.value), _use_lives, _difficult, roundi(_delay.value * 1000.0))
	done.emit()


func _draw_page() -> void:
	var mid := content.size.x*.5
	Raffle.banner(content,Rect2(mid-130,22,260,43),"HARD MODE" if _confirm else "MATCH SETTINGS",_frame)
	if _confirm:
		var y := 130 if wide else 203
		Raffle.lock(content,Vector2(mid,98 if wide else 146),33 if wide else 49)
		Ink.on_paper(content,Rect2(mid-146,y,292,30),"6 OR LESS TO GO?",26)
		Ink.on_paper(content,Rect2(mid-146,y+34,292,24),"Cash Out locks for everyone.",18,Ink.BOLD)
		Ink.on_paper(content,Rect2(mid-146,y+59,292,24),"Roll until you hit the target or bust.",17,Ink.BODY)
		var text := "Try 250 bucks for a short match." if wide else "250 bucks suits a short match."
		if party is PassTable:
			text = "This rule applies to every turn."
		Ink.on_paper(content,Rect2(mid-146,y+87,292,23),text,15,Ink.BOLD)
		return
	var x := 25 if wide else 27
	var w := 244 if wide else 270
	var unit := "PTS" if party is PassTable else "BUCKS"
	Ink.on_paper(content,Rect2(x,_goal.position.y-29,w,30),"FIRST TO %s %s" % [int(_goal.value),unit],24)
	var y := int(_goal.position.y + 38)
	Ink.on_paper(content,Rect2(x,y,55,22),"50",15,Ink.BOLD,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.on_paper(content,Rect2(x+w-55,y,55,22),str(int(_goal.max_value)),15,Ink.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	if party is PassTable:
		var tip := Rect2(x,_delay.position.y-13,w,71)
		Raffle.ticket(content,tip,Ink.BLUE,_frame,false)
		Ink.words(content,Rect2(x+10,tip.position.y+7,w-20,28),"ONE TICKET PER TURN",20)
		Ink.words(content,Rect2(x+12,tip.position.y+35,w-24,24),"Trading keeps your score.",16,Ink.BOLD)
	else:
		var duration := "OFF" if _delay.value == 0 else "%ss" % String.num(_delay.value, 1)
		Ink.on_paper(content,Rect2(x,_delay.position.y-29,w,29),"SHOP COOLDOWN   " + duration,22)
		Ink.on_paper(content,Rect2(x,_delay.position.y+40,w,24),"A purchase pauses buying for everyone.",14,Ink.BOLD)
	x = 300 if wide else 26
	for i in 2:
		y = int([_lives,_hard][i].position.y)
		Ink.on_paper(content,Rect2(x,y,149,30),["LIVES", "HARD MODE"][i],24,Ink.DISPLAY,HORIZONTAL_ALIGNMENT_LEFT)
		var detail := "3 hearts" if _use_lives else "Free rescues"
		if i:
			detail = "Lock at 6 or less" if _difficult else "Cash out freely"
		Ink.on_paper(content,Rect2(x,y+28,155,20),detail,15,Ink.BODY,HORIZONTAL_ALIGNMENT_LEFT)
	var note := "Changes reset Ready." if _host else "The host sets the rules."
	if party is PassTable:
		note = "Last player standing also wins." if _use_lives else "Everyone plays until someone wins."
	Ink.on_paper(content,Rect2(290 if wide else 22,235 if wide else 425,260 if wide else 280,25),note,15,Ink.BOLD)
