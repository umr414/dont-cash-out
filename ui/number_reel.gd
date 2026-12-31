class_name NumberReel
extends Control
## A digit moves precisely on the carry from 9 to 0, in either direction.
## All columns share the same fractional count so fast updates don't drift.

var boxes := true
var digits := 3
var value := 0.0
var target := -1
var _change: Tween


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)


func show_number(amount: int, animated := true) -> void:
	if target == amount and animated:
		return
	if _change and _change.is_valid():
		_change.kill()
	var instant := target < 0 or not animated
	target = amount
	if instant or is_equal_approx(value, target):
		_tick(float(amount))
		return
	_change = Ink.transition(self, Tween.EASE_OUT)
	var duration := .31 + minf(.21, absf(value - amount) * .007)
	_change.tween_method(_tick, value, float(target), duration)


func _tick(now: float) -> void:
	value = now
	queue_redraw()


static func rotation_at(number: float, unit: float) -> float:
	var base := floorf(number / unit)
	return base + maxf(0.0, number - base * unit - unit + 1.0)


func _draw() -> void:
	var count := maxi(digits, str(maxi(ceili(value), target)).length())
	var w := size.x / count
	var h := size.y
	var font_size := floori(minf(w * 1.44, h * (1.0 if boxes else 1.05)))
	if boxes:
		draw_rect(Rect2(Vector2.ZERO,size), Ink.PAPER)
	for i in count:
		var unit := pow(10.0, count-i-1)
		var rotation_units := rotation_at(value,unit)
		var digit := floori(rotation_units)
		var part := rotation_units-digit
		for j in 2:
			if j == 1 and part <= .001:
				continue
			var box := Rect2(i*w,h*(j-part),w,h)
			Ink.words(self, box, str((digit+j)%10), font_size)
		if boxes and i > 0:
			draw_line(Vector2(i*w,0), Vector2(i*w,h), Ink.BLACK, 1.65,true)
	if boxes:
		draw_rect(Rect2(Vector2.ZERO,size).grow(-1.05), Ink.BLACK, false, 2.1)
