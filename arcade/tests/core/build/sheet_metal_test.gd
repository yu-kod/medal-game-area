extends GdUnitTestSuite

## 板金と切り板。実物の板と同じく、厚みがあって閉じていること。


## 符号つき体積。全部の面が外を向いて閉じていれば、板の体積と一致する。
func _volume(mesh: Mesh) -> float:
	var total := 0.0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in range(0, points.size(), 3):
			var a := points[i]
			var b := points[i + 1]
			var c := points[i + 2]
			var face := (c - a).cross(b - a)
			assert_float(face.dot(normals[i])).is_greater_equal(-0.000001)
			total += a.dot(c.cross(b)) / 6.0
	return total


func test_flat_sheet_has_its_thickness() -> void:
	var line := PackedVector2Array([Vector2.ZERO, Vector2(2.0, 0.0)])
	assert_float(_volume(SheetMetal.folded(line, 3.0, 0.02, 0.05))).is_equal_approx(0.12, 0.0001)


func test_bends_close_in_both_directions() -> void:
	# 山折りと谷折り。曲げの所で板が裏返ると体積が合わない。
	var line := PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(2, 1)])
	var length := 3.0 - 2.0 * (2.0 - PI * 0.5) * 0.1
	assert_float(_volume(SheetMetal.folded(line, 1.0, 0.02, 0.1))).is_equal_approx(
		length * 0.02, 0.0005
	)


func test_cut_plate_is_solid_and_keeps_the_rim_apart() -> void:
	var mesh := SheetMetal.cut_plate(SheetMetal.rect(Vector2(1.0, 0.5), 0.2), 0.1)
	assert_int(mesh.get_surface_count()).is_equal(2)
	assert_float(_volume(mesh)).is_equal_approx((2.0 - 0.08) * 0.1, 0.0001)
