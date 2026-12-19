extends GdUnitTestSuite

## 席ごとの個体差(#62)。いまは往復周期だけ。


func test_the_first_seat_keeps_the_measured_cycle() -> void:
	# 0 番は 5 分間の耐久試験に通った値そのもの。
	assert_float(PusherSpec.seat_cycle_sec(0)).is_equal(PusherSpec.PUSHER_CYCLE_SEC)


func test_every_seat_stays_near_the_measured_cycle() -> void:
	for seat in PusherSpec.STATION_COUNT_6:
		var ratio: float = PusherSpec.seat_cycle_sec(seat) / PusherSpec.PUSHER_CYCLE_SEC
		assert_float(ratio).is_between(0.9, 1.1)


func test_neighbor_seats_differ() -> void:
	# 隣に移って同じだと、読み比べる意味がない。
	for seat in PusherSpec.STATION_COUNT_6 - 1:
		assert_float(PusherSpec.seat_cycle_sec(seat)).is_not_equal(
			PusherSpec.seat_cycle_sec(seat + 1)
		)


func test_a_seat_is_the_same_every_visit() -> void:
	# 乱数ではなく台の癖。いつ来ても同じ。
	assert_float(PusherSpec.seat_cycle_sec(3)).is_equal(PusherSpec.seat_cycle_sec(3))


func test_the_plate_moves_at_its_own_cycle() -> void:
	var plate: PusherPlate = auto_free(PusherPlate.create())
	plate.cycle_sec = 2.0
	plate._physics_process(1.0)
	assert_float(plate.phase()).is_equal_approx(0.5, 0.0001)
