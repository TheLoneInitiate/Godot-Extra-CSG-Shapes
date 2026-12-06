@tool
class_name CSGWedge3D
extends CSGMesh3D

@export var size: Vector3 = Vector3(1.0, 1.0, 1.0):
	set(value):
		size = value.abs()
		size.x = maxf(size.x, 0.001)
		size.y = maxf(size.y, 0.001)
		size.z = maxf(size.z, 0.001)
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
	st.set_smooth_group(-1)  # Flat shading

	var hx := size.x * 0.5
	var height := size.y
	var hz := size.z * 0.5

	# Origin at bottom center
	# Bottom rectangle
	var b0 := Vector3(-hx, 0.0, -hz)  # back-left
	var b1 := Vector3( hx, 0.0, -hz)  # back-right
	var b2 := Vector3( hx, 0.0,  hz)  # front-right
	var b3 := Vector3(-hx, 0.0,  hz)  # front-left

	# Top edge (full height at the back)
	var t0 := Vector3(-hx, height, -hz)  # back-left top
	var t1 := Vector3( hx, height, -hz)  # back-right top

	var add_tri := func(v0: Vector3, v1: Vector3, v2: Vector3):
		if flip_faces:
			st.add_vertex(v0)
			st.add_vertex(v1)
			st.add_vertex(v2)
		else:
			st.add_vertex(v0)
			st.add_vertex(v2)
			st.add_vertex(v1)

	# === Bottom face ===
	add_tri.call(b0, b1, b2)
	add_tri.call(b0, b2, b3)

	# === Back face (vertical) ===
	add_tri.call(b0, t0, t1)
	add_tri.call(b0, t1, b1)

	# === Left slope ===
	add_tri.call(b0, b3, t0)

	# === Right slope ===
	add_tri.call(b1, t1, b2)

	# === Front face (the big slope) ===
	add_tri.call(b3, b2, t1)
	add_tri.call(b3, t1, t0)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
