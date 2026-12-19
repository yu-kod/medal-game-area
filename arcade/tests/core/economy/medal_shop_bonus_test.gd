extends GdUnitTestSuite

## 曜日限定ボーナス(設計書 §8 注意点、#44)。
##
## 預かりが潤沢だと購入画面に行かなくなる。特定の曜日だけ 1200 円の段を厚くして、
## 足を運ぶ理由を作る。プレイヤーは得したつもりで、普段より多く現金を落とす。

const BONUS := MedalShop.BONUS_WEEKDAY


func _other_day() -> int:
	return (BONUS + 1) % 7


func _medals_for(yen: int, weekday: int) -> int:
	for option in MedalShop.options_on(weekday):
		if int(option["yen"]) == yen:
			return int(option["medals"])
	return -1


func test_the_1200_step_is_thicker_on_the_bonus_day() -> void:
	assert_int(_medals_for(1200, BONUS)).is_equal(MedalShop.BONUS_MEDALS)


func test_other_days_keep_the_usual_table() -> void:
	for weekday in 7:
		if weekday == BONUS:
			continue
		assert_array(MedalShop.options_on(weekday)).is_equal(MedalShop.OPTIONS)


func test_the_bonus_touches_only_the_1200_step() -> void:
	var bonus := MedalShop.options_on(BONUS)
	for index in MedalShop.OPTIONS.size():
		if int(MedalShop.OPTIONS[index]["yen"]) == 1200:
			continue
		assert_dict(bonus[index]).is_equal(MedalShop.OPTIONS[index])


func test_the_bonus_is_really_more() -> void:
	assert_int(MedalShop.BONUS_MEDALS).is_greater(_medals_for(1200, _other_day()))


func test_the_1200_step_stays_the_sweetest_on_the_bonus_day() -> void:
	# ボーナスで歪みの向きが変わらないこと。他の段との追加分単価の関係を見る。
	var table := MedalShop.options_on(BONUS)
	var sweet := -1
	var marginal: Array[float] = []
	for index in table.size():
		var yen := float(table[index]["yen"])
		var medals := float(table[index]["medals"])
		var prev_yen := 0.0 if index == 0 else float(table[index - 1]["yen"])
		var prev_medals := 0.0 if index == 0 else float(table[index - 1]["medals"])
		marginal.append((yen - prev_yen) / (medals - prev_medals))
		if int(yen) == 1200:
			sweet = index
	for index in marginal.size():
		if index != sweet:
			assert_float(marginal[sweet]).is_less(marginal[index])


func test_buying_on_the_bonus_day_gives_the_bonus() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(1200)
	var index := MedalShop.OPTIONS.map(func(o: Dictionary) -> int: return o["yen"]).find(1200)

	assert_bool(MedalShop.purchase(wallet, index, BONUS)).is_true()

	assert_int(wallet.medals()).is_equal(MedalShop.BONUS_MEDALS)
	assert_int(wallet.cash()).is_equal(0)


func test_buying_without_a_weekday_uses_the_usual_table() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(1200)
	var index := MedalShop.OPTIONS.map(func(o: Dictionary) -> int: return o["yen"]).find(1200)

	MedalShop.purchase(wallet, index)

	assert_int(wallet.medals()).is_equal(300)


func test_weekday_of_follows_the_local_date() -> void:
	# 2026-09-17 00:00 UTC は木曜(4)。日本時間(+9h)でも木曜。
	assert_int(MedalShop.weekday_of(1789603200.0, 0)).is_equal(4)
	# UTC で木曜 00:00 の 1 秒前は水曜。+9h ずらせば木曜。
	assert_int(MedalShop.weekday_of(1789603199.0, 0)).is_equal(3)
	assert_int(MedalShop.weekday_of(1789603199.0, 9 * 3600)).is_equal(4)
