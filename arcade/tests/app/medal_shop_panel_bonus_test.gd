extends GdUnitTestSuite

## 貸機の画面の曜日限定ボーナス(#44)。
##
## 実機の貼り紙程度の告知だけ出す。単価や「何枚お得」は出さない。

## 2026-09-16(水)12:00 UTC。日本時間でも水曜。
const WEDNESDAY_NOON := 1789560000.0
const THURSDAY_NOON := WEDNESDAY_NOON + 86400.0


func _panel(wallet: PlayerWallet, now: float) -> MedalShopPanel:
	var panel: MedalShopPanel = auto_free(MedalShopPanel.create(wallet))
	panel.clock = func() -> float: return now
	panel.refresh()
	add_child(panel)
	return panel


func _index_of_1200() -> int:
	return MedalShop.OPTIONS.map(func(o: Dictionary) -> int: return o["yen"]).find(1200)


func test_the_bonus_day_shows_the_thicker_step() -> void:
	assert_int(MedalShop.weekday_of(WEDNESDAY_NOON, WorkControls.local_utc_offset_sec())).is_equal(
		MedalShop.BONUS_WEEKDAY
	)
	var panel := _panel(PlayerWallet.new(), WEDNESDAY_NOON)
	assert_str(panel.option_buttons()[_index_of_1200()].text).is_equal(
		"1200円  %d枚" % MedalShop.BONUS_MEDALS
	)


func test_the_bonus_day_buys_the_thicker_step() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(1200)
	var panel := _panel(wallet, WEDNESDAY_NOON)

	panel.option_buttons()[_index_of_1200()].pressed.emit()

	assert_int(wallet.medals()).is_equal(MedalShop.BONUS_MEDALS)


func test_other_days_show_the_usual_step() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(1200)
	var panel := _panel(wallet, THURSDAY_NOON)

	assert_str(panel.option_buttons()[_index_of_1200()].text).is_equal("1200円  300枚")
	panel.option_buttons()[_index_of_1200()].pressed.emit()
	assert_int(wallet.medals()).is_equal(300)


func test_the_sign_is_up_only_on_the_bonus_day() -> void:
	assert_bool(_panel(PlayerWallet.new(), WEDNESDAY_NOON).sign_visible()).is_true()
	assert_bool(_panel(PlayerWallet.new(), THURSDAY_NOON).sign_visible()).is_false()
