extends SceneTree
## Accelerated physical test. Every pair of start and destination faces in both directions.

var trials := 0
var mismatches := 0
var max_drift := 0.0
var min_height := 5.0
var above := 0.0
var below := 0.0
var min_clearance := 1000.0
var views: Array[DieView] = []


func _initialize() -> void:
	call_deferred("_run")


func _measure(body: ThrowBody) -> void:
	# Project the rounded cube onto the camera's vertical axis. Account for
	# the maximum ink displacement, even on the fastest frame of a roll.
	var axis := DieView.CAMERA_OFFSET.normalized().cross(Vector3.RIGHT)
	var q := (body.basis.inverse() * axis).abs()
	var half := (.4 * (q.x + q.y + q.z) + .1) * 1.015 + .026
	var center := axis.dot(body.position - DieView.FOCUS)
	above = maxf(above, center + half)
	below = maxf(below, half - center)
	# Check every sampled rigid transform at both ends of the responsive tray.
	for height: float in [170.0, 343.0]:
		var area := Tray.fit(Vector2(250, height), body.position.y if body.rolling else .5)
		var y := area.get_center().y
		var unit := area.size.y / DieView.VIEW_SIZE
		var top := y - (center + half) * unit
		var bottom := height - (y + (half - center) * unit)
		min_clearance = minf(min_clearance, minf(top, bottom))


func _run() -> void:
	seed(931)
	for i in 2:
		var view := DieView.new(Color("edd600"), -1.0 if i == 0 else 1.0)
		root.add_child(view)
		views.append(view)
	await physics_frame
	for first in range(1, 7):
		for last in range(1, 7):
			for die in views:
				die.show_face(first)
			await physics_frame
			for die in views:
				die.roll(last)
			var peaks := [0.0, 0.0]
			var frames := 0
			while views[0].body.rolling or views[1].body.rolling:
				await physics_frame
				for i in views.size():
					_measure(views[i].body)
					peaks[i] = maxf(peaks[i], views[i].body.position.y)
				frames += 1
				if frames > 120:
					push_error("Die failed to settle")
					quit(1)
					return
			for i in views.size():
				var die := views[i]
				var peak: float = peaks[i]
				min_height = minf(min_height, peak)
				trials += 1
				var physical := die.body.settled_side
				var drift := die.body._last.get_rotation_quaternion().angle_to(die.body.target.get_rotation_quaternion())
				max_drift = maxf(max_drift, drift)
				var floor_error := absf(die.body.position.y - .5)
				if (physical != last or peak < .95 or drift > .025 or floor_error > .02
						or IvoryMesh.read_top(die.body.basis) != last):
					print("Mismatch ", first, " -> ", last, " physical ", physical, " peak ", peak,
							" angular drift ", drift, " floor error ", floor_error)
					mismatches += 1
	print("Max throw bounds: ", above, ", ", below, " minimum clearance: ", min_clearance)
	if maxf(above, below) >= DieView.VIEW_SIZE * .5 or min_clearance < 1.0:
		mismatches += 1
	print("%d physical rolls | %d failures | max drift %.3f rad | min peak %.3f" % [
		trials, mismatches, max_drift, min_height])
	quit(int(mismatches != 0))
