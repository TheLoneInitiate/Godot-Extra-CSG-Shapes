
@tool
class_name CSGPipeBend3D
extends CSGMesh3D

@export_range(0.01, 10.0, 0.01) var pipe_radius: float = 0.5:
	set(value):
		pipe_radius = maxf(value, 0.01)
		_update_mesh()

@export_range(0.001, 2.0, 0.001) var wall_thickness: float = 0.1:
	set(value):
		wall_thickness = maxf(value, 0.001)
		_update_mesh()

@export_range(0.02, 50.0, 0.01) var bend_radius: float = 1.5:
	set(value):
		bend_radius = maxf(value, pipe_radius + 0.001)
		_update_mesh()

@export_range(1.0, 360.0, 1.0) var bend_angle: float = 90.0:
	set(value):
		bend_angle = clampf(value, 1.0, 360.0)
		_update_mesh()

@export_range(4, 256, 1) var bend_segments: int = 32:
	set(value):
		bend_segments = clampi(value, 4, 256)
		_update_mesh()

@export_range(6, 128, 1) var radial_segments: int = 16:
	set(value):
		radial_segments = clampi(value, 6, 128)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Uses the verified winding convention from the other working shapes.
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


func _get_centerline(angle: float, radius: float) -> Vector3:
	return Vector3(
		radius * sin(angle),
		radius * (1.0 - cos(angle)),
		0.0
	)


func _get_tangent(angle: float) -> Vector3:
	return Vector3(
		cos(angle),
		sin(angle),
		0.0
	)


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var outer_radius := pipe_radius
	var actual_wall := minf(
		wall_thickness,
		outer_radius * 0.95
	)

	var inner_radius := outer_radius - actual_wall

	var actual_bend_radius := maxf(
		bend_radius,
		outer_radius + 0.001
	)

	var total_angle := deg_to_rad(bend_angle)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var outer_rings: Array[PackedVector3Array] = []
	var inner_rings: Array[PackedVector3Array] = []

	# === Generate all cross-section rings ===

	for i in range(bend_segments + 1):
		var t := float(i) / float(bend_segments)
		var angle := total_angle * t

		var center := _get_centerline(angle, actual_bend_radius)

		var normal := Vector3(
			-sin(angle),
			cos(angle),
			0.0
		)

		var binormal := Vector3.BACK

		var outer_ring := PackedVector3Array()
		var inner_ring := PackedVector3Array()

		for j in radial_segments:
			var section_angle := (
				TAU * float(j) / float(radial_segments)
			)

			var radial := (
				normal * cos(section_angle) +
				binormal * sin(section_angle)
			)

			outer_ring.append(center + radial * outer_radius)
			inner_ring.append(center + radial * inner_radius)

		outer_rings.append(outer_ring)
		inner_rings.append(inner_ring)

	# === Curved outer and inner walls ===

	for i in bend_segments:
		var mid_t := (float(i) + 0.5) / float(bend_segments)
		var mid_angle := total_angle * mid_t

		var radial_normal := Vector3(
			-sin(mid_angle),
			cos(mid_angle),
			0.0
		)

		var binormal := Vector3.BACK

		for j in radial_segments:
			var next_j := (j + 1) % radial_segments

			var section_angle := (
				TAU * (float(j) + 0.5) /
				float(radial_segments)
			)

			var radial := (
				radial_normal * cos(section_angle) +
				binormal * sin(section_angle)
			)

			# Outer wall: outward-facing.
			_add_quad(
				st,
				outer_rings[i][j],
				outer_rings[i + 1][j],
				outer_rings[i + 1][next_j],
				outer_rings[i][next_j],
				radial
			)

			# Inner wall: faces into the hollow pipe.
			_add_quad(
				st,
				inner_rings[i][j],
				inner_rings[i][next_j],
				inner_rings[i + 1][next_j],
				inner_rings[i + 1][j],
				-radial
			)

	# === Start and end annular caps ===

	var start_tangent := _get_tangent(0.0)
	var end_tangent := _get_tangent(total_angle)

	for j in radial_segments:
		var next_j := (j + 1) % radial_segments

		# Start cap faces opposite the direction of travel.
		_add_quad(
			st,
			outer_rings[0][j],
			inner_rings[0][j],
			inner_rings[0][next_j],
			outer_rings[0][next_j],
			-start_tangent
		)

		# End cap faces in the direction of travel.
		_add_quad(
			st,
			outer_rings[bend_segments][j],
			outer_rings[bend_segments][next_j],
			inner_rings[bend_segments][next_j],
			inner_rings[bend_segments][j],
			end_tangent
		)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
