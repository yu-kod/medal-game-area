extends GdUnitTestSuite

## 島の中央塔。席の看板の上に出て、天井に刺さらないこと。


func test_tower_parts_stack_without_overlap() -> void:
	# 下から 帯 → 看板の胴 → 冠の頂点。入れ替わると絵が隠れる。
	assert_float(PusherSpec.TOWER_BAND_Y_BOTTOM).is_less(PusherSpec.TOWER_BAND_Y_TOP)
	assert_float(PusherSpec.TOWER_BAND_Y_TOP).is_less(PusherSpec.TOWER_DRUM_Y_BOTTOM)
	assert_float(PusherSpec.TOWER_DRUM_Y_BOTTOM).is_less(PusherSpec.TOWER_DRUM_Y_TOP)
	assert_float(PusherSpec.TOWER_DRUM_Y_TOP).is_less_equal(PusherSpec.TOWER_CROWN_Y_TOP)


func test_wrapped_art_is_not_stretched() -> void:
	# 円筒に巻く絵は、縦横比が大きく崩れない枚数で繰り返す。席の数で塔の太さが変わる。
	for radius: float in [3.4, 5.4, 6.0, 9.4]:
		var height := 3.8
		var copies := PusherTower.art_copies(radius, height, 2.0)
		var stretch := TAU * radius / copies / height / 2.0
		(
			assert_float(stretch)
			. override_failure_message("半径 %.1f で絵が %.2f 倍に伸びる" % [radius, stretch])
			. is_between(0.7, 1.4)
		)


func test_tower_has_no_collision() -> void:
	var holder: Node3D = auto_free(Node3D.new())
	PusherTower.build(holder, PusherSpec.DEFAULT_STATION_COUNT)
	assert_array(holder.find_children("*", "CollisionObject3D", true, false)).is_empty()


func test_no_part_floats() -> void:
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	PusherTower.build(holder, PusherSpec.DEFAULT_STATION_COUNT, false)
	assert_array(SupportCheck.floating(holder, holder.get_node("Tower/TowerCore"))).is_empty()
