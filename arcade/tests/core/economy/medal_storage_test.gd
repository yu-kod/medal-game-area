extends GdUnitTestSuite

## 預かりメダル(設計書 §8)。
##
## セッションを跨いで残る唯一の永続資産。3 つの仕様はそれぞれ狙いが違う。
## - 失効: 貯めること自体が目的化するのを防ぐ
## - ケース上限: 増えるのを金額ではなく物理的なかさばりとして見せる
## - ケース名: 所属感
##
## どれも「現金に戻せない」(§6.1)の上に乗っているので、そこも見張る。


func _wallet_with(medals: int, cash: int = 0) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	wallet.add_cash(cash)
	return wallet


# --- 預ける・引き出す ---


func test_a_new_storage_is_empty() -> void:
	var storage := MedalStorage.new()
	assert_int(storage.total()).is_equal(0)
	assert_int(storage.case_count()).is_equal(0)


func test_depositing_moves_medals_from_the_hand() -> void:
	var wallet := _wallet_with(300)
	var storage := MedalStorage.new()

	assert_bool(storage.deposit(wallet, 120)).is_true()

	assert_int(storage.total()).is_equal(120)
	assert_int(wallet.medals()).is_equal(180)


func test_depositing_more_than_the_hand_moves_nothing() -> void:
	var wallet := _wallet_with(50)
	var storage := MedalStorage.new()

	assert_bool(storage.deposit(wallet, 51)).is_false()

	assert_int(storage.total()).is_equal(0)
	assert_int(wallet.medals()).is_equal(50)


func test_depositing_zero_or_negative_is_ignored() -> void:
	var wallet := _wallet_with(50)
	var storage := MedalStorage.new()

	assert_bool(storage.deposit(wallet, 0)).is_false()
	assert_bool(storage.deposit(wallet, -5)).is_false()

	assert_int(wallet.medals()).is_equal(50)


func test_deposit_all_empties_the_hand() -> void:
	var wallet := _wallet_with(777)
	var storage := MedalStorage.new()

	assert_int(storage.deposit_all(wallet)).is_equal(777)

	assert_int(wallet.medals()).is_equal(0)
	assert_int(storage.total()).is_equal(777)


func test_withdrawing_moves_medals_back_to_the_hand() -> void:
	var wallet := _wallet_with(100)
	var storage := MedalStorage.new()
	storage.deposit(wallet, 100)

	assert_int(storage.withdraw(wallet, 40)).is_equal(40)

	assert_int(storage.total()).is_equal(60)
	assert_int(wallet.medals()).is_equal(40)


func test_withdrawing_more_than_stored_gives_only_what_is_there() -> void:
	var wallet := _wallet_with(100)
	var storage := MedalStorage.new()
	storage.deposit(wallet, 100)

	assert_int(storage.withdraw(wallet, 500)).is_equal(100)

	assert_int(storage.total()).is_equal(0)
	assert_int(wallet.medals()).is_equal(100)


func test_withdrawing_zero_or_from_empty_moves_nothing() -> void:
	var wallet := _wallet_with(0)
	var storage := MedalStorage.new()

	assert_int(storage.withdraw(wallet, 10)).is_equal(0)
	assert_int(storage.withdraw(wallet, 0)).is_equal(0)
	assert_int(wallet.medals()).is_equal(0)


func test_stored_changed_fires_only_when_the_total_moves() -> void:
	var wallet := _wallet_with(10)
	var storage := MedalStorage.new()
	var seen: Array[int] = []
	storage.stored_changed.connect(func(total: int) -> void: seen.append(total))

	storage.deposit(wallet, 10)
	storage.deposit(wallet, 5)  # 手持ちが足りない
	storage.withdraw(wallet, 0)
	storage.withdraw(wallet, 4)

	assert_array(seen).is_equal([10, 6])


# --- ケース ---


func test_one_case_holds_exactly_its_capacity() -> void:
	# 「超えたら 2 ケース目」(設計書 §8)。ちょうどは 1 ケースに収まる。
	var storage := MedalStorage.new()
	storage.deposit(_wallet_with(MedalStorage.CASE_CAPACITY), MedalStorage.CASE_CAPACITY)
	assert_int(storage.case_count()).is_equal(1)


func test_one_over_the_capacity_needs_a_second_case() -> void:
	var count := MedalStorage.CASE_CAPACITY + 1
	var storage := MedalStorage.new()
	storage.deposit(_wallet_with(count), count)
	assert_int(storage.case_count()).is_equal(2)


func test_case_contents_fill_from_the_first_case() -> void:
	# ケース番号は 1 から順に、飛ばず重複せず並ぶ(配列の添字 + 1)。
	var count := MedalStorage.CASE_CAPACITY * 2 + 37
	var storage := MedalStorage.new()
	storage.deposit(_wallet_with(count), count)

	assert_array(storage.case_contents()).is_equal(
		[MedalStorage.CASE_CAPACITY, MedalStorage.CASE_CAPACITY, 37]
	)


func test_cases_shrink_when_medals_are_withdrawn() -> void:
	var count := MedalStorage.CASE_CAPACITY + 1
	var wallet := _wallet_with(count)
	var storage := MedalStorage.new()
	storage.deposit(wallet, count)

	storage.withdraw(wallet, 1)

	assert_int(storage.case_count()).is_equal(1)
