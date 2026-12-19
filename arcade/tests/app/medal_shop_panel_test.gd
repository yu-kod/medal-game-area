extends GdUnitTestSuite

## メダル貸機の画面(#4)。
##
## 段の数値は MedalShop.OPTIONS から読む。画面に出すのは**金額と枚数だけ**で、
## 単価も追加分単価も出さない(設計書 §6.2)。プレイヤーが自分で割り算に気づくのが正しい。


func _panel(wallet: PlayerWallet) -> MedalShopPanel:
	var panel: MedalShopPanel = auto_free(MedalShopPanel.create(wallet))
	add_child(panel)
	return panel


func _key(keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	event.echo = echo
	return event


func test_there_is_one_button_per_option() -> void:
	var panel := _panel(PlayerWallet.new())
	assert_int(panel.option_buttons().size()).is_equal(MedalShop.OPTIONS.size())


func test_buttons_show_only_the_amount_and_the_medals() -> void:
	var panel := _panel(PlayerWallet.new())
	var buttons := panel.option_buttons()
	for index in buttons.size():
		var option: Dictionary = MedalShop.OPTIONS[index]
		(
			assert_str(buttons[index].text)
			. override_failure_message("%d 段目に金額と枚数以外が出ている: %s" % [index, buttons[index].text])
			. is_equal("%d円  %d枚" % [option["yen"], option["medals"]])
		)


func test_options_the_player_cannot_afford_are_disabled() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(1000)
	var panel := _panel(wallet)

	var buttons := panel.option_buttons()
	for index in buttons.size():
		var affordable := int(MedalShop.OPTIONS[index]["yen"]) <= 1000
		assert_bool(buttons[index].disabled).is_equal(not affordable)


func test_buttons_follow_the_cash() -> void:
	# 働いて現金が増えたら、開いたままでも買える段が増える。
	var wallet := PlayerWallet.new()
	var panel := _panel(wallet)
	assert_bool(panel.option_buttons()[0].disabled).is_true()

	wallet.add_cash(100)

	assert_bool(panel.option_buttons()[0].disabled).is_false()


func test_pressing_a_button_buys_that_option() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(1500)
	var panel := _panel(wallet)

	panel.option_buttons()[3].pressed.emit()

	assert_int(wallet.cash()).is_equal(300)
	assert_int(wallet.medals()).is_equal(300)


func test_the_panel_starts_closed_and_the_key_toggles_it() -> void:
	var panel := _panel(PlayerWallet.new())
	assert_bool(panel.visible).is_false()

	panel._unhandled_input(_key(MedalShopPanel.TOGGLE_KEY))
	assert_bool(panel.visible).is_true()

	panel._unhandled_input(_key(MedalShopPanel.TOGGLE_KEY, true, true))
	assert_bool(panel.visible).is_true()

	panel._unhandled_input(_key(MedalShopPanel.TOGGLE_KEY))
	assert_bool(panel.visible).is_false()


func test_the_toggle_key_does_not_collide_with_other_keys() -> void:
	var taken := [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_SPACE, WorkControls.WORK_KEY]
	assert_bool(MedalShopPanel.TOGGLE_KEY in taken).is_false()
