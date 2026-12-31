class_name GuestPage
extends Node
## Tiny read-only LAN page, enabled only while a native host has an open lobby.
## Serve the exact exported web game from the APK. No directory listing,
## user-selected paths, proxying, file writes or uploads.

const TYPES := {
	"index.html":"text/html; charset=utf-8", "index.js":"text/javascript",
	"index.wasm":"application/wasm", "index.pck":"application/octet-stream",
	"index.audio.worklet.js":"text/javascript", "index.audio.position.worklet.js":"text/javascript",
	"index.png":"image/png", "index.icon.png":"image/png", "index.apple-touch-icon.png":"image/png",
	"wordmark.png":"image/png"
}
const DIRECTORY := "res://guest_web/"
const MAX_SOCKETS := 15
const CHUNK := 131072
var _server := TCPServer.new()
var _clients: Array[Dictionary] = []


func _ready() -> void:
	set_process(false)


func start(ip: String) -> bool:
	stop()
	if OS.has_feature("web") or not FileAccess.file_exists(DIRECTORY + "index.html.bytes"):
		return false
	if _server.listen(RoomCode.PAGE_PORT, ip) != OK:
		return false
	set_process(true)
	return true


func stop() -> void:
	set_process(false)
	for client in _clients:
		client.tcp.disconnect_from_host()
	_clients.clear()
	if _server.is_listening():
		_server.stop()


func _exit_tree() -> void:
	stop()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	while _clients.size() < MAX_SOCKETS and _server.is_connection_available():
		var tcp := _server.take_connection()
		if tcp:
			_clients.append({"tcp":tcp, "head":"", "file":null, "buffer":PackedByteArray(), "idle":now})
	for i in range(_clients.size()-1, -1, -1):
		var client := _clients[i]
		var stream: StreamPeerTCP = client.tcp
		stream.poll()
		if stream.get_status() != StreamPeerTCP.STATUS_CONNECTED or now - int(client.idle) > 10000 \
				or not _advance(client, stream, now):
			stream.disconnect_from_host()
			_clients.remove_at(i)


func _advance(client: Dictionary, stream: StreamPeerTCP, now: int) -> bool:
	if not client.file:
		var available := stream.get_available_bytes()
		if available <= 0:
			return true
		if available + client.head.length() > 8192:
			return false
		client.head += stream.get_string(available)
		if "\r\n\r\n" not in client.head:
			return true
		var first: PackedStringArray = client.head.get_slice("\r\n", 0).split(" ")
		if first.size() != 3 or first[0] != "GET":
			return false
		var path := first[1].get_slice("?",0).trim_prefix("/")
		if path == "":
			path = "index.html"
		if not TYPES.has(path):
			stream.put_partial_data("HTTP/1.1 404 Not Found\r\nConnection: close\r\nContent-Length: 0\r\n\r\n".to_ascii_buffer())
			return false
		client.file = FileAccess.open(DIRECTORY + path + ".bytes", FileAccess.READ)
		if not client.file:
			return false
		var headers := "HTTP/1.1 200 OK\r\nContent-Type: %s\r\nContent-Length: %d\r\n" % [TYPES[path],client.file.get_length()]
		headers += "Content-Encoding: gzip\r\nConnection: close\r\nCache-Control: no-store\r\n"
		headers += "X-Frame-Options: DENY\r\nX-Content-Type-Options: nosniff\r\nReferrer-Policy: no-referrer\r\n\r\n"
		client.buffer = headers.to_ascii_buffer()
	if client.buffer.is_empty():
		if client.file.get_position() >= client.file.get_length():
			return false
		client.buffer = client.file.get_buffer(CHUNK)
	var sent := stream.put_partial_data(client.buffer)
	if sent[0] != OK:
		return false
	if sent[1] > 0:
		client.idle = now
		client.buffer = client.buffer.slice(sent[1])
	return true
