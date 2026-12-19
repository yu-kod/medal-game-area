extends GdUnitTestSuite

## 持ち込んだ 3D モデルを実寸に合わせて置く部分。
##
## Tripo の書き出しは高さ 1 に正規化されているが、作り直すと変わりうる。
## place() は元の大きさに関係なく「指定の高さで床に立つ」ことだけを約束する。


func _box_scene(size: Vector3, center: Vector3) -> PackedScene:
	var root := Node3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = center
	root.add_child(visual)
	visual.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene


func _holder() -> Node3D:
	var holder: Node3D = auto_free(Node3D.new())
	return holder


func test_place_scales_to_the_requested_height() -> void:
	var scene := _box_scene(Vector3(2.0, 1.0, 2.0), Vector3(0.0, 0.5, 0.0))
	var model := PropModels.place(_holder(), "Box", scene, 6.5, Vector3.ZERO)
	assert_float(PropModels.bounds(model).size.y).is_equal_approx(6.5, 0.001)


func test_place_stands_the_model_on_the_given_point() -> void:
	# 原点が中心にあるモデルでも、底が指定の高さに来る。床に埋まらない。
	var scene := _box_scene(Vector3(1.0, 4.0, 1.0), Vector3.ZERO)
	var model := PropModels.place(_holder(), "Box", scene, 2.0, Vector3(3.0, -9.6, 1.0))
	var box := PropModels.bounds(model)
	assert_float(box.position.y).is_equal_approx(-9.6, 0.001)
	assert_float(box.get_center().x).is_equal_approx(3.0, 0.001)


func test_place_keeps_proportions() -> void:
	# 高さに合わせて縦だけ伸ばすと、椅子が電柱になる。
	var scene := _box_scene(Vector3(0.5, 1.0, 0.25), Vector3(0.0, 0.5, 0.0))
	var model := PropModels.place(_holder(), "Box", scene, 4.0, Vector3.ZERO)
	var box := PropModels.bounds(model)
	assert_float(box.size.x).is_equal_approx(2.0, 0.001)
	assert_float(box.size.z).is_equal_approx(1.0, 0.001)


func test_place_turns_the_model() -> void:
	var scene := _box_scene(Vector3(2.0, 1.0, 1.0), Vector3(0.0, 0.5, 0.0))
	var model := PropModels.place(_holder(), "Box", scene, 1.0, Vector3.ZERO, PI * 0.5)
	var box := PropModels.bounds(model)
	assert_float(box.size.x).is_equal_approx(1.0, 0.001)
	assert_float(box.size.z).is_equal_approx(2.0, 0.001)


func test_bundled_models_load() -> void:
	for path in [PropModels.STOOL, PropModels.CABINET, PropModels.LENDER, PropModels.CUP]:
		var scene := load(path) as PackedScene
		assert_object(scene).override_failure_message("%s が読めない" % path).is_not_null()


func test_tripo_cabinet_faces_forward_after_turning() -> void:
	# Tripo は筐体の前面を +X に向けて出す。回したあとは奥行き(z)が幅(x)より大きい。
	# 回し忘れると横を向いた台が並ぶ。
	var model := PropModels.place(
		_holder(),
		"Cabinet",
		load(PropModels.CABINET),
		17.5,
		Vector3.ZERO,
		PropModels.TRIPO_FRONT_YAW
	)
	var box := PropModels.bounds(model)
	assert_float(box.size.z).is_greater(box.size.x)


func test_fit_fills_the_given_box() -> void:
	# 板状のモデルを既存の箱の面にぴったり被せるためのもの。縦横比は保たない。
	var scene := _box_scene(Vector3(1.0, 1.0, 0.1), Vector3(0.0, 0.5, 0.0))
	var target := AABB(Vector3(-3.75, -9.6, 4.2), Vector3(7.5, 7.95, 0.2))
	var model := PropModels.fit(_holder(), "Panel", scene, target)
	var box := PropModels.bounds(model)
	assert_vector(box.position).is_equal_approx(target.position, Vector3.ONE * 0.001)
	assert_vector(box.size).is_equal_approx(target.size, Vector3.ONE * 0.001)


func test_fit_turns_before_fitting() -> void:
	# 前面が +X を向いたモデルを回してから箱に合わせる。回す前に合わせると幅と奥行きが入れ替わる。
	var scene := _box_scene(Vector3(0.1, 1.0, 1.0), Vector3(0.0, 0.5, 0.0))
	var target := AABB(Vector3(0.0, 0.0, 0.0), Vector3(6.0, 2.0, 0.3))
	var model := PropModels.fit(_holder(), "Panel", scene, target, PropModels.TRIPO_FRONT_YAW)
	assert_vector(PropModels.bounds(model).size).is_equal_approx(target.size, Vector3.ONE * 0.001)


func test_fit_can_mirror() -> void:
	# 左右で対になるパネルを 1 つのモデルから作る。鏡像にしても箱からははみ出さない。
	var scene := _box_scene(Vector3(1.0, 1.0, 1.0), Vector3(0.25, 0.5, 0.0))
	var target := AABB(Vector3(-2.0, 0.0, 0.0), Vector3(1.0, 3.0, 0.2))
	var model := PropModels.fit(_holder(), "Panel", scene, target, 0.0, true)
	var box := PropModels.bounds(model)
	assert_vector(box.position).is_equal_approx(target.position, Vector3.ONE * 0.001)
	assert_float(model.basis.determinant()).is_less(0.0)
