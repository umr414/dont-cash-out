class_name WalletStore
extends RefCounted
## Local synchronous browser storage, or a replace-on-success native save.
## Validate the whole record before choosing it over the previous one.

signal unavailable

const FILE := "user://wallet-v1.json"
const LIMIT := 4096

var path: String
var _web: JavaScriptObject
var _last := ""
var _replace_backup := false
var failed := false


func _init(file_path: String = FILE) -> void:
	path = file_path
	if OS.has_feature("web") and path == FILE:
		_web = JavaScriptBridge.get_interface("cashStorage")


func open() -> Ledger:
	var ledger: Ledger
	if _web:
		ledger = _decode(_web.read(false))
		if not ledger:
			ledger = _decode(_web.read(true))
	if not ledger:
		ledger = _decode(_read(path))
	if not ledger:
		ledger = _decode(_read(path + ".previous"))
	if not ledger:
		ledger = Ledger.new()
		if OS.has_feature("web"):
			ledger.motion = not JavaScriptBridge.eval("!!window.matchMedia('(prefers-reduced-motion: reduce)').matches", true)
			ledger.wobble = ledger.motion
	_last = JSON.stringify(ledger.snapshot())
	ledger.progress_cleared.connect(func(): _replace_backup = true)
	ledger.changed.connect(_save)
	return ledger


func _save(data: Dictionary) -> void:
	var text := JSON.stringify(data)
	# A deliberate reset must survive recovery from a damaged primary save.
	var previous := text if _replace_backup else _last
	var saved: bool = _web != null and _web.write(text, previous)
	if not saved:
		saved = _write_file(text) and OS.is_userfs_persistent()
	if saved:
		_replace_backup = false
		_last = text
	elif not failed:
		failed = true
		unavailable.emit()


func _write_file(text: String) -> bool:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not f:
		return false
	f.store_string(text)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	if _replace_backup:
		if DirAccess.copy_absolute(path + ".new", path + ".previous") != OK:
			return false
	elif _decode(_read(path)) and DirAccess.copy_absolute(path, path + ".previous") != OK:
		return false
	return DirAccess.rename_absolute(path + ".new", path) == OK


static func _read(file_path: String) -> String:
	if not FileAccess.file_exists(file_path):
		return ""
	var f := FileAccess.open(file_path, FileAccess.READ)
	return f.get_as_text() if f and f.get_length() <= LIMIT else ""


static func _decode(text: String) -> Ledger:
	if text.is_empty() or text.length() > LIMIT:
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return null
	return Ledger.restore(parser.data)
