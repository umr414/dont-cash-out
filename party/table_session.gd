class_name TableSession
extends Node
## One match, one host, two to four seats. The preview's solo ledger is
## never passed here. A peer can send actions but cannot submit a score.

signal changed
signal stopped(reason: String)
signal refused(reason: String)

enum Phase { OFF, CONNECTING, LOBBY, PLAYING, FINAL }
const HOST := TableLink.HOST
# Don't mix builds that disagree about who takes the winning dare.
const VERSION := 3
const GONE := "Table closed. No dare this time."
const NO_ROOM := "Check the code and game version."
const WEB_TIMEOUT := 90000

var link := TableLink.new()
var guest_page := GuestPage.new()
var web_available := false
var phase := Phase.OFF
var id := 0
var nick := ""
var invite_consumed := false
var last_message := ""
var code := ""
var address := ""
var rows: Array = []
var hand: MatchHand
var winner := 0
var elapsed := 0
var reveals := {}
var _private_dare := ""
var hard := false
var lives := true
var goal := MatchHand.DEFAULT_GOAL
var revision := 0
var _rules: TableRules
var _last_heard := {}
var _ping_at := 0


func _ready() -> void:
	add_child(link)
	add_child(guest_page)
	link.received.connect(_receive)
	link.entered.connect(_hello)
	link.departed.connect(_disconnected)
	link.setup_failed.connect(_fail)
	set_process(false)


func hosting() -> bool:
	return id == HOST


func invite_url() -> String:
	if not hosting():
		return ""
	if link.online:
		return RoomCode.WEB_GAME + code
	return RoomCode.web_url(address,code) if web_available else ""


func mine() -> Dictionary:
	return TableRules.lookup(rows, id)


func at_stakes() -> bool:
	return phase in [Phase.PLAYING, Phase.FINAL]


func ready_to_start() -> bool:
	return hosting() and _rules != null and _rules.can_deal()


func configure(target: int, use_lives: bool, hard_mode: bool) -> void:
	if hosting() and phase == Phase.LOBBY:
		_rules.configure(target, use_lives, hard_mode)
		_publish()


func host(player: String, adapter := "") -> String:
	if phase != Phase.OFF:
		return "Leave this room first."
	nick = Stakes.clean(player)
	var error := Stakes.name_error(nick)
	if error:
		return error
	address = adapter
	if link.web:
		code = RoomCode.web_code(not link.supports_web_rooms())
	else:
		if address.is_empty():
			var options := RoomCode.networks()
			if options.is_empty():
				return "Connect to Wi-Fi or a hotspot."
			address = options[0]
		code = RoomCode.for_ip(address, randi())
		if code.is_empty() and address != "127.0.0.1":
			return "Choose a local Wi-Fi address."
		if address == "127.0.0.1":
			code = RoomCode.for_ip("192.168.1.2", randi())
	if link.open(true, code, address) != OK:
		return "Can't open a table here. Try again."
	id = HOST
	if not link.web:
		web_available = guest_page.start(address)
	_rules = TableRules.new()
	_rules.join(id, nick)
	if link.online:
		phase = Phase.CONNECTING
		return ""
	phase = Phase.LOBBY
	set_process(link.tabs)
	_publish()
	return ""


func join(player: String, invitation: String, local_test := false) -> String:
	if phase != Phase.OFF:
		return "Leave this room first."
	nick = Stakes.clean(player)
	var error := Stakes.name_error(nick)
	if error:
		return error
	code = RoomCode.compact(invitation)
	address = RoomCode.address_for(code)
	var browser := RoomCode.is_browser_code(code)
	if browser and not link.supports_web_rooms():
		# Only an explicit seven-character web join leaves the Android app.
		# The fragment is read by the game and stays out of HTTP requests.
		var url := RoomCode.WEB_GAME + code + "." + nick.uri_encode()
		if link.web:
			JavaScriptBridge.get_interface("cashNearby").follow(RoomCode.WEB_GAME + code,nick)
		elif OS.shell_open(url) != OK:
			return "Open the web preview to join."
		return "Joining in your browser."
	if RoomCode.is_tab_code(code) and (not link.web or link.supports_web_rooms()):
		return "Test code. Ask for a new web room."
	if address.is_empty() and not browser and not (link.web and RoomCode.is_tab_code(code)):
		return "Check the room code."
	if link.web and not address.is_empty():
		var bridge := JavaScriptBridge.get_interface("cashNearby")
		if not bridge:
			return "Open the web preview to join."
		var here := str(bridge.guestAddress())
		if here == "127.0.0.1":
			address = here
		elif here != address:
			bridge.follow(RoomCode.web_url(address, code), nick)
			return "Opening the host’s game page."
	if local_test and not link.web:
		address = "127.0.0.1"
	phase = Phase.CONNECTING
	if link.open(false, code, address) != OK:
		phase = Phase.OFF
		return "Can't connect. Check your network."
	id = link.id
	set_process(link.tabs or link.online)
	return ""


func _hello() -> void:
	if phase != Phase.CONNECTING:
		return
	id = link.id
	if hosting():
		phase = Phase.LOBBY
		set_process(true)
		_publish()
		return
	link.send(HOST, {"kind":"hello", "version":VERSION, "code":code, "nick":nick})


func propose(line: String) -> String:
	if phase != Phase.LOBBY:
		return "The lobby is closed."
	var text := Stakes.clean(line)
	var problem := Stakes.check(text)
	if problem:
		return problem
	_private_dare = text
	set_ready(true)
	return ""


func set_ready(value: bool) -> void:
	if phase != Phase.LOBBY or (value and _private_dare.is_empty()):
		return
	if hosting():
		_rules.ready(id, value)
		_publish()
	else:
		link.send(HOST, {"kind":"ready", "value":value, "revision":revision})


func start() -> bool:
	if not ready_to_start() or not _rules.start():
		return false
	guest_page.stop()
	web_available = false
	for row in _rules.rows:
		var deal: Dictionary = _rules.deals[row.id]
		if row.id == HOST:
			_deal(deal)
		else:
			link.send(row.id, {"kind":"deal", "deal":deal})
	_publish()
	return true


func _deal(deal: Dictionary) -> void:
	hand = MatchHand.new()
	hand.deal(int(deal.deck), int(deal.seed), hard, lives, goal)
	hand.action.connect(_act)


func _act(verb: String) -> void:
	if phase != Phase.PLAYING:
		return
	if hosting():
		_take_action(HOST, verb)
	else:
		link.send(HOST, {"kind":"act", "verb":verb})


func _take_action(sender: int, verb: String) -> void:
	if _rules.command(sender, verb):
		_publish()


func _publish() -> void:
	var data := _rules.snapshot()
	for row in _rules.rows:
		if row.id != HOST:
			link.send(row.id, data)
	_refresh(data)


func _refresh(data: Dictionary) -> void:
	rows = data.rows
	for row: Dictionary in rows:
		for key: String in row:
			if row[key] is float:
				row[key] = int(row[key])
	winner = int(data.winner)
	elapsed = int(data.elapsed)
	hard = data.hard
	goal = int(data.goal)
	lives = data.lives
	revision = int(data.revision)
	if data.started and not at_stakes():
		link.seal()
	phase = Phase.FINAL if data.finished else (Phase.PLAYING if data.started else Phase.LOBBY)
	if phase == Phase.FINAL:
		# A ready packet carries only a vote. Proposals first travel after
		# the confirmed final score, even for players who lost their hearts.
		if hosting():
			_reveal(id, _private_dare)
		else:
			link.send(HOST, {"kind":"reveal", "line":_private_dare})
		_private_dare = ""
	changed.emit()


func _reveal(sender: int, value: Variant) -> void:
	if phase != Phase.FINAL or reveals.has(sender) or TableRules.lookup(rows, sender).is_empty():
		return
	if not value is String or value.length() > Stakes.MAX_CHARS:
		return
	var clean := Stakes.clean(value)
	if Stakes.check(clean) != "":
		return
	reveals[sender] = clean
	if hosting():
		for row in rows:
			if row.id != HOST:
				link.send(row.id, {"kind":"show", "id":sender, "line":clean})


func _receive(sender: int, data: Dictionary) -> void:
	if phase == Phase.OFF:
		return
	if data.kind == "bye":
		_disconnected(sender)
	elif hosting():
		_client_message(sender, data)
	elif sender == HOST:
		_last_heard[HOST] = Time.get_ticks_msec()
		_host_message(data)


func _client_message(sender: int, data: Dictionary) -> void:
	var admitted := not TableRules.lookup(_rules.rows, sender).is_empty()
	if data.kind == "hello" and not admitted:
		if data.get("version") != VERSION or data.get("code") != code \
				or not data.get("nick") is String or data.nick.length() > 10:
			_reject(sender, NO_ROOM)
			return
		var error := _rules.join(sender, Stakes.clean(data.nick))
		if error:
			_reject(sender, error)
			return
		_last_heard[sender] = Time.get_ticks_msec()
		link.accept_peer(sender)
		_publish()
		return
	if not admitted:
		return
	_last_heard[sender] = Time.get_ticks_msec()
	match data.kind:
		"ready":
			if data.get("revision") == revision and data.get("value") is bool and _rules.ready(sender, data.value):
				_publish()
		"reveal":
			_reveal(sender, data.get("line"))
		"act":
			if data.get("verb") is String and data.verb.length() <= 8:
				_take_action(sender, data.verb)


func _reject(sender: int, problem: String) -> void:
	link.send(sender, {"kind":"reject", "taken":problem.contains("name is taken"),
			"full":problem.contains("full"), "started":_rules.started})


func _host_message(data: Dictionary) -> void:
	match data.kind:
		"reject":
			var reason := NO_ROOM
			if data.get("taken") == true:
				reason = "That name is taken. Try another."
			elif data.get("started") == true:
				reason = "The match has already started."
			elif data.get("full") == true:
				reason = "That table is full."
			_fail(reason)
		"show":
			if TableRules._whole(data.get("id"), 0x7fffffff):
				_reveal(int(data.id), data.get("line"))
		"deal":
			if phase == Phase.LOBBY and not hand and data.get("deal") is Dictionary \
					and TableRules.valid_deal(data.deal):
				_deal(data.deal)
		"table":
			if not TableRules.valid_table(data, id) or data.started and not hand \
					or (at_stakes() and not data.started) or phase == Phase.FINAL:
				return
			link.accept_peer(HOST)
			_refresh(data)


func _process(_delta: float) -> void:
	# Catch a crashed tab or a suspended phone with no usable close event.
	var now := Time.get_ticks_msec()
	if now < _ping_at:
		return
	_ping_at = now + 5000
	for who: int in _last_heard.keys():
		if now - int(_last_heard[who]) > WEB_TIMEOUT:
			_disconnected(who)
			return
		link.send(who, {"kind":"ping"})


func _disconnected(who: int) -> void:
	if phase == Phase.OFF:
		return
	if phase == Phase.FINAL:
		# The final standings survive the host leaving the results early.
		_last_heard.erase(who)
		if not hosting():
			link.close()
			set_process(false)
		return
	if not hosting():
		_fail(NO_ROOM if phase == Phase.CONNECTING else GONE)
		return
	if TableRules.lookup(_rules.rows, who).is_empty():
		return
	_last_heard.erase(who)
	if phase == Phase.LOBBY:
		_rules.remove(who)
		_publish()
	else:
		rows.erase(TableRules.lookup(rows, who))
		_fail(GONE)


func _fail(reason: String) -> void:
	leave()
	stopped.emit(reason)


func leave() -> void:
	guest_page.stop()
	web_available = false
	if hosting():
		for row in rows:
			if row.id != id:
				link.send(row.id, {"kind":"bye"})
	elif (link.tabs or link.online) and phase != Phase.OFF:
		link.send(HOST, {"kind":"bye"})
	if hand and hand.action.is_connected(_act):
		hand.action.disconnect(_act)
	link.close()
	set_process(false)
	_last_heard.clear()
	rows = []
	phase = Phase.OFF
	id = 0
	hand = null
	_rules = null
	reveals.clear()
	_private_dare = ""
	elapsed = 0
	hard = false
	goal = MatchHand.DEFAULT_GOAL
	lives = true
	revision = 0
	winner = 0
