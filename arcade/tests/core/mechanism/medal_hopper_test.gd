extends GdUnitTestSuite

## ホッパー 1 台の制御。時間は tick() を手で進めて決定的に見る。

const STEP := 1.0 / 180.0
const INTERVAL := 0.1


func _hopper(stock: int, jam_one_in := 0) -> MedalHopper:
	var hopper := MedalHopper.new(100, INTERVAL, 1)
	hopper.jam_one_in = jam_one_in
	hopper.refill(stock)
	return hopper


## sec 秒ぶん回して、出てきた枚数を返す。
func _run(hopper: MedalHopper, sec: float) -> int:
	var out := 0
	for i in roundi(sec / STEP):
		if hopper.tick(STEP):
			out += 1
	return out


func test_it_feeds_exactly_what_was_requested_then_stops() -> void:
	var hopper := _hopper(50)
	hopper.request(7)
	assert_int(_run(hopper, 5.0)).is_equal(7)
	assert_int(hopper.pending()).is_equal(0)
	assert_int(hopper.stock()).is_equal(43)
	assert_int(hopper.state()).is_equal(MedalHopper.State.IDLE)


func test_nothing_comes_out_without_a_request() -> void:
	assert_int(_run(_hopper(50), 2.0)).is_equal(0)


func test_the_motor_needs_time_to_spin_up() -> void:
	var hopper := _hopper(50)
	hopper.request(1)
	assert_int(_run(hopper, MechanismSpec.SPIN_UP_SEC * 0.8)).is_equal(0)
	assert_int(_run(hopper, MechanismSpec.SPIN_UP_SEC)).is_equal(1)


func test_medals_come_out_one_interval_apart() -> void:
	var hopper := _hopper(50)
	hopper.request(50)
	var out := _run(hopper, MechanismSpec.SPIN_UP_SEC + INTERVAL * 10.0)
	assert_int(out).is_between(9, 11)


func test_an_empty_hopper_stops_and_keeps_the_request() -> void:
	var hopper := _hopper(2)
	hopper.request(5)
	assert_int(_run(hopper, MechanismSpec.EMPTY_SEC + 1.0)).is_equal(2)
	assert_int(hopper.state()).is_equal(MedalHopper.State.EMPTY)
	assert_int(hopper.pending()).is_equal(3)


func test_refilling_an_empty_hopper_resumes_the_payout() -> void:
	var hopper := _hopper(0)
	hopper.request(3)
	_run(hopper, MechanismSpec.EMPTY_SEC + 1.0)
	hopper.refill(10)
	assert_int(_run(hopper, 2.0)).is_equal(3)
	assert_int(hopper.stock()).is_equal(7)


func test_it_takes_no_more_than_its_capacity() -> void:
	var hopper := _hopper(95)
	assert_int(hopper.refill(10)).is_equal(5)
	assert_int(hopper.stock()).is_equal(100)


func test_a_jam_reverses_then_goes_on_without_losing_a_medal() -> void:
	# 詰まりは出る時刻を遅らせるだけ。枚数は変えない(設計書 5 章)。
	var hopper := _hopper(100, 5)
	hopper.jam_clear_chance = 1.0
	hopper.request(60)
	var reversed := false
	var out := 0
	for i in roundi(60.0 / STEP):
		if hopper.tick(STEP):
			out += 1
		reversed = reversed or hopper.state() == MedalHopper.State.REVERSING
	assert_bool(reversed).is_true()
	assert_int(out).is_equal(60)
	assert_int(hopper.stock()).is_equal(40)


func test_a_stubborn_jam_becomes_a_fault_until_staff_clears_it() -> void:
	var hopper := _hopper(50, 1)
	hopper.jam_clear_chance = 0.0
	hopper.request(4)
	assert_int(_run(hopper, 10.0)).is_equal(0)
	assert_int(hopper.state()).is_equal(MedalHopper.State.FAULT)
	hopper.jam_one_in = 0
	assert_int(_run(hopper, MechanismSpec.STAFF_SEC + 2.0)).is_equal(4)
	assert_int(hopper.state()).is_equal(MedalHopper.State.IDLE)


func test_the_same_seed_jams_at_the_same_time() -> void:
	var states: Array = [[], []]
	for run in 2:
		var hopper := _hopper(100, 6)
		hopper.request(80)
		for i in roundi(20.0 / STEP):
			hopper.tick(STEP)
			states[run].append(hopper.state())
	assert_array(states[0]).is_equal(states[1])


func test_requests_below_one_are_ignored() -> void:
	var hopper := _hopper(10)
	hopper.request(0)
	hopper.request(-3)
	assert_int(hopper.pending()).is_equal(0)
