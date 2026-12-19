extends GdUnitTestSuite

## 受付カウンター(#42)。預かりメダルの出し入れ。
##
## 増えるのは金額ではなく物理的なかさばり(設計書 §8)なので、ケースの数で見せる。


func _panel(wallet: PlayerWallet, storage: MedalStorage) -> CounterPanel:
	var panel: CounterPanel = auto_free(CounterPanel.create(wallet, storage))
	add_child(panel)
	return panel


func _wallet_with(medals: int) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	return wallet


func _key(keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	event.echo = echo
	return event


func test_the_deposit_button_stores_the_whole_hand() -> void:
	var wallet := _wallet_with(420)
	var storage := MedalStorage.new()
	var panel := _panel(wallet, storage)

	panel.deposit_button().pressed.emit()

	assert_int(wallet.medals()).is_equal(0)
	assert_int(storage.total()).is_equal(420)


func test_the_withdraw_button_takes_out_one_case() -> void:
	var wallet := _wallet_with(MedalStorage.CASE_CAPACITY + 30)
	var storage := MedalStorage.new()
	storage.deposit_all(wallet)
	var panel := _panel(wallet, storage)

	panel.withdraw_button().pressed.emit()

	assert_int(wallet.medals()).is_equal(MedalStorage.CASE_CAPACITY)
	assert_int(storage.total()).is_equal(30)


func test_buttons_are_disabled_when_there_is_nothing_to_move() -> void:
	var panel := _panel(_wallet_with(0), MedalStorage.new())
	assert_bool(panel.deposit_button().disabled).is_true()
	assert_bool(panel.withdraw_button().disabled).is_true()


func test_buttons_follow_the_hand_and_the_storage() -> void:
	var wallet := _wallet_with(0)
	var storage := MedalStorage.new()
	var panel := _panel(wallet, storage)

	wallet.add_medals(5)
	assert_bool(panel.deposit_button().disabled).is_false()

	panel.deposit_button().pressed.emit()
	assert_bool(panel.deposit_button().disabled).is_true()
	assert_bool(panel.withdraw_button().disabled).is_false()


func test_the_cases_are_listed_one_line_each() -> void:
	# 2 ケースと端数なら 3 行。ケース番号は 1 から。
	var count := MedalStorage.CASE_CAPACITY * 2 + 15
	var wallet := _wallet_with(count)
	var storage := MedalStorage.new()
	var panel := _panel(wallet, storage)

	storage.deposit_all(wallet)

	var lines := panel.case_lines()
	assert_int(lines.size()).is_equal(3)
	assert_str(lines[0]).contains("1")
	assert_str(lines[2]).contains("15")


func test_the_case_name_is_shown() -> void:
	var storage := MedalStorage.new()
	storage.set_case_name("ゆう")
	var panel := _panel(_wallet_with(0), storage)
	assert_str(panel.title_text()).contains("ゆう")


func test_the_panel_starts_closed_and_the_key_toggles_it() -> void:
	var panel := _panel(_wallet_with(0), MedalStorage.new())
	assert_bool(panel.visible).is_false()

	panel._unhandled_input(_key(CounterPanel.TOGGLE_KEY))
	assert_bool(panel.visible).is_true()

	panel._unhandled_input(_key(CounterPanel.TOGGLE_KEY, true, true))
	assert_bool(panel.visible).is_true()

	panel._unhandled_input(_key(CounterPanel.TOGGLE_KEY))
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
		WorkPanel.TOGGLE_KEY,
		CounterControls.DEPOSIT_KEY,
		CounterControls.WITHDRAW_KEY,
	]
	assert_bool(CounterPanel.TOGGLE_KEY in taken).is_false()


func test_the_counter_has_no_way_to_cash() -> void:
	var panel := _panel(_wallet_with(0), MedalStorage.new())
	for forbidden in ["to_cash", "cash_out", "refund", "exchange_to_cash", "sell_medals"]:
		assert_bool(panel.has_method(forbidden)).is_false()


func test_submitting_a_name_writes_it_on_the_case() -> void:
	var storage := MedalStorage.new()
	var panel := _panel(_wallet_with(0), storage)

	panel.name_field().text_submitted.emit("  ゆう  ")

	assert_str(storage.case_name).is_equal("ゆう")
	assert_str(panel.title_text()).contains("ゆう")


func test_the_name_field_is_limited_to_the_tag_length() -> void:
	var panel := _panel(_wallet_with(0), MedalStorage.new())
	assert_int(panel.name_field().max_length).is_equal(MedalStorage.NAME_MAX_LENGTH)


func test_the_name_field_starts_with_the_saved_name() -> void:
	var storage := MedalStorage.new()
	storage.set_case_name("ゆう")
	assert_str(_panel(_wallet_with(0), storage).name_field().text).is_equal("ゆう")


func test_a_prize_button_exchanges_medals_for_that_prize() -> void:
	# 景品の交換(#78)。
	var wallet := _wallet_with(PrizeShelf.CATALOG[0]["medals"])
	var shelf := PrizeShelf.new()
	var panel: CounterPanel = auto_free(CounterPanel.create(wallet, MedalStorage.new(), shelf))
	add_child(panel)
	panel.prize_buttons()[0].pressed.emit()
	assert_int(wallet.medals()).is_equal(0)
	assert_int(shelf.ids.size()).is_equal(1)


func test_prizes_out_of_reach_are_greyed_out() -> void:
	var wallet := _wallet_with(PrizeShelf.CATALOG[0]["medals"])
	var panel: CounterPanel = auto_free(
		CounterPanel.create(wallet, MedalStorage.new(), PrizeShelf.new())
	)
	add_child(panel)
	var buttons := panel.prize_buttons()
	assert_bool(buttons[0].disabled).is_false()
	assert_bool(buttons[1].disabled).is_true()
