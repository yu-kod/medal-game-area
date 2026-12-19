extends GdUnitTestSuite

## 預かりメダルの失効・ケースの名前・保存(設計書 §8)。
##
## 失効は「貯めること自体が目的化するのを防ぐ」ためのもの。
## 失効したメダルが現金に化けないことも合わせて見張る(§6.1)。


func _wallet_with(medals: int, cash: int = 0) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	wallet.add_cash(cash)
	return wallet


# --- 失効 ---


func test_nothing_expires_within_the_period() -> void:
	var storage := MedalStorage.new()
	storage.deposit(_wallet_with(500), 500)

	assert_int(storage.expire_if_due(MedalStorage.EXPIRY_DAYS - 1)).is_equal(0)

	assert_int(storage.total()).is_equal(500)


func test_the_last_day_of_the_period_still_keeps_the_medals() -> void:
	# 境界: ちょうど期限の日はまだ有効。翌日から失効する。
	var storage := MedalStorage.new()
	storage.deposit(_wallet_with(500), 500)

	assert_int(storage.expire_if_due(MedalStorage.EXPIRY_DAYS)).is_equal(0)

	assert_int(storage.total()).is_equal(500)


func test_everything_expires_after_the_period() -> void:
	var storage := MedalStorage.new()
	storage.deposit(_wallet_with(500), 500)

	assert_int(storage.expire_if_due(MedalStorage.EXPIRY_DAYS + 1)).is_equal(500)

	assert_int(storage.total()).is_equal(0)
	assert_int(storage.case_count()).is_equal(0)


func test_expiry_never_turns_medals_into_cash() -> void:
	# 失効したメダルはどこにも行かない。現金に換算して返す経路を作らない(§6.1)。
	var wallet := _wallet_with(500, 0)
	var storage := MedalStorage.new()
	storage.deposit(wallet, 500)

	storage.expire_if_due(MedalStorage.EXPIRY_DAYS + 1)

	assert_int(wallet.cash()).is_equal(0)
	assert_int(wallet.medals()).is_equal(0)


func test_the_period_is_within_the_design_range() -> void:
	# 設計書 §8: 最終来店から半年〜1年で失効。
	assert_int(MedalStorage.EXPIRY_DAYS).is_between(180, 365)


func test_storage_has_no_way_to_cash() -> void:
	var storage := MedalStorage.new()
	for forbidden in ["to_cash", "cash_out", "refund", "exchange_to_cash", "sell_medals"]:
		(
			assert_bool(storage.has_method(forbidden))
			. override_failure_message("逆両替にあたる %s() が生えている。設計書 6.1 で禁止されている" % forbidden)
			. is_false()
		)


# --- ケースの名前 ---


func test_the_case_name_is_trimmed() -> void:
	var storage := MedalStorage.new()
	storage.set_case_name("  ゆう  ")
	assert_str(storage.case_name).is_equal("ゆう")


func test_a_long_case_name_is_cut_to_the_label() -> void:
	# 札に書ける長さで切る。
	var storage := MedalStorage.new()
	storage.set_case_name("あ".repeat(MedalStorage.NAME_MAX_LENGTH + 5))
	assert_int(storage.case_name.length()).is_equal(MedalStorage.NAME_MAX_LENGTH)


# --- 保存 ---


func test_storage_survives_a_round_trip_through_the_state() -> void:
	var storage := MedalStorage.new()
	storage.deposit(_wallet_with(1234), 1234)
	storage.set_case_name("ゆう")
	var state := PlayerState.new()

	storage.write_to(state)
	var restored := MedalStorage.from_state(PlayerState.from_dict(state.to_dict()))

	assert_int(restored.total()).is_equal(1234)
	assert_str(restored.case_name).is_equal("ゆう")


func test_renaming_signals_only_a_real_change() -> void:
	# 保存の合図。同じ名前(空白の違いだけを含む)では出さない。
	var storage := MedalStorage.new()
	var seen: Array[String] = []
	storage.case_name_changed.connect(func(name: String) -> void: seen.append(name))

	storage.set_case_name("ゆう")
	storage.set_case_name(" ゆう ")
	storage.set_case_name("ゆう2")

	assert_array(seen).is_equal(["ゆう", "ゆう2"])
