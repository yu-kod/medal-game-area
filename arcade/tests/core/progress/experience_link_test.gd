extends GdUnitTestSuite

## XP の段を、働く額と台のレートに効かせる(設計書 §7.3)。
##
## 収入と消費は**必ず同時に**同じ倍率にする。片方だけ上がる瞬間を作らない。


func _threshold(tier: int) -> int:
	return int(Experience.TIERS[tier]["xp"])


func test_apply_sets_income_and_stake_together() -> void:
	var experience := Experience.new()
	experience.gain(_threshold(2))
	var shift := WorkShift.new()
	var stake := MachineStake.new()

	experience.apply(shift, stake)

	assert_int(shift.income_multiplier).is_equal(experience.income_multiplier())
	assert_int(stake.value).is_equal(experience.stake_multiplier())


func test_linked_targets_follow_a_tier_change() -> void:
	var experience := Experience.new()
	var shift := WorkShift.new()
	var stake := MachineStake.new()
	experience.link(shift, stake)

	experience.gain(_threshold(1))

	assert_int(shift.income_multiplier).is_equal(int(Experience.TIERS[1]["income"]))
	assert_int(stake.value).is_equal(int(Experience.TIERS[1]["stake"]))


func test_link_applies_the_current_tier_at_once() -> void:
	# セーブから復元した段が、最初の投入を待たずに効いていること。
	var experience := Experience.new()
	experience.gain(_threshold(3))
	var shift := WorkShift.new()
	var stake := MachineStake.new()

	experience.link(shift, stake)

	assert_int(shift.income_multiplier).is_equal(int(Experience.TIERS[3]["income"]))
	assert_int(stake.value).is_equal(int(Experience.TIERS[3]["stake"]))


# --- 保存 ---


func test_xp_survives_a_round_trip() -> void:
	var experience := Experience.new()
	experience.gain(_threshold(2) + 5)
	var state := PlayerState.new()

	experience.write_to(state)
	var restored := Experience.from_state(PlayerState.from_dict(state.to_dict()))

	assert_int(restored.xp).is_equal(_threshold(2) + 5)
	assert_int(restored.tier()).is_equal(2)


func test_the_tier_is_derived_from_xp_not_trusted_from_the_save() -> void:
	# 段は XP から決まる。セーブの段だけ書き換えても上がらない。
	var restored := Experience.from_state(PlayerState.from_dict({"xp": 10, "xp_tier": 4}))
	assert_int(restored.tier()).is_equal(0)


func test_the_saved_tier_matches_the_xp() -> void:
	var experience := Experience.new()
	experience.gain(_threshold(1))
	var state := PlayerState.new()
	experience.write_to(state)
	assert_int(state.xp_tier).is_equal(1)
