extends GdUnitTestSuite

## セーブのうち景品(#66、設計書 9 章・12 章)の項目。


func test_prizes_survive_a_round_trip() -> void:
	var state := PlayerState.new()
	state.prizes.append("bear_brown")
	state.prizes.append("bear_brown")
	state.prizes.append("cat_white")
	var restored := PlayerState.from_dict(state.to_dict())
	# 同じ景品を 2 つ取ったら 2 つ残る。
	assert_array(restored.prizes).is_equal(["bear_brown", "bear_brown", "cat_white"])


func test_a_new_player_has_no_prizes() -> void:
	assert_array(PlayerState.from_dict({}).prizes).is_empty()


func test_broken_prizes_are_skipped() -> void:
	assert_array(PlayerState.from_dict({"prizes": "bear"}).prizes).is_empty()
	assert_array(PlayerState.from_dict({"prizes": ["bear", 3, null, ""]}).prizes).is_equal(["bear"])
