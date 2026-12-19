extends GdUnitTestSuite

## 立ち位置で開く画面(#58)。開閉キーを切ると、キーでは開かず、Esc で閉じたことを知らせる。


func _key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event


func _shop() -> MedalShopPanel:
	var panel: MedalShopPanel = auto_free(MedalShopPanel.create(PlayerWallet.new()))
	panel.uses_toggle_key = false
	add_child(panel)
	return panel


func test_a_panel_without_its_key_ignores_the_key() -> void:
	var panel := _shop()
	panel._unhandled_input(_key(MedalShopPanel.TOGGLE_KEY))
	assert_bool(panel.visible).is_false()


func test_escape_closes_and_signals_closed() -> void:
	var panel := _shop()
	var closed := [0]
	panel.closed.connect(func() -> void: closed[0] += 1)
	panel.open()

	panel._unhandled_input(_key(KEY_ESCAPE))

	assert_bool(panel.visible).is_false()
	assert_int(closed[0]).is_equal(1)


func test_closing_a_closed_panel_stays_silent() -> void:
	var panel := _shop()
	var closed := [0]
	panel.closed.connect(func() -> void: closed[0] += 1)
	panel.close()
	assert_int(closed[0]).is_equal(0)
