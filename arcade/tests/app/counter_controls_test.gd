extends GdUnitTestSuite

## 検証用の「預ける・引き出す」キー。
##
## 本番の受付カウンターができるまで、預かりの出し入れを手で確かめるためのもの。


func _key(keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	event.echo = echo
	return event


func _controls(wallet: PlayerWallet, storage: MedalStorage) -> CounterControls:
	var controls: CounterControls = auto_free(CounterControls.create(wallet, storage))
	add_child(controls)
	return controls


func test_the_deposit_key_stores_the_whole_hand() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_medals(321)
	var storage := MedalStorage.new()
	var controls := _controls(wallet, storage)

	controls._unhandled_input(_key(CounterControls.DEPOSIT_KEY))

	assert_int(wallet.medals()).is_equal(0)
	assert_int(storage.total()).is_equal(321)


func test_the_withdraw_key_takes_out_one_case() -> void:
	# 実機でもケース単位で受け取る。1 枚ずつ引き出す操作は無い。
	var wallet := PlayerWallet.new()
	wallet.add_medals(MedalStorage.CASE_CAPACITY + 50)
	var storage := MedalStorage.new()
	storage.deposit_all(wallet)
	var controls := _controls(wallet, storage)

	controls._unhandled_input(_key(CounterControls.WITHDRAW_KEY))

	assert_int(wallet.medals()).is_equal(MedalStorage.CASE_CAPACITY)
	assert_int(storage.total()).is_equal(50)


func test_key_repeat_and_release_are_ignored() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_medals(10)
	var storage := MedalStorage.new()
	var controls := _controls(wallet, storage)

	controls._unhandled_input(_key(CounterControls.DEPOSIT_KEY, true, true))
	controls._unhandled_input(_key(CounterControls.DEPOSIT_KEY, false))

	assert_int(wallet.medals()).is_equal(10)


func test_the_keys_do_not_collide_with_the_machine_or_work_keys() -> void:
	# A / D / ← / → / Space は台への投入、W は働く。押し間違いで預けてしまわないように。
	var taken := [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_SPACE, WorkControls.WORK_KEY]
	for key in [CounterControls.DEPOSIT_KEY, CounterControls.WITHDRAW_KEY]:
		(
			assert_bool(key in taken)
			. override_failure_message("%s は他の操作と同じキー" % OS.get_keycode_string(key))
			. is_false()
		)
