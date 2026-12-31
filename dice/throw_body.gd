class_name ThrowBody
extends RigidBody3D
## One committed face per throw. More input adds spin and lift to this body.
## Only the launch and airborne spin are driven. The solver owns the bounce.

signal landed
signal impact

const UP_SPEED := 6.0
const GRAVITY := 24.0
const PEAK := 1.205
const CLEARANCE := .815
const SPIN_SPEED := 34.0
const TAP_DRIVE := .18
const TOUCHDOWN_PAD := .05
const BOUNCE := .195
const LOCK_TURN := .875

var target := Basis.IDENTITY
var rolling := false
var held := false
var settled_side := 1
var _kick := false
var _drive := 0.0
var _axis := Vector3.ZERO
var _dir := 1.0
var _start := Basis.IDENTITY
var _spin_time := 0.0
var _turn := 0.0
var _slope := 3.0
var _coast := -1.0
var _touchdown := false
var _last: Basis
var _sampled := false


func _init() -> void:
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	box.margin = .06
	collider.shape = box
	add_child(collider)
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = .275
	physics_material_override.friction = .66
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = .35
	linear_damp = .12
	can_sleep = false
	freeze = true
	gravity_scale = GRAVITY / float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	position = Vector3.UP * .5


func pose(face: int, yaw: float) -> void:
	freeze = true
	rolling = false
	held = false
	target = IvoryMesh.face_up(face, yaw)
	transform = Transform3D(target, Vector3.UP * .5)


func toss(face: int, yaw: float, direction: float) -> void:
	if rolling:
		return
	target = IvoryMesh.face_up(face, yaw)
	_dir = direction
	_axis = Vector3(1, randf_range(-.62, .62), randf_range(-.96, .96)).normalized() * _dir
	lock_rotation = false
	_turn = 0.0
	_drive = 0.0
	_kick = true
	_sampled = false
	rolling = true
	freeze = false
	sleeping = false


func boost() -> bool:
	# Once the last eighth of the turn starts the face can be read. Ignore
	# every press through the rebound, even if the press stays down.
	if not rolling or _turn >= LOCK_TURN:
		return false
	_drive = TAP_DRIVE
	_turn = 0.0
	_kick = true
	return true


func _lift(state: PhysicsDirectBodyState3D) -> void:
	var pos := state.transform.origin
	var speed := minf(UP_SPEED, sqrt(2.0 * GRAVITY * maxf(0.0, PEAK - pos.y)))
	var velocity := Vector3(randf_range(-.15, .15) - pos.x * 2.0, speed,
			randf_range(-.075, .075) - pos.z * 2.0)
	state.apply_central_impulse((velocity - state.linear_velocity) * mass)


func _release(state: PhysicsDirectBodyState3D) -> void:
	_start = state.transform.basis.orthonormalized()
	if state.linear_velocity.y < 1.1:
		_lift(state)
	# A hold can end anywhere on the arc. Use the time remaining to the floor.
	var fall := state.transform.origin.y - .5
	var v := state.linear_velocity.y
	var remaining := (v + sqrt(v * v + 2.0 * GRAVITY * fall)) / GRAVITY
	_spin_time = remaining - TOUCHDOWN_PAD
	# Match the incoming speed over short arcs. These cubic slopes brake
	# monotonically to rest without a slow start.
	_slope = clampf(SPIN_SPEED * _spin_time / TAU, 1.5, 3.0)
	_coast = 0.0


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not rolling or _sampled:
		return
	var height := state.transform.origin.y
	if _kick:
		_kick = false
		_coast = -1.0
		_touchdown = false
		_lift(state)
	if _coast < 0.0:
		_drive = maxf(0.0, _drive - state.step)
		if height < CLEARANCE:
			# Spin around the vertical immediately while the corners clear the floor.
			state.angular_velocity = Vector3(1.5, SPIN_SPEED * _dir, 1.2)
			return
		if held or _drive > 0.0:
			if height < .995 and state.linear_velocity.y < 0.0:
				_lift(state)
			state.angular_velocity = _axis * (SPIN_SPEED + 7.0 * _drive / TAP_DRIVE)
			return
		_release(state)
	_coast += state.step
	if _coast <= _spin_time + state.step:
		_guide(state)
	elif _coast < _spin_time + TOUCHDOWN_PAD:
		# Keep the flat face stable through the physical bounce.
		if not lock_rotation:
			lock_rotation = true
		state.angular_velocity = Vector3.ZERO
	else:
		if not _touchdown:
			_touchdown = true
			impact.emit()
		if _coast >= _spin_time + TOUCHDOWN_PAD + BOUNCE:
			_sampled = true
			_last = state.transform.basis.orthonormalized()
			settled_side = IvoryMesh.read_top(_last)
			call_deferred("_settle")


func _guide(state: PhysicsDirectBodyState3D) -> void:
	# Cubic ease-out. The largest rotation is on the first step of the turn.
	var t := minf(1.0, _coast / _spin_time)
	_turn = 1.0 - (1.0 - t) * (1.0 - t) * (1.0 + (2.0 - _slope) * t)
	var wanted := Basis(_axis, TAU * _turn) * _start.slerp(target, _turn)
	var dq := (wanted * state.transform.basis.inverse()).get_rotation_quaternion()
	if dq.w < 0:
		dq = -dq
	if dq.get_angle() > .0001:
		state.angular_velocity = dq.get_axis() * dq.get_angle() / state.step
	else:
		state.angular_velocity = Vector3.ZERO


func _settle() -> void:
	if not rolling or not _sampled:
		return
	freeze = true
	rolling = false
	held = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	# The tray retains the small horizontal displacement of the actual toss.
	if settled_side != IvoryMesh.read_top(target):
		transform = Transform3D(target, Vector3(position.x, .5, position.z))
	landed.emit()
