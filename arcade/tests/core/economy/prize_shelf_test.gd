extends GdUnitTestSuite

## 景品の交換(#78)。受付でメダルと景品を換える。景品は飾るだけ(設計書 9 章)。


func _wallet_with(medals: int) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	return wallet


func _price(index: int) -> int:
	return PrizeShelf.CATALOG[index]["medals"]


func test_exchanging_takes_the_medals_and_keeps_the_prize() -> void:
	var wallet := _wallet_with(_price(0) + 7)
	var shelf := PrizeShelf.new()
	assert_bool(shelf.exchange(wallet, 0)).is_true()
	assert_int(wallet.medals()).is_equal(7)
	assert_array(shelf.ids).is_equal([PrizeShelf.CATALOG[0]["id"]])


func test_not_enough_medals_moves_nothing() -> void:
	var wallet := _wallet_with(_price(0) - 1)
	var shelf := PrizeShelf.new()
	assert_bool(shelf.exchange(wallet, 0)).is_false()
	assert_int(wallet.medals()).is_equal(_price(0) - 1)
	assert_array(shelf.ids).is_empty()


func test_cash_does_not_buy_prizes() -> void:
	# メダルのゲームコーナーの景品。現金では換えない。
	var wallet := PlayerWallet.new()
	wallet.add_cash(1_000_000)
	assert_bool(PrizeShelf.new().exchange(wallet, 0)).is_false()
	assert_int(wallet.cash()).is_equal(1_000_000)


func test_an_unknown_index_moves_nothing() -> void:
	var wallet := _wallet_with(1_000_000)
	var shelf := PrizeShelf.new()
	assert_bool(shelf.exchange(wallet, -1)).is_false()
	assert_bool(shelf.exchange(wallet, PrizeShelf.CATALOG.size())).is_false()
	assert_int(wallet.medals()).is_equal(1_000_000)


func test_the_same_prize_can_be_taken_twice() -> void:
	var wallet := _wallet_with(_price(0) * 2)
	var shelf := PrizeShelf.new()
	shelf.exchange(wallet, 0)
	shelf.exchange(wallet, 0)
	assert_int(shelf.count_of(PrizeShelf.CATALOG[0]["id"])).is_equal(2)


func test_exchanging_tells_the_shelf_changed() -> void:
	var shelf := PrizeShelf.new()
	var changes: Array[int] = []
	shelf.changed.connect(func() -> void: changes.append(1))
	shelf.exchange(_wallet_with(_price(0)), 0)
	shelf.exchange(_wallet_with(0), 0)
	assert_int(changes.size()).is_equal(1)


func test_the_catalog_gets_dearer_down_the_list() -> void:
	# 上から安い順。小さいものから順に手が届く。
	for index in PrizeShelf.CATALOG.size() - 1:
		assert_int(_price(index)).is_less(_price(index + 1))


func test_the_shelf_survives_a_save() -> void:
	var shelf := PrizeShelf.new()
	shelf.exchange(_wallet_with(_price(1)), 1)
	var state := PlayerState.new()
	shelf.write_to(state)
	var restored := PrizeShelf.from_state(PlayerState.from_dict(state.to_dict()))
	assert_array(restored.ids).is_equal(shelf.ids)


func test_prizes_no_longer_in_the_catalog_are_kept() -> void:
	# 品揃えが変わっても、取った景品は手元に残る。
	var state := PlayerState.new()
	state.prizes.append("retired_prize")
	assert_array(PrizeShelf.from_state(state).ids).is_equal(["retired_prize"])
