extends GdUnitTestSuite

## 筐体の見た目だけの部品(棚・操作台・看板・LED)の配置。
## 守るのは「盤面と受け皿に入り込まない」「部品どうしが食い合わない」こと。


func _dressed() -> Node3D:
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	PusherDress.build(holder)
	return holder


func test_glass_spans_most_of_the_cabinet() -> void:
	# 実機のサテライトは前面のほぼ全部がガラス。柱だけを残す。
	var ratio := PusherSpec.GLASS_OPENING_HALF_WIDTH / PusherSpec.CABINET_HALF_WIDTH
	assert_float(ratio).is_greater(0.85)


func test_dress_has_no_collision() -> void:
	# 盤面の実測は当たり判定ごと合格している。見た目の部品が当たると無効になる。
	assert_array(_dressed().find_children("*", "CollisionObject3D", true, false)).is_empty()


func test_nothing_reaches_into_the_playfield() -> void:
	# 側壁の内側・盤面から投入口の上までは、メダルだけの場所。
	var limit := PusherSpec.FIELD_HALF_WIDTH
	var field := AABB(
		Vector3(-limit, PusherSpec.FLOOR_Y, PusherSpec.DECK_Z_FRONT + 0.05),
		Vector3(
			limit * 2.0, PusherSpec.WALL_TOP_Y, PusherSpec.GLASS_Z - PusherSpec.DECK_Z_FRONT - 0.10
		)
	)
	# 側壁を留めるねじの頭(2mm)だけは出てよい。
	field = field.grow(-0.02)
	for node in _dressed().find_children("*", "GeometryInstance3D", true, false):
		var visual := node as GeometryInstance3D
		var box := visual.global_transform * visual.get_aabb()
		(
			assert_bool(box.intersects(field))
			. override_failure_message("%s が盤面に入り込んでいる %s" % [visual.name, box])
			. is_false()
		)


func test_benches_hide_the_out_chutes() -> void:
	# 横穴の回収路は店の都合の場所で、客からは見えない。脇の台で蓋をする。
	var chute_outer := (
		PusherSpec.LOWER_HALF_WIDTH
		+ PusherField.WALL_THICKNESS * 2.0
		+ PusherSpec.OUT_CHUTE_HALF_WIDTH * 2.0
	)
	for side: float in [-1.0, 1.0]:
		var bench := PusherDressSpec.bench_profile(side)
		assert_float(absf(bench[1].x)).is_between(
			PusherSpec.WALL_X_INNER, PusherSpec.WALL_X_INNER + PusherField.WALL_THICKNESS
		)
		assert_float(absf(bench[-1].x)).is_between(chute_outer, PusherSpec.CABINET_HALF_WIDTH)
		assert_float(bench[1].y).is_greater_equal(PusherSpec.WALL_TOP_Y)


func test_no_part_floats() -> void:
	# 実物は全部の部品が、ほかの部品を伝って床まで支えられている。
	# 外接箱どうしが触れているかで見るので、斜めの部品には甘い。
	var holder := _dressed()
	PusherField.build(holder, false)
	PusherShell.build(holder, false)
	holder.add_child(RouletteScreen.create(false))
	var boxes := {}
	for node in holder.find_children("*", "MeshInstance3D", true, false):
		var visual := node as MeshInstance3D
		boxes[visual] = (visual.global_transform * visual.get_aabb()).grow(0.02)
	var body := holder.get_node("BodyBack")
	var reached := {body: true}
	var queue := [body]
	while not queue.is_empty():
		var here: AABB = boxes[queue.pop_back()]
		for other: Node in boxes:
			if not reached.has(other) and here.intersects(boxes[other]):
				reached[other] = true
				queue.append(other)
	for node: Node in boxes:
		(
			assert_bool(reached.has(node))
			. override_failure_message("%s がどこにも留まっていない" % holder.get_path_to(node))
			. is_true()
		)


func test_console_leaves_the_tray_open() -> void:
	for side in [-1.0, 1.0]:
		var pod := PusherDressSpec.console_pod_box(side)
		var inner := minf(absf(pod.position.x), absf(pod.end.x))
		assert_float(inner).is_greater_equal(PusherSpec.TRAY_HALF_WIDTH)
	# 手前の渡しは受け皿の縁より手前にだけ置く。
	assert_float(PusherDressSpec.console_rail_box().position.z).is_greater_equal(
		PusherSpec.TRAY_Z_FRONT
	)


func test_marquee_is_above_the_players_sight() -> void:
	# 盤面を見下ろす画角の上端より上。下げると抽選画面に被る。
	var low := PusherDressSpec.MARQUEE_Y_BOTTOM
	var toward := PusherSpec.VIEW_TARGET - PusherSpec.VIEW_EYE
	var pitch := atan2(toward.y, -toward.z) + deg_to_rad(PusherSpec.VIEW_FOV * 0.5)
	var sight := PusherSpec.VIEW_EYE.y + tan(pitch) * (PusherSpec.VIEW_EYE.z - PusherSpec.GLASS_Z)
	assert_float(low).is_greater(sight)
	# 上は中央塔の発光帯を隠さない。
	assert_float(PusherDressSpec.MARQUEE_Y_TOP).is_less_equal(PusherSpec.TOWER_BAND_Y_BOTTOM)


func test_screen_keeps_4_to_3_between_the_columns() -> void:
	# 縦横比が描画面(RouletteScreen.VIEW_SIZE)と違うと、中の丸が楕円になる。
	var height := PusherSpec.SCREEN_Y_TOP - PusherSpec.SCREEN_Y_BOTTOM
	var view := Vector2(RouletteScreen.VIEW_SIZE)
	assert_float(PusherSpec.SCREEN_HALF_WIDTH * 2.0 / height).is_equal_approx(
		view.x / view.y, 0.001
	)
	# 両脇に光る柱が立つ幅を残す。
	assert_float(PusherDressSpec.COLUMN_X_INNER + PusherDressSpec.COLUMN_WIDTH).is_less(
		PusherSpec.GLASS_OPENING_HALF_WIDTH
	)
	# 払い出し口と投入口に被らない。
	assert_float(PusherSpec.SCREEN_Y_BOTTOM - PusherSpec.SCREEN_BEZEL_MARGIN).is_greater_equal(
		PusherSpec.WALL_TOP_Y
	)


func test_led_strip_spans_both_ends() -> void:
	var points := PusherDressSpec.led_points(Vector3.ZERO, Vector3(1.0, 0.0, 0.0), 0.25)
	assert_int(points.size()).is_equal(5)
	assert_vector(points[0]).is_equal(Vector3.ZERO)
	assert_vector(points[4]).is_equal(Vector3(1.0, 0.0, 0.0))
