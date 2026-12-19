extends GdUnitTestSuite

## 席まわりに置く見た目だけのモデル(丸椅子・メダルカップ・前面パネル・塔の飾り)の配置。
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
	# 受け皿の中に置くとメダルの物理と重なる。払い出し口の横の棚(MouthPanel の上面)に収める。
	var box := _placed_cup()
	var ledge_x_inner := PusherSpec.TRAY_HALF_WIDTH + PusherSpec.TRAY_WALL_THICKNESS
	assert_float(box.position.x).is_greater(ledge_x_inner)
	assert_float(box.end.x).is_less(PusherSpec.CABINET_HALF_WIDTH)
	assert_float(box.position.z).is_greater(PusherSpec.GLASS_Z)
	assert_float(box.end.z).is_less(PusherSpec.CABINET_Z_FRONT)
	assert_float(box.position.y).is_equal_approx(PusherSpec.GLASS_Y_BOTTOM, 0.001)


# --- 前面パネル ---


func test_front_panel_leaves_the_tray_open() -> void:
	# パネルが受け皿の床より上に出ると、払い出されたメダルが見えなくなる。
	assert_float(PusherSpec.front_panel_box().end.y).is_less_equal(PusherSpec.TRAY_FLOOR_Y)


func test_front_panel_sits_on_the_cabinet_front() -> void:
	var box := PusherSpec.front_panel_box()
	assert_float(box.position.z).is_equal_approx(PusherSpec.CABINET_Z_FRONT, 0.001)
	assert_float(box.position.y).is_equal_approx(PusherSpec.CABINET_Y_BOTTOM, 0.001)
	assert_float(box.size.x).is_equal_approx(PusherSpec.CABINET_HALF_WIDTH * 2.0, 0.001)


func test_front_panel_clears_the_stool() -> void:
	assert_float(PusherSpec.front_panel_box().end.z).is_less(_placed_stool().position.z)


# --- 中央塔の飾り ---


func test_tower_topper_stays_below_the_ceiling_lights() -> void:
	# 天井の蛍光灯(CEILING_Y - 0.8 前後、厚み 0.5)に刺さらない。
	var top := PusherSpec.TOWER_CROWN_Y_TOP + PusherSpec.TOWER_TOPPER_HEIGHT
	assert_float(top).is_less(ArcadeRoom.CEILING_Y - 1.2)


# --- ガラス左右のパネル ---


func test_glass_side_panels_leave_the_glass_clear() -> void:
	# ガラス(と縦框)の外側だけを覆う。内側に入るとフィールドが見えなくなる。
	for side in [-1.0, 1.0]:
		var box := PusherSpec.glass_side_panel_box(side)
		var inner := minf(absf(box.position.x), absf(box.end.x))
		assert_float(inner).is_greater_equal(PusherSpec.GLASS_OPENING_HALF_WIDTH)


func test_glass_side_panels_sit_on_the_front_of_the_boxes() -> void:
	# 既存の箱(厚み PANEL_THICKNESS、GLASS_Z が中心)の手前の面から張り出す。
	# 箱の中に入るとちらつき、離れすぎると浮いて見える。
	var front_face := PusherSpec.GLASS_Z + PusherShell.PANEL_THICKNESS * 0.5
	for side in [-1.0, 1.0]:
		var box := PusherSpec.glass_side_panel_box(side)
		assert_float(box.position.z).is_equal_approx(front_face, 0.001)
		assert_float(box.position.y).is_equal_approx(PusherSpec.GLASS_Y_BOTTOM, 0.001)
		assert_float(box.end.y).is_equal_approx(PusherSpec.GLASS_Y_TOP, 0.001)


func test_glass_side_panels_reach_the_cabinet_edge() -> void:
	var box := PusherSpec.glass_side_panel_box(1.0)
	assert_float(box.end.x).is_equal_approx(PusherSpec.CABINET_HALF_WIDTH, 0.001)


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


# --- バックボードの飾り ---


func test_backboard_crest_fills_the_board_above_the_screen() -> void:
	# 画面の額縁と天板のあいだ。画面に被ると抽選が読めない。
	var box := PusherSpec.backboard_crest_box()
	assert_float(box.position.y).is_greater_equal(
		PusherSpec.SCREEN_Y_TOP + PusherSpec.SCREEN_BEZEL_MARGIN - 0.001
	)
	assert_float(box.end.y).is_less_equal(PusherSpec.BACKBOARD_Y_TOP + 0.001)
	assert_float(box.position.x).is_greater_equal(-PusherSpec.FIELD_HALF_WIDTH)
	assert_float(box.end.x).is_less_equal(PusherSpec.FIELD_HALF_WIDTH)
	assert_float(box.position.z).is_equal_approx(PusherSpec.BACKBOARD_Z, 0.001)


# --- 内壁 ---


func test_inner_walls_are_polished_stainless() -> void:
	# 実機の台の中は鏡面のステンレス。黒い壁だと箱の中を覗いているようになる。
	var wall := SurfacePalette.inner_wall()
	assert_float(wall.metallic).is_greater_equal(0.8)
	assert_float(wall.roughness).is_less_equal(0.3)


func test_backboard_crest_model_is_bundled() -> void:
	assert_object(load(PropModels.BACKBOARD_CREST)).is_not_null()
