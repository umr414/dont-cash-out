class_name InviteCode
extends RefCounted
## No external image service. Include a four-module quiet zone on every side.

static func render(url: String) -> Image:
	var qr := QrCode.new()
	var modules := qr.get_data(url)
	qr.free()
	var count := modules.size()
	var sheet := Image.create(count+8,count+8,false,Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for y in count:
		for x in count:
			if modules[y][x]:
				sheet.set_pixel(x+4,y+4,Color.BLACK)
	return sheet
