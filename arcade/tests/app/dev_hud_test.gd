extends GdUnitTestSuite

## 検証用の計器の XP の行(#54)。計器は --debug のときだけ現れる。


func test_the_experience_line_shows_xp_tier_and_rates() -> void:
	var experience := Experience.new()
	experience.gain(int(Experience.TIERS[1]["xp"]) + 7)
	var shift := WorkShift.new()
	var stake := MachineStake.new()
	experience.link(shift, stake)

	var line := DevHud.experience_line(experience, stake, shift)

	assert_str(line).contains("XP %d" % (int(Experience.TIERS[1]["xp"]) + 7))
	assert_str(line).contains("段 1")
	assert_str(line).contains("x%d" % stake.value)


func test_the_next_threshold_is_shown_until_the_last_tier() -> void:
	var experience := Experience.new()
	var line := DevHud.experience_line(experience, MachineStake.new(), WorkShift.new())
	assert_str(line).contains("次 %d" % int(Experience.TIERS[1]["xp"]))

	experience.gain(int(Experience.TIERS[Experience.TIERS.size() - 1]["xp"]))
	line = DevHud.experience_line(experience, MachineStake.new(), WorkShift.new())
	assert_str(line).not_contains("次")
