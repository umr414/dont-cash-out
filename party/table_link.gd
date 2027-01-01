class_name TableLink
extends Node
## Reliable messages over LAN, Internet rooms, browser WebRTC or test tabs.
## Only bounded UTF-8 JSON crosses this boundary. No RPC or object decoding.

signal received(sender: int, message: Dictionary)
signal entered
signal departed(peer_id: int)
signal setup_failed(reason: String)

const HOST := 1
const LIMIT := 4096
const MAX_PER_FRAME := 48
const CONNECT_MSEC := 9000
const WEB_CONNECT_MSEC := 22000
const HELLO_MSEC := 6000

var id := 0
var web := OS.has_feature("web")
var tabs := false
var online := false
var _peer: WebSocketMultiplayerPeer
var _channel  # RoomRelay, or a JavaScriptObject for legacy Web rooms and test tabs.
var _waiting := {}
var _connect_by := 0
var _active := false


func _ready() -> void:
	set_process(false)


static func file_only() -> bool:
	# A double-click HTML preview has no server. Keep the development
	# two-tab harness behind its explicit query parameter.
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(
			"location.protocol === 'file:' && new URLSearchParams(location.search).get('tabs') !== '1'",true))


func supports_web_rooms() -> bool:
	if not web:
		return RoomRelay.configured()
	var browser := JavaScriptBridge.get_interface("cashNearby")
	return browser != null and bool(browser.onlineRooms())


func seal() -> void:
	if online and _channel:
		_channel.seal()


func open(hosting: bool, code: String, address: String = "") -> Error:
	close()
	tabs = web and RoomCode.is_tab_code(code)
	online = RoomCode.is_browser_code(code) and (web or RoomRelay.configured())
	if tabs or online:
		if online and RoomRelay.configured():
			_channel = RoomRelay.new()
		else:
			_channel = JavaScriptBridge.get_interface("cashNearby")
		id = HOST if hosting else randi_range(2, 0x3fffffff)
		if not _channel or not _channel.open(code, id):
			close()
			return ERR_UNAVAILABLE
	else:
		_peer = WebSocketMultiplayerPeer.new()
		_peer.inbound_buffer_size = 65536
		_peer.outbound_buffer_size = 65536
		_peer.handshake_timeout = 6.0
		_peer.peer_connected.connect(_connected)
		_peer.peer_disconnected.connect(_lost)
		var result: Error
		if hosting:
			result = _peer.create_server(RoomCode.PORT, address)
		else:
			result = _peer.create_client("ws://%s:%d" % [address,RoomCode.PORT])
		if result != OK:
			_peer = null
			return result
		_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		id = _peer.get_unique_id()
	_active = true
	set_process(true)
	if not hosting or online:
		_connect_by = Time.get_ticks_msec() + (WEB_CONNECT_MSEC if online else CONNECT_MSEC)
		if tabs:
			entered.emit()
	return OK


func accept_peer(who: int) -> void:
	if who == HOST:
		_connect_by = 0
	_waiting.erase(who)


func _connected(who: int) -> void:
	id = _peer.get_unique_id()
	if id == HOST:
		if _waiting.size() >= 6:
			_peer.disconnect_peer(who)
			return
		_waiting[who] = Time.get_ticks_msec() + HELLO_MSEC
	elif who == HOST:
		entered.emit.call_deferred()


func _lost(who: int) -> void:
	_waiting.erase(who)
	if _active and (id == HOST or who == HOST):
		departed.emit(who)


func _channel_status(event: String) -> void:
	# These events come from the local transport. Remote data is always
	# prefixed by the sender number and goes through _read instead.
	if event == "!ready":
		if id == HOST:
			_connect_by = 0
		entered.emit()
	elif event.begins_with("!left:"):
		_lost(event.get_slice(":",1).to_int())
	elif event.begins_with("!arrival:") and id == HOST:
		var who := event.get_slice(":",1).to_int()
		_waiting[who] = Time.get_ticks_msec() + HELLO_MSEC
	elif event.begins_with("!error:"):
		match event.get_slice(":",1):
			"missing": setup_failed.emit("Room not found. Check the code.")
			"busy": setup_failed.emit("Code in use. Host again.")
			"reach": setup_failed.emit("No route. Try a different network.")
			"full": setup_failed.emit("All four seats are taken.")
			"started": setup_failed.emit("This match has already started.")
			_: setup_failed.emit("Check your connection and try again.")


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _connect_by and now >= _connect_by:
		if online:
			setup_failed.emit("Room timed out. Check your internet.")
		elif tabs:
			setup_failed.emit("Test codes only work on one device.")
		else:
			_lost(HOST)
		return
	if _channel:
		if _channel is RoomRelay:
			_channel.poll()
		for i in MAX_PER_FRAME:
			if not _active:
				break
			var next := str(_channel.take())
			if next.is_empty():
				break
			if next.begins_with("!"):
				_channel_status(next)
				continue
			var cut := next.find(":")
			if cut > 0:
				_read(next.left(cut).to_int(), next.substr(cut + 1))
		_expire_hellos(now)
		return
	_peer.poll()
	if not _active:
		return
	if id != HOST and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_lost(HOST)
		return
	_expire_hellos(now)
	for i in mini(MAX_PER_FRAME, _peer.get_available_packet_count()):
		if not _active:
			break
		var sender := _peer.get_packet_peer()
		var data := _peer.get_packet()
		if data.size() <= LIMIT:
			_read(sender, data.get_string_from_utf8())


func _expire_hellos(now: int) -> void:
	for pending: int in _waiting.keys():
		if now > int(_waiting[pending]):
			disconnect_peer(pending)


func _read(sender: int, data: String) -> void:
	if sender <= 0 or sender == id or (id != HOST and sender != HOST):
		return
	if data.length() > LIMIT:
		return
	var parsed = JSON.parse_string(data)
	if parsed is Dictionary and parsed.get("kind") is String:
		received.emit(sender, parsed)


func send(to: int, payload: Dictionary) -> void:
	if not _active or to <= 0 or to == id:
		return
	var text := JSON.stringify(payload)
	if _channel:
		_channel.send(to, text)
	elif _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_peer.set_target_peer(to)
		_peer.put_packet(text.to_utf8_buffer())


func disconnect_peer(who: int) -> void:
	_waiting.erase(who)
	if online and _channel and id == HOST:
		_channel.drop(who)
	if _peer and id == HOST and who != HOST:
		_peer.disconnect_peer(who)


func close() -> void:
	_active = false
	set_process(false)
	_waiting.clear()
	_connect_by = 0
	if _channel:
		_channel.close()
		_channel = null
	if _peer:
		_peer.close()
		_peer = null
	id = 0
	tabs = false
	online = false


func _exit_tree() -> void:
	close()
