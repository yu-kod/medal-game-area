extends GdUnitTestSuite

## XP と段(設計書 §7)。
##
## 守っていること:
## - 連続的に伸ばさない。段(閾値解放型)で持つ(§7.2)
## - 収入と消費を**同じ倍率で**上げる。片方だけ上がる段を作らない(§7.3)
## - 段は下がらない


func _threshold(tier: int) -> int:
	return int(Experience.TIERS[tier]["xp"])


# --- 段の上がり方 ---


func test_a_fresh_player_is_on_the_first_tier() -> void:
	var experience := Experience.new()
	assert_int(experience.xp).is_equal(0)
	assert_int(experience.tier()).is_equal(0)


func test_one_short_of_the_threshold_stays_on_the_tier() -> void:
	var experience := Experience.new()
	experience.gain(_threshold(1) - 1)
	assert_int(experience.tier()).is_equal(0)


func test_reaching_the_threshold_exactly_climbs_a_tier() -> void:
	var experience := Experience.new()
	experience.gain(_threshold(1))
	assert_int(experience.tier()).is_equal(1)


func test_a_big_gain_can_climb_several_tiers_at_once() -> void:
	var experience := Experience.new()
	experience.gain(_threshold(3))
	assert_int(experience.tier()).is_equal(3)


func test_gains_past_the_last_tier_stay_on_the_last_tier() -> void:
	var experience := Experience.new()
	experience.gain(_threshold(Experience.TIERS.size() - 1) * 100)
	assert_int(experience.tier()).is_equal(Experience.TIERS.size() - 1)


func test_zero_or_negative_gains_are_ignored() -> void:
	# XP は減らない。段も下がらない。
	var experience := Experience.new()
	experience.gain(_threshold(1))
	experience.gain(0)
	experience.gain(-_threshold(1))
	assert_int(experience.xp).is_equal(_threshold(1))
	assert_int(experience.tier()).is_equal(1)


func test_tier_changed_fires_only_when_the_tier_moves() -> void:
	var experience := Experience.new()
	var seen: Array[int] = []
	experience.tier_changed.connect(func(tier: int) -> void: seen.append(tier))

	experience.gain(_threshold(1) - 1)
	experience.gain(1)
	experience.gain(1)

	assert_array(seen).is_equal([1])


# --- 効率は離散的 ---


func test_the_multiplier_is_flat_within_a_tier() -> void:
	# 段の中で効率が少しずつ伸びると「上手くなった」瞬間が消える(§7.2)。
	var low := Experience.new()
	low.gain(_threshold(1))
	var high := Experience.new()
	high.gain(_threshold(2) - 1)
	assert_int(high.income_multiplier()).is_equal(low.income_multiplier())
	assert_int(high.stake_multiplier()).is_equal(low.stake_multiplier())


func test_climbing_raises_income_and_stake_together() -> void:
	var experience := Experience.new()
	var income := experience.income_multiplier()
	var stake := experience.stake_multiplier()

	experience.gain(_threshold(1))

	assert_int(experience.income_multiplier()).is_greater(income)
	assert_int(experience.stake_multiplier()).is_greater(stake)


# --- 表の健全性 ---


func test_the_first_tier_starts_at_zero() -> void:
	assert_int(_threshold(0)).is_equal(0)
	assert_int(int(Experience.TIERS[0]["income"])).is_equal(1)


func test_thresholds_and_multipliers_strictly_ascend() -> void:
	for tier in range(1, Experience.TIERS.size()):
		var previous: Dictionary = Experience.TIERS[tier - 1]
		var current: Dictionary = Experience.TIERS[tier]
		for key in ["xp", "income", "stake"]:
			(
				assert_int(int(current[key]))
				. override_failure_message("%d 段目の %s が前の段以下。段を上がっても何も変わらない" % [tier, key])
				. is_greater(int(previous[key]))
			)


func test_income_and_stake_always_move_together() -> void:
	# §7.3 の核心。収入だけ伸ばすと即座にインクリメンタルゲームになる。
	# 「数字は増えるが、残高は常にゼロ付近を推移する」ために、両方を同じ倍率で上げる。
	for tier in Experience.TIERS.size():
		var entry: Dictionary = Experience.TIERS[tier]
		(
			assert_int(int(entry["stake"]))
			. override_failure_message(
				"%d 段目で収入 x%d と消費 x%d がずれている(設計書 §7.3)" % [tier, entry["income"], entry["stake"]]
			)
			. is_equal(int(entry["income"]))
		)


func test_the_gaps_between_thresholds_widen() -> void:
	# 上の段ほど遠い。どの段も同じ間隔だと、段が上がるたびの重みが薄れていく。
	for tier in range(2, Experience.TIERS.size()):
		assert_int(_threshold(tier) - _threshold(tier - 1)).is_greater(
			_threshold(tier - 1) - _threshold(tier - 2)
		)
