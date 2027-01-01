class_name RoomRelay
extends RefCounted
## Same transport on Android and Web. No local IP lookup, extra browser,
## TURN credentials or microphone permissions. Offline tables never use it.

const SETTING := "network/cash/room_service"
const MAX_FRAME := 4110
const MAX_PER_POLL := 48
var _socket := WebSocketPeer.new()
var _id := 0
var _active := false
var _ready := false
var _reported := false
var _inbox: Array[String] = []


static func endpoint() -> String:
	return str(ProjectSettings.get_setting(SETTING, "")).strip_edges().trim_suffix("/")


static func configured() -> bool:
	var url := endpoint()
	# Deployment uses TLS. The two loopback routes are for the local Worker
	# and the Android emulator's documented alias for the same machine.
	return url.begins_with("wss://") or url in ["ws://127.0.0.1:8797", "ws://10.0.2.2:8797"]


func open(code: String, seat: int) -> bool:
	if not configured() or not RoomCode.is_browser_code(code) or seat < 1 or seat > 0x3fffffff:
		return false
	_id = seat
	_socket.inbound_buffer_size = 65536
	_socket.outbound_buffer_size = 65536
	_active = _socket.connect_to_url("%s/v4/%s/%d" % [endpoint(),code,seat]) == OK
	return _active


func poll() -> void:
	if not _active:
		return
	_socket.poll()
	# A rejection may include one final text frame immediately before close.
	for n in mini(MAX_PER_POLL, _socket.get_available_packet_count()):
		var packet := _socket.get_packet()
		if not _socket.was_string_packet() or packet.size() > MAX_FRAME:
			continue
		var text := packet.get_string_from_utf8()
		if text == "!ready":
			_ready = true
		if text.begins_with("!error:") or text == "!left:1":
			_reported = true
		_inbox.append(text)
	if _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_active = false
		if not _reported:
			var reason := _socket.get_close_reason()
			if reason in ["missing","full","started","busy"]:
				_inbox.append("!error:" + reason)
			elif _ready and _id != 1:
				_inbox.append("!left:1")
			else:
				_inbox.append("!error:service")


func take() -> String:
	return "" if _inbox.is_empty() else _inbox.pop_front()


func _send(text: String) -> void:
	if _active and _ready and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if _socket.send_text(text) != OK:
			_active = false
			_inbox.append("!error:service")


func send(to: int, payload: String) -> void:
	if to > 0 and to != _id and (_id == 1 or to == 1) and payload.to_utf8_buffer().size() <= 4096:
		_send("%d:%s" % [to,payload])


func drop(who: int) -> void:
	if _id == 1 and who > 1:
		_send("!drop:%d" % who)


func seal() -> void:
	if _id == 1:
		_send("!seal")


func close() -> void:
	_active = false
	if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_socket.close()
	_inbox.clear()
