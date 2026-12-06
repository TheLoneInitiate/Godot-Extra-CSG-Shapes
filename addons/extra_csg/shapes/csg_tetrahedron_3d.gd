@tool
class_name CSGTetrahedron3D
extends CSGMesh3D

@export var size: float = 1.0:
	set(value):
		size = maxf(value, 0.001)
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
	st.set_smooth_group(-1)

	var a := size
	var h := a * sqrt(6.0) / 3.0
	var r := a / sqrt(3.0)

	var b0 := Vector3(0.0, 0.0, r)                           # front
	var b1 := Vector3(-r * 0.5 * sqrt(3.0), 0.0, -r * 0.5)   # back-left
	var b2 := Vector3( r * 0.5 * sqrt(3.0), 0.0, -r * 0.5)   # back-right
	var apex := Vector3(0.0, h, 0.0)

	var add_tri := func(v0: Vector3, v1: Vector3, v2: Vector3):
		if flip_faces:
			st.add_vertex(v0)
			st.add_vertex(v1)
			st.add_vertex(v2)
		else:
			st.add_vertex(v0)
			st.add_vertex(v2)
			st.add_vertex(v1)

	# Bottom face
	add_tri.call(b0, b1, b2)

	# Side faces
	add_tri.call(apex, b1, b0)
	add_tri.call(apex, b2, b1)
	add_tri.call(apex, b0, b2)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
