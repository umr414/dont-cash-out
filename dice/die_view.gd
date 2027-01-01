class_name DieView
extends SubViewport
## A transparent 3D stage per die. Walls and a floor contain a rolling rigid body.
## An idle die is only redrawn at the line-art cadence.

signal landed

const PRINT := preload("res://dice/spot.gdshader")
const FOCUS := Vector3(0, .65, 0)
const CAMERA_OFFSET := Vector3(0, 5, 2.63)
const VIEW_SIZE := 2.4
var body: ThrowBody
var material: ShaderMaterial
var outline: ShaderMaterial
var _paper_mesh: PressMesh
var paint: Color
var wobble := true:
	set(enabled):
		if wobble == enabled:
			return
		wobble = enabled
		if not enabled:
			_timer = 0.0
			_cel = 0
			_update_ink()
var _timer := 0.0
var _cel := 0
var _side := 1.0
var _face := 1


static func _use_projection() -> bool:
	# Mobile WebGL can drop the die's transparent 3D color attachment
	# even when the shader links. Draw the same mesh with its 3D pose.
	return OS.has_feature("android") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func _init(color: Color, side: float, project_in_canvas := _use_projection()) -> void:
	size = Vector2i(672, 672)
	transparent_bg = true
	own_world_3d = true
	handle_input_locally = false
	render_target_update_mode = SubViewport.UPDATE_ONCE
	# Both render paths use one physical body and the same orthographic camera.
	disable_3d = project_in_canvas
	_side = side
	paint = color
	body = ThrowBody.new()
	body.landed.connect(_land)
	if not project_in_canvas:
		_build_surface()


func _build_surface() -> void:
	msaa_3d = Viewport.MSAA_2X
	var shell := MeshInstance3D.new()
	shell.mesh = IvoryMesh.shared_mesh()
	material = ShaderMaterial.new()
	material.shader = PRINT
	outline = ShaderMaterial.new()
	outline.shader = preload("res://dice/outline.gdshader")
	material.next_pass = outline
	shell.material_override = material
	body.add_child(shell)


func _ready() -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = VIEW_SIZE
	add_child(camera)
	camera.position = FOCUS + CAMERA_OFFSET
	camera.look_at(FOCUS)
	camera.make_current()
	_plane(Vector3(0, -.1, 0), Vector3(4, .2, 4))
	for sign_value in [-1.0, 1.0]:
		_plane(Vector3(sign_value * 1.09, .85, 0), Vector3(.2, 2, 3))
		_plane(Vector3(0, .85, sign_value * 1.05), Vector3(3, 2, .2))
	add_child(body)
	body.pose(_face, _side * .37)
	if disable_3d:
		_paper_mesh = PressMesh.new(camera, FOCUS, size.x)
		add_child(_paper_mesh)
		_paper_mesh.sync(body.transform, _cel)


func _plane(at: Vector3, bounds: Vector3) -> void:
	var immovable := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = bounds
	collider.shape = box
	immovable.add_child(collider)
	immovable.position = at
	add_child(immovable)


func show_face(face: int) -> void:
	_face = face
	if is_node_ready():
		body.pose(face, _side * .37)
		if _paper_mesh:
			_paper_mesh.sync(body.transform, _cel)
		render_target_update_mode = SubViewport.UPDATE_ONCE


func roll(face: int) -> void:
	_face = face
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	body.toss(face, _side * randf_range(.28, .42), _side)


func _land() -> void:
	if _paper_mesh:
		_paper_mesh.sync(body.transform, _cel)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	landed.emit()


func _process(delta: float) -> void:
	if _paper_mesh and body.rolling:
		_paper_mesh.sync(body.transform, _cel)
	if not wobble:
		return
	_timer += delta
	if _timer >= 0.2:
		_cel = (_cel + floori(_timer / 0.2)) % 3
		_timer = fmod(_timer, 0.2)
		_update_ink()


func _update_ink() -> void:
	if _paper_mesh:
		_paper_mesh.sync(body.transform, _cel)
	elif material:
		material.set_shader_parameter("cel", float(_cel))
		outline.set_shader_parameter("cel", float(_cel))
	if not body.rolling:
		render_target_update_mode = SubViewport.UPDATE_ONCE
