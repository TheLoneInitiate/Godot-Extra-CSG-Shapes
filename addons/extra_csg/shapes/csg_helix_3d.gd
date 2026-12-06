
@tool
class_name CSGHelix3D
extends CSGMesh3D

@export var radius: float = 0.5:
	set(value):
		radius = maxf(value, 0.001)
		_update_mesh()

@export var tube_radius: float = 0.15:
	set(value):
		tube_radius = maxf(value, 0.001)
		_update_mesh()

@export var height: float = 2.0:
	set(value):
		height = maxf(value, 0.001)
		_update_mesh()

@export_range(0.25, 12.0, 0.25) var turns: float = 2.0:
	set(value):
		turns = clampf(value, 0.25, 12.0)
		_update_mesh()

@export_range(3, 64, 1) var radial_segments: int = 12:
	set(value):
		radial_segments = clampi(value, 3, 64)
		_update_mesh()

@export_range(8, 512, 1) var helix_segments: int = 64:
	set(value):
		helix_segments = clampi(value, 8, 512)
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Adds a triangle using the verified CSG winding convention.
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
	st.set_smooth_group(0)

	var total_angle := TAU * turns

	var rings: Array[PackedVector3Array] = []
	var tangents: Array[Vector3] = []

	# === Generate the helical tube rings ===

	for i in range(helix_segments + 1):
		var t := float(i) / float(helix_segments)
		var angle := total_angle * t

		var radial := Vector3(
			cos(angle),
			0.0,
			sin(angle)
		)

		var center := Vector3(
			radial.x * radius,
			height * t,
			radial.z * radius
		)

		# Tangent along the helix.
		var tangent := Vector3(
			-radius * sin(angle),
			height / total_angle,
			radius * cos(angle)
		).normalized()

		# Build a perpendicular frame for the tube.
		var frame_normal := (
			radial - tangent * radial.dot(tangent)
		).normalized()

		var frame_binormal := tangent.cross(frame_normal).normalized()

		tangents.append(tangent)

		var ring := PackedVector3Array()

		for j in radial_segments:
			var phi := TAU * float(j) / float(radial_segments)

			var offset := (
				frame_normal * cos(phi) +
				frame_binormal * sin(phi)
			)

			ring.append(center + offset * tube_radius)

		rings.append(ring)

	# === Generate the tube surface ===

	for i in helix_segments:
		var current_ring: PackedVector3Array = rings[i]
		var next_ring: PackedVector3Array = rings[i + 1]

		for j in radial_segments:
			var next_j := (j + 1) % radial_segments

			var a: Vector3 = current_ring[j]
			var b: Vector3 = next_ring[j]
			var c: Vector3 = next_ring[next_j]
			var d: Vector3 = current_ring[next_j]

			# Approximate outward normal at the middle of this quad.
			var normal := (
				(a + b + c + d) * 0.25 -
				(
					Vector3(
						radius * cos(total_angle * (float(i) + 0.5) / float(helix_segments)),
						height * (float(i) + 0.5) / float(helix_segments),
						radius * sin(total_angle * (float(i) + 0.5) / float(helix_segments))
					)
				)
			).normalized()

			_add_quad(st, a, b, c, d, normal)

	# === Bottom end cap ===

	var bottom_center := Vector3(radius, 0.0, 0.0)
	var bottom_ring: PackedVector3Array = rings[0]

	for j in radial_segments:
		var next_j := (j + 1) % radial_segments

		_add_triangle(
			st,
			bottom_center,
			bottom_ring[j],
			bottom_ring[next_j],
			-tangents[0]
		)

	# === Top end cap ===

	var end_angle := total_angle

	var top_center := Vector3(
		radius * cos(end_angle),
		height,
		radius * sin(end_angle)
	)

	var top_ring: PackedVector3Array = rings[helix_segments]

	for j in radial_segments:
		var next_j := (j + 1) % radial_segments

		_add_triangle(
			st,
			top_center,
			top_ring[next_j],
			top_ring[j],
			tangents[helix_segments]
		)

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
