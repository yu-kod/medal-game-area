extends GdUnitTestSuite

## 台の 1 回あたりのレート(設計書 §12 の denomination)。
##
## XP の段が上がると、収入と同じ倍率で台のレートも上がる(§7.3)。
## 1 回の投入で stake 枚を払い、払い出し 1 枚ごとに stake 枚を受け取る。
## 盤面の形状は変わらないので、還元率(払い出し / 投入)も変わらない。
## 変わるのは数字の大きさと、溶ける速さだけ。


func _wallet_with(medals: int) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	return wallet


func test_a_new_stake_is_one() -> void:
	assert_int(MachineStake.new().value).is_equal(1)


func test_charging_takes_the_stake() -> void:
	var stake := MachineStake.new()
	stake.value = 3
	var wallet := _wallet_with(10)

	assert_bool(stake.charge(wallet)).is_true()

	assert_int(wallet.medals()).is_equal(7)


func test_charging_is_all_or_nothing() -> void:
	# 手持ちが 1 回ぶんに満たなければ、1 枚も取らずに断る。
	var stake := MachineStake.new()
	stake.value = 3
	var wallet := _wallet_with(2)

	assert_bool(stake.charge(wallet)).is_false()

	assert_int(wallet.medals()).is_equal(2)


func test_crediting_pays_the_stake_per_medal() -> void:
	var stake := MachineStake.new()
	stake.value = 4
	var wallet := _wallet_with(0)

	stake.credit(wallet, 3)

	assert_int(wallet.medals()).is_equal(12)


func test_charge_then_refund_leaves_the_hand_unchanged() -> void:
	# 投入できなかったときに返す経路。取ったぶんと同じだけ返す。
	var stake := MachineStake.new()
	stake.value = 5
	var wallet := _wallet_with(20)

	stake.charge(wallet)
	stake.credit(wallet, 1)

	assert_int(wallet.medals()).is_equal(20)


func test_the_stake_never_drops_below_one() -> void:
	var stake := MachineStake.new()
	stake.value = 0
	assert_int(stake.value).is_equal(1)
