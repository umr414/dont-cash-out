class_name GameLayout
extends RefCounted
## Virtual print units. Changes in aspect ratio reflow the page, while user
## magnification changes the number of units available to its contents.

const PHONE := Vector2(360, 640)
const SPREAD := Vector2(704, 410)
const PHONE_LIMIT := Vector2(510, 940)
const SPREAD_LIMIT := Vector2(952, 660)

var size: Vector2
var wide: bool
var pad: float
var width: float
var left: float
var right: float
var margin: float
var top: float
var compact: float
var extra: float


static func fit(area: Vector2, percent: int) -> Vector3:
	var spread := area.x >= area.y
	var base := SPREAD if spread else PHONE
	var limit := SPREAD_LIMIT if spread else PHONE_LIMIT
	var unit := minf(area.x / base.x, area.y / base.y) * percent / 100.0
	var units := (area / maxf(unit, .00001)).min(limit)
	return Vector3(units.x, units.y, unit)


func _init(bounds: Vector2) -> void:
	size = bounds
	wide = size.x > PHONE_LIMIT.x + 1
	compact = minf(1, size.y / (SPREAD.y if wide else PHONE.y))
	extra = maxf(0, size.y - (SPREAD.y if wide else PHONE.y))
	pad = clampf(size.x * (0.038 if wide else .064), 18, 36)
	margin = clampf((size.x - 360) * .045 + 23, 18, 32)
	if wide:
		var gutter := clampf(size.x * .054, 28, 52)
		width = minf(384, (size.x - pad * 2 - gutter) * .5)
		left = size.x * .5 - gutter * .5 - width
		right = size.x * .5 + gutter * .5
		top = 86 * compact + extra * .13
	else:
		width = minf(380, size.x - pad * 2)
		left = (size.x - width) * .5
		right = left
		top = 108 * compact + extra * .10


func y(base: float, grow := 0.0) -> float:
	return base * compact + extra * grow


func foot(distance: float) -> float:
	return size.y - distance * compact


func first_center() -> float:
	return left + width * .5


func second_center() -> float:
	return right + width * .5


func lane(second := false) -> Rect2:
	return Rect2(right if second else left, top, width, foot(23) - top)


static func contain(box: Rect2, aspect: float) -> Rect2:
	var w := minf(box.size.x, box.size.y * aspect)
	var dims := Vector2(w, w / aspect)
	return Rect2(box.get_center() - dims * .5, dims)
