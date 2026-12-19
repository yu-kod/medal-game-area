extends GdUnitTestSuite

## クレーンの前でのキー(#74)。Space で 100 円、→ で右、↑ で奥。

const P := CraneRun.Phase


func _controls(cash: int) -> CraneControls:
	var wallet := PlayerWallet.new()
	wallet.add_cash(cash)
	var machine: CraneMachine = auto_free(CraneMachine.create(wallet))
	var controls: CraneControls = auto_free(CraneControls.create(machine))
	return controls


func _key(keycode: Key, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.echo = echo
	return event


func test_space_pays_and_starts() -> void:
	var controls := _controls(CraneRun.PRICE_YEN)
	controls._unhandled_input(_key(CraneControls.COIN_KEY))
	assert_int(controls.machine.run.phase).is_equal(P.MOVE_RIGHT)
	assert_int(controls.machine.wallet.cash()).is_equal(0)


func test_each_button_works_only_in_its_own_phase() -> void:
	# → は右へ動く段階だけ、↑ は奥へ動く段階だけ効く。
	assert_bool(CraneControls.held_for(P.MOVE_RIGHT, true, false)).is_true()
	assert_bool(CraneControls.held_for(P.MOVE_RIGHT, false, true)).is_false()
	assert_bool(CraneControls.held_for(P.MOVE_BACK, false, true)).is_true()
	assert_bool(CraneControls.held_for(P.MOVE_BACK, true, false)).is_false()
	assert_bool(CraneControls.held_for(P.DROP, true, true)).is_false()


func test_the_crane_keys_do_not_clash_with_walking() -> void:
	for key in [CraneControls.COIN_KEY, CraneControls.RIGHT_KEY, CraneControls.BACK_KEY]:
		assert_int(key).is_not_equal(StoreWalk.CRANE_KEY)
		assert_int(key).is_not_equal(StoreWalk.LENDER_KEY)
		assert_int(key).is_not_equal(StoreWalk.COUNTER_KEY)
		assert_int(key).is_not_equal(KEY_ESCAPE)
