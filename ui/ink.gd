class_name Ink
extends RefCounted
## Shared printing ink and type. Measurements use the page's virtual units.

const BLACK := Color("000000")
const PAPER := Color("fef6dd")
const RED := Color("e1202d")
const YELLOW := Color("edd600")
const BLUE := Color("a0c5c6")
const SILVER := Color("c5c4bc")
const BOLD := preload("res://art/fonts/Barlow-ExtraBold.ttf")
const BODY := preload("res://art/fonts/Barlow-SemiBold.ttf")
const DISPLAY := preload("res://art/fonts/LilitaOne-Regular.ttf")
const INTERVAL := .2

# Keep texture resources alive through the end of the canvas draw pass.
const ICONS := {
	"back": preload("res://art/icons/back.png"), "cash": preload("res://art/icons/cash.png"),
	"ticket": preload("res://art/icons/ticket.png"), "point": preload("res://art/icons/point.png"),
	"shop": preload("res://art/icons/shop.png"), "inventory": preload("res://art/icons/inventory.png"),
	"sound": preload("res://art/icons/sound.png"), "silent": preload("res://art/icons/silent.png"),
	"help": preload("res://art/icons/help.png"),
	"settings": preload("res://art/icons/settings.png")
}

static func words(canvas: CanvasItem, rect: Rect2, text: String, px: int,
		font: Font = DISPLAY, color: Color = BLACK,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var width := rect.size.x
	while px > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	var baseline := (font.get_ascent(px) - font.get_descent(px)) * .5
	var point := Vector2(rect.position.x, rect.get_center().y + baseline)
	canvas.draw_string(font, point, text, align, width, px, color)


static func number(value: int) -> String:
	var text := str(value)
	var at := text.length() - 3
	while at > 0:
		text = text.insert(at, ",")
		at -= 3
	return text


static func icon(canvas: CanvasItem, key: String, at: Vector2, side: float, alpha := 1.0) -> void:
	if key == "":
		return
	var image: Texture2D = ICONS[key]
	canvas.draw_texture_rect(image, Rect2(at - Vector2.ONE * side / 2, Vector2.ONE * side), false, Color(1,1,1,alpha))


static func cel(canvas: CanvasItem, strip: Texture2D, area: Rect2, index: int, alpha := 1.0) -> void:
	var cell := strip.get_size() / Vector2(3, 1)
	var src := Rect2(Vector2(index * cell.x, 0), cell)
	canvas.draw_texture_rect_region(strip, area, src.grow(-1.0), Color(1,1,1,alpha))


static func panel(canvas: CanvasItem, area: Rect2, fill: Color, radius := 10.0,
		stroke := 3.0, shadow := 0.0, frame := 0) -> void:
	if minf(area.size.x, area.size.y) <= stroke + 2:
		return
	var rect := area.grow(-stroke / 2)
	var r := minf(radius, minf(rect.size.x, rect.size.y) * .5 - 1)
	var pts := PackedVector2Array()
	var origin := rect.position
	var end := rect.end
	var center := [Vector2(end.x - r, origin.y + r), end - Vector2.ONE * r,
			Vector2(origin.x + r, end.y - r), origin + Vector2.ONE * r]
	for i in 4:
		var angle := (i - 1) * PI / 2
		for j in 6:
			pts.append(center[i] + Vector2.from_angle(angle + j * PI / 10.0) * r)
		var normal := Vector2.from_angle(i * PI / 2)
		var a := pts[-1]
		var b: Vector2 = center[(i + 1) % 4] + normal * r
		var count := ceili(a.distance_to(b) / 15)
		for j in range(1, count):
			var level := sin(i * 4.9 + frame * 2.09 + j * 1.32) * .42 + cos(j * 4.3 + i + frame) * .21
			pts.append(a.lerp(b, float(j) / count) + normal * level)
	if shadow > 0:
		var cut := Transform2D(0, Vector2(1, shadow)) * pts
		canvas.draw_colored_polygon(cut, BLACK)
		cut.append(cut[0])
		canvas.draw_polyline(cut, BLACK, stroke, true)
	canvas.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	canvas.draw_polyline(pts, BLACK, stroke, true)


static func transition(node: Node, ease: Tween.EaseType = Tween.EASE_IN_OUT) -> Tween:
	return node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(ease)
