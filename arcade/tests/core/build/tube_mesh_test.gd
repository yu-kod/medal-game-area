extends GdUnitTestSuite

## 光の筒のメッシュ。太さと面の向き。


func test_bend_starts_and_ends_at_the_given_points() -> void:
	var points := TubeMesh.bend(Vector3.ZERO, Vector3(1, 1, 0), Vector3(2, 0, 0), 8)
	assert_int(points.size()).is_equal(9)
	assert_vector(points[0]).is_equal(Vector3.ZERO)
	assert_vector(points[8]).is_equal(Vector3(2, 0, 0))


func test_tube_has_the_given_radius_and_faces_outward() -> void:
	var path := PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 1), Vector3(0, 0, 2)])
	var arrays := TubeMesh.mesh(path, 0.1).surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for vertex in vertices:
		assert_float(Vector2(vertex.x, vertex.y).length()).is_equal_approx(0.1, 0.001)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		# Godot は時計回りが表。
		var normal := (c - a).cross(b - a)
		var out := (a + b + c) / 3.0
		assert_float(normal.dot(Vector3(out.x, out.y, 0.0))).is_greater(0.0)
