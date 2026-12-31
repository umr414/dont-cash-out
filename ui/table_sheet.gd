extends DialogSheet

var party: TableSession
var kind: String
var leaving := false
var _board: Standings
var _accept: Press
var _stay: Press
var _qr: TextureRect


func build() -> void:
	content.draw.connect(_draw_page)
	if kind == "standings":
		_tall_size = Vector2(328,434)
		_wide_size = Vector2(564,304)
		_board = Standings.new()
		_board.party = party
		_board.moving = ledger.motion
		content.add_child(_board)
		_accept = make_button("BACK", Ink.YELLOW,23,back)
	elif kind == "leave":
		_tall_size = Vector2(324,265)
		_wide_size = Vector2(416,248)
		_accept = make_button("LEAVE",Ink.RED,21,_exit)
		_stay = make_button("STAY",Ink.YELLOW,21,back)
	else:
		_tall_size = Vector2(324,363)
		_wide_size = Vector2(478,310)
		if not party.invite_url().is_empty():
			_tall_size = Vector2(324,511)
			_wide_size = Vector2(564,312)
			_qr = TextureRect.new()
			_qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_qr.texture = ImageTexture.create_from_image(InviteCode.render(party.invite_url()))
			_qr.mouse_filter = MOUSE_FILTER_IGNORE
			content.add_child(_qr)
		_accept = make_button("GOT IT",Ink.YELLOW,20,back)
		_stay = make_button("COPY LINK" if _qr else "COPY CODE",Ink.BLUE,19,_copy)


func _exit() -> void:
	leaving = true
	done.emit()


func _copy() -> void:
	var link := party.code
	if not party.invite_url().is_empty():
		link = party.invite_url()
	DisplayServer.clipboard_set(link)
	_stay.label("COPIED","","",true)
	cue.emit("stamp")


func arrange() -> void:
	var x := (content.size.x - 280)*.5
	var y := content.size.y-78
	if _qr:
		var extent := _qr.texture.get_size() * floorf(200.0 / _qr.texture.get_width())
		var center := Vector2(127,156) if wide else Vector2(162,220)
		place(_qr,Rect2(center-extent*.5,extent))
		if wide:
			x = 253
	if _board:
		place(_board,Rect2(17,27,317,236) if wide else Rect2(13,74,302,239))
		place(_accept,Rect2(356,208,185,58) if wide else Rect2(x,y,280,58))
	else:
		place(_stay,Rect2(x,y,139,58))
		place(_accept,Rect2(x+150,y,130,58))


func _draw_page() -> void:
	var middle := content.size.x*.5
	if _board:
		var pos := 447.0 if wide else middle
		Raffle.banner(content, Rect2(pos-(94 if wide else 120),60 if wide else 21,188 if wide else 240,43), "STANDINGS",_frame)
		var y := 115 if wide else 312
		Ink.on_paper(content,Rect2(pos-103,y,206,26),"FIRST TO %s BUCKS" % party.goal,19)
		var foot := "Out of hearts. Watch the race." if party.mine().get("out",0) else "You’re in yellow."
		Ink.on_paper(content,Rect2(pos-103,y+24,206,21),foot,15,Ink.BODY)
		return
	if kind == "leave":
		var ending := party.hosting() or party.at_stakes()
		Raffle.banner(content,Rect2(middle-126,23,252,44),"LEAVE TABLE?",_frame)
		var note := "This closes the table for everyone." if ending else "You can rejoin before it starts."
		Ink.on_paper(content,Rect2(middle-139,90,278,27),note,17,Ink.BOLD)
		Ink.on_paper(content,Rect2(middle-139,118,278,27),"Your solo game stays safe.",16,Ink.BODY)
	elif _qr:
		var mid := 393.0 if wide else middle
		var y := 27 if wide else 17
		Ink.on_paper(content,Rect2(mid-137,y,274,27),"WEB ROOM" if party.link.online else "ROOM CODE",21)
		Raffle.ticket(content,Rect2(mid-135,y+31,270,58),Ink.BLUE,_frame)
		Ink.words(content,Rect2(mid-113,y+31,226,58),party.code,35)
		y = 127 if wide else 326
		Ink.on_paper(content,Rect2(mid-141,y,282,26),"SCAN TO JOIN IN A BROWSER",20)
		var note := "Use the same Wi-Fi or hotspot."
		var address := party.invite_url()
		if party.link.online:
			note = "Or enter the code on another device."
			address = "Internet needed to join."
		Ink.on_paper(content,Rect2(mid-141,y+28,282,21),note,16,Ink.BODY)
		Ink.on_paper(content,Rect2(mid-141,y+58,282,23),address,15,Ink.BOLD)
	else:
		var y := 15 if wide else 29
		Ink.on_paper(content,Rect2(10,y,content.size.x-20,30),"THIS DEVICE ONLY" if party.link.tabs else "ROOM CODE",24)
		Raffle.ticket(content,Rect2(middle-135,y+38,270,69),Ink.BLUE,_frame)
		Ink.words(content,Rect2(middle-111,y+38,222,68),party.code,39)
		var hint := "Join the same Wi-Fi or hotspot."
		var bottom := "Open Multiplayer, then Join Table."
		var tail := "Enter this code on your friend’s device."
		if party.link.online:
			hint = "You’re in a web room."
			bottom = "The host can invite more players."
			tail = "Stay in this tab during the game."
		elif party.link.tabs:
			hint = "Open a second tab on this device."
			bottom = "Use the same browser and Join Table."
			tail = "For two devices, open the web preview."
		for i in 3:
			Ink.on_paper(content,Rect2(middle-145,y+117+i*24,290,24),[hint,bottom,tail][i],16,Ink.BOLD if i==0 else Ink.BODY)
