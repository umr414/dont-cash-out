extends DialogSheet
## Behind the small help link in Multiplayer. A hotspot is a LAN, even
## when the Android host is completely disconnected from the Internet.

var _ok: Press
var local_table: PassTable
const PASS_STEPS := [
	["Buy one ticket", "Trade points for bucks if needed.", "Your total score never drops."],
	["Scratch and roll", "Cash out to score, hit the target", "for double, or go over for zero."],
	["Pass the phone", "After one run, hand it over.", "Tap the blue ticket for standings."]
]
const STEPS := [
	["Get connected", "Turn on one phone’s hotspot.", "Everyone joins it over Wi-Fi."],
	["Host on Android", "Open Multiplayer, enter a name", "and tap Host Offline."],
	["Join the table", "Pick Join Table on the other phones.", "Enter the name and room code."]
]


func build() -> void:
	_tall_size = Vector2(324,466)
	_wide_size = Vector2(504,356)
	_ok = make_button("GOT IT",Ink.YELLOW,24,back)
	content.draw.connect(_print_steps)


func arrange() -> void:
	place(_ok,Rect2(21,content.size.y-74,content.size.x-42,54))


func _print_steps() -> void:
	var w := content.size.x
	var list := PASS_STEPS if local_table else STEPS
	var title := "PASS & PLAY" if local_table else "OFFLINE PLAY"
	var detail := "Same Wi-Fi or hotspot. No data needed."
	var foot := "Browser? Scan the host’s QR code."
	if local_table:
		detail = "First to %s points wins." % local_table.goal
		foot = "Broke? Lose a heart for a ticket." if local_table.lives else "Broke? Get one free ticket."
		if local_table.lives:
			detail += " Last standing wins too."
	Ink.on_paper(content,Rect2(12,12,w-24,36),title,31)
	Ink.on_paper(content,Rect2(16,47,w-32,22),detail,16,Ink.BOLD)
	for i in list.size():
		var step: Array = list[i]
		var y := (76 + 54*i) if wide else (89 + 84*i)
		content.draw_circle(Vector2(37,y+22),17,Ink.BLACK,true,-1,true)
		content.draw_circle(Vector2(37,y+22),14,Ink.YELLOW,true,-1,true)
		Ink.words(content,Rect2(19,y+6,36,32),str(i+1),22)
		if wide:
			Ink.on_paper(content,Rect2(62,y,140,44),step[0],20,Ink.DISPLAY,HORIZONTAL_ALIGNMENT_LEFT)
			for j in 2:
				Ink.on_paper(content,Rect2(206,y+21*j,277,22),step[j+1],16,Ink.BODY,HORIZONTAL_ALIGNMENT_LEFT)
		else:
			Ink.on_paper(content,Rect2(63,y,w-77,24),step[0],20,Ink.DISPLAY,HORIZONTAL_ALIGNMENT_LEFT)
			for j in 2:
				Ink.on_paper(content,Rect2(63,y+25+20*j,w-77,21),step[j+1],16,Ink.BODY,HORIZONTAL_ALIGNMENT_LEFT)
	var tip := Rect2(19,content.size.y-119,w-38,34)
	Ink.panel(content,tip,Ink.BLUE,6,2.3,0,_frame)
	Ink.words(content,tip,foot,16,Ink.BOLD)
