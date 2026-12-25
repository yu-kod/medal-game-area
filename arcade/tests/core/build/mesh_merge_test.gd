extends GdUnitTestSuite

## 部品の結合。形と位置を変えずに、数だけを減らすこと。


func _box(parent: Node3D, at: Vector3, material: Material) -> MeshInstance3D:
	return PropBuilder.decor_box(parent, "Box", Vector3.ONE, at, material)


func test_parts_merge_by_material_and_stay_in_place() -> void:
	var root: Node3D = auto_free(Node3D.new())
	var arm := Node3D.new()
	arm.position = Vector3(0.0, 5.0, 0.0)
	root.add_child(arm)
	_box(root, Vector3.ZERO, SurfacePalette.steel())
	_box(arm, Vector3(3.0, 0.0, 0.0), SurfacePalette.steel())
	_box(root, Vector3.ZERO, PartPalette.bolt())
	assert_int(MeshMerge.bake(root)).is_equal(3)
	var left := root.find_children("*", "MeshInstance3D", true, false)
	assert_int(left.size()).is_equal(2)
	var box := (left[0] as MeshInstance3D).mesh.get_aabb()
	assert_vector(box.end).is_equal_approx(Vector3(3.5, 5.5, 0.5), Vector3.ONE * 0.001)


func test_transparent_and_moving_parts_are_left_alone() -> void:
	var root: Node3D = auto_free(Node3D.new())
	var moving := Node3D.new()
	root.add_child(moving)
	_box(moving, Vector3.ZERO, SurfacePalette.steel())
	_box(root, Vector3.ZERO, SurfacePalette.glass())
	assert_int(MeshMerge.bake(root, [moving])).is_equal(0)


func test_sheet_metal_survives_next_to_boxes() -> void:
	# 頂点の番号表を持つ箱と持たない板金を同じ組に入れても、面が消えないこと。
	var root: Node3D = auto_free(Node3D.new())
	var line := PackedVector2Array([Vector2.ZERO, Vector2(2.0, 0.0)])
	var sheet := SheetMetal.folded(line, 3.0, 0.02, 0.05)
	PropBuilder.decor_mesh(root, "Sheet", sheet, Vector3.ZERO, SurfacePalette.steel())
	_box(root, Vector3.ZERO, SurfacePalette.steel())
	var before := sheet.get_faces().size() + BoxMesh.new().get_faces().size()
	MeshMerge.bake(root)
	var merged := root.get_child(0) as MeshInstance3D
	assert_int(merged.mesh.get_faces().size()).is_equal(before)
