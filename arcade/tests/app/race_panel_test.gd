extends GdUnitTestSuite

## メダル競馬の画面(#88)。賭ける・走らせる・ゴールしてから払い戻す。


func _wallet_with(medals: int) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	return wallet


func _panel(wallet: PlayerWallet) -> RacePanel:
	var panel: RacePanel = auto_free(RacePanel.create(wallet, HorseRace.new(7)))
	add_child(panel)
	return panel


func test_a_horse_button_bets_one_step_on_that_horse() -> void:
	var wallet := _wallet_with(30)
	var panel := _panel(wallet)

	panel.bet_buttons()[3].pressed.emit()

	assert_int(wallet.medals()).is_equal(30 - RacePanel.BET_STEP)
	assert_int(panel.race.bets[3]).is_equal(RacePanel.BET_STEP)


func test_horse_buttons_are_disabled_when_the_hand_is_short() -> void:
	var panel := _panel(_wallet_with(RacePanel.BET_STEP - 1))
	for button in panel.bet_buttons():
		assert_bool(button.disabled).is_true()


func test_the_start_button_waits_for_a_bet() -> void:
	var wallet := _wallet_with(30)
	var panel := _panel(wallet)
	assert_bool(panel.start_button().disabled).is_true()

	panel.bet_buttons()[0].pressed.emit()

	assert_bool(panel.start_button().disabled).is_false()


func test_the_payout_arrives_only_at_the_finish() -> void:
	var wallet := _wallet_with(RacePanel.BET_STEP * HorseRace.HORSES)
	var panel := _panel(wallet)
	for button in panel.bet_buttons():
		button.pressed.emit()

	panel.start_button().pressed.emit()
	assert_int(wallet.medals()).is_equal(0)
	assert_bool(panel.running()).is_true()
	for button in panel.bet_buttons():
		assert_bool(button.disabled).is_true()

	panel.finish()

	assert_bool(panel.running()).is_false()
	assert_int(wallet.medals()).is_greater(0)
	assert_str(panel.result_text()).contains("%d番" % (panel.last_winner + 1))


func test_after_the_finish_the_next_race_takes_bets() -> void:
	var wallet := _wallet_with(100)
	var panel := _panel(wallet)
	panel.bet_buttons()[0].pressed.emit()
	panel.start_button().pressed.emit()
	panel.finish()

	assert_bool(panel.race.open).is_true()
	assert_int(panel.race.bets[0]).is_equal(0)
	assert_bool(panel.bet_buttons()[0].disabled).is_false()


func test_closing_mid_race_still_pays_out() -> void:
	# 走っている途中で Esc で離れても、賭けたメダルが消えない。
	var wallet := _wallet_with(RacePanel.BET_STEP * HorseRace.HORSES)
	var panel := _panel(wallet)
	panel.open()
	for button in panel.bet_buttons():
		button.pressed.emit()
	panel.start_button().pressed.emit()

	panel.close()

	assert_bool(panel.running()).is_false()
	assert_int(wallet.medals()).is_greater(0)
