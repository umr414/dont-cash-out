extends SceneTree
## Generate test codes for an independent QR reader. These are local examples.

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://builds/qr"))
	var browser_link := RoomCode.WEB_GAME + "ABC2345"
	var online := InviteCode.render(browser_link)
	online.resize(online.get_width()*4,online.get_height()*4, Image.INTERPOLATE_NEAREST)
	online.save_png("res://builds/qr/online.png")
	print(browser_link)
	for ip in ["192.168.1.2", "192.168.255.254", "10.128.100.123", "172.16.10.5", "100.95.6.1"]:
		var url := RoomCode.web_url(ip, RoomCode.for_ip(ip,492))
		var img := InviteCode.render(url)
		img.resize(img.get_width()*6,img.get_height()*6, Image.INTERPOLATE_NEAREST)
		img.save_png("res://builds/qr/%s.png" % ip)
		print(url)
	quit()
