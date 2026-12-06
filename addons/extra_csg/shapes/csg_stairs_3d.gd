
@tool
class_name CSGStairs3D
extends CSGMesh3D

@export var width: float = 1.0:
	set(value):
		width = maxf(value, 0.001)
		_update_mesh()

@export var height: float = 1.0:
	set(value):
		height = maxf(value, 0.001)
		_update_mesh()

@export var depth: float = 2.0:
	set(value):
		depth = maxf(value, 0.001)
		_update_mesh()

@export_range(1, 64, 1) var step_count: int = 5:
	set(value):
		step_count = clampi(value, 1, 64)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Adds a triangle with reversed winding.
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


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_width := width * 0.5
	var front_z := -depth * 0.5
	var back_z := depth * 0.5

	var step_height := height / float(step_count)
	var step_depth := depth / float(step_count)

	# === Build the 2D staircase profile ===

	# Coordinates are (Z, Y).
	var profile := PackedVector2Array()

	profile.append(Vector2(front_z, 0.0))

	for i in step_count:
		var y_top := float(i + 1) * step_height
		var z_front := front_z + float(i) * step_depth
		var z_back := z_front + step_depth

		profile.append(Vector2(z_front, y_top))
		profile.append(Vector2(z_back, y_top))

	# Close the profile along the bottom.
	profile.append(Vector2(back_z, 0.0))

	# === Generate the left and right side faces ===

	var triangles := Geometry2D.triangulate_polygon(profile)

	if triangles.is_empty():
		self.mesh = null
		return

	for i in range(0, triangles.size(), 3):
		var p0: Vector2 = profile[triangles[i]]
		var p1: Vector2 = profile[triangles[i + 1]]
		var p2: Vector2 = profile[triangles[i + 2]]

		# Right side (+X).
		_add_triangle(
			st,
			Vector3(half_width, p0.y, p0.x),
			Vector3(half_width, p1.y, p1.x),
			Vector3(half_width, p2.y, p2.x),
			Vector3.RIGHT
		)

		# Left side (-X).
		_add_triangle(
			st,
			Vector3(-half_width, p0.y, p0.x),
			Vector3(-half_width, p1.y, p1.x),
			Vector3(-half_width, p2.y, p2.x),
			Vector3.LEFT
		)

	# === Generate the outer faces along the profile ===

	for i in profile.size():
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[(i + 1) % profile.size()]

		var a_left := Vector3(-half_width, a.y, a.x)
		var a_right := Vector3(half_width, a.y, a.x)

		var b_left := Vector3(-half_width, b.y, b.x)
		var b_right := Vector3(half_width, b.y, b.x)

		# Outward-facing normal for this profile edge.
		var normal := Vector3(
			0.0,
			b.x - a.x,
			-(b.y - a.y)
		).normalized()

		_add_quad(
			st,
			a_left,
			b_left,
			b_right,
			a_right,
			normal
		)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
