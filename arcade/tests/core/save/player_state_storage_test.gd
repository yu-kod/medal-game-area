extends GdUnitTestSuite

## セーブのうち預かりメダル(#6)の項目。


func test_stored_medals_survive_a_round_trip() -> void:
	var state := PlayerState.new()
	state.stored_medals = 2345
	state.stored_case_name = "ゆう"

	var restored := PlayerState.from_dict(state.to_dict())

	assert_int(restored.stored_medals).is_equal(2345)
	assert_str(restored.stored_case_name).is_equal("ゆう")


func test_a_broken_case_name_falls_back_to_empty() -> void:
	assert_str(PlayerState.from_dict({"stored_case_name": 123}).stored_case_name).is_equal("")
	assert_str(PlayerState.from_dict({}).stored_case_name).is_equal("")
