
@tool
class_name CSGHemisphere3D
extends CSGMesh3D


@export_range(0.01, 100.0, 0.01)
var radius: float = 1.0:
	set(value):
		radius = maxf(value, 0.01)
		_update_mesh()

@export_range(3, 128, 1)
var radial_segments: int = 32:
	set(value):
		radial_segments = maxi(value, 3)
		_update_mesh()

@export_range(1, 128, 1)
var hemisphere_segments: int = 16:
	set(value):
		hemisphere_segments = maxi(value, 1)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _update_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []

	# Generate the curved hemisphere rings.
	for ring_index in range(hemisphere_segments):
		var ring: Array[Vector3] = []

		var t := float(ring_index) / float(hemisphere_segments)
		var theta := (PI * 0.5) * (1.0 - t)

		var ring_radius := radius * sin(theta)
		var ring_height := radius * cos(theta)

		for segment_index in range(radial_segments):
			var angle := TAU * float(segment_index) / float(radial_segments)

			ring.append(Vector3(
				cos(angle) * ring_radius,
				ring_height,
				sin(angle) * ring_radius
			))

		rings.append(ring)

	var pole := Vector3(0.0, radius, 0.0)

	# Curved surface.
	for ring_index in range(hemisphere_segments - 1):
		var lower_ring: Array = rings[ring_index]
		var upper_ring: Array = rings[ring_index + 1]

		for segment_index in range(radial_segments):
			var next_index := (segment_index + 1) % radial_segments

			var a: Vector3 = lower_ring[segment_index]
			var b: Vector3 = lower_ring[next_index]
			var c: Vector3 = upper_ring[segment_index]
			var d: Vector3 = upper_ring[next_index]

			_add_sphere_triangle(st, a, b, c)
			_add_sphere_triangle(st, b, d, c)

	# Close the curved surface at the pole.
	var last_ring: Array = rings[hemisphere_segments - 1]

	for segment_index in range(radial_segments):
		var next_index := (segment_index + 1) % radial_segments

		var a: Vector3 = last_ring[segment_index]
		var b: Vector3 = last_ring[next_index]

		_add_sphere_triangle(st, a, b, pole)

	# Flat bottom cap.
	var base_center := Vector3.ZERO
	var base_ring: Array = rings[0]

	for segment_index in range(radial_segments):
		var next_index := (segment_index + 1) % radial_segments

		var a: Vector3 = base_ring[segment_index]
		var b: Vector3 = base_ring[next_index]

		_add_flat_triangle(st, base_center, a, b)

	st.index()
	st.generate_normals()

	mesh = st.commit()


func _add_sphere_triangle(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3
) -> void:
	# The supplied reference is now the outward direction.
	# The helper reverses against this reference, so supply inward.
	var outward := (a + b + c) / 3.0
	var inward := -outward.normalized()

	_add_triangle(st, a, b, c, -inward)


func _add_flat_triangle(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3
) -> void:
	# The bottom cap's outward direction is DOWN.
	_add_triangle(st, a, b, c, Vector3.DOWN)
	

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
