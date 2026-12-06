@tool
class_name CSGPipe3D
extends CSGMesh3D

@export var height: float = 1.0:
	set(value):
		height = maxf(value, 0.001)
		_update_mesh()

@export var outer_radius: float = 0.5:
	set(value):
		outer_radius = maxf(value, 0.001)
		if outer_radius <= inner_radius:
			outer_radius = inner_radius + 0.001
		_update_mesh()

@export var inner_radius: float = 0.3:
	set(value):
		inner_radius = maxf(value, 0.0)
		if inner_radius >= outer_radius:
			inner_radius = outer_radius - 0.001
		_update_mesh()

@export_range(3, 64) var radial_segments: int = 16:
	set(value):
		radial_segments = clampi(value, 3, 64)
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

	var angle_step := TAU / radial_segments

	var y_bottom := 0.0
	var y_top := height

	var add_tri := func(v0: Vector3, v1: Vector3, v2: Vector3):
		if flip_faces:
			st.add_vertex(v0)
			st.add_vertex(v1)
			st.add_vertex(v2)
		else:
			st.add_vertex(v0)
			st.add_vertex(v2)
			st.add_vertex(v1)

	for i in radial_segments:
		var a0 := i * angle_step
		var a1 := (i + 1) * angle_step

		var cos0 := cos(a0)
		var sin0 := sin(a0)
		var cos1 := cos(a1)
		var sin1 := sin(a1)

		# Outer points
		var o_b0 := Vector3(cos0 * outer_radius, y_bottom, sin0 * outer_radius)
		var o_b1 := Vector3(cos1 * outer_radius, y_bottom, sin1 * outer_radius)
		var o_t0 := Vector3(cos0 * outer_radius, y_top,    sin0 * outer_radius)
		var o_t1 := Vector3(cos1 * outer_radius, y_top,    sin1 * outer_radius)

		# Inner points
		var i_b0 := Vector3(cos0 * inner_radius, y_bottom, sin0 * inner_radius)
		var i_b1 := Vector3(cos1 * inner_radius, y_bottom, sin1 * inner_radius)
		var i_t0 := Vector3(cos0 * inner_radius, y_top,    sin0 * inner_radius)
		var i_t1 := Vector3(cos1 * inner_radius, y_top,    sin1 * inner_radius)

		# === Outer wall (fixed winding) ===
		add_tri.call(o_b0, o_t0, o_t1)
		add_tri.call(o_b0, o_t1, o_b1)

		# === Inner wall ===
		add_tri.call(i_b0, i_t1, i_t0)
		add_tri.call(i_b0, i_b1, i_t1)

		# === Bottom cap ===
		add_tri.call(o_b0, i_b1, i_b0)
		add_tri.call(o_b0, o_b1, i_b1)

		# === Top cap ===
		add_tri.call(o_t0, i_t0, i_t1)
		add_tri.call(o_t0, i_t1, o_t1)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
