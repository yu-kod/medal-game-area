extends GdUnitTestSuite

## 店の機械の前に立つ画面(貸機・働く・受付)に共通の開け閉め(#50)。


func _key(keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	event.echo = echo
	return event


func _panels() -> Array[KioskPanel]:
	var wallet := PlayerWallet.new()
	var shop: KioskPanel = auto_free(MedalShopPanel.create(wallet))
	var work: KioskPanel = auto_free(WorkPanel.create(wallet, WorkShift.new()))
	var counter: KioskPanel = auto_free(CounterPanel.create(wallet, MedalStorage.new()))
	var panels: Array[KioskPanel] = [shop, work, counter]
	for panel in panels:
		add_child(panel)
	return panels


func test_escape_closes_an_open_panel() -> void:
	var shop := _panels()[0]
	shop.open()

	shop._unhandled_input(_key(KEY_ESCAPE))

	assert_bool(shop.visible).is_false()


func test_escape_on_a_closed_panel_does_nothing() -> void:
	var shop := _panels()[0]
	var opened := [0]
	shop.opened.connect(func() -> void: opened[0] += 1)

	shop._unhandled_input(_key(KEY_ESCAPE))

	assert_bool(shop.visible).is_false()
	assert_int(opened[0]).is_equal(0)


func test_opening_one_closes_the_others() -> void:
	var panels := _panels()
	KioskPanel.make_exclusive(panels)
	panels[1].open()
	panels[2].open()

	panels[0].open()

	assert_bool(panels[0].visible).is_true()
	assert_bool(panels[1].visible).is_false()
	assert_bool(panels[2].visible).is_false()


func test_the_toggle_key_opens_through_the_same_path() -> void:
	# キーで開いても、ほかの画面は閉じる。
	var panels := _panels()
	KioskPanel.make_exclusive(panels)
	panels[1].open()

	panels[0]._unhandled_input(_key(MedalShopPanel.TOGGLE_KEY))

	assert_bool(panels[0].visible).is_true()
	assert_bool(panels[1].visible).is_false()


func test_each_panel_has_its_own_key() -> void:
	var keys := [MedalShopPanel.TOGGLE_KEY, WorkPanel.TOGGLE_KEY, CounterPanel.TOGGLE_KEY]
	for key in keys:
		assert_int(keys.count(key)).is_equal(1)
	assert_bool(KEY_ESCAPE in keys).is_false()
