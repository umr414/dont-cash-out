class_name RoomCode
extends RefCounted
## Seven letters or digits identify a browser table. Six or eight encode a
## private LAN address. Five is reserved for the local test harness.

const DIGITS := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const PORT := 41480
const PAGE_PORT := PORT + 1
const WEB_GAME := "https://umr414.github.io/dont-cash-out/nearby-shop/#"


static func compact(value: String) -> String:
	return value.strip_edges().to_upper().replace(" ", "").replace("-", "").replace("\t","").replace("\u00a0","")


static func invitation_parts(invite: String) -> Dictionary:
	var parts := invite.split(".",true,1)
	return {"code":parts[0], "nick":parts[1].uri_decode() if parts.size() == 2 else ""}


static func _encode(value: int, length: int) -> String:
	var result := ""
	for i in length:
		result = DIGITS[value & 31] + result
		value >>= 5
	return result


static func web_code(tabs := false) -> String:
	var result := ""
	for i in (5 if tabs else 7):
		result += DIGITS[randi_range(0,DIGITS.length()-1)]
	return result


static func is_browser_code(code: String) -> bool:
	return _valid_code(code,7)


static func is_tab_code(code: String) -> bool:
	return _valid_code(code,5)


static func _valid_code(code: String, length: int) -> bool:
	if code.length() != length:
		return false
	for letter in code:
		if letter not in DIGITS:
			return false
	return true


static func web_url(ip: String, code: String) -> String:
	return "http://%s:%d/#%s" % [ip, PAGE_PORT, code]


static func for_ip(address: String, salt: int) -> String:
	if not address.is_valid_ip_address() or address.contains(":"):
		return ""
	var ip := 0
	for byte in address.split("."):
		ip = (ip << 8) + int(byte)
	if ip >> 16 == 0xc0a8:
		return _encode(((ip & 0xffff) << 14) | (salt & 0x3fff), 6)
	var group := -1
	if ip >> 24 == 10:
		group = 0
	elif ip >> 20 == 0xac1:
		group = 1
	elif ip >> 22 == 0x191: # 100.64.0.0/10, including private mesh VPNs
		group = 2
	elif ip >> 16 == 0xa9fe:
		group = 3
	if group < 0:
		return ""
	return _encode((group << 38) | ((ip & 0xffffff) << 14) | (salt & 0x3fff), 8)


static func address_for(code: String) -> String:
	if code.length() not in [6, 8]:
		return ""
	var value := 0
	for letter in code:
		var digit := DIGITS.find(letter)
		if digit < 0:
			return ""
		value = (value << 5) | digit
	var ip := (value >> 14) & 0xffffff
	if code.length() == 6:
		ip |= 0xc0a80000
	else:
		match value >> 38:
			0: ip |= 0x0a000000
			1: ip |= 0xac000000
			2: ip |= 0x64000000
			3: ip |= 0xa9000000
	var address := "%d.%d.%d.%d" % [ip >> 24, (ip >> 16) & 255, (ip >> 8) & 255, ip & 255]
	return address if for_ip(address, value) == code else ""


static func networks() -> Array[String]:
	var result: Array[String] = []
	for adapter in IP.get_local_interfaces():
		var title := str(adapter.name).to_lower()
		for ip: String in adapter.addresses:
			if for_ip(ip, 1).is_empty() or ip in result:
				continue
			if title.begins_with("wlan") or title.begins_with("ap") or title == "wi-fi":
				result.push_front(ip)
			else:
				result.append(ip)
	return result
