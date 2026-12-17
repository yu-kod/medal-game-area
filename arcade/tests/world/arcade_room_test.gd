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
