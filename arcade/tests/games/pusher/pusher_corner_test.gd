extends GdUnitTestSuite

## 席と席のあいだの角。隙間なく席に突き当たり、当たり判定を持たないこと。


func test_edges_meet_the_neighbouring_seats() -> void:
	for count in [4, 6]:
		for index: int in count:
			var ends := PusherCorner.edge(index, count)
			var here := PusherSpec.station_transform(index, count).affine_inverse() * ends[0]
			var next := (
				PusherSpec.station_transform((index + 1) % count, count).affine_inverse() * ends[1]
			)
			assert_float(here.x).is_equal_approx(PusherSpec.CABINET_HALF_WIDTH, 0.001)
			assert_float(next.x).is_equal_approx(-PusherSpec.CABINET_HALF_WIDTH, 0.001)
			# 左右が入れ替わると、角が裏を向いて絵が見えない。
			assert_float(ends[0].cross(ends[1]).y).is_greater(0.0)


func test_corners_have_no_collision() -> void:
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	PusherCorner.build(holder, 4)
	assert_int(holder.get_child_count()).is_equal(4)
	assert_array(holder.find_children("*", "CollisionObject3D", true, false)).is_empty()


func test_no_part_floats() -> void:
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	PusherCorner.build(holder, 4, false)
	var corner := holder.get_node("Corner0") as Node3D
	assert_array(SupportCheck.floating(corner, corner.get_node("Base"))).is_empty()


func test_disc_stays_between_the_seats() -> void:
	# はみ出すと、隣の席のガラスの中に盤が突き出て見える。
	for count: int in [4, 6]:
		var ends := PusherCorner.edge(0, count)
		var middle := (ends[0] + ends[1]) * 0.5
		var half := ends[0].distance_to(ends[1]) * 0.5
		var place := Transform3D(Basis(Vector3.UP, atan2(middle.x, middle.z)), middle)
		var radius := PusherDisc.fit_radius(half, count)
		var tilt := Basis(Vector3.RIGHT, PusherDisc.TILT)
		for i in 64:
			var rim := tilt * (Vector3(cos(TAU * i / 64), sin(TAU * i / 64), 0.0) * radius)
			var at := rim + Vector3(0.0, 0.0, PusherDisc.center_z(radius))
			assert_float(at.z).is_less(-0.1)
			var seat := PusherSpec.station_transform(0, count).affine_inverse() * (place * at)
			assert_float(seat.x).is_greater_equal(PusherSpec.CABINET_HALF_WIDTH - 0.001)


func test_disc_holes_are_really_cut() -> void:
	# 穴を半分ずつ抜いた扇形 2 枚で、穴の面積ぶんだけ減っている。
	var radii := Vector2(1.0, 2.0)
	var area := 0.0
	for side: float in [-1.0, 1.0]:
		var outline := PusherDisc.half_sector(radii, PI / 10.0, 1.5, 0.2, side)
		assert_int(Geometry2D.triangulate_polygon(outline).size()).is_greater(0)
		assert_bool(Geometry2D.is_polygon_clockwise(outline)).is_false()
		for i in outline.size():
			area += outline[i].cross(outline[(i + 1) % outline.size()]) * 0.5
	assert_float(area).is_equal_approx(PI * 3.0 / 10.0 - PI * 0.04, 0.01)
