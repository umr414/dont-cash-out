class_name PressMesh
extends MeshInstance2D
## Orthographic projection of the actual 3D die, for GLES drivers that lose
## color or alpha when resolving a transparent 3D render target.

const SHADER := preload("res://dice/press_mesh.gdshader")
static var _shared: ArrayMesh
var _ink := ShaderMaterial.new()
var _view: Basis
var _focus: Vector3
var _center: Vector2
var _unit: float


func _init(camera: Camera3D, focus: Vector3, dimension: int) -> void:
	if not _shared:
		_shared = _build_mesh()
	mesh = _shared
	_view = camera.basis.transposed()
	_focus = focus
	_unit = dimension / camera.size
	_center = Vector2.ONE * dimension * .5
	_ink.shader = SHADER
	_ink.set_shader_parameter("unit_size", _unit)
	material = _ink


func sync(pose: Transform3D, cel: int) -> void:
	var offset := _view * (pose.origin - _focus)
	_ink.set_shader_parameter("center", _center + Vector2(offset.x, -offset.y) * _unit)
	_ink.set_shader_parameter("turn", pose.basis)
	_ink.set_shader_parameter("view_turn", _view * pose.basis)
	_ink.set_shader_parameter("cel", float(cel))


static func _build_mesh() -> ArrayMesh:
	var source := IvoryMesh.shared_mesh().surface_get_arrays(0)
	var positions: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var numbers: PackedVector2Array = source[Mesh.ARRAY_TEX_UV2]
	var uvs: PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var count := positions.size()
	var local := PackedFloat32Array()
	var faces := PackedFloat32Array()
	local.resize(count * 4)
	faces.resize(count * 4)
	for i in count:
		var base := i * 4
		local[base] = positions[i].x
		local[base + 1] = positions[i].y
		local[base + 2] = positions[i].z
		local[base + 3] = numbers[i].x
		faces[base] = normals[i].x
		faces[base + 1] = normals[i].y
		faces[base + 2] = normals[i].z
	# One draw call. A negative face ID marks the larger ink silhouette,
	# followed by the paper faces from the very same indexed triangles.
	var silhouette := local.duplicate()
	for i in count:
		silhouette[4 * i + 3] *= -1.0
	var fill := indices.duplicate()
	for i in fill.size():
		fill[i] += count
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = uvs + uvs
	data[Mesh.ARRAY_TEX_UV] = uvs + uvs
	data[Mesh.ARRAY_CUSTOM0] = silhouette + local
	data[Mesh.ARRAY_CUSTOM1] = faces + faces
	data[Mesh.ARRAY_INDEX] = indices + fill
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, flags)
	return result
