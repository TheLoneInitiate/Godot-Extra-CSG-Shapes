
@tool
class_name CSGSpiralStairs3D
extends CSGMesh3D

@export var inner_radius: float = 0.25:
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

@export_range(3, 256, 1) var step_count: int = 16:
	set(value):
		step_count = clampi(value, 3, 256)
		_update_mesh()

@export_range(1, 16, 1) var segments_per_step: int = 3:
	set(value):
		segments_per_step = clampi(value, 1, 16)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Adds a triangle using the verified CSG winding convention.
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


# Adds a quad using two triangles.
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


# Creates one solid wedge-shaped step.
func _add_step(
	st: SurfaceTool,
	polygon: PackedVector2Array,
	y_bottom: float,
	y_top: float
) -> void:

	var triangles := Geometry2D.triangulate_polygon(polygon)

	if triangles.is_empty():
		return

	var center := Vector2.ZERO

	for point in polygon:
		center += point

	center /= float(polygon.size())

	# === Top and bottom faces ===

	for i in range(0, triangles.size(), 3):
		var p0: Vector2 = polygon[triangles[i]]
		var p1: Vector2 = polygon[triangles[i + 1]]
		var p2: Vector2 = polygon[triangles[i + 2]]

		# Top face.
		_add_triangle(
			st,
			Vector3(p0.x, y_top, p0.y),
			Vector3(p1.x, y_top, p1.y),
			Vector3(p2.x, y_top, p2.y),
			Vector3.UP
		)

		# Bottom face.
		_add_triangle(
			st,
			Vector3(p0.x, y_bottom, p0.y),
			Vector3(p2.x, y_bottom, p2.y),
			Vector3(p1.x, y_bottom, p1.y),
			Vector3.DOWN
		)

	# === Outer and inner walls ===

	for i in polygon.size():
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % polygon.size()]

		var edge := b - a
		var midpoint := (a + b) * 0.5

		var normal_2d := Vector2(edge.y, -edge.x).normalized()

		# Ensure the normal points away from the polygon interior.
		if normal_2d.dot(midpoint - center) < 0.0:
			normal_2d = -normal_2d

		var normal := Vector3(
			normal_2d.x,
			0.0,
			normal_2d.y
		)

		var a_bottom := Vector3(a.x, y_bottom, a.y)
		var b_bottom := Vector3(b.x, y_bottom, b.y)

		var a_top := Vector3(a.x, y_top, a.y)
		var b_top := Vector3(b.x, y_top, b.y)

		_add_quad(
			st,
			a_bottom,
			b_bottom,
			b_top,
			a_top,
			normal
		)


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step_height := height / float(step_count)
	var angle_per_step := TAU * turns / float(step_count)

	# === Generate individual spiral steps ===

	for i in step_count:
		var start_angle := float(i) * angle_per_step
		var end_angle := float(i + 1) * angle_per_step

		var y_bottom := float(i) * step_height
		var y_top := float(i + 1) * step_height

		var polygon := PackedVector2Array()

		# Outer arc, moving forward around the staircase.
		for j in range(segments_per_step + 1):
			var t := float(j) / float(segments_per_step)
			var angle := lerpf(start_angle, end_angle, t)

			polygon.append(Vector2(
				cos(angle) * outer_radius,
				sin(angle) * outer_radius
			))

		# Inner arc, moving back toward the starting angle.
		for j in range(segments_per_step + 1):
			var t := 1.0 - float(j) / float(segments_per_step)
			var angle := lerpf(start_angle, end_angle, t)

			polygon.append(Vector2(
				cos(angle) * inner_radius,
				sin(angle) * inner_radius
			))

		_add_step(
			st,
			polygon,
			y_bottom,
			y_top
		)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
