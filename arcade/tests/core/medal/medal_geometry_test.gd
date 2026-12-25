extends GdUnitTestSuite

## メダルの描画メッシュ。大きさと置き方は当たり判定(16 角柱)と揃っていないといけない。
## ずれると、メダルが浮いて見えたり、重なって埋まって見えたりする。

## 1 枚あたりの三角形の上限。盤面と見た目の山で 1000 枚を超えて並ぶので、
## ここを緩めると描画が重くなる。
const MAX_TRIANGLES := 300


func test_mesh_matches_the_real_size() -> void:
	var box := MedalGeometry.build_mesh().get_aabb()
	assert_float(box.size.x).is_equal_approx(MedalSpec.DIAMETER, MedalSpec.DIAMETER * 0.02)
	assert_float(box.size.z).is_equal_approx(MedalSpec.DIAMETER, MedalSpec.DIAMETER * 0.02)
	assert_float(box.size.y).is_equal_approx(
		MedalSpec.VISUAL_THICKNESS, MedalSpec.VISUAL_THICKNESS * 0.02
	)


func test_mesh_is_centred_like_the_collision_shape() -> void:
	# 当たり判定は原点中心。描画も原点中心でないと、メダルが半分沈んで見える。
	var centre := MedalGeometry.build_mesh().get_aabb().get_center()
	assert_vector(centre).is_equal_approx(Vector3.ZERO, Vector3.ONE * MedalSpec.RADIUS * 0.02)


func test_mesh_is_light_enough_to_draw_a_thousand() -> void:
	var mesh := MedalGeometry.build_mesh()
	var triangles := 0
	for surface in mesh.get_surface_count():
		var indices: PackedInt32Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]
		triangles += indices.size() / 3
	assert_int(triangles).is_less_equal(MAX_TRIANGLES)


func test_every_triangle_faces_outward() -> void:
	# 裏返しだと、カリングで内側だけが描かれて真っ黒な円盤になる。Godot の表は時計回り。
	var arrays := MedalGeometry.build_mesh().surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, index.size(), 3):
		var a := points[index[i]]
		var b := points[index[i + 1]]
		var c := points[index[i + 2]]
		assert_float((c - a).cross(b - a).dot(a + b + c)).is_greater(0.0)


func test_faces_carry_the_whole_engraving() -> void:
	# 表と裏に、刻印の絵がちょうど 1 枚ずつ収まる。ずれると縁が星に食い込む。
	var arrays := MedalGeometry.build_mesh().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in vertices.size():
		var out := Vector2(vertices[i].x, vertices[i].z).length() / MedalSpec.RADIUS
		assert_float(uvs[i].distance_to(Vector2(0.5, 0.5)) * 2.0).is_equal_approx(out, 0.03)


func test_material_carries_the_embossing() -> void:
	# 法線マップが無いと、16 角柱と同じのっぺりした円盤に見える。
	var material := MedalGeometry.build_material()
	assert_bool(material.normal_enabled).is_true()
	assert_object(material.normal_texture).is_not_null()


func test_medal_is_nickel_not_gold() -> void:
	# 実機の写真のメダルは銀色(docs/cabinet-look-design.md)。
	assert_float(MedalGeometry.build_material().albedo_color.s).is_less(0.2)
