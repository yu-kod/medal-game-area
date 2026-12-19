extends GdUnitTestSuite

## 店内の立ち位置(#58)。台の前 / 貸機の前 / 受付の前。

const S := StoreWalk.Spot


func _walk() -> StoreWalk:
	var walk: StoreWalk = auto_free(StoreWalk.new())
	add_child(walk)
	return walk


func _key(keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	event.echo = echo
	return event


func _record(walk: StoreWalk) -> Array[String]:
	var events: Array[String] = []
	walk.left.connect(func(spot: int) -> void: events.append("left %d" % spot))
	walk.arrived.connect(func(spot: int) -> void: events.append("arrived %d" % spot))
	return events


func test_it_starts_at_the_machine() -> void:
	assert_int(_walk().current).is_equal(S.MACHINE)


func test_walking_signals_leaving_then_arriving() -> void:
	var walk := _walk()
	var events := _record(walk)

	walk.walk_to(S.LENDER)

	assert_int(walk.current).is_equal(S.LENDER)
	assert_array(events).is_equal(["left %d" % S.MACHINE, "arrived %d" % S.LENDER])


func test_walking_to_where_you_stand_does_nothing() -> void:
	var walk := _walk()
	var events := _record(walk)
	walk.walk_to(S.MACHINE)
	assert_array(events).is_empty()


func test_keys_walk_to_the_lender_and_the_counter() -> void:
	var walk := _walk()
	walk._unhandled_input(_key(StoreWalk.LENDER_KEY))
	assert_int(walk.current).is_equal(S.LENDER)
	walk._unhandled_input(_key(StoreWalk.COUNTER_KEY))
	assert_int(walk.current).is_equal(S.COUNTER)


func test_escape_walks_back_to_the_machine() -> void:
	var walk := _walk()
	walk.walk_to(S.COUNTER)
	walk._unhandled_input(_key(KEY_ESCAPE))
	assert_int(walk.current).is_equal(S.MACHINE)


func test_escape_at_the_machine_does_nothing() -> void:
	var walk := _walk()
	var events := _record(walk)
	walk._unhandled_input(_key(KEY_ESCAPE))
	assert_array(events).is_empty()


func test_the_lender_key_again_walks_back() -> void:
	# 開閉キーと同じ感覚で、もう一度押すと台の前に戻る。
	var walk := _walk()
	walk._unhandled_input(_key(StoreWalk.LENDER_KEY))
	walk._unhandled_input(_key(StoreWalk.LENDER_KEY))
	assert_int(walk.current).is_equal(S.MACHINE)


func test_key_repeat_is_ignored() -> void:
	var walk := _walk()
	walk._unhandled_input(_key(StoreWalk.LENDER_KEY))
	walk._unhandled_input(_key(StoreWalk.LENDER_KEY, true, true))
	assert_int(walk.current).is_equal(S.LENDER)


func test_the_keys_match_the_old_panel_keys() -> void:
	# 手が覚えたキーのまま、画面を開く代わりに歩いていく。
	assert_int(StoreWalk.LENDER_KEY).is_equal(MedalShopPanel.TOGGLE_KEY)
	assert_int(StoreWalk.COUNTER_KEY).is_equal(CounterPanel.TOGGLE_KEY)


func test_only_the_machine_spot_takes_machine_input() -> void:
	var walk := _walk()
	assert_bool(walk.at_machine()).is_true()
	walk.walk_to(S.LENDER)
	assert_bool(walk.at_machine()).is_false()


func test_closing_the_screen_where_you_stand_walks_back() -> void:
	# 画面を閉じたら、その前から台へ戻る。
	var walk := _walk()
	walk.walk_to(S.LENDER)
	walk.step_back_from(S.LENDER)
	assert_int(walk.current).is_equal(S.MACHINE)


func test_a_screen_closed_on_the_way_out_does_not_pull_you_back() -> void:
	# 貸機から受付へ歩くと、離れる時に貸機の画面が閉じる。
	# その「閉じた」で台へ引き戻されると、受付に着けない。
	var walk := _walk()
	walk.walk_to(S.LENDER)
	walk.left.connect(func(_spot: int) -> void: walk.step_back_from(S.LENDER))
	walk.walk_to(S.COUNTER)
	assert_int(walk.current).is_equal(S.COUNTER)


func test_arrival_reports_where_you_ended_up() -> void:
	var walk := _walk()
	var arrivals: Array[int] = []
	walk.arrived.connect(func(spot: int) -> void: arrivals.append(spot))
	walk.walk_to(S.LENDER)
	walk.left.connect(func(_spot: int) -> void: walk.step_back_from(S.LENDER))
	walk.walk_to(S.COUNTER)
	assert_array(arrivals).is_equal([S.LENDER, S.COUNTER])


func test_q_and_e_ask_for_the_neighbor_seats() -> void:
	# 島の左右の席へ(#60)。A / D は投入なので、その隣の Q / E。
	var walk := _walk()
	var steps: Array[int] = []
	walk.seat_requested.connect(func(step: int) -> void: steps.append(step))
	walk._unhandled_input(_key(StoreWalk.SEAT_LEFT_KEY))
	walk._unhandled_input(_key(StoreWalk.SEAT_RIGHT_KEY))
	assert_array(steps).is_equal([-1, 1])


func test_you_change_seats_only_from_the_machine() -> void:
	# 貸機の前から席は替えられない。まず台の前に戻る。
	var walk := _walk()
	var steps: Array[int] = []
	walk.seat_requested.connect(func(step: int) -> void: steps.append(step))
	walk.walk_to(S.LENDER)
	walk._unhandled_input(_key(StoreWalk.SEAT_RIGHT_KEY))
	assert_array(steps).is_empty()


func test_j_goes_out_to_work_and_back() -> void:
	# 働くのは店の外の職場(#82)。J で出かけ、もう一度 J で店の台の前へ戻る。
	var walk := _walk()
	walk._unhandled_input(_key(StoreWalk.WORK_KEY))
	assert_int(walk.current).is_equal(S.WORK)
	walk._unhandled_input(_key(StoreWalk.WORK_KEY))
	assert_int(walk.current).is_equal(S.MACHINE)


func test_work_is_outside_the_store() -> void:
	assert_bool(StoreWalk.is_outside(S.WORK)).is_true()
	for spot in [S.MACHINE, S.LENDER, S.COUNTER]:
		assert_bool(StoreWalk.is_outside(spot)).is_false()


func test_the_race_key_walks_to_the_race_and_back() -> void:
	# メダル競馬の筐体の前へ(#88)。もう一度押すと台へ戻る。
	var walk := _walk()
	walk._unhandled_input(_key(StoreWalk.RACE_KEY))
	assert_int(walk.current).is_equal(S.RACE)
	assert_bool(StoreWalk.is_outside(S.RACE)).is_false()
	walk._unhandled_input(_key(StoreWalk.RACE_KEY))
	assert_int(walk.current).is_equal(S.MACHINE)
