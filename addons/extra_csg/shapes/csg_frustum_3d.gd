
@tool
class_name CSGFrustum3D
extends CSGMesh3D

@export var bottom_size: Vector2 = Vector2(1.0, 1.0):
	set(value):
		bottom_size = value.abs()
		bottom_size.x = maxf(bottom_size.x, 0.001)
		bottom_size.y = maxf(bottom_size.y, 0.001)
		_update_mesh()

@export var top_size: Vector2 = Vector2(0.5, 0.5):
	set(value):
		top_size = value.abs()
		top_size.x = maxf(top_size.x, 0.001)
		top_size.y = maxf(top_size.y, 0.001)
		_update_mesh()

@export var height: float = 1.0:
	set(value):
		height = maxf(value, 0.001)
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
	st.set_smooth_group(-1) # Force flat shading

	var bottom_hx := bottom_size.x * 0.5
	var bottom_hz := bottom_size.y * 0.5

	var top_hx := top_size.x * 0.5
	var top_hz := top_size.y * 0.5

	# Bottom corners
	var b0 := Vector3(-bottom_hx, 0.0, -bottom_hz) # back-left
	var b1 := Vector3( bottom_hx, 0.0, -bottom_hz) # back-right
	var b2 := Vector3( bottom_hx, 0.0,  bottom_hz) # front-right
	var b3 := Vector3(-bottom_hx, 0.0,  bottom_hz) # front-left

	# Top corners
	var t0 := Vector3(-top_hx, height, -top_hz) # back-left
	var t1 := Vector3( top_hx, height, -top_hz) # back-right
	var t2 := Vector3( top_hx, height,  top_hz) # front-right
	var t3 := Vector3(-top_hx, height,  top_hz) # front-left

	var add_tri := func(v0: Vector3, v1: Vector3, v2: Vector3):
		if flip_faces:
			st.add_vertex(v0)
			st.add_vertex(v1)
			st.add_vertex(v2)
		else:
			st.add_vertex(v0)
			st.add_vertex(v2)
			st.add_vertex(v1)

	# === Bottom face (outward: DOWN) ===
	add_tri.call(b0, b1, b2)
	add_tri.call(b0, b2, b3)

	# === Top face (outward: UP) ===
	add_tri.call(t0, t2, t1)
	add_tri.call(t0, t3, t2)

	# === Back face ===
	add_tri.call(b0, t0, t1)
	add_tri.call(b0, t1, b1)

	# === Right face ===
	add_tri.call(b1, t1, t2)
	add_tri.call(b1, t2, b2)

	# === Front face ===
	add_tri.call(b2, t2, t3)
	add_tri.call(b2, t3, b3)

	# === Left face ===
	add_tri.call(b3, t3, t0)
	add_tri.call(b3, t0, b0)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
