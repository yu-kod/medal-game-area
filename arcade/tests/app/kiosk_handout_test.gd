extends GdUnitTestSuite

## 貸機・受付でメダルが動いたときの合図(#52)。音はこの合図で鳴らす。


func _wallet(medals: int, cash: int) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	wallet.add_cash(cash)
	return wallet


func _record(panel: KioskPanel) -> Array[int]:
	var seen: Array[int] = []
	panel.medals_moved.connect(func(count: int) -> void: seen.append(count))
	return seen


func test_a_purchase_signals_the_medals_handed_out() -> void:
	var panel: MedalShopPanel = auto_free(MedalShopPanel.create(_wallet(0, 500)))
	add_child(panel)
	var seen := _record(panel)

	panel.option_buttons()[1].pressed.emit()  # 500円 90枚

	assert_array(seen).is_equal([90])


func test_a_failed_purchase_stays_silent() -> void:
	var panel: MedalShopPanel = auto_free(MedalShopPanel.create(_wallet(0, 0)))
	add_child(panel)
	var seen := _record(panel)

	panel.option_buttons()[0].pressed.emit()

	assert_array(seen).is_empty()


func test_deposit_and_withdraw_signal_the_medals_moved() -> void:
	var wallet := _wallet(MedalStorage.CASE_CAPACITY + 40, 0)
	var panel: CounterPanel = auto_free(CounterPanel.create(wallet, MedalStorage.new()))
	add_child(panel)
	var seen := _record(panel)

	panel.deposit_button().pressed.emit()
	panel.withdraw_button().pressed.emit()

	assert_array(seen).is_equal([MedalStorage.CASE_CAPACITY + 40, MedalStorage.CASE_CAPACITY])


func test_the_sound_follows_the_count() -> void:
	var audio: KioskAudio = auto_free(KioskAudio.new())
	add_child(audio)
	var played: Array[String] = []
	audio.sound_requested.connect(func(path: String) -> void: played.append(path))

	audio.play_medals(300)

	assert_int(played.size()).is_equal(1)
	assert_str(played[0]).contains("/many/")


func test_nothing_moved_plays_nothing() -> void:
	var audio: KioskAudio = auto_free(KioskAudio.new())
	add_child(audio)
	var played: Array[String] = []
	audio.sound_requested.connect(func(path: String) -> void: played.append(path))

	audio.play_medals(0)

	assert_array(played).is_empty()
