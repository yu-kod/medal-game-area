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
