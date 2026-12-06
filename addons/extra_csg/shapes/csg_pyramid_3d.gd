@tool
class_name CSGPyramid3D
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
	st.set_smooth_group(-1)  # Force flat shading

	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var height := size.y

	var apex := Vector3(0.0, height, 0.0)
	var b0 := Vector3(-hx, 0.0, -hz) # back-left
	var b1 := Vector3( hx, 0.0, -hz) # back-right
	var b2 := Vector3( hx, 0.0,  hz) # front-right
	var b3 := Vector3(-hx, 0.0,  hz) # front-left

	var add_tri := func(v0: Vector3, v1: Vector3, v2: Vector3):
		if flip_faces:
			st.add_vertex(v0)
			st.add_vertex(v1)
			st.add_vertex(v2)
		else:
			st.add_vertex(v0)
			st.add_vertex(v2)
			st.add_vertex(v1)

	# Base (normal should point DOWN)
	add_tri.call(b0, b1, b2)
	add_tri.call(b0, b2, b3)

	# Sides
	add_tri.call(apex, b1, b0) # back
	add_tri.call(apex, b2, b1) # right
	add_tri.call(apex, b3, b2) # front
	add_tri.call(apex, b0, b3) # left

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
