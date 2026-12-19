extends GdUnitTestSuite

## 働く効率(XP の段で上がる収入の倍率、設計書 §7.1)。
##
## 倍率が上がると 1 回の作業で得る額が上がる。シフトの長さ(時間)は変わらないので、
## 1 日に稼げる額も同じ倍率で上がる。作業の間隔も変わらない。

const DAY_START := 1789603200.0


func test_the_default_multiplier_is_one() -> void:
	assert_int(WorkShift.new().income_multiplier).is_equal(1)


func test_a_task_pays_the_wage_times_the_multiplier() -> void:
	var shift := WorkShift.new()
	shift.income_multiplier = 3
	var wallet := PlayerWallet.new()

	var paid := shift.work(wallet, DAY_START)

	assert_int(paid).is_equal(WorkShift.YEN_PER_TASK * 3)
	assert_int(wallet.cash()).is_equal(WorkShift.YEN_PER_TASK * 3)


func test_the_daily_cap_scales_with_the_multiplier() -> void:
	# シフトの長さは同じ。効率が上がったぶんだけ 1 日の稼ぎが増える。
	var shift := WorkShift.new()
	shift.income_multiplier = 2
	assert_int(shift.remaining_today(DAY_START)).is_equal(WorkShift.DAILY_CAP_YEN * 2)


func test_the_shift_still_ends_after_the_same_number_of_tasks() -> void:
	var shift := WorkShift.new()
	shift.income_multiplier = 2
	var wallet := PlayerWallet.new()
	var tasks := WorkShift.DAILY_CAP_YEN / WorkShift.YEN_PER_TASK
	var now := DAY_START
	for i in tasks:
		shift.work(wallet, now)
		now += WorkShift.TASK_INTERVAL_SEC

	assert_int(shift.work(wallet, now)).is_equal(0)
	assert_int(wallet.cash()).is_equal(WorkShift.DAILY_CAP_YEN * 2)


func test_the_multiplier_never_drops_below_one() -> void:
	var shift := WorkShift.new()
	shift.income_multiplier = 0
	assert_int(shift.income_multiplier).is_equal(1)
