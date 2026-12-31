class_name IvoryMesh
extends RefCounted
## A bevel on every shared edge. The number on a face and its opposite sum to 7.

const NORMALS := [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN]
const STEPS := [-.5, -.48, -.456, -.427, -.4, -.25, 0.0, .25, .4, .427, .456, .48, .5]
static var _mesh: ArrayMesh


static func shared_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offset := 0
	for face in NORMALS.size():
		var normal: Vector3 = NORMALS[face]
		var u := Vector3.RIGHT if absf(normal.x) < .5 else Vector3.FORWARD
		var v := u.cross(normal)
		for y: float in STEPS:
			for x: float in STEPS:
				var corner := normal * .5 + u * x + v * y
				var inner := corner.clamp(-Vector3.ONE * .4, Vector3.ONE * .4)
				surface.set_normal(normal)
				surface.set_uv(Vector2(x, y) + Vector2.ONE * .5)
				surface.set_uv2(Vector2(face + 1, 0))
				surface.add_vertex(inner + (corner - inner).normalized() * .1)
		var width := STEPS.size()
		for y in width - 1:
			for x in width - 1:
				var i := offset + y * width + x
				for a: int in [i, i + 1, i + width + 1, i, i + width + 1, i + width]:
					surface.add_index(a)
		offset += width * width
	_mesh = surface.commit()
	return _mesh


static func face_up(face: int, yaw: float) -> Basis:
	var normal: Vector3 = NORMALS[face - 1]
	var flat := Basis(Vector3.RIGHT, PI) if face == 6 else Basis(Quaternion(normal, Vector3.UP))
	return Basis(Vector3.UP, yaw) * flat


static func read_top(orientation: Basis) -> int:
	var best := -INF
	var value := 0
	for i in NORMALS.size():
		var up: float = (orientation * NORMALS[i]).y
		if up > best:
			value = i + 1
			best = up
	return value
