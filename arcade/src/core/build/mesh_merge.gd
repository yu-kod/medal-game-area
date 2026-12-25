class_name MeshMerge
extends RefCounted

## 組み上がった部品を、材質ごとに 1 つのメッシュへまとめる。
##
## 筐体は板とねじを 1 つずつ組むので、そのままだと 1 席で数百の描画になる。
## 動かない物だけを渡すこと。まとめたあとは個別に動かせない。


## root の下の動かないメッシュをまとめる。skip に入れた物とその子は残す。
## まとめた数を返す。
static func bake(root: Node3D, skip: Array[Node] = []) -> int:
	var groups := {}
	var spent: Array[MeshInstance3D] = []
	_collect(root, root, skip, groups, spent)
	for material: Material in groups:
		var visual := MeshInstance3D.new()
		visual.name = "Merged%d" % root.get_child_count()
		visual.mesh = (groups[material] as SurfaceTool).commit()
		visual.material_override = material
		root.add_child(visual)
	for visual in spent:
		visual.get_parent().remove_child(visual)
		visual.free()
	return spent.size()


static func _collect(
	root: Node3D, node: Node, skip: Array[Node], groups: Dictionary, spent: Array[MeshInstance3D]
) -> void:
	if node in skip:
		return
	for child in node.get_children():
		_collect(root, child, skip, groups, spent)
	var visual := node as MeshInstance3D
	if visual == null or visual.mesh == null or visual.get_child_count() > 0:
		return
	var materials: Array[Material] = []
	for surface in visual.mesh.get_surface_count():
		var material := visual.get_active_material(surface)
		if not _solid(material):
			return
		materials.append(material)
	var place := visual.transform
	var above := visual.get_parent_node_3d()
	while above != root:
		place = above.transform * place
		above = above.get_parent_node_3d()
	for surface in materials.size():
		if not groups.has(materials[surface]):
			groups[materials[surface]] = SurfaceTool.new()
		# 番号表の無い面を、有る面と混ぜると消える。先に全部へ番号を付ける。
		var part := SurfaceTool.new()
		part.create_from(visual.mesh, surface)
		part.index()
		(groups[materials[surface]] as SurfaceTool).append_from(part.commit(), 0, place)
	spent.append(visual)


## 透明な物は奥から順に描く必要があるので、まとめない。
static func _solid(material: Material) -> bool:
	if material == null:
		return false
	var standard := material as BaseMaterial3D
	return standard == null or standard.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA
