extends GdUnitTestSuite

## メダル競馬の 1 レース(#84)。単勝だけ。


func _wallet_with(medals: int) -> PlayerWallet:
	var wallet := PlayerWallet.new()
	wallet.add_medals(medals)
	return wallet


func _race(seed_value := 1) -> HorseRace:
	var race := HorseRace.new(seed_value)
	race.new_race()
	return race


func test_a_weaker_horse_pays_more() -> void:
	var race := _race()
	for a in HorseRace.HORSES:
		for b in HorseRace.HORSES:
			if race.strengths[a] < race.strengths[b]:
				assert_float(race.odds[a]).is_greater_equal(race.odds[b])


func test_odds_never_drop_below_the_floor() -> void:
	for seed_value in 50:
		for value in _race(seed_value).odds:
			assert_float(value).is_greater_equal(HorseRace.MIN_ODDS)


func test_a_bet_takes_medals_from_the_hand() -> void:
	var wallet := _wallet_with(30)
	var race := _race()
	assert_bool(race.bet(wallet, 2, 10)).is_true()
	assert_int(wallet.medals()).is_equal(20)
	assert_int(race.bets[2]).is_equal(10)


func test_not_enough_medals_places_no_bet() -> void:
	var wallet := _wallet_with(5)
	var race := _race()
	assert_bool(race.bet(wallet, 2, 10)).is_false()
	assert_int(wallet.medals()).is_equal(5)
	assert_int(race.bets[2]).is_equal(0)


func test_cash_cannot_be_bet() -> void:
	var wallet := PlayerWallet.new()
	wallet.add_cash(10_000)
	assert_bool(_race().bet(wallet, 0, 1)).is_false()
	assert_int(wallet.cash()).is_equal(10_000)


func test_bad_bets_are_refused() -> void:
	var wallet := _wallet_with(100)
	var race := _race()
	assert_bool(race.bet(wallet, -1, 1)).is_false()
	assert_bool(race.bet(wallet, HorseRace.HORSES, 1)).is_false()
	assert_bool(race.bet(wallet, 0, 0)).is_false()
	assert_int(wallet.medals()).is_equal(100)


func test_the_winner_pays_bet_times_odds() -> void:
	var wallet := _wallet_with(HorseRace.HORSES * 10)
	var race := _race(7)
	for horse in HorseRace.HORSES:
		race.bet(wallet, horse, 10)
	var winner := race.run(wallet)
	assert_int(wallet.medals()).is_equal(int(floor(10 * race.odds[winner])))


func test_no_more_bets_once_the_race_is_run() -> void:
	var wallet := _wallet_with(100)
	var race := _race()
	race.run(wallet)
	assert_bool(race.bet(wallet, 0, 1)).is_false()
	assert_int(wallet.medals()).is_equal(100)


func test_the_same_seed_runs_the_same_races() -> void:
	var a := HorseRace.new(42)
	var b := HorseRace.new(42)
	for i in 20:
		a.new_race()
		b.new_race()
		assert_array(a.odds).is_equal(b.odds)
		assert_int(a.run(PlayerWallet.new())).is_equal(b.run(PlayerWallet.new()))


func test_in_the_long_run_the_house_keeps_its_cut() -> void:
	# 毎レース 1 番人気以外も含めて同じ枚数を全頭に賭け続けたときの戻り。
	var race := HorseRace.new(2026)
	var wallet := _wallet_with(0)
	var spent := 0
	for i in 4000:
		race.new_race()
		var horse := i % HorseRace.HORSES
		wallet.add_medals(10)
		race.bet(wallet, horse, 10)
		spent += 10
		race.run(wallet)
	var rate := float(wallet.medals()) / spent
	assert_float(rate).is_between(HorseRace.RETURN_RATE - 0.08, HorseRace.RETURN_RATE + 0.03)


# --- 決めるのと払うのを分ける(#88)。画面はゴールしてから払い戻す ---


func test_deciding_closes_bets_without_paying() -> void:
	var wallet := _wallet_with(60)
	var race := _race()
	for horse in HorseRace.HORSES:
		race.bet(wallet, horse, 10)

	var winner := race.decide()

	assert_int(winner).is_between(0, HorseRace.HORSES - 1)
	assert_bool(race.open).is_false()
	assert_int(wallet.medals()).is_equal(0)


func test_settling_pays_the_decided_winner_once() -> void:
	var wallet := _wallet_with(60)
	var race := _race()
	for horse in HorseRace.HORSES:
		race.bet(wallet, horse, 10)
	var winner := race.decide()
	var expected := int(floor(10 * race.odds[winner]))

	assert_int(race.settle(wallet)).is_equal(expected)
	assert_int(race.settle(wallet)).is_equal(0)
	assert_int(wallet.medals()).is_equal(expected)
