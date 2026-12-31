extends Page
## Name + room code, then one private sentence. The host can deal only
## after every seat has accepted the current rules.

enum Screen { PICK, JOIN, TABLE }
var screen := Screen.PICK
var nickname := LineEdit.new()
var code := LineEdit.new()
var draft := TextEdit.new()
var _box: Rect2
var _list: Rect2
var _paper: Rect2
var _error := ""
var _addresses: Array[String] = []
var _adapter := 0
var _revision := -1
var _editing := false
var _is_ready := false
var _connecting := false
var _draft_layer := Control.new()
var _raised := false
var _notice := Label.new()
var _notice_fade: Tween
var _swap: Tween
var _focus_field: Control
var _veil := Control.new()
var _keyboard_space := 0.0
var _browser: JavaScriptObject
var _web_room := false
var _android_guest := false


func build() -> void:
	header(LOGO)
	_veil.visible = false
	_veil.z_index = 4
	_veil.draw.connect(_draw_input_backdrop)
	_veil.gui_input.connect(_gui_input)
	add_child(_veil)
	if party.link.web:
		_browser = JavaScriptBridge.get_interface("cashNearby")
		_web_room = party.link.supports_web_rooms()
		_android_guest = _browser != null and not str(_browser.guestAddress()).is_empty()
	if not party.link.web:
		_addresses = RoomCode.networks()
	nickname.placeholder_text = "Your name"
	nickname.max_length = 10
	nickname.text = party.nick
	code.placeholder_text = "Room code"
	code.max_length = 12
	code.text_changed.connect(_compact_code)
	for field: LineEdit in [nickname,code]:
		_style(field)
		field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		field.clear_button_enabled = true
		field.text_changed.connect(func(_text): _say(""))
		field.text_submitted.connect(_submit.bind(field))
		add_child(field)
	_draft_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_draft_layer)
	_draft_layer.draw.connect(_draw_draft)
	_style(draft)
	draft.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	draft.placeholder_text = "Write a dare"
	draft.scroll_fit_content_height = false
	draft.text_changed.connect(_typed)
	draft.caret_changed.connect(_draft_layer.queue_redraw)
	_draft_layer.add_child(draft)
	_notice.mouse_filter = MOUSE_FILTER_IGNORE
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.add_theme_font_override("font", Ink.BOLD)
	_notice.add_theme_font_size_override("font_size",14)
	add_child(_notice)
	button("Host","HOST TABLE",Ink.RED,32,_host,"people")
	button("Join","JOIN TABLE",Ink.BLUE,31,_join)
	button("Adapter","",Ink.PAPER,17,_cycle_address)
	button("Invite","",Ink.BLUE,25,panel_requested.emit.bind("invite"))
	button("Rules","MATCH SETTINGS",Ink.YELLOW,18,panel_requested.emit.bind("options"))
	button("Ready","READY",Ink.RED,33,_ready_pressed)
	button("Edit","EDIT",Ink.BLUE,20,_edit)
	var finish := button("Finish","DONE",Ink.YELLOW,18,_dismiss_keyboard)
	finish.hide()
	finish.focus_mode = FOCUS_NONE
	finish.z_index = 6
	party.changed.connect(_changed)
	party.refused.connect(_refused)
	if party.phase == TableSession.Phase.LOBBY:
		screen = Screen.TABLE
	elif _android_guest or (party.link.web and not party.invite_consumed):
		if _android_guest:
			screen = Screen.JOIN
		var first_visit := not party.invite_consumed
		party.invite_consumed = true
		var bridge := JavaScriptBridge.get_interface("cashNearby")
		var invite := str(bridge.invitation()) if bridge else ""
		if not invite.is_empty():
			screen = Screen.JOIN
			# A camera scan has only a room code. A player who already
			# entered a name on the hosted page can carry it across.
			var fields := RoomCode.invitation_parts(invite)
			code.text = fields.code
			if first_visit and not fields.nick.is_empty():
				nickname.text = fields.nick
				_join.call_deferred()
	_sync()
	if party.last_message != "":
		_say(party.last_message)
		party.last_message = ""


func _compact_code(text: String) -> void:
	var compact := RoomCode.compact(text)
	if text == compact:
		return
	var caret := RoomCode.compact(text.left(code.caret_column)).length()
	code.text = compact
	code.caret_column = caret


func _style(field: Control) -> void:
	field.add_theme_font_override("font",Ink.BOLD)
	field.add_theme_font_size_override("font_size",18 if field == draft else 23)
	for key in ["font_color","font_readonly_color","font_uneditable_color","caret_color"]:
		field.add_theme_color_override(key,Ink.BLACK)
	field.add_theme_color_override("font_placeholder_color",Color("645f56"))
	field.add_theme_color_override("selection_color",Ink.BLUE)
	field.add_theme_color_override("font_selected_color",Ink.BLACK)
	field.add_theme_color_override("clear_button_color",Ink.BLACK)
	field.add_theme_color_override("clear_button_color_pressed",Ink.RED)
	for state in ["normal","focus","read_only"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Ink.PAPER
		style.set_corner_radius_all(8)
		style.set_border_width_all(3)
		style.border_color = Ink.RED if state == "focus" else Ink.BLACK
		style.set_content_margin_all(7)
		field.add_theme_stylebox_override(state,style)
	field.focus_entered.connect(_begin_input.bind(field))
	field.focus_exited.connect(_end_input.bind(field))


func _begin_input(field: Control) -> void:
	if field == draft and not draft.editable:
		return
	_focus_field = field


func _process(delta: float) -> void:
	super._process(delta)
	if not _focus_field:
		return
	var ratio := 0.0
	if _browser:
		ratio = _browser.keyboardInset()
	elif OS.has_feature("android") or OS.has_feature("ios"):
		ratio = float(DisplayServer.virtual_keyboard_get_height()) / maxf(1,DisplayServer.window_get_size().y)
	var available := size.y * (1.0-ratio)
	if (_raised != (ratio > .17)) or (_raised and absf(available-_keyboard_space) > 3.0):
		_raised = ratio > .17
		_keyboard_space = available
		if _raised:
			# Input follows tree order, independently of canvas z_index.
			_veil.move_to_front()
			var editor := _draft_layer if _focus_field == draft else _focus_field
			editor.move_to_front()
			buttons.Finish.move_to_front()
		layout()


func _dismiss_keyboard() -> void:
	if _focus_field:
		_focus_field.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _end_input(field: Control) -> void:
	if _focus_field == field:
		_focus_field = null
		_raised = false
		layout()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _focus_field:
		_dismiss_keyboard()


func _submit(_text: String, field: LineEdit) -> void:
	if field == nickname and screen == Screen.JOIN:
		code.grab_focus()
	elif field == code:
		_join()
	else:
		field.release_focus()


func _typed() -> void:
	if draft.text.contains("\n") or draft.text.length() > Stakes.MAX_CHARS:
		var old := draft.get_caret_column()
		draft.text = draft.text.replace("\n"," ").left(Stakes.MAX_CHARS)
		draft.set_caret_column(mini(old,draft.text.length()))
	_say("")
	_draft_layer.queue_redraw()


func _say(text: String) -> void:
	if _error == text:
		return
	_error = text
	if _notice_fade and _notice_fade.is_valid():
		_notice_fade.kill()
	_notice_fade = Ink.transition(self)
	_notice_fade.tween_property(_notice,"modulate:a",0,.065)
	_notice_fade.tween_callback(func(): _notice.text = text)
	_notice_fade.tween_property(_notice,"modulate:a",1,.1)
	queue_redraw()


func _cycle_address() -> void:
	_adapter = (_adapter+1) % _addresses.size()
	cue.emit("tap")
	_sync()


func _host() -> void:
	if screen != Screen.PICK or _connecting or locked:
		return
	if _focus_field:
		_focus_field.release_focus()
	var address := "" if _addresses.is_empty() else _addresses[_adapter]
	var message := party.host(nickname.text,address)
	_say(message)
	if party.phase == TableSession.Phase.CONNECTING:
		_connecting = true
		_sync()


func _join() -> void:
	if _connecting or locked:
		return
	if screen == Screen.PICK:
		_swap_to(Screen.JOIN)
		return
	if _focus_field:
		_focus_field.release_focus()
	var message := party.join(nickname.text,code.text)
	_say(message)
	_connecting = message.is_empty()
	_sync()


func _refused(reason: String) -> void:
	_connecting = false
	_sync()
	_say(reason)


func _changed() -> void:
	if party.phase != TableSession.Phase.LOBBY:
		return
	if screen != Screen.TABLE:
		_connecting = false
		_swap_to(Screen.TABLE)
		return
	_sync()


func _swap_to(dest: Screen) -> void:
	if _focus_field:
		_focus_field.release_focus()
	if _swap and _swap.is_valid():
		_swap.kill()
	cue.emit("paper")
	locked = true
	_swap = Ink.transition(self)
	_swap.tween_property(self,"modulate:a",0,.115)
	_swap.tween_callback(func():
		screen = dest
		_say("")
		_sync()
		locked = false)
	_swap.tween_property(self,"modulate:a",1,.18)


func _sync() -> void:
	var table := screen == Screen.TABLE
	nickname.visible = not table
	code.visible = screen == Screen.JOIN
	nickname.editable = not _connecting
	code.editable = not _connecting
	_draft_layer.visible = table
	buttons.Host.visible = screen == Screen.PICK
	buttons.Host.enable(not _connecting)
	if _web_room:
		buttons.Host.label("OPENING…" if _connecting else "HOST WEB ROOM", "", "people",_connecting)
	elif party.link.web:
		buttons.Host.point_size = 23
		buttons.Host.label("TEST IN TWO TABS","This device only")
		buttons.Host.paint = Ink.BLUE
		buttons.Join.paint = Ink.RED
	else:
		buttons.Host.label("HOST TABLE", "", "people")
	buttons.Join.visible = not table
	buttons.Join.label("CONNECTING" if _connecting and screen == Screen.JOIN else "JOIN TABLE")
	buttons.Join.enable(not _connecting)
	buttons.Adapter.visible = _addresses.size() > 1 and screen == Screen.PICK
	if buttons.Adapter.visible:
		buttons.Adapter.label("NETWORK    %s    >" % _addresses[_adapter])
	for item in [buttons.Rules,buttons.Invite,buttons.Ready]:
		item.visible = table
	buttons.Edit.hide()
	if table and not party.mine().is_empty():
		if _revision >= 0 and _revision != party.revision:
			_editing = false
			_say("Rules changed. Ready up again.")
		_revision = party.revision
		_is_ready = party.mine().ready and not _editing
		draft.editable = not _is_ready
		draft.focus_mode = FOCUS_ALL if draft.editable else FOCUS_NONE
		var subtitle := "TAP TO INVITE" if party.hosting() else "ROOM CODE"
		buttons.Invite.label(party.code, "THIS DEVICE ONLY" if party.link.tabs else subtitle)
		buttons.Rules.label("MATCH SETTINGS" if party.hosting() else "MATCH RULES",
			"Hard %s  ·  Shop %s" % ["ON" if party.hard else "OFF",
				"OFF" if party.cooldown_ms == 0 else "%ss" % String.num(party.cooldown_ms * .001,1)])
		buttons.Edit.visible = _is_ready
		var deal := party.ready_to_start() and not _editing
		buttons.Ready.label(("START" if deal else "WAITING") if _is_ready else "READY", "", "", true)
		buttons.Ready.enable(deal or not _is_ready)
	layout()
	queue_redraw()


func _edit() -> void:
	_editing = true
	party.set_ready(false)
	_sync()
	draft.grab_focus()


func _ready_pressed() -> void:
	if _is_ready:
		if party.ready_to_start():
			party.start()
		return
	var text := Stakes.clean(draft.text)
	var refusal := Stakes.check(text)
	if refusal:
		_say(refusal)
		return
	draft.release_focus()
	_editing = false
	_say(party.propose(text))
	cue.emit("stamp")
	_sync()


func back() -> void:
	if _focus_field:
		_focus_field.release_focus()
		return
	match screen:
		Screen.TABLE: panel_requested.emit("leave")
		Screen.JOIN:
			party.leave()
			_connecting = false
			if _android_guest:
				go("home")
			else:
				_swap_to(Screen.PICK)
		_:
			if _connecting:
				party.leave()
				_connecting = false
			go("home")


func layout() -> void:
	header_layout()
	var g := grid
	var u := g.compact
	var w := g.width
	var a := g.lane()
	var b := g.lane(true)
	_veil.visible = _raised
	buttons.Finish.visible = _raised
	if _raised:
		place(_veil,Rect2(Vector2.ZERO,size))
		place(buttons.Finish,Rect2(size.x-108,16,87,44))
		_veil.queue_redraw()
	if screen == Screen.TABLE:
		var top := a.position.y
		var x := b.position.x
		var wide := g.wide
		if wide:
			top += maxf(0, a.size.y - 267*u)*.48
		else:
			top += g.extra*.05
		place(buttons.Invite,Rect2(g.left,top,w*.475,66*u))
		place(buttons.Rules,Rect2(g.left+w*.475+9,top,w*.525-9,66*u))
		var panel_h := g.y(127 if not wide else 153,.12)
		_list = Rect2(g.left, top+102*u, w, panel_h)
		var end := b.end.y
		if wide:
			end -= maxf(0,b.size.y-297*u)*.4
		var button_width := w-(86 if _is_ready else 0)
		place(buttons.Ready,Rect2(x+w-button_width,end-62*u,button_width,62*u))
		place(buttons.Edit,Rect2(x,end-62*u,76,62*u))
		place(_notice,Rect2(x-4,end-91*u,w+8,25*u))
		var start := (_list.end.y + 10*u) if not wide else maxf(b.position.y,end-299*u)
		var banner_h := 59*u
		_box = Rect2(x,start,w,banner_h)
		_paper = Rect2(x,start+banner_h+4*u,w,end-97*u-start-banner_h-4*u)
		if _raised:
			_paper.position = Vector2((size.x-w)*.5,68)
			_paper.size.y = clampf(_keyboard_space-86,78,208)
		_draft_layer.z_index = 5 if _raised else 0
		place(_draft_layer,_paper)
		place(draft, Rect2(16,10,w-32,_paper.size.y-32))
		_draft_layer.queue_redraw()
	else:
		var y := a.position.y + a.size.y*.38
		if not g.wide:
			y = g.y(184,.27)
		_box = Rect2(g.left,y-49*u,w,59*u)
		var start := b.get_center().y - 121*u if g.wide else g.foot(313)-g.extra*.51
		var x := g.right
		place(nickname,Rect2(x,start,w,54*u))
		place(code,Rect2(x,start+64*u,w,54*u))
		place(_notice,Rect2(x-3,start+119*u,w+6,24*u) if screen == Screen.JOIN else Rect2(x-3,start+57*u,w+6,24*u))
		place(buttons.Host,Rect2(x,start+86*u,w,62*u))
		place(buttons.Join,Rect2(x,start+158*u,w,62*u))
		place(buttons.Adapter,Rect2(x,start+225*u,w,43*u))
		if _raised and _focus_field:
			_focus_field.position = Vector2((size.x-w)*.5,68)
		code.z_index = 5 if _raised and code == _focus_field else 0
		nickname.z_index = 5 if _raised and nickname == _focus_field else 0


func _draw_input_backdrop() -> void:
	if not _raised:
		return
	_veil.draw_rect(Rect2(10,10,size.x-20,size.y-20),Ink.sheet())
	var heading_text := "WRITE A DARE" if _focus_field == draft else ("YOUR NAME" if _focus_field == nickname else "ROOM CODE")
	Ink.on_paper(_veil,Rect2(24,17,size.x-147,42),heading_text,21,Ink.DISPLAY,HORIZONTAL_ALIGNMENT_LEFT)


func step() -> void:
	_draft_layer.queue_redraw()


func _draw() -> void:
	var warning := Color("ff8089") if Ink.dark else Color("b21522")
	if _notice.get_theme_color("font_color") != warning:
		_notice.add_theme_color_override("font_color",warning)
	heading()
	if screen == Screen.TABLE:
		_draw_table()
		return
	var u := grid.compact
	var w := grid.width
	var x := grid.left
	Raffle.banner(self,_box,"MULTIPLAYER" if screen == Screen.PICK else "JOIN TABLE",frame)
	var y := _box.end.y + 12*u
	Ink.on_paper(self,Rect2(x,y,w,30*u),"2–4 PLAYERS  ·  RACE TO 500 BUCKS",20)
	Ink.on_paper(self,Rect2(x,y+32*u,w,24*u),"Win and everyone else does your dare.",16,Ink.BOLD)
	var hint := "Host offline on Wi-Fi or a hotspot."
	if _web_room:
		hint = "Play from different phones or computers."
	elif _android_guest:
		hint = "Keep both devices on the same Wi-Fi."
	elif party.link.web:
		hint = "Local test. Use two tabs on this device."
	Ink.on_paper(self,Rect2(x,y+58*u,w,24*u),hint,16,Ink.BODY)
	if screen == Screen.JOIN:
		var tip := "Web codes open in your browser." if not party.link.web else "Enter the host’s room code."
		if _android_guest and not code.text.is_empty() and nickname.text.is_empty():
			tip = "Your code is filled in. Add your name."
		Ink.on_paper(self,Rect2(x,y+84*u,w,24*u),tip,16,Ink.BODY)
	elif not grid.wide and not buttons.Adapter.visible:
		var copy := "Trade points and buy tickets in the shop."
		if _web_room:
			copy = "Web rooms use PeerJS to connect."
		elif party.link.web:
			copy = "Tab tests stay on this device."
		Ink.on_paper(self, Rect2(grid.right,buttons.Join.get_rect().end.y+7*u,w,26*u),copy,15,Ink.BODY)


func _draw_table() -> void:
	if party.rows.is_empty():
		return
	var g := grid
	var u := g.compact
	var w := g.width
	var summary := "FIRST TO %d BUCKS   /   %s" % [party.goal, "3 HEARTS" if party.lives else "NO LIVES LIMIT"]
	Ink.on_paper(self,Rect2(g.left,_list.position.y-34*u,w,30*u),summary,18)
	Ink.panel(self,_list,Ink.BLUE,8,2.8,0,frame)
	var row := _list.size.y/4
	for i in 4:
		var y := _list.position.y + i*row
		if i:
			draw_dashed_line(Vector2(g.left+3,y),Vector2(g.left+w-3,y),Ink.BLACK,1.4,4)
		var spot := Rect2(g.left+10,y,w-20,row)
		var active := i < party.rows.size()
		var name_text := "OPEN"
		var status := ""
		var color := Color(0,0,0,.48)
		if active:
			var data: Dictionary = party.rows[i]
			name_text = data.nick.to_upper() + ("  (YOU)" if data.id == party.id else "")
			status = ("HOST  " if data.id == 1 else "") + ("READY" if data.ready else "WRITING")
			color = Ink.BLACK
		if active and party.rows[i].id == 1:
			Ink.icon(self,"point",spot.position+Vector2(10,row/2),20)
		else:
			Ink.words(self,Rect2(spot.position,Vector2(20,row)),str(i+1),16,Ink.BOLD,color)
		Ink.words(self,spot.grow_individual(-25,0,-w*.4,0),name_text,18,Ink.DISPLAY,color,HORIZONTAL_ALIGNMENT_LEFT)
		Ink.words(self,spot.grow_individual(-w*.55,0,0,0),status,14,Ink.BOLD,color,HORIZONTAL_ALIGNMENT_RIGHT)
	var x := _box.position.x
	var y := _box.position.y
	Ink.on_paper(self,Rect2(x,y,w,32*u),"SET THE STAKES",29)
	Ink.on_paper(self,Rect2(x,y+34*u,w,23*u),"If I win, everyone else has to…",17,Ink.BOLD)
	if _error.is_empty():
		Ink.words(self,_notice.get_rect(),"Keep it safe. Anyone can pass.",14,Ink.BOLD,_notice.get_theme_color("font_color"))


func _draw_draft() -> void:
	if not _draft_layer.visible:
		return
	var area := Rect2(Vector2.ZERO,_draft_layer.size)
	Raffle.ticket(_draft_layer,area,Ink.YELLOW,frame,false)
	var n := Stakes.clean(draft.text).split(" ",false).size()
	var counter := "%d/39 WORDS   ·   %d/160" % [n, draft.text.length()]
	Ink.words(_draft_layer,Rect2(15,area.end.y-22,area.size.x-30,19),counter,12,Ink.BOLD)
