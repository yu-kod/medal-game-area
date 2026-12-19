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


func test_neighbour_sounds_come_from_inside_the_room() -> void:
	# 環境音(#92)の音源は隣の台の位置。店の外から聞こえない。
	for spot in ArcadeRoom.neighbour_sound_spots():
		assert_float(absf(spot.x)).is_less(ArcadeRoom.HALF_WIDTH)
		assert_float(spot.y).is_between(ArcadeRoom.FLOOR_Y, ArcadeRoom.CEILING_Y)
		assert_float(spot.z).is_between(ArcadeRoom.Z_BACK, ArcadeRoom.Z_FRONT)
	assert_int(ArcadeRoom.neighbour_sound_spots().size()).is_equal(
		ArcadeRoom.NEIGHBOUR_SLOTS.size()
	)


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


# --- 立ち位置の目線(#58) ---


func _assert_view_faces(view: Transform3D, target: Vector3, label: String) -> void:
	var eye := view.origin
	(
		assert_bool(absf(eye.x) < ArcadeRoom.HALF_WIDTH and eye.z > ArcadeRoom.Z_BACK)
		. override_failure_message("%s の目線が店の外にある: %s" % [label, eye])
		. is_true()
	)
	assert_bool(eye.z < ArcadeRoom.Z_FRONT).is_true()
	# 立った人の目線: 床から 1.4〜1.7m(10 倍スケール)。
	assert_float(eye.y - ArcadeRoom.FLOOR_Y).is_between(14.0, 17.0)
	var forward := -view.basis.z
	var to_target := (target - eye).normalized()
	(
		assert_float(forward.dot(to_target))
		. override_failure_message("%s の目線が機械を向いていない" % label)
		. is_greater(0.95)
	)


func test_the_lender_view_stands_in_front_of_the_lender() -> void:
	var view := ArcadeRoom.lender_view(ArcadeRoom.PLAYER_SIDE)
	_assert_view_faces(view, ArcadeRoom.lender_face(ArcadeRoom.PLAYER_SIDE), "貸機")


func test_the_counter_view_stands_in_front_of_the_counter() -> void:
	var view := ArcadeRoom.counter_view(ArcadeRoom.PLAYER_SIDE)
	_assert_view_faces(view, ArcadeRoom.counter_face(ArcadeRoom.PLAYER_SIDE), "受付")


func test_the_machine_faces_are_on_the_machines() -> void:
	# 目線が狙う点は機械の前面の高さにある。床でも天井でもない。
	var side := ArcadeRoom.PLAYER_SIDE
	var lender := ArcadeRoom.lender_face(side) - ArcadeRoom.lender_origin(side)
	assert_float(lender.y).is_between(0.0, ArcadeRoom.LENDER_HEIGHT)
	var counter := ArcadeRoom.counter_face(side) - ArcadeRoom.counter_origin(side)
	assert_float(counter.y).is_between(0.0, ArcadeRoom.COUNTER_HEIGHT)


# --- メダル競馬の筐体(#88) ---


func test_the_race_cabinet_stands_inside_the_room_clear_of_the_counters() -> void:
	var box := ArcadeRoom.race_bounds()
	assert_float(box.position.x).is_greater(-ArcadeRoom.HALF_WIDTH)
	assert_float(box.end.x).is_less(ArcadeRoom.HALF_WIDTH)
	assert_float(box.end.z).is_less_equal(ArcadeRoom.Z_FRONT)
	assert_float(box.end.y).is_less(ArcadeRoom.CEILING_Y)
	# 台の席(原点、目線は z = 7)より手前にあり、座った人とぶつからない。
	assert_float(box.position.z).is_greater(PusherSpec.VIEW_EYE.z + ArcadeRoom.STAND_OFF)
	for side in [-1.0, 1.0]:
		assert_bool(box.intersects(_placed_counter(side))).is_false()
		assert_bool(box.intersects(_placed_lender(side))).is_false()


func test_the_race_view_stands_in_front_of_the_race_cabinet() -> void:
	_assert_view_faces(ArcadeRoom.race_view(), ArcadeRoom.race_face(), "競馬")
