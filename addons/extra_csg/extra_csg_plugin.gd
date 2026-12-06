
@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_custom_type(
		"CSGPyramid3D",
		"CSGPrimitive3D",
		preload("res://addons/extra_csg/shapes/csg_pyramid_3d.gd"),
		null
	)

	add_custom_type(
		"CSGTetrahedron3D",
		"CSGPrimitive3D",
		preload("res://addons/extra_csg/shapes/csg_tetrahedron_3d.gd"),
		null
	)

	add_custom_type(
		"CSGPipe3D",
		"CSGPrimitive3D",
		preload("res://addons/extra_csg/shapes/csg_pipe_3d.gd"),
		null
	)

	add_custom_type(
		"CSGArch3D",
		"CSGPrimitive3D",
		preload("res://addons/extra_csg/shapes/csg_arch_3d.gd"),
		null
	)

	add_custom_type(
		"CSGWedge3D",
		"CSGPrimitive3D",
		preload("res://addons/extra_csg/shapes/csg_wedge_3d.gd"),
		null
	)

	add_custom_type(
		"CSGFrustum3D",
		"CSGPrimitive3D",
		preload("res://addons/extra_csg/shapes/csg_frustum_3d.gd"),
		null
	)


func _exit_tree() -> void:
	remove_custom_type("CSGFrustum3D")
	remove_custom_type("CSGWedge3D")
	remove_custom_type("CSGArch3D")
	remove_custom_type("CSGPipe3D")
	remove_custom_type("CSGTetrahedron3D")
	remove_custom_type("CSGPyramid3D")
