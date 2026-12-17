extends GdUnitTestSuite

## 店内の配置の関係。


func test_neighbour_cabinets_fit_in_one_bay() -> void:
	# 一番背の高い個体でも、隣の台と重ならない。等倍で拡縮するので背が伸びると幅も伸びる。
	var holder: Node3D = auto_free(Node3D.new())
	var cabinet := PropModels.place(
		holder,
		"Cabinet",
		load(PropModels.CABINET),
		ArcadeRoom.NEIGHBOUR_HEIGHT + ArcadeRoom.NEIGHBOUR_HEIGHT_SPREAD_UP,
		Vector3.ZERO,
		PropModels.TRIPO_FRONT_YAW
	)
	assert_float(PropModels.bounds(cabinet).size.x).is_less(ArcadeRoom.BAY_PITCH)


func test_neighbour_cabinets_stay_below_the_ceiling() -> void:
	var tallest := ArcadeRoom.NEIGHBOUR_HEIGHT + ArcadeRoom.NEIGHBOUR_HEIGHT_SPREAD_UP
	assert_float(ArcadeRoom.FLOOR_Y + tallest).is_less(ArcadeRoom.CEILING_Y)


func _placed_lender(side: float) -> AABB:
	var holder: Node3D = auto_free(Node3D.new())
	var lender := PropModels.place(
		holder,
		"Lender",
		load(PropModels.LENDER),
		ArcadeRoom.LENDER_HEIGHT,
		ArcadeRoom.lender_origin(side),
		ArcadeRoom.lender_yaw(side)
	)
	return PropModels.bounds(lender)


func test_lenders_stand_inside_the_walls() -> void:
	# 壁に埋まると前面しか見えず、壁から機械が生えて見える。
	var left := _placed_lender(-1.0)
	var right := _placed_lender(1.0)
	assert_float(left.position.x).is_greater_equal(-ArcadeRoom.HALF_WIDTH)
	assert_float(right.end.x).is_less_equal(ArcadeRoom.HALF_WIDTH)


func test_lenders_face_into_the_room() -> void:
	# 壁に背を向けて立つので、奥行き(壁から離れる向き)が幅より大きい。
	# 前面が壁を向いていると幅と奥行きが入れ替わる。
	var box := _placed_lender(-1.0)
	assert_float(box.size.x).is_greater(box.size.z)


func test_lenders_stay_below_the_ceiling() -> void:
	assert_float(_placed_lender(1.0).end.y).is_less(ArcadeRoom.CEILING_Y)


func test_lenders_keep_clear_of_the_neighbour_cabinets() -> void:
	# 隣の台の列(z = 2 付近、奥行き 9 前後)と重ならない手前に置く。
	assert_float(_placed_lender(-1.0).position.z).is_greater(2.0 + 5.0)


func _placed_counter(side: float) -> AABB:
	var holder: Node3D = auto_free(Node3D.new())
	var counter := PropModels.place(
		holder,
		"Counter",
		load(PropModels.COUNTER),
		ArcadeRoom.COUNTER_HEIGHT,
		ArcadeRoom.counter_origin(side),
		ArcadeRoom.lender_yaw(side)
	)
	return PropModels.bounds(counter)


func test_counters_stand_inside_the_walls() -> void:
	assert_float(_placed_counter(-1.0).position.x).is_greater_equal(-ArcadeRoom.HALF_WIDTH)
	assert_float(_placed_counter(1.0).end.x).is_less_equal(ArcadeRoom.HALF_WIDTH)


func test_counters_do_not_overlap_the_lenders() -> void:
	for side in [-1.0, 1.0]:
		assert_bool(_placed_counter(side).intersects(_placed_lender(side))).is_false()


func test_counters_stay_inside_the_room_depth() -> void:
	assert_float(_placed_counter(-1.0).end.z).is_less(ArcadeRoom.Z_FRONT)
