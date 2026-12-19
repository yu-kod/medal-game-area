extends GdUnitTestSuite

## メダルの描画メッシュ。見た目は Tripo のモデルに差し替えたが、
## 大きさと置き方は当たり判定(16 角柱)と揃っていないといけない。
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


func test_material_carries_the_embossing() -> void:
	# 色は手で詰めた真鍮色のまま、刻印の凹凸だけを Tripo の法線マップから借りる。
	# 法線マップが無いと、16 角柱と同じのっぺりした円盤に見える。
	var material := MedalGeometry.build_material()
	assert_bool(material.normal_enabled).is_true()
	assert_object(material.normal_texture).is_not_null()
