
@tool
class_name CSGDoorWay3D
extends CSGMesh3D


@export_range(0.1, 100.0, 0.01)
var width: float = 3.0:
	set(value):
		width = maxf(value, 0.1)
		opening_width = minf(opening_width, width - 0.02)
		_update_mesh()

@export_range(0.1, 100.0, 0.01)
var height: float = 3.5:
	set(value):
		height = maxf(value, 0.1)
		opening_height = minf(opening_height, height - 0.02)
		_update_mesh()

@export_range(0.01, 100.0, 0.01)
var depth: float = 0.5:
	set(value):
		depth = maxf(value, 0.01)
		_update_mesh()

@export_range(0.01, 100.0, 0.01)
var opening_width: float = 1.5:
	set(value):
		opening_width = clampf(value, 0.01, maxf(width - 0.02, 0.01))
		_update_mesh()

@export_range(0.01, 100.0, 0.01)
var opening_height: float = 2.5:
	set(value):
		opening_height = clampf(value, 0.01, maxf(height - 0.02, 0.01))
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _is_solid(x: int, y: int) -> bool:
	# The center-bottom cell is the doorway opening.
	return not (x == 1 and y == 0)


func _update_mesh() -> void:
	var half_width := width * 0.5
	var half_depth := depth * 0.5
	var half_opening := minf(opening_width, width - 0.02) * 0.5
	var actual_opening_height := minf(opening_height, height - 0.02)

	var x_coords := PackedFloat64Array([
		-half_width,
		-half_opening,
		half_opening,
		half_width
	])

	var y_coords := PackedFloat64Array([
		0.0,
		actual_opening_height,
		height
	])

	var z_front := -half_depth
	var z_back := half_depth

	var vertices: Array[Vector3] = []
	var indices: Array[int] = []
	var vertex_lookup: Dictionary = {}
	var edge_counts: Dictionary = {}
	var edge_directions: Dictionary = {}

	# Generate the front, back, and exposed boundary faces.
	for x in range(3):
		for y in range(2):
			if not _is_solid(x, y):
				continue

			var x0 := x_coords[x]
			var x1 := x_coords[x + 1]
			var y0 := y_coords[y]
			var y1 := y_coords[y + 1]

			# Front face.
			_add_quad(
				vertices, vertex_lookup, indices,
				edge_counts, edge_directions,
				Vector3(x0, y0, z_front),
				Vector3(x1, y0, z_front),
				Vector3(x1, y1, z_front),
				Vector3(x0, y1, z_front),
				Vector3.BACK
			)

			# Back face.
			_add_quad(
				vertices, vertex_lookup, indices,
				edge_counts, edge_directions,
				Vector3(x0, y0, z_back),
				Vector3(x0, y1, z_back),
				Vector3(x1, y1, z_back),
				Vector3(x1, y0, z_back),
				Vector3.FORWARD
			)

			# Left boundary.
			if x == 0 or not _is_solid(x - 1, y):
				_add_quad(
					vertices, vertex_lookup, indices,
					edge_counts, edge_directions,
					Vector3(x0, y0, z_front),
					Vector3(x0, y1, z_front),
					Vector3(x0, y1, z_back),
					Vector3(x0, y0, z_back),
					Vector3.LEFT
				)

			# Right boundary.
			if x == 2 or not _is_solid(x + 1, y):
				_add_quad(
					vertices, vertex_lookup, indices,
					edge_counts, edge_directions,
					Vector3(x1, y0, z_front),
					Vector3(x1, y0, z_back),
					Vector3(x1, y1, z_back),
					Vector3(x1, y1, z_front),
					Vector3.RIGHT
				)

			# Bottom boundary.
			if y == 0 or not _is_solid(x, y - 1):
				_add_quad(
					vertices, vertex_lookup, indices,
					edge_counts, edge_directions,
					Vector3(x0, y0, z_front),
					Vector3(x0, y0, z_back),
					Vector3(x1, y0, z_back),
					Vector3(x1, y0, z_front),
					Vector3.DOWN
				)

			# Top boundary.
			if y == 1 or not _is_solid(x, y + 1):
				_add_quad(
					vertices, vertex_lookup, indices,
					edge_counts, edge_directions,
					Vector3(x0, y1, z_front),
					Vector3(x1, y1, z_front),
					Vector3(x1, y1, z_back),
					Vector3(x0, y1, z_back),
					Vector3.UP
				)

	# Validate the topology before assigning the mesh.
	if not _validate_edges(edge_counts, edge_directions):
		mesh = null
		return

	_build_array_mesh(vertices, indices)


func _get_vertex(
	position: Vector3,
	vertices: Array[Vector3],
	vertex_lookup: Dictionary
) -> int:
	if vertex_lookup.has(position):
		return vertex_lookup[position]

	var index := vertices.size()
	vertices.append(position)
	vertex_lookup[position] = index

	return index


func _add_quad(
	vertices: Array[Vector3],
	vertex_lookup: Dictionary,
	indices: Array[int],
	edge_counts: Dictionary,
	edge_directions: Dictionary,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	outward: Vector3
) -> void:
	_add_triangle(
		vertices, vertex_lookup, indices,
		edge_counts, edge_directions,
		a, b, c, outward
	)

	_add_triangle(
		vertices, vertex_lookup, indices,
		edge_counts, edge_directions,
		a, c, d, outward
	)


func _add_triangle(
	vertices: Array[Vector3],
	vertex_lookup: Dictionary,
	indices: Array[int],
	edge_counts: Dictionary,
	edge_directions: Dictionary,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	outward: Vector3
) -> void:
	# Standard outward winding:
	# the triangle cross product must point outward.
	if (b - a).cross(c - a).dot(outward) < 0.0:
		var temp := b
		b = c
		c = temp

	if flip_faces:
		var temp := b
		b = c
		c = temp

	var ia := _get_vertex(a, vertices, vertex_lookup)
	var ib := _get_vertex(b, vertices, vertex_lookup)
	var ic := _get_vertex(c, vertices, vertex_lookup)

	indices.append(ia)
	indices.append(ib)
	indices.append(ic)

	_register_edge(ia, ib, edge_counts, edge_directions)
	_register_edge(ib, ic, edge_counts, edge_directions)
	_register_edge(ic, ia, edge_counts, edge_directions)


func _register_edge(
	a: int,
	b: int,
	edge_counts: Dictionary,
	edge_directions: Dictionary
) -> void:
	var key := Vector2i(mini(a, b), maxi(a, b))
	var direction := 1 if a < b else -1

	edge_counts[key] = edge_counts.get(key, 0) + 1
	edge_directions[key] = edge_directions.get(key, 0) + direction


func _validate_edges(
	edge_counts: Dictionary,
	edge_directions: Dictionary
) -> bool:
	var bad_count := 0
	var bad_direction := 0

	for key in edge_counts:
		if edge_counts[key] != 2:
			bad_count += 1

		if edge_directions[key] != 0:
			bad_direction += 1

	if bad_count > 0 or bad_direction > 0:
		push_error(
			"CSGDoorWay3D: Topology validation failed. ",
			"Incorrect edge counts: ", bad_count,
			". Incorrect edge directions: ", bad_direction
		)
		return false

	return true


func _build_array_mesh(
	vertices: Array[Vector3],
	indices: Array[int]
) -> void:
	var normals: Array[Vector3] = []

	for i in range(vertices.size()):
		normals.append(Vector3.ZERO)

	for i in range(0, indices.size(), 3):
		var ia := indices[i]
		var ib := indices[i + 1]
		var ic := indices[i + 2]

		var face_normal := (
			(vertices[ib] - vertices[ia])
			.cross(vertices[ic] - vertices[ia])
		)

		normals[ia] += face_normal
		normals[ib] += face_normal
		normals[ic] += face_normal

	var packed_vertices := PackedVector3Array()
	var packed_normals := PackedVector3Array()
	var packed_indices := PackedInt32Array()

	for i in range(vertices.size()):
		packed_vertices.append(vertices[i])
		packed_normals.append(normals[i].normalized())

	for index in indices:
		packed_indices.append(index)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)

	arrays[Mesh.ARRAY_VERTEX] = packed_vertices
	arrays[Mesh.ARRAY_NORMAL] = packed_normals
	arrays[Mesh.ARRAY_INDEX] = packed_indices

	var result := ArrayMesh.new()
	result.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES,
		arrays
	)

	mesh = result
