extends GdUnitTestSuite

## 角を丸めた箱。筐体の外装はどれもこれで作るので、寸法と向きが狂うと台全体が崩れる。


func test_outer_size_matches_the_request() -> void:
	# 丸めても外寸は変わらない。変わると、箱で組んだ隣の部品とのあいだに隙間が空く。
	var box := RoundedBox.mesh(Vector3(2.0, 1.0, 3.0), 0.2).get_aabb()
	assert_vector(box.size).is_equal_approx(Vector3(2.0, 1.0, 3.0), Vector3.ONE * 0.001)
	assert_vector(box.get_center()).is_equal_approx(Vector3.ZERO, Vector3.ONE * 0.001)


func test_radius_is_clamped_to_the_thinnest_side() -> void:
	# 薄い板に大きな半径を頼むと裏返る。薄い辺の半分で止める。
	var box := RoundedBox.mesh(Vector3(2.0, 0.1, 2.0), 0.5).get_aabb()
	assert_vector(box.size).is_equal_approx(Vector3(2.0, 0.1, 2.0), Vector3.ONE * 0.001)


func test_every_triangle_faces_outward() -> void:
	# 裏返った面は描かれず、箱に穴が開いて見える。
	var arrays := RoundedBox.mesh(Vector3(2.0, 1.0, 3.0), 0.2).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var flipped := 0
	for i in range(0, indices.size(), 3):
		var a := points[indices[i]]
		# Godot は時計回りが表。
		var face := (points[indices[i + 2]] - a).cross(points[indices[i + 1]] - a)
		if face.dot(normals[indices[i]]) <= 0.0:
			flipped += 1
	assert_int(flipped).is_equal(0)
