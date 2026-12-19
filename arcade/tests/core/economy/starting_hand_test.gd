extends GdUnitTestSuite

## 来店したときの手持ち(#56)。
##
## 手持ちはセッションを跨がない(設計書 §8)。毎回メダルが湧くと貸機・働く・預かりが
## 素通りされるので、配るのは初めての来店だけにする。


func _first_visit() -> PlayerState:
	return PlayerState.new()


func _returning() -> PlayerState:
	var state := PlayerState.new()
	state.stamp_visit(1_700_000_000)
	return state


func test_a_first_visit_starts_with_a_handful() -> void:
	# §7.3「序盤: 10枚が全財産。1枚の投入を悩む」
	assert_int(StartingHand.medals_for(_first_visit(), {})).is_equal(
		StartingHand.FIRST_VISIT_MEDALS
	)
	assert_int(StartingHand.FIRST_VISIT_MEDALS).is_equal(10)


func test_a_returning_visit_starts_empty() -> void:
	assert_int(StartingHand.medals_for(_returning(), {})).is_equal(0)


func test_the_credit_option_wins_for_checking() -> void:
	assert_int(StartingHand.medals_for(_returning(), {"credit": "900"})).is_equal(900)
	assert_int(StartingHand.medals_for(_first_visit(), {"credit": "50"})).is_equal(50)


func test_a_broken_credit_option_falls_back_to_zero() -> void:
	assert_int(StartingHand.medals_for(_returning(), {"credit": "abc"})).is_equal(0)
	assert_int(StartingHand.medals_for(_returning(), {"credit": "-5"})).is_equal(0)
	assert_int(StartingHand.medals_for(_returning(), {"credit": true})).is_equal(0)


func test_demo_mode_keeps_the_old_observation_allowance() -> void:
	# --demo は放置観察の道具。手持ちが尽きると投入が止まり、台の挙動が見られなくなる。
	assert_int(StartingHand.medals_for(_returning(), {"demo": true})).is_equal(
		StartingHand.DEMO_MEDALS
	)
	assert_int(StartingHand.medals_for(_returning(), {"demo": true, "credit": "5"})).is_equal(5)
