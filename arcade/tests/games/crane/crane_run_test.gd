extends GdUnitTestSuite

## クレーンゲームの操作の流れ(#68)。2 ボタン式。

const P := CraneRun.Phase


func _paid() -> CraneRun:
	var wallet := PlayerWallet.new()
	wallet.add_cash(CraneRun.PRICE_YEN)
	var run := CraneRun.new()
	run.start(wallet)
	return run


func test_a_play_costs_cash() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(150)
	var run := CraneRun.new()
	assert_bool(run.start(wallet)).is_true()
	assert_int(wallet.cash()).is_equal(150 - CraneRun.PRICE_YEN)
	assert_int(run.phase).is_equal(P.MOVE_RIGHT)


func test_no_cash_no_play() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(CraneRun.PRICE_YEN - 1)
	var run := CraneRun.new()
	assert_bool(run.start(wallet)).is_false()
	assert_int(wallet.cash()).is_equal(CraneRun.PRICE_YEN - 1)
	assert_int(run.phase).is_equal(P.IDLE)


func test_medals_do_not_pay_for_a_play() -> void:
	# メダルからモノへの道は作らない。
	var wallet := PlayerWallet.new()
	wallet.add_medals(1000)
	assert_bool(CraneRun.new().start(wallet)).is_false()
	assert_int(wallet.medals()).is_equal(1000)


func test_you_cannot_pay_twice_for_one_play() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(CraneRun.PRICE_YEN * 2)
	var run := CraneRun.new()
	run.start(wallet)
	assert_bool(run.start(wallet)).is_false()
	assert_int(wallet.cash()).is_equal(CraneRun.PRICE_YEN)


func test_the_claw_moves_right_only_while_held() -> void:
	var run := _paid()
	run.tick(0.5, false)
	assert_float(run.claw.x).is_equal(0.0)
	run.tick(0.5, true)
	assert_float(run.claw.x).is_equal_approx(CraneRun.MOVE_SPEED * 0.5, 0.0001)


func test_letting_go_of_the_first_button_ends_it() -> void:
	# 押し直しはできない。離したら 2 のボタンの番。
	var run := _paid()
	run.tick(0.5, true)
	run.tick(0.1, false)
	assert_int(run.phase).is_equal(P.MOVE_BACK)
	var x := run.claw.x
	run.tick(0.5, true)
	assert_float(run.claw.x).is_equal(x)
	assert_float(run.claw.y).is_equal_approx(CraneRun.MOVE_SPEED * 0.5, 0.0001)


func test_the_claw_stops_at_the_edge() -> void:
	var run := _paid()
	run.tick(100.0, true)
	assert_float(run.claw.x).is_equal(CraneRun.REACH.x)


func test_letting_go_of_the_second_button_drops_the_claw() -> void:
	var run := _paid()
	run.tick(0.5, true)
	run.tick(0.1, false)
	run.tick(0.5, true)
	run.tick(0.1, false)
	assert_int(run.phase).is_equal(P.DROP)


func test_the_rest_runs_by_itself_and_comes_home() -> void:
	var run := _paid()
	run.tick(0.5, true)
	run.tick(0.1, false)
	run.tick(0.5, true)
	run.tick(0.1, false)
	var seen: Array[int] = []
	for step in 400:
		run.tick(0.05, false)
		if seen.is_empty() or seen.back() != run.phase:
			seen.append(run.phase)
	assert_array(seen).is_equal([P.DROP, P.GRAB, P.LIFT, P.CARRY, P.RELEASE, P.IDLE])
	assert_vector(run.claw).is_equal(Vector2.ZERO)


func test_the_claw_closes_only_from_grab_to_release() -> void:
	var run := CraneRun.new()
	for phase in [P.IDLE, P.MOVE_RIGHT, P.MOVE_BACK, P.DROP, P.RELEASE]:
		run.phase = phase
		assert_bool(run.claw_closed()).is_false()
	for phase in [P.GRAB, P.LIFT, P.CARRY]:
		run.phase = phase
		assert_bool(run.claw_closed()).is_true()


func test_timed_phases_report_how_far_they_are() -> void:
	var run := _paid()
	run.tick(0.5, true)
	run.tick(0.1, false)
	run.tick(0.5, true)
	run.tick(0.1, false)
	assert_float(run.progress()).is_equal(0.0)
	run.tick(CraneRun.DROP_SEC * 0.5, false)
	assert_float(run.progress()).is_equal_approx(0.5, 0.0001)
