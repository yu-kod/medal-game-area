extends GdUnitTestSuite

## 席まわりに置く見た目だけのモデル(丸椅子・メダルカップ・塔の飾り)の配置。
## 当たり判定は持たないので、守るのは「どこにも刺さらない」「視界と受け皿を塞がない」こと。

# --- 丸椅子 ---


func _placed_stool() -> AABB:
	var holder: Node3D = auto_free(Node3D.new())
	var stool := PropModels.place(
		holder,
		"Stool",
		load(PropModels.STOOL),
		PusherSpec.STOOL_HEIGHT,
		Vector3(0.0, PusherSpec.CABINET_Y_BOTTOM, PusherSpec.STOOL_Z)
	)
	return PropModels.bounds(stool)


func test_stool_stands_clear_of_the_cabinet() -> void:
	# 椅子が筐体の前面にめり込むと、遠景で座面が台から生えて見える。
	assert_float(_placed_stool().position.z).is_greater(PusherSpec.CABINET_Z_FRONT)


func test_stool_seat_is_below_the_eye() -> void:
	# 座面が目線より高いと、座っているはずの席で椅子が視界を塞ぐ。
	assert_float(_placed_stool().end.y).is_less(PusherSpec.VIEW_EYE.y)


# --- メダルカップ ---


func _placed_cup() -> AABB:
	var holder: Node3D = auto_free(Node3D.new())
	var cup := PropModels.place(
		holder, "Cup", load(PropModels.CUP), PusherSpec.CUP_HEIGHT, PusherSpec.cup_origin()
	)
	return PropModels.bounds(cup)


func test_cup_sits_on_the_ledge_beside_the_tray() -> void:
	# 受け皿の中に置くとメダルの物理と重なる。受け皿の横の操作台の上に収める。
	var box := _placed_cup()
	var ledge_x_inner := PusherSpec.TRAY_HALF_WIDTH + PusherSpec.TRAY_WALL_THICKNESS
	assert_float(box.position.x).is_greater(ledge_x_inner)
	assert_float(box.end.x).is_less(PusherSpec.CABINET_HALF_WIDTH)
	assert_float(box.position.z).is_greater(PusherSpec.GLASS_Z)
	assert_float(box.end.z).is_less(PusherSpec.CABINET_Z_FRONT)
	assert_float(box.position.y).is_equal_approx(PusherSpec.GLASS_Y_BOTTOM, 0.001)
	# 投入ユニットに刺さらない。
	var unit := PusherDressSpec.slot_unit_center(1.0).x + PusherDressSpec.SLOT_UNIT_SIZE.x * 0.5
	assert_float(box.position.x).is_greater(unit)


# --- 中央塔の飾り ---


func test_tower_topper_stays_below_the_ceiling_lights() -> void:
	# 天井の蛍光灯(CEILING_Y - 0.8 前後、厚み 0.5)に刺さらない。
	var top := PusherSpec.TOWER_CROWN_Y_TOP + PusherSpec.TOWER_TOPPER_HEIGHT
	assert_float(top).is_less(ArcadeRoom.CEILING_Y - 1.2)


# --- 側壁の LED ---


func test_wall_leds_run_along_both_wall_tops() -> void:
	# 実機は側壁の上端に白い LED の粒が並ぶ。壁の上に載せ、盤の奥から前端まで切らさない。
	var leds := PusherSpec.wall_led_positions()
	assert_int(leds.size()).is_greater(20)
	var sides := {}
	for p in leds:
		assert_float(absf(p.x)).is_equal_approx(PusherSpec.WALL_X_INNER + 0.1, 0.001)
		assert_float(p.y).is_greater(PusherSpec.WALL_TOP_Y)
		assert_float(p.z).is_between(PusherSpec.FLOOR_Z_BACK, PusherSpec.FLOOR_Z_FRONT)
		sides[signf(p.x)] = true
	assert_int(sides.size()).is_equal(2)


func test_wall_leds_are_one_draw() -> void:
	var holder: Node3D = auto_free(Node3D.new())
	PusherField.build(holder, false)
	var leds := holder.get_node_or_null("WallLeds") as MultiMeshInstance3D
	assert_object(leds).is_not_null()
	assert_int(leds.multimesh.instance_count).is_equal(PusherSpec.wall_led_positions().size())


# --- 内壁 ---


func test_inner_walls_are_polished_stainless() -> void:
	# 実機の台の中は鏡面のステンレス。黒い壁だと箱の中を覗いているようになる。
	var wall := SurfacePalette.inner_wall()
	assert_float(wall.metallic).is_greater_equal(0.8)
	# 粗さは擦り傷の絵が持つ。
	assert_object(wall.roughness_texture).is_not_null()
