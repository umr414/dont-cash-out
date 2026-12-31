class_name TableLink
extends Node
## Reliable messages over direct WebSockets or a same-browser test channel.
## Only bounded UTF-8 JSON crosses this boundary. No RPC or object decoding.

signal received(sender: int, message: Dictionary)
signal entered
signal departed(peer_id: int)

const HOST := 1
const LIMIT := 4096
const MAX_PER_FRAME := 48
const CONNECT_MSEC := 9000
const HELLO_MSEC := 6000

var id := 0
var web := OS.has_feature("web")
var tabs := false
var _peer: WebSocketMultiplayerPeer
var _channel: JavaScriptObject
var _waiting := {}
var _connect_by := 0
var _active := false


func _ready() -> void:
	set_process(false)


func open(hosting: bool, code: String, address: String = "") -> Error:
	close()
	tabs = web and RoomCode.is_tab_code(code)
	if tabs:
		_channel = JavaScriptBridge.get_interface("cashNearby")
		id = HOST if hosting else randi_range(2, 0x3fffffff)
		if not _channel or not _channel.open(code, id):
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
	if not hosting:
		_connect_by = Time.get_ticks_msec() + CONNECT_MSEC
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


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _connect_by and now >= _connect_by:
		_lost(HOST)
		return
	if tabs:
		for i in MAX_PER_FRAME:
			if not _active:
				break
			var next := str(_channel.take())
			if next.is_empty():
				break
			var cut := next.find(":")
			if cut > 0:
				_read(next.left(cut).to_int(), next.substr(cut + 1))
		return
	_peer.poll()
	if not _active:
		return
	if id != HOST and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_lost(HOST)
		return
	for pending: int in _waiting.keys():
		if now > int(_waiting[pending]):
			disconnect_peer(pending)
	for i in mini(MAX_PER_FRAME, _peer.get_available_packet_count()):
		if not _active:
			break
		var sender := _peer.get_packet_peer()
		var data := _peer.get_packet()
		if data.size() <= LIMIT:
			_read(sender, data.get_string_from_utf8())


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
	if tabs:
		_channel.send(to, text)
	elif _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_peer.set_target_peer(to)
		_peer.put_packet(text.to_utf8_buffer())


func disconnect_peer(who: int) -> void:
	_waiting.erase(who)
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


func _exit_tree() -> void:
	close()
