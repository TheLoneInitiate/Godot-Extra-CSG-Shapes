
@tool
class_name CSGCurvedRamp3D
extends CSGMesh3D

@export_range(0.01, 50.0, 0.01) var ramp_width: float = 2.0:
	set(value):
		ramp_width = maxf(value, 0.01)
		_update_mesh()

@export_range(0.01, 50.0, 0.01) var height: float = 2.0:
	set(value):
		height = maxf(value, 0.01)
		_update_mesh()

@export_range(0.02, 100.0, 0.01) var bend_radius: float = 3.0:
	set(value):
		bend_radius = maxf(value, 0.02)
		_update_mesh()

@export_range(1.0, 180.0, 1.0) var bend_angle: float = 90.0:
	set(value):
		bend_angle = clampf(value, 1.0, 180.0)
		_update_mesh()

@export_range(0.001, 5.0, 0.001) var thickness: float = 0.2:
	set(value):
		thickness = maxf(value, 0.001)
		_update_mesh()

@export_range(4, 256, 1) var segments: int = 32:
	set(value):
		segments = clampi(value, 4, 256)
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


func _get_center(angle: float, radius: float) -> Vector3:
	return Vector3(
		radius * sin(angle),
		0.0,
		radius * (1.0 - cos(angle))
	)


func _get_tangent(angle: float) -> Vector3:
	return Vector3(
		cos(angle),
		0.0,
		sin(angle)
	)


func _get_side(angle: float) -> Vector3:
	return Vector3(
		-sin(angle),
		0.0,
		cos(angle)
	)


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var actual_radius := maxf(
		bend_radius,
		ramp_width * 0.5 + 0.001
	)

	var half_width := ramp_width * 0.5
	var total_angle := deg_to_rad(bend_angle)

	var arc_length := actual_radius * total_angle
	var slope := height / arc_length

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Each ring contains four vertices:
	# 0 = left top
	# 1 = right top
	# 2 = left bottom
	# 3 = right bottom

	var rings: Array[PackedVector3Array] = []

	# === Generate ramp cross-sections ===

	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var angle := total_angle * t

		var center := _get_center(angle, actual_radius)
		var side := _get_side(angle)

		var top_y := thickness + height * t
		var bottom_y := height * t

		var left := center + side * half_width
		var right := center - side * half_width

		var ring := PackedVector3Array()

		ring.append(Vector3(left.x, top_y, left.z))
		ring.append(Vector3(right.x, top_y, right.z))
		ring.append(Vector3(left.x, bottom_y, left.z))
		ring.append(Vector3(right.x, bottom_y, right.z))

		rings.append(ring)

	# === Generate continuous surfaces ===

	for i in segments:
		var current := rings[i]
		var next := rings[i + 1]

		var mid_t := (float(i) + 0.5) / float(segments)
		var mid_angle := total_angle * mid_t

		var tangent := _get_tangent(mid_angle)
		var side := _get_side(mid_angle)

		var top_normal := (
			Vector3.UP - tangent * slope
		).normalized()

		var path_direction := (
			tangent + Vector3.UP * slope
		).normalized()

		# Top walking surface.
		_add_quad(
			st,
			current[0],
			current[1],
			next[1],
			next[0],
			top_normal
		)

		# Bottom surface.
		_add_quad(
			st,
			current[2],
			next[2],
			next[3],
			current[3],
			-top_normal
		)

		# Left side wall.
		_add_quad(
			st,
			current[0],
			next[0],
			next[2],
			current[2],
			side
		)

		# Right side wall.
		_add_quad(
			st,
			current[1],
			current[3],
			next[3],
			next[1],
			-side
		)

	# === Start cap ===

	var start_ring := rings[0]
	var start_direction := (
		_get_tangent(0.0) +
		Vector3.UP * slope
	).normalized()

	_add_quad(
		st,
		start_ring[0],
		start_ring[2],
		start_ring[3],
		start_ring[1],
		-start_direction
	)

	# === End cap ===

	var end_ring := rings[segments]
	var end_direction := (
		_get_tangent(total_angle) +
		Vector3.UP * slope
	).normalized()

	_add_quad(
		st,
		end_ring[0],
		end_ring[1],
		end_ring[3],
		end_ring[2],
		end_direction
	)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
