extends GdUnitTestSuite

## 働く場所(#82)。店とは別の場所。


func test_the_work_site_is_away_from_the_store() -> void:
	# 店の明かりや音が届かないくらい離す。
	var origin := WorkSite.ORIGIN
	(
		assert_bool(
			absf(origin.x) > ArcadeRoom.HALF_WIDTH * 3.0 or origin.z > ArcadeRoom.Z_FRONT * 3.0
		)
		. is_true()
	)


func test_the_view_sits_at_the_desk_and_looks_at_it() -> void:
	var view := WorkSite.desk_view()
	var desk := WorkSite.desk_top()
	# 座った人の目線: 床から 1.1〜1.3m(10 倍スケール)。
	assert_float(view.origin.y - WorkSite.FLOOR_Y).is_between(11.0, 13.0)
	var forward := -view.basis.z
	assert_float(forward.dot((desk - view.origin).normalized())).is_greater(0.95)
	# 机のすぐ前。腕の届く距離。
	assert_float(Vector2(view.origin.x - desk.x, view.origin.z - desk.z).length()).is_less(8.0)
