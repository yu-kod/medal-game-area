extends GdUnitTestSuite

## 暖機の進み具合。起動中の画面に出すインジケーターの元になる。
##
## 暖機の各段階は「何枚落としたか」「その段階で何秒経ったか」でしか測れない。
## 静まるのを待つ段階は終わる時刻が読めないので、上限の秒数で按分する。
## 見るのは 0 から始まって 1 で終わり、段階を進めても戻らないこと。

const W := PusherStation.Warmup


func _at(phase: int, dropped: int = 0, timer: float = 0.0) -> float:
	return PusherStation.warmup_progress_of(phase, dropped, timer)


func test_it_starts_at_zero() -> void:
	assert_float(_at(W.DROPPING, 0, 0.0)).is_equal(0.0)


func test_it_ends_at_one() -> void:
	assert_float(_at(W.READY)).is_equal(1.0)


func test_dropping_advances_with_the_medals() -> void:
	var half := _at(W.DROPPING, PusherStation.SEED_COUNT / 2)
	assert_float(half).is_greater(0.0)
	assert_float(half).is_less(_at(W.DROPPING, PusherStation.SEED_COUNT))


func test_each_phase_starts_where_the_previous_one_ended() -> void:
	# 段階が切り替わった瞬間にバーが戻らないこと。
	var end_of_drop := _at(W.DROPPING, PusherStation.SEED_COUNT)
	assert_float(_at(W.SETTLING_AFTER_DROP, 0, 0.0)).is_greater_equal(end_of_drop)

	var end_of_settle := _at(W.SETTLING_AFTER_DROP, 0, PusherStation.SETTLE_TIMEOUT_SEC)
	assert_float(_at(W.CYCLING, 0, 0.0)).is_greater_equal(end_of_settle)

	var end_of_cycle := _at(W.CYCLING, 0, PusherSpec.PUSHER_CYCLE_SEC)
	assert_float(_at(W.SETTLING_AFTER_CYCLE, 0, 0.0)).is_greater_equal(end_of_cycle)

	var end_of_last := _at(W.SETTLING_AFTER_CYCLE, 0, PusherStation.SETTLE_TIMEOUT_SEC)
	assert_float(_at(W.READY)).is_greater_equal(end_of_last)


func test_it_stays_below_one_until_ready() -> void:
	# 1 になったのにまだ画面が出ない、という表示にしない。
	var overdue := _at(W.SETTLING_AFTER_CYCLE, 0, PusherStation.SETTLE_TIMEOUT_SEC * 10.0)
	assert_float(overdue).is_less(1.0)


func test_overshooting_a_phase_stays_inside_it() -> void:
	var overdue := _at(W.SETTLING_AFTER_DROP, 0, PusherStation.SETTLE_TIMEOUT_SEC * 10.0)
	assert_float(overdue).is_less_equal(_at(W.CYCLING, 0, 0.0))
	var too_many := _at(W.DROPPING, PusherStation.SEED_COUNT * 3)
	assert_float(too_many).is_less_equal(_at(W.SETTLING_AFTER_DROP, 0, 0.0))
