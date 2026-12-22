extends GdUnitTestSuite

## メダル競馬の筐体。店が空けてある場所からはみ出さないこと。


func test_cabinet_stays_inside_its_place() -> void:
	# はみ出すと、前に立つ位置(STAND_OFF)や壁に刺さる。
	var place := ArcadeRoom.race_bounds().grow(0.01)
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	RaceCabinet.build(holder, ArcadeRoom.race_bounds())
	var visuals := holder.find_children("*", "GeometryInstance3D", true, false)
	assert_array(visuals).is_not_empty()
	for node in visuals:
		var visual := node as GeometryInstance3D
		var box := visual.global_transform * visual.get_aabb()
		(
			assert_bool(place.encloses(box))
			. override_failure_message("%s が場所からはみ出している %s" % [visual.name, box])
			. is_true()
		)


func test_screen_is_where_the_player_looks() -> void:
	# H で前に立ったときの視線の先に、画面の真ん中がある。
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	RaceCabinet.build(holder, ArcadeRoom.race_bounds())
	var screen := holder.find_child("RaceScreen", true, false) as Node3D
	var face := ArcadeRoom.race_face()
	assert_float(screen.global_position.x).is_equal_approx(face.x, 0.01)
	assert_float(screen.global_position.y).is_equal_approx(face.y, 0.01)
	# ベット卓の奥。前に出すと卓に刺さる。
	assert_float(screen.global_position.z).is_greater(face.z)
