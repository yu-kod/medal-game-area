extends GdUnitTestSuite

## 席の内部の機械のつながり。投入 → ホッパー → 盤面 → 回収タンク → ホッパー。

const STEP := 1.0 / 180.0


## 暖機を飛ばして遊べる状態にした席。盤面は空。
func _station(medals := 100) -> PusherStation:
	var station: PusherStation = auto_free(PusherStation.new())
	station.wallet = PlayerWallet.new()
	station.wallet.add_medals(medals)
	add_child(station)
	station._finish_warmup()
	for feeder: MedalHopper in station.feeders.values():
		feeder.jam_one_in = 0
	return station


func _run(station: PusherStation, sec: float) -> void:
	for i in roundi(sec / STEP):
		station._physics_process(STEP)
		station.hopper._physics_process(STEP)


func _medals_in_machine(station: PusherStation) -> int:
	return station.pool.active_count() + station.lift.total()


func test_an_inserted_medal_reaches_the_field_after_the_hopper_spins_up() -> void:
	var station := _station()
	assert_bool(station.insert_medal(-1.0)).is_true()
	assert_int(station.wallet.medals()).is_equal(99)
	assert_int(station.active_count()).is_equal(0)
	_run(station, 0.5)
	assert_int(station.active_count()).is_equal(1)


func test_each_slot_has_its_own_hopper() -> void:
	var station := _station()
	station.insert_medal(-1.0)
	assert_int(station.feeders[EntryRails.LEFT].pending()).is_equal(1)
	assert_int(station.feeders[EntryRails.RIGHT].pending()).is_equal(0)


func test_medals_are_never_made_or_lost_inside_the_machine() -> void:
	var station := _station()
	for i in 5:
		station.insert_medal(-1.0)
		station.insert_medal(1.0)
	station.hopper.enqueue(200)
	var fallen := 0
	for second in 30:
		_run(station, 1.0)
		for medal: Medal in station.pool.active_medals().slice(0, 4):
			station._on_medal_sunk(medal, PusherStation.SINK_SIDE)
			fallen += 1
		_run(station, STEP)
		(
			assert_int(_medals_in_machine(station))
			. override_failure_message("%d 秒目で総数が変わった" % second)
			. is_equal(PusherSpec.POOL_SIZE)
		)
	assert_int(fallen).is_greater(0)


func test_a_slot_locks_out_without_taking_the_medal() -> void:
	var station := _station()
	for i in MechanismSpec.LOCKOUT_PENDING:
		assert_bool(station.insert_medal(1.0)).is_true()
	var before := station.wallet.medals()
	assert_bool(station.insert_medal(1.0)).is_false()
	assert_int(station.wallet.medals()).is_equal(before)
	# 反対側の口は別のホッパーなので使える。
	assert_bool(station.insert_medal(-1.0)).is_true()


func test_a_faulty_hopper_closes_its_slot_and_calls_staff() -> void:
	var station := _station()
	var feeder: MedalHopper = station.feeders[EntryRails.LEFT]
	feeder.jam_one_in = 1
	feeder.jam_clear_chance = 0.0
	station.insert_medal(-1.0)
	assert_bool(station.needs_staff()).is_false()
	_run(station, 5.0)
	assert_bool(station.needs_staff()).is_true()
	assert_bool(station.insert_medal(-1.0)).is_false()

	feeder.jam_one_in = 0
	_run(station, MechanismSpec.STAFF_SEC)
	assert_bool(station.needs_staff()).is_false()
	assert_int(station.active_count()).is_equal(1)


func test_the_slots_stay_shut_until_the_field_is_ready() -> void:
	var station: PusherStation = auto_free(PusherStation.new())
	station.wallet = PlayerWallet.new()
	station.wallet.add_medals(5)
	add_child(station)
	assert_bool(station.insert_medal()).is_false()
	assert_int(station.wallet.medals()).is_equal(5)


func test_the_jackpot_fits_in_the_machine() -> void:
	# いちばん大きい当たりが、敷いた盤面の残りで払いきれること。
	var biggest := 0
	for entry in Roulette.TABLE:
		biggest = maxi(biggest, entry["reward"])
	var inside := PusherSpec.POOL_SIZE - PusherStation.SEED_COUNT
	assert_int(inside - MechanismSpec.FEED_CAPACITY * 2).is_greater(biggest)
