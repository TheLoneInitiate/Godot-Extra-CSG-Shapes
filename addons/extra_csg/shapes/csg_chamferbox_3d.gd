
@tool
class_name CSGChamferBox3D
extends CSGMesh3D

@export var size: Vector3 = Vector3(1.0, 1.0, 1.0):
	set(value):
		size = value.abs()
		size.x = maxf(size.x, 0.001)
		size.y = maxf(size.y, 0.001)
		size.z = maxf(size.z, 0.001)
		_update_mesh()

@export var chamfer_size: float = 0.1:
	set(value):
		chamfer_size = maxf(value, 0.001)
		_update_mesh()

@export var smooth_faces: bool = false:
	set(value):
		smooth_faces = value
		_update_mesh()


func _ready() -> void:
	_update_mesh()


func _enter_tree() -> void:
	_update_mesh()


# Adds a point only if it is not already present.
func _append_unique(points: Array, point: Vector3) -> void:
	for existing in points:
		if existing.distance_squared_to(point) < 0.00000001:
			return

	points.append(point)


# Creates a polygon face clipped against a plane.
func _clip_polygon(
	polygon: Array,
	normal: Vector3,
	distance: float
) -> Dictionary:

	var clipped: Array[Vector3] = []
	var intersections: Array[Vector3] = []

	var epsilon := 0.00001

	for i in polygon.size():
		var current: Vector3 = polygon[i]
		var next: Vector3 = polygon[(i + 1) % polygon.size()]

		var current_dist := normal.dot(current) - distance
		var next_dist := normal.dot(next) - distance

		var current_inside := current_dist <= epsilon
		var next_inside := next_dist <= epsilon

		if current_inside and next_inside:
			clipped.append(next)

		elif current_inside and not next_inside:
			var t := current_dist / (current_dist - next_dist)
			var intersection := current.lerp(next, t)

			clipped.append(intersection)
			_append_unique(intersections, intersection)

		elif not current_inside and next_inside:
			var t := current_dist / (current_dist - next_dist)
			var intersection := current.lerp(next, t)

			clipped.append(intersection)
			clipped.append(next)

			_append_unique(intersections, intersection)

	return {
		"polygon": clipped,
		"intersections": intersections
	}


# Sorts a polygon's vertices around its center.
func _sort_polygon(
	polygon: Array,
	normal: Vector3
) -> Array[Vector3]:

	var center := Vector3.ZERO

	for point in polygon:
		center += point

	center /= float(polygon.size())

	var u := normal.cross(Vector3.UP)

	if u.length_squared() < 0.0001:
		u = normal.cross(Vector3.RIGHT)

	u = u.normalized()

	var v := normal.cross(u).normalized()

	polygon.sort_custom(
		func(a: Vector3, b: Vector3) -> bool:
			var da := a - center
			var db := b - center

			var angle_a := atan2(da.dot(v), da.dot(u))
			var angle_b := atan2(db.dot(v), db.dot(u))

			return angle_a < angle_b
	)

	var result: Array[Vector3] = []

	for point in polygon:
		result.append(point)

	return result


func _update_mesh() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	if smooth_faces:
		st.set_smooth_group(0)
	else:
		st.set_smooth_group(-1)

	var half := size * 0.5

	var bevel := minf(
		chamfer_size,
		minf(half.x, minf(half.y, half.z)) * 0.49
	)

	var hx := half.x
	var hy := half.y
	var hz := half.z

	# === Initial box faces ===

	var faces: Array[Dictionary] = [
		{
			"normal": Vector3.RIGHT,
			"vertices": [
				Vector3(hx, -hy, -hz),
				Vector3(hx, hy, -hz),
				Vector3(hx, hy, hz),
				Vector3(hx, -hy, hz)
			]
		},
		{
			"normal": Vector3.LEFT,
			"vertices": [
				Vector3(-hx, -hy, -hz),
				Vector3(-hx, -hy, hz),
				Vector3(-hx, hy, hz),
				Vector3(-hx, hy, -hz)
			]
		},
		{
			"normal": Vector3.UP,
			"vertices": [
				Vector3(-hx, hy, -hz),
				Vector3(-hx, hy, hz),
				Vector3(hx, hy, hz),
				Vector3(hx, hy, -hz)
			]
		},
		{
			"normal": Vector3.DOWN,
			"vertices": [
				Vector3(-hx, -hy, -hz),
				Vector3(hx, -hy, -hz),
				Vector3(hx, -hy, hz),
				Vector3(-hx, -hy, hz)
			]
		},
		{
			"normal": Vector3.BACK,
			"vertices": [
				Vector3(-hx, -hy, hz),
				Vector3(hx, -hy, hz),
				Vector3(hx, hy, hz),
				Vector3(-hx, hy, hz)
			]
		},
		{
			"normal": Vector3.FORWARD,
			"vertices": [
				Vector3(-hx, -hy, -hz),
				Vector3(-hx, hy, -hz),
				Vector3(hx, hy, -hz),
				Vector3(hx, -hy, -hz)
			]
		}
	]

	# === Generate clipping planes ===

	var planes: Array[Dictionary] = []

	var axes := [
		Vector3.RIGHT,
		Vector3.UP,
		Vector3.BACK
	]

	var half_sizes := [hx, hy, hz]

	# Twelve edge chamfer planes.
	for i in 3:
		for j in range(i + 1, 3):
			for si in [-1.0, 1.0]:
				for sj in [-1.0, 1.0]:

					var normal: Vector3 = (
						axes[i] * si +
						axes[j] * sj
					).normalized()

					var distance = (
						half_sizes[i] +
						half_sizes[j] -
						bevel
					) / sqrt(2.0)

					planes.append({
						"normal": normal,
						"distance": distance
					})

	# Eight corner chamfer planes.
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:

				var normal := Vector3(sx, sy, sz).normalized()

				var distance := (
					hx + hy + hz - bevel * 2.0
				) / sqrt(3.0)

				planes.append({
					"normal": normal,
					"distance": distance
				})

	# === Clip the box against all chamfer planes ===

	for plane in planes:
		var normal: Vector3 = plane["normal"]
		var distance: float = plane["distance"]

		var new_faces: Array[Dictionary] = []
		var cap_points: Array = []

		for face in faces:
			var result := _clip_polygon(
				face["vertices"],
				normal,
				distance
			)

			var polygon: Array = result["polygon"]

			if polygon.size() >= 3:
				new_faces.append({
					"normal": face["normal"],
					"vertices": polygon
				})

			for point in result["intersections"]:
				_append_unique(cap_points, point)

		# Generate the new chamfer face.
		if cap_points.size() >= 3:
			new_faces.append({
				"normal": normal,
				"vertices": _sort_polygon(cap_points, normal)
			})

		faces = new_faces

	# === Triangulate all resulting faces ===

	for face in faces:
		var polygon: Array = face["vertices"]

		if polygon.size() < 3:
			continue

		var origin: Vector3 = polygon[0]

		for i in range(1, polygon.size() - 1):
			var v1: Vector3 = polygon[i]
			var v2: Vector3 = polygon[i + 1]

			# Shift geometry upward so origin is at bottom center.
			origin.y += 0.0
			v1.y += 0.0
			v2.y += 0.0

			if flip_faces:
				st.add_vertex(origin + Vector3(0.0, hy, 0.0))
				st.add_vertex(v1 + Vector3(0.0, hy, 0.0))
				st.add_vertex(v2 + Vector3(0.0, hy, 0.0))
			else:
				st.add_vertex(origin + Vector3(0.0, hy, 0.0))
				st.add_vertex(v2 + Vector3(0.0, hy, 0.0))
				st.add_vertex(v1 + Vector3(0.0, hy, 0.0))

	st.generate_normals()
	st.index()

	self.mesh = st.commit()
