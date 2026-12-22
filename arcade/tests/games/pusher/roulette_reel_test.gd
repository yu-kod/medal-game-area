extends GdUnitTestSuite

## 抽選画面の絵。止まる目は抽選の結果そのものなので、絵の取り違えは嘘の表示になる。


func test_every_symbol_has_its_own_picture() -> void:
	# 同じ絵を 2 つの目に使うと、揃って見えるのにハズレ、が起きる。
	var seen := {}
	for symbol: int in RouletteReel.Symbol.values():
		var picture: Texture2D = RouletteReel.SYMBOL_ART[symbol]
		assert_object(picture).is_not_null()
		assert_bool(seen.has(picture)).is_false()
		seen[picture] = true


func test_cell_inside_the_window_is_drawn_whole() -> void:
	var window := Rect2(0.0, 100.0, 200.0, 300.0)
	var cell := Rect2(0.0, 150.0, 100.0, 100.0)
	var parts := RouletteReel.clip_cell(cell, window, Vector2(256.0, 256.0))
	assert_that(parts[0]).is_equal(cell)
	assert_that(parts[1]).is_equal(Rect2(0.0, 0.0, 256.0, 256.0))


func test_cell_crossing_the_window_edge_is_cut() -> void:
	# 窓の上に半分出ているコマは、下半分の絵だけを窓の中に描く。
	var window := Rect2(0.0, 100.0, 200.0, 300.0)
	var cell := Rect2(0.0, 50.0, 100.0, 100.0)
	var parts := RouletteReel.clip_cell(cell, window, Vector2(256.0, 256.0))
	assert_that(parts[0]).is_equal(Rect2(0.0, 100.0, 100.0, 50.0))
	assert_that(parts[1]).is_equal(Rect2(0.0, 128.0, 256.0, 128.0))


func test_cell_outside_the_window_is_not_drawn() -> void:
	var window := Rect2(0.0, 100.0, 200.0, 300.0)
	var parts := RouletteReel.clip_cell(Rect2(0.0, 450.0, 100.0, 100.0), window, Vector2.ONE)
	assert_bool((parts[0] as Rect2).has_area()).is_false()


func test_idle_seat_screen_is_drawn_only_once() -> void:
	# 誰も座っていない席の画面を毎フレーム描き直さない。
	var screen: RouletteScreen = auto_free(RouletteScreen.create(false))
	add_child(screen)
	var viewport := screen.get_node("ScreenViewport") as SubViewport
	assert_int(viewport.render_target_update_mode).is_not_equal(SubViewport.UPDATE_ALWAYS)
	assert_bool(viewport.get_node("Reel").is_processing()).is_false()
