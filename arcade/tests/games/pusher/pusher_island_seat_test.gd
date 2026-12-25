extends GdUnitTestSuite

## 島のほかの席へ移る(#60)。


func test_the_neighbor_seat_wraps_around_the_island() -> void:
	assert_int(PusherIsland.neighbor_seat(0, 1, 4)).is_equal(1)
	assert_int(PusherIsland.neighbor_seat(0, -1, 4)).is_equal(3)
	assert_int(PusherIsland.neighbor_seat(3, 1, 4)).is_equal(0)


func test_moving_makes_only_the_new_seat_simulated() -> void:
	var island: PusherIsland = auto_free(PusherIsland.new())
	add_child(island)
	island.move_to_seat(2)
	assert_int(island.player_index).is_equal(2)
	for index in island.station_count:
		assert_bool(island.stations[index].simulated).is_equal(index == 2)


func test_moving_hands_over_the_wallet_and_stake() -> void:
	# 新しい席でも、同じ財布・同じレートで遊ぶ。
	var island: PusherIsland = auto_free(PusherIsland.new())
	island.stake = MachineStake.new()
	add_child(island)
	island.move_to_seat(1)
	assert_object(island.player_station().wallet).is_same(island.wallet)
	assert_object(island.player_station().stake).is_same(island.stake)


func test_moving_tells_who_sits_where_now() -> void:
	var island: PusherIsland = auto_free(PusherIsland.new())
	add_child(island)
	var seated: Array[PusherStation] = []
	island.seat_changed.connect(func(station: PusherStation) -> void: seated.append(station))
	island.move_to_seat(3)
	island.move_to_seat(3)
	assert_int(seated.size()).is_equal(1)
	assert_object(seated[0]).is_same(island.player_station())


func test_each_seat_pushes_at_its_own_cycle() -> void:
	# 席を移ると、その席の癖で盤が動く(#62)。
	var island: PusherIsland = auto_free(PusherIsland.new())
	add_child(island)
	island.move_to_seat(1)
	assert_float(island.player_station().plate.cycle_sec).is_equal(PusherSpec.seat_cycle_sec(1))


func test_moving_parts_are_not_merged_into_the_island() -> void:
	# 塔の部品をまとめるときに席まで巻き込むと、プッシャー盤が止まって見える。
	var island: PusherIsland = auto_free(PusherIsland.new())
	add_child(island)
	for station in island.stations:
		var visuals := station.plate.find_children("*", "MeshInstance3D", true, false)
		assert_int(visuals.size()).is_greater(0)
