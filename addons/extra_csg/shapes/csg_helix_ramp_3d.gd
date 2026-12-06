
@tool
class_name CSGHelixRamp3D
extends CSGMesh3D

@export var inner_radius: float = 0.5:
	set(value):
		inner_radius = maxf(value, 0.001)
		_update_mesh()

@export var outer_radius: float = 2.0:
	set(value):
		outer_radius = maxf(value, inner_radius + 0.001)
		_update_mesh()

@export var height: float = 3.0:
	set(value):
		height = maxf(value, 0.001)
		_update_mesh()

@export_range(0.25, 12.0, 0.25) var turns: float = 1.0:
	set(value):
		turns = clampf(value, 0.25, 12.0)
		_update_mesh()

@export_range(8, 256, 1) var segments_per_turn: int = 64:
	set(value):
		segments_per_turn = clampi(value, 8, 256)
		_update_mesh()

@export var thickness: float = 0.2:
	set(value):
		thickness = maxf(value, 0.001)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Same winding convention as CSGSpiralStairs3D.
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


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var total_angle := TAU * turns
	var total_segments := maxi(
		1,
		int(ceil(turns * float(segments_per_turn)))
	)

	var angle_step := total_angle / float(total_segments)

	# Each section is a closed wedge-shaped solid.
	# Unlike spiral stairs, its top rises continuously
	# from one side of the section to the other.

	for i in total_segments:
		var start_angle := float(i) * angle_step
		var end_angle := float(i + 1) * angle_step

		var start_t := start_angle / total_angle
		var end_t := end_angle / total_angle

		var start_y := height * start_t
		var end_y := height * end_t

		# Inner and outer positions at both ends.
		var inner_start := Vector2(
			cos(start_angle) * inner_radius,
			sin(start_angle) * inner_radius
		)

		var outer_start := Vector2(
			cos(start_angle) * outer_radius,
			sin(start_angle) * outer_radius
		)

		var outer_end := Vector2(
			cos(end_angle) * outer_radius,
			sin(end_angle) * outer_radius
		)

		var inner_end := Vector2(
			cos(end_angle) * inner_radius,
			sin(end_angle) * inner_radius
		)

		# Annular wedge polygon.
		var polygon := PackedVector2Array([
			inner_start,
			outer_start,
			outer_end,
			inner_end
		])

		var triangles := Geometry2D.triangulate_polygon(polygon)

		if triangles.is_empty():
			self.mesh = null
			return

		# Convert the polygon points into top and bottom
		# vertices. The bottom begins at Y = 0.
		var top_vertices := PackedVector3Array()
		var bottom_vertices := PackedVector3Array()

		for j in polygon.size():
			var point: Vector2 = polygon[j]

			var y := start_y
			if j >= 2:
				y = end_y

			top_vertices.append(
				Vector3(point.x, y + thickness, point.y)
			)

			bottom_vertices.append(
				Vector3(point.x, y, point.y)
			)

		# === Top surface ===

		for j in range(0, triangles.size(), 3):
			var a: int = triangles[j]
			var b: int = triangles[j + 1]
			var c: int = triangles[j + 2]

			_add_triangle(
				st,
				top_vertices[a],
				top_vertices[b],
				top_vertices[c],
				Vector3.UP
			)

		# === Bottom surface ===

		for j in range(0, triangles.size(), 3):
			var a: int = triangles[j]
			var b: int = triangles[j + 1]
			var c: int = triangles[j + 2]

			_add_triangle(
				st,
				bottom_vertices[a],
				bottom_vertices[b],
				bottom_vertices[c],
				Vector3.DOWN
			)

		# === Perimeter walls ===

		var middle_angle := (start_angle + end_angle) * 0.5

		var radial := Vector3(
			cos(middle_angle),
			0.0,
			sin(middle_angle)
		)

		var tangent_start := Vector3(
			-sin(start_angle),
			0.0,
			cos(start_angle)
		)

		var tangent_end := Vector3(
			-sin(end_angle),
			0.0,
			cos(end_angle)
		)

		for j in polygon.size():
			var next := (j + 1) % polygon.size()

			var normal: Vector3

			match j:
				0:
					# Inner start-to-outer start cap.
					normal = -tangent_start

				1:
					# Outer curved wall.
					normal = radial

				2:
					# Outer end-to-inner end cap.
					normal = tangent_end

				3:
					# Inner curved wall.
					normal = -radial

			_add_quad(
				st,
				top_vertices[j],
				top_vertices[next],
				bottom_vertices[next],
				bottom_vertices[j],
				normal
			)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
