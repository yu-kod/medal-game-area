extends GdUnitTestSuite

## クレーン 1 台(#72)。爪の高さと開き、景品の並び、取り出し口。

const P := CraneRun.Phase


func _machine() -> CraneMachine:
	var machine: CraneMachine = auto_free(CraneMachine.create(PlayerWallet.new()))
	machine.position = Vector3(10.0, 0.0, 0.0)
	add_child(machine)
	return machine


func _wait_physics(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func test_the_claw_waits_at_the_top_until_it_drops() -> void:
	for phase in [P.IDLE, P.MOVE_RIGHT, P.MOVE_BACK, P.CARRY, P.RELEASE]:
		assert_float(CraneMachine.claw_height(phase, 0.5)).is_equal(CraneMachine.CLAW_TOP)


func test_the_claw_goes_down_and_comes_back_up() -> void:
	assert_float(CraneMachine.claw_height(P.DROP, 0.0)).is_equal(CraneMachine.CLAW_TOP)
	assert_float(CraneMachine.claw_height(P.DROP, 1.0)).is_equal(CraneMachine.CLAW_BOTTOM)
	assert_float(CraneMachine.claw_height(P.GRAB, 0.5)).is_equal(CraneMachine.CLAW_BOTTOM)
	assert_float(CraneMachine.claw_height(P.LIFT, 1.0)).is_equal(CraneMachine.CLAW_TOP)


func test_the_claw_closes_at_the_bottom_and_opens_over_the_chute() -> void:
	assert_float(CraneMachine.claw_closure(P.DROP, 0.9)).is_equal(0.0)
	assert_float(CraneMachine.claw_closure(P.GRAB, 0.5)).is_equal(0.5)
	assert_float(CraneMachine.claw_closure(P.LIFT, 0.5)).is_equal(1.0)
	assert_float(CraneMachine.claw_closure(P.CARRY, 0.5)).is_equal(1.0)
	assert_float(CraneMachine.claw_closure(P.RELEASE, 0.25)).is_equal(0.75)


func test_the_bottom_puts_the_hooks_under_a_resting_prize() -> void:
	# 下りきった爪の付け根は、景品の床から CraneClaw.GRAB_HEIGHT の高さ。
	assert_float(CraneMachine.CLAW_BOTTOM - CraneMachine.FLOOR_TOP).is_equal_approx(
		CraneClaw.GRAB_HEIGHT, 0.0001
	)


func test_it_opens_with_a_full_case() -> void:
	var machine := _machine()
	assert_int(machine.prize_count()).is_equal(CraneMachine.STOCK)


func test_a_prize_dropped_into_the_chute_is_won() -> void:
	var machine := _machine()
	var won: Array[String] = []
	machine.prize_won.connect(func(id: String) -> void: won.append(id))
	var prize := CranePrize.create()
	machine.add_child(prize)
	prize.position = machine.chute_center() + Vector3(0.0, 2.0, 0.0)
	await _wait_physics(120)
	assert_array(won).is_equal([CranePrize.ID])
	assert_int(machine.prize_count()).is_equal(CraneMachine.STOCK)


func test_the_case_is_restocked_when_it_runs_out() -> void:
	var machine := _machine()
	for prize in machine.prizes():
		machine.take(prize)
	assert_int(machine.prize_count()).is_equal(CraneMachine.STOCK)
