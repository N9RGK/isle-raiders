class_name MeshKit
extends RefCounted
## Glues simple shapes into one mesh with colors baked in, so a whole soldier is one draw call.
## Models face +X. An alpha of 0 in a color means "use the player's color here".
## part tells the unit shader what may swing (see units.gdshader); pivot is the height it swings from.

const TINT := Color(1, 1, 1, 0)

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _part := 0
var _pivot := 0.0
var _from := Vector3.ZERO
var size := 1.0  # everything after this is drawn this many times bigger


func part(number: int, pivot := 0.0) -> MeshKit:
	_part = number
	_pivot = pivot
	return self


## Everything after this is placed relative to a new middle point.
func from(origin: Vector3) -> MeshKit:
	_from = origin
	return self


func add(mesh: PrimitiveMesh, at: Vector3, color: Color, turn := Vector3.ZERO, stretch := Vector3.ONE) -> MeshKit:
	var xf := Transform3D(Basis.from_euler(turn).scaled_local(stretch), at)
	var arrays := mesh.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var normal_basis := xf.basis.inverse().transposed()
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		_push(xf * verts[i], (normal_basis * normals[i]).normalized(), color)
	return self


func _push(v: Vector3, n: Vector3, c: Color) -> void:
	_v.append((v + _from) * size)
	_n.append(n)
	_c.append(c)
	_u.append(Vector2(_part, _pivot))


func box(size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO) -> MeshKit:
	var m := BoxMesh.new()
	m.size = size
	return add(m, at, color, turn)


func cone(bottom: float, top: float, height: float, at: Vector3, color: Color, sides := 8, turn := Vector3.ZERO) -> MeshKit:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return add(m, at, color, turn)


func ball(radius: float, at: Vector3, color: Color, stretch := Vector3.ONE, sides := 8) -> MeshKit:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = sides
	m.rings = maxi(3, sides / 2)
	return add(m, at, color, Vector3.ZERO, stretch)


func roof(size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO) -> MeshKit:
	var m := PrismMesh.new()
	m.size = size
	return add(m, at, color, turn)


## A four-cornered face, given clockwise as seen from the front.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, low := Color(-1, 0, 0)) -> MeshKit:
	var normal := (d - a).cross(b - a)
	if normal.length_squared() < 0.0000001:
		normal = (d - c).cross(b - c) * -1.0
	normal = normal.normalized()
	if low.r < 0.0:
		low = color
	for p: Array in [[a, color], [b, color], [c, low], [a, color], [c, low], [d, low]]:
		_push(p[0], normal, p[1])
	return self


func build() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV2] = _u
	var mesh := ArrayMesh.new()
	if _v.is_empty():  # an island without a single hill
		return mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func matte() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func glow(color: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color, alpha)
	m.disable_fog = true
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
