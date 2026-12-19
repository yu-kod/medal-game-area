extends GdUnitTestSuite

## 起動中の暗幕。真っ黒のままだと止まっているのか動いているのか分からないので、
## 準備中であることと進み具合を出す。


func _curtain() -> LoadingCurtain:
	var curtain: LoadingCurtain = auto_free(LoadingCurtain.create())
	add_child(curtain)
	return curtain


func test_it_starts_empty() -> void:
	assert_float(_curtain().shown_progress()).is_equal(0.0)


func test_it_follows_the_progress() -> void:
	var curtain := _curtain()
	curtain.set_progress(0.4)
	assert_float(curtain.shown_progress()).is_equal_approx(0.4, 0.0001)


func test_it_never_goes_backwards() -> void:
	# 静まるのを待つ段階は終わる時刻が読めない。値が揺れてもバーは戻さない。
	var curtain := _curtain()
	curtain.set_progress(0.6)
	curtain.set_progress(0.3)
	assert_float(curtain.shown_progress()).is_equal_approx(0.6, 0.0001)


func test_it_clamps_to_the_range() -> void:
	var curtain := _curtain()
	curtain.set_progress(2.0)
	assert_float(curtain.shown_progress()).is_equal_approx(1.0, 0.0001)


func test_the_source_is_polled_every_frame() -> void:
	var curtain := _curtain()
	curtain.source = func() -> float: return 0.25
	curtain._process(0.016)
	assert_float(curtain.shown_progress()).is_equal_approx(0.25, 0.0001)


func test_it_shows_that_the_game_is_getting_ready() -> void:
	assert_str(_curtain().message_text()).is_not_empty()
