extends GdUnitTestSuite

## 働く画面(#5)。
##
## 作業そのものは WorkShift が持つ。ここで見るのは、ボタンが WorkShift に正しく繋がり、
## 上限に達したら押せなくなること。**楽しくしてはいけない**(設計書 §6.3)ので、
## 演出や連打の手応えは作らない。

var _now := 1789603200.0


func _panel(wallet: PlayerWallet, shift: WorkShift) -> WorkPanel:
	var panel: WorkPanel = auto_free(WorkPanel.create(wallet, shift))
	panel.clock = func() -> float: return _now
	panel.steady_clock = func() -> float: return _now
	add_child(panel)
	return panel


func _key(keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	event.echo = echo
	return event


func test_pressing_the_task_button_earns_one_task() -> void:
	var wallet := PlayerWallet.new()
	var panel := _panel(wallet, WorkShift.new())

	panel.task_button().pressed.emit()

	assert_int(wallet.cash()).is_equal(WorkShift.YEN_PER_TASK)


func test_pressing_again_too_soon_earns_nothing() -> void:
	# 連打で時給を上げられない。稼ぎは費やした時間で決まる(§6.4)。
	var wallet := PlayerWallet.new()
	var panel := _panel(wallet, WorkShift.new())

	panel.task_button().pressed.emit()
	panel.task_button().pressed.emit()

	assert_int(wallet.cash()).is_equal(WorkShift.YEN_PER_TASK)


func test_the_button_is_disabled_once_the_shift_is_over() -> void:
	var shift := WorkShift.new()
	shift.work_day = WorkShift.day_of(_now, WorkControls.local_utc_offset_sec())
	shift.remaining = WorkShift.YEN_PER_TASK
	var wallet := PlayerWallet.new()
	var panel := _panel(wallet, shift)
	assert_bool(panel.task_button().disabled).is_false()

	panel.task_button().pressed.emit()

	assert_bool(panel.task_button().disabled).is_true()


func test_the_status_shows_what_is_left_today() -> void:
	var panel := _panel(PlayerWallet.new(), WorkShift.new())
	panel.refresh()
	assert_str(panel.status_text()).contains("%d円" % WorkShift.DAILY_CAP_YEN)


func test_the_panel_starts_closed_and_the_key_toggles_it() -> void:
	var panel := _panel(PlayerWallet.new(), WorkShift.new())
	assert_bool(panel.visible).is_false()

	panel._unhandled_input(_key(WorkPanel.TOGGLE_KEY))
	assert_bool(panel.visible).is_true()

	panel._unhandled_input(_key(WorkPanel.TOGGLE_KEY, true, true))
	assert_bool(panel.visible).is_true()

	panel._unhandled_input(_key(WorkPanel.TOGGLE_KEY))
	assert_bool(panel.visible).is_false()


func test_the_toggle_key_does_not_collide_with_other_keys() -> void:
	var taken := [
		KEY_A,
		KEY_D,
		KEY_LEFT,
		KEY_RIGHT,
		KEY_SPACE,
		WorkControls.WORK_KEY,
		MedalShopPanel.TOGGLE_KEY,
	]
	assert_bool(WorkPanel.TOGGLE_KEY in taken).is_false()
