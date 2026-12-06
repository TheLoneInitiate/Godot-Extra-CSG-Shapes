
@tool
class_name CSGPrism3D
extends CSGMesh3D

@export var radius: float = 0.5:
	set(value):
		radius = maxf(value, 0.001)
		_update_mesh()

@export var height: float = 1.0:
	set(value):
		height = maxf(value, 0.001)
		_update_mesh()

@export_range(3, 128, 1) var sides: int = 6:
	set(value):
		sides = clampi(value, 3, 128)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Adds a triangle with the correct outward-facing winding.
func _add_triangle(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	normal: Vector3
) -> void:

	if (b - a).cross(c - a).dot(normal) > 0.0:
		var temp := b
		b = c
		c = temp

	if flip_faces:
		var temp := b
		b = c
		c = temp

	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var bottom_vertices: Array[Vector3] = []
	var top_vertices: Array[Vector3] = []

	# === Generate polygon vertices ===

	for i in sides:
		var angle := TAU * float(i) / float(sides)

		var x := cos(angle) * radius
		var z := sin(angle) * radius

		bottom_vertices.append(Vector3(x, 0.0, z))
		top_vertices.append(Vector3(x, height, z))

	# === Generate side faces ===

	for i in sides:
		var next := (i + 1) % sides

		var bottom_a := bottom_vertices[i]
		var bottom_b := bottom_vertices[next]

		var top_a := top_vertices[i]
		var top_b := top_vertices[next]

		var normal := Vector3(
			(bottom_a.x + bottom_b.x) * 0.5,
			0.0,
			(bottom_a.z + bottom_b.z) * 0.5
		).normalized()

		_add_triangle(
			st,
			bottom_a,
			bottom_b,
			top_b,
			normal
		)

		_add_triangle(
			st,
			bottom_a,
			top_b,
			top_a,
			normal
		)

	# === Generate top and bottom caps ===

	var top_center := Vector3(0.0, height, 0.0)
	var bottom_center := Vector3.ZERO

	for i in sides:
		var next := (i + 1) % sides

		# Top cap.
		_add_triangle(
			st,
			top_center,
			top_vertices[i],
			top_vertices[next],
			Vector3.UP
		)

		# Bottom cap.
		_add_triangle(
			st,
			bottom_center,
			bottom_vertices[next],
			bottom_vertices[i],
			Vector3.DOWN
		)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
