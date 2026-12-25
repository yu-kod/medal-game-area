extends GdUnitTestSuite

## 回収タンクからホッパーへの補給。

const STEP := 1.0 / 180.0


func _lift(stocks: Array[int], capacity := 100) -> MedalLift:
	var hoppers: Array[MedalHopper] = []
	for stock in stocks:
		var hopper := MedalHopper.new(capacity, 0.1, 1)
		hopper.refill(stock)
		hoppers.append(hopper)
	return MedalLift.new(hoppers)


func _run(lift: MedalLift, sec: float) -> void:
	for i in roundi(sec / STEP):
		lift.tick(STEP)


func test_it_rests_while_every_hopper_is_above_its_low_sensor() -> void:
	var lift := _lift([90, 90])
	lift.recover(50)
	_run(lift, 5.0)
	assert_int(lift.tank()).is_equal(50)
	assert_bool(lift.running()).is_false()


func test_a_low_hopper_is_filled_to_the_top() -> void:
	# 下のセンサーで動き出し、満杯で止まる。間で細かく動いたり止まったりしない。
	var lift := _lift([10, 90])
	lift.recover(500)
	_run(lift, 1.0)
	assert_bool(lift.running()).is_true()
	_run(lift, 200.0 / MechanismSpec.LIFT_PER_SEC)
	assert_int(lift.hoppers[0].stock()).is_equal(100)
	assert_int(lift.hoppers[1].stock()).is_equal(90)
	assert_bool(lift.running()).is_false()


func test_it_lifts_no_faster_than_its_buckets() -> void:
	var lift := _lift([0])
	lift.recover(500)
	_run(lift, 2.0)
	var expected := roundi(MechanismSpec.LIFT_PER_SEC * 2.0)
	assert_int(lift.hoppers[0].stock()).is_between(expected - 1, expected + 1)


func test_the_emptier_hopper_comes_first() -> void:
	var lift := _lift([20, 0])
	lift.recover(5)
	_run(lift, 3.0)
	assert_int(lift.hoppers[1].stock()).is_equal(5)
	assert_int(lift.hoppers[0].stock()).is_equal(20)


func test_an_empty_tank_lifts_nothing() -> void:
	var lift := _lift([0])
	_run(lift, 3.0)
	assert_int(lift.hoppers[0].stock()).is_equal(0)
	assert_int(lift.total()).is_equal(0)


func test_loading_fills_hoppers_first_and_keeps_the_rest_in_the_tank() -> void:
	var lift := _lift([0, 0])
	lift.load_medals(230)
	assert_int(lift.hoppers[0].stock()).is_equal(100)
	assert_int(lift.hoppers[1].stock()).is_equal(100)
	assert_int(lift.tank()).is_equal(30)
	assert_int(lift.total()).is_equal(230)
