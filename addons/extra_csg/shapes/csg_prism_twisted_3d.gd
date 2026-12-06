
@tool
class_name CSGTwistedPrism3D
extends CSGMesh3D

@export_range(0.01, 50.0, 0.01) var radius: float = 0.5:
	set(value):
		radius = maxf(value, 0.01)
		_update_mesh()

@export_range(0.01, 100.0, 0.01) var height: float = 2.0:
	set(value):
		height = maxf(value, 0.01)
		_update_mesh()

@export_range(3, 128, 1) var sides: int = 6:
	set(value):
		sides = clampi(value, 3, 128)
		_update_mesh()

@export_range(-720.0, 720.0, 1.0) var twist_angle: float = 90.0:
	set(value):
		twist_angle = clampf(value, -720.0, 720.0)
		_update_mesh()

@export_range(1, 256, 1) var segments: int = 32:
	set(value):
		segments = clampi(value, 1, 256)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Uses the verified winding convention from the other shapes.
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


func _add_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	normal: Vector3
) -> void:

	_add_triangle(st, a, b, c, normal)
	_add_triangle(st, a, c, d, normal)


func _get_ring(y: float, angle_offset: float) -> PackedVector3Array:
	var ring := PackedVector3Array()

	for i in sides:
		var angle := (
			TAU * float(i) / float(sides) +
			angle_offset
		)

		ring.append(Vector3(
			cos(angle) * radius,
			y,
			sin(angle) * radius
		))

	return ring


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var total_twist := deg_to_rad(twist_angle)

	var rings: Array[PackedVector3Array] = []

	# === Generate cross-section rings ===

	for i in range(segments + 1):
		var t := float(i) / float(segments)

		var y := height * t
		var angle_offset := total_twist * t

		rings.append(_get_ring(y, angle_offset))

	# === Generate side surfaces ===

	for i in segments:
		var current := rings[i]
		var next := rings[i + 1]

		var mid_t := (float(i) + 0.5) / float(segments)
		var mid_twist := total_twist * mid_t

		for j in sides:
			var next_j := (j + 1) % sides

			var mid_angle := (
				TAU * (float(j) + 0.5) / float(sides) +
				mid_twist
			)

			var outward_normal := Vector3(
				cos(mid_angle),
				0.0,
				sin(mid_angle)
			)

			# Side wall.
			_add_quad(
				st,
				current[j],
				current[next_j],
				next[next_j],
				next[j],
				outward_normal
			)

	# === Bottom cap ===

	var bottom := rings[0]
	var bottom_center := Vector3.ZERO

	for j in sides:
		var next_j := (j + 1) % sides

		_add_triangle(
			st,
			bottom_center,
			bottom[next_j],
			bottom[j],
			Vector3.DOWN
		)

	# === Top cap ===

	var top := rings[segments]
	var top_center := Vector3(0.0, height, 0.0)

	for j in sides:
		var next_j := (j + 1) % sides

		_add_triangle(
			st,
			top_center,
			top[j],
			top[next_j],
			Vector3.UP
		)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
