class_name ThrowBody
extends RigidBody3D
## The roll is saved before the toss. Guide the free-flight spin to that
## orientation, then let the collision solver handle the landing and rebound.

signal landed

const UP_SPEED := 6.0
const GRAVITY := 24.0
const FLIGHT := UP_SPEED * 2 / GRAVITY
const RELEASE := .091
const SPIN_TIME := FLIGHT - RELEASE - .113
const REST := .79

var target := Basis.IDENTITY
var elapsed := 0.0
var rolling := false
var _launch := false
var _impulse := Vector3.ZERO
var _axis := Vector3.ZERO
var _dir := 1.0
var _start := Basis.IDENTITY
var _last: Basis
var _sampled := false
var settled_side := 1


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
	target = IvoryMesh.face_up(face, yaw)
	transform = Transform3D(target, Vector3.UP * .5)


func toss(face: int, yaw: float, direction: float) -> void:
	if rolling:
		return
	target = IvoryMesh.face_up(face, yaw)
	_dir = direction
	_start = basis.orthonormalized()
	_axis = Vector3(1, randf_range(-.62,.62), randf_range(-.96,.96)).normalized()
	_impulse = Vector3(randf_range(-.20, .20) - position.x * 2, UP_SPEED,
			randf_range(-.09, .09) - position.z * 2)
	elapsed = 0.0
	_launch = true
	_sampled = false
	rolling = true
	freeze = false
	sleeping = false


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not rolling:
		return
	if _launch:
		_launch = false
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		state.apply_central_impulse(_impulse * mass)
	var delta := state.step
	elapsed += delta
	if elapsed >= RELEASE and elapsed <= RELEASE + SPIN_TIME:
		# The angular impulse decelerates in the air to avoid a hard snap at contact.
		var t := clampf((elapsed - RELEASE) / SPIN_TIME, 0.0, 1.0)
		var eased := t * t * (3.0 - 2.0 * t)
		var wanted := Basis(_axis, TAU * _dir * eased) * _start.slerp(target, eased)
		var dq := (wanted * state.transform.basis.inverse()).get_rotation_quaternion()
		if dq.w < 0:
			dq = -dq
		if dq.get_angle() > .0001:
			state.angular_velocity = dq.get_axis() * dq.get_angle() / delta
		else:
			state.angular_velocity = Vector3.ZERO
	elif elapsed > RELEASE + SPIN_TIME and elapsed < FLIGHT - .03:
		state.angular_velocity *= .12
	elif elapsed >= FLIGHT - .03:
		# Angular damping after touchdown keeps an edge from rattling.
		state.angular_velocity *= .88
	if elapsed >= REST and not _sampled:
		_sampled = true
		_last = state.transform.basis.orthonormalized()
		settled_side = IvoryMesh.read_top(_last)
		call_deferred("_settle")


func _settle() -> void:
	if not rolling:
		return
	freeze = true
	rolling = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	# The tray retains the small horizontal displacement of the actual toss.
	if settled_side != IvoryMesh.read_top(target):
		transform = Transform3D(target, Vector3(position.x, .5, position.z))
	landed.emit()
