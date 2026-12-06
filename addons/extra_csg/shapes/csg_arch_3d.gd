@tool
class_name CSGArch3D
extends CSGMesh3D

@export var radius: float = 1.0:
	set(value):
		radius = maxf(value, 0.01)
		_update_mesh()

@export var height: float = 0.5:
	set(value):
		height = maxf(value, 0.0)
		_update_mesh()

@export var depth: float = 0.5:
	set(value):
		depth = maxf(value, 0.01)
		_update_mesh()

@export var thickness: float = 0.3:
	set(value):
		thickness = maxf(value, 0.01)
		if thickness >= radius:
			thickness = radius - 0.01
		_update_mesh()

@export_range(4, 64) var segments: int = 16:
	set(value):
		segments = clampi(value, 4, 64)
		_update_mesh()

@export var smooth_faces: bool = true:
	set(value):
		smooth_faces = value
		_update_mesh()

func _ready() -> void:
	_update_mesh()

func _enter_tree() -> void:
	_update_mesh()

func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	if smooth_faces:
		st.set_smooth_group(0)
	else:
		st.set_smooth_group(-1)

	var outer_r := radius
	var inner_r := radius - thickness
	var half_depth := depth * 0.5
	var angle_step := PI / segments

	var add_tri := func(v0: Vector3, v1: Vector3, v2: Vector3):
		if flip_faces:
			st.add_vertex(v0)
			st.add_vertex(v1)
			st.add_vertex(v2)
		else:
			st.add_vertex(v0)
			st.add_vertex(v2)
			st.add_vertex(v1)

	for i in segments:
		var a0 := i * angle_step
		var a1 := (i + 1) * angle_step

		var cos0 := cos(a0)
		var sin0 := sin(a0)
		var cos1 := cos(a1)
		var sin1 := sin(a1)

		var o_f0 := Vector3(cos0 * outer_r, sin0 * outer_r + height,  half_depth)
		var o_f1 := Vector3(cos1 * outer_r, sin1 * outer_r + height,  half_depth)
		var o_b0 := Vector3(cos0 * outer_r, sin0 * outer_r + height, -half_depth)
		var o_b1 := Vector3(cos1 * outer_r, sin1 * outer_r + height, -half_depth)

		var i_f0 := Vector3(cos0 * inner_r, sin0 * inner_r + height,  half_depth)
		var i_f1 := Vector3(cos1 * inner_r, sin1 * inner_r + height,  half_depth)
		var i_b0 := Vector3(cos0 * inner_r, sin0 * inner_r + height, -half_depth)
		var i_b1 := Vector3(cos1 * inner_r, sin1 * inner_r + height, -half_depth)

		# Outer curved surface
		add_tri.call(o_f0, o_b0, o_b1)
		add_tri.call(o_f0, o_b1, o_f1)

		# Inner curved surface
		add_tri.call(i_f0, i_f1, i_b1)
		add_tri.call(i_f0, i_b1, i_b0)

		# Front face
		add_tri.call(o_f0, o_f1, i_f1)
		add_tri.call(o_f0, i_f1, i_f0)

		# Back face
		add_tri.call(o_b0, i_b0, i_b1)
		add_tri.call(o_b0, i_b1, o_b1)

	# === Left foot ===
	var left_outer_f := Vector3(-outer_r, height,  half_depth)
	var left_outer_b := Vector3(-outer_r, height, -half_depth)
	var left_inner_f := Vector3(-inner_r, height,  half_depth)
	var left_inner_b := Vector3(-inner_r, height, -half_depth)
	var left_bottom_f := Vector3(-outer_r, 0.0,  half_depth)
	var left_bottom_b := Vector3(-outer_r, 0.0, -half_depth)
	var left_inner_bottom_f := Vector3(-inner_r, 0.0,  half_depth)
	var left_inner_bottom_b := Vector3(-inner_r, 0.0, -half_depth)

	add_tri.call(left_outer_f, left_outer_b, left_bottom_b)
	add_tri.call(left_outer_f, left_bottom_b, left_bottom_f)

	add_tri.call(left_inner_f, left_inner_bottom_f, left_inner_bottom_b)
	add_tri.call(left_inner_f, left_inner_bottom_b, left_inner_b)

	add_tri.call(left_bottom_f, left_bottom_b, left_inner_bottom_b)
	add_tri.call(left_bottom_f, left_inner_bottom_b, left_inner_bottom_f)

	add_tri.call(left_outer_f, left_bottom_f, left_inner_bottom_f)
	add_tri.call(left_outer_f, left_inner_bottom_f, left_inner_f)

	add_tri.call(left_outer_b, left_inner_b, left_inner_bottom_b)
	add_tri.call(left_outer_b, left_inner_bottom_b, left_bottom_b)

	# === Right foot ===
	var right_outer_f := Vector3(outer_r, height,  half_depth)
	var right_outer_b := Vector3(outer_r, height, -half_depth)
	var right_inner_f := Vector3(inner_r, height,  half_depth)
	var right_inner_b := Vector3(inner_r, height, -half_depth)
	var right_bottom_f := Vector3(outer_r, 0.0,  half_depth)
	var right_bottom_b := Vector3(outer_r, 0.0, -half_depth)
	var right_inner_bottom_f := Vector3(inner_r, 0.0,  half_depth)
	var right_inner_bottom_b := Vector3(inner_r, 0.0, -half_depth)

	add_tri.call(right_outer_f, right_bottom_f, right_bottom_b)
	add_tri.call(right_outer_f, right_bottom_b, right_outer_b)

	add_tri.call(right_inner_f, right_inner_b, right_inner_bottom_b)
	add_tri.call(right_inner_f, right_inner_bottom_b, right_inner_bottom_f)

	add_tri.call(right_bottom_f, right_inner_bottom_f, right_inner_bottom_b)
	add_tri.call(right_bottom_f, right_inner_bottom_b, right_bottom_b)

	add_tri.call(right_outer_f, right_inner_f, right_inner_bottom_f)
	add_tri.call(right_outer_f, right_inner_bottom_f, right_bottom_f)

	add_tri.call(right_outer_b, right_bottom_b, right_inner_bottom_b)
	add_tri.call(right_outer_b, right_inner_bottom_b, right_inner_b)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
