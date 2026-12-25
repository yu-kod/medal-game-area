class_name PropBuilder
extends RefCounted

## 箱を並べて筐体を組むためのヘルパ。
##
## モデルデータを持ち込む前の段階なので、形はすべてコードで積む。
## ここに集約しておけば、後で .glb に差し替えるときの置換点が 1 箇所で済む。


## 衝突する静的な箱。台の床・壁・筐体はすべてこれ。
##
## contact は省略できるが、省略すると Godot 既定の friction = 1.0 が使われ、
## メダルが張り付く。メダルが触れる面には必ず適切なものを渡すこと。
static func static_box(
	parent: Node3D,
	node_name: String,
	size: Vector3,
	center: Vector3,
	material: Material,
	contact: PhysicsMaterial = null
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = PhysicsLayers.FIELD
	body.collision_mask = 0
	body.physics_material_override = ContactMaterials.plastic() if contact == null else contact

	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	body.add_child(collision)

	# 素材なしは当たり判定だけ。見た目は板金で別に張る。
	if material != null:
		body.add_child(_mesh_instance(size, material))
	parent.add_child(body)
	return body


## 傾いた静的な箱。払い出しシュートの傾斜など。
static func static_ramp(
	parent: Node3D,
	node_name: String,
	size: Vector3,
	center: Vector3,
	pitch_rad: float,
	material: Material,
	contact: PhysicsMaterial = null
) -> StaticBody3D:
	var body := static_box(parent, node_name, size, center, material, contact)
	body.rotation = Vector3(pitch_rad, 0.0, 0.0)
	return body


## 当たり判定を持たない飾り。マーキー・銘板・光る面など。
static func decor_box(
	parent: Node3D, node_name: String, size: Vector3, center: Vector3, material: Material
) -> MeshInstance3D:
	var visual := _mesh_instance(size, material)
	visual.name = node_name
	visual.position = center
	parent.add_child(visual)
	return visual


## 角を丸めた飾りの箱。筐体の外装はこちらを使う。box は親から見た位置。
static func decor_rounded(
	parent: Node3D, node_name: String, box: AABB, radius: float, material: Material
) -> MeshInstance3D:
	return decor_mesh(
		parent, node_name, RoundedBox.mesh(box.size, radius), box.get_center(), material
	)


## ねじの頭。points に、normal の向きへ頭を出して並べる。1 つのメッシュにまとまる。
static func bolts(
	parent: Node3D, label: String, points: PackedVector3Array, normal: Vector3, radius := 0.04
) -> MeshInstance3D:
	var turn := Basis(Quaternion(Vector3.UP, normal.normalized()))
	var tool := SurfaceTool.new()
	for part: Array in [
		# 半径の倍率(下、上)、高さ、中心の高さ、角の数。丸い頭と、六角の口。
		[1.0, 0.62, 0.45, 0.22, 12],
		[0.52, 0.26, 0.16, 0.50, 6],
	]:
		var piece := CylinderMesh.new()
		piece.bottom_radius = radius * part[0]
		piece.top_radius = radius * part[1]
		piece.height = radius * part[2]
		piece.radial_segments = part[4]
		piece.rings = 1
		piece.cap_bottom = false
		for point in points:
			tool.append_from(piece, 0, Transform3D(turn, point + turn.y * radius * float(part[3])))
	return decor_mesh(parent, label, tool.commit(), Vector3.ZERO, PartPalette.bolt())


## 透明板の裏に刷った印刷を、四隅のねじで留めた物。手前(+z)を向く。
static func bolted_print(
	parent: Node3D, label: String, half: Vector2, center: Vector3, face: Material
) -> void:
	var thickness := 0.04
	var plate := SheetMetal.cut_plate(SheetMetal.rect(half, 0.05), thickness)
	plate.surface_set_material(0, face)
	plate.surface_set_material(1, PartPalette.acrylic_edge())
	decor_mesh(parent, label, plate, center + Vector3(0.0, 0.0, thickness * 0.5), null)
	bolts(
		parent,
		label + "Bolts",
		corners(half - Vector2.ONE * 0.09, center + Vector3(0.0, 0.0, thickness)),
		Vector3.BACK
	)


## xy 平面の四隅。
static func corners(half: Vector2, center := Vector3.ZERO) -> PackedVector3Array:
	var out := PackedVector3Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(center + Vector3(corner.x * half.x, corner.y * half.y, 0.0))
	return out


## 金の額に入った印刷パネル。face は印刷の素材。手前(+z)を向く。
static func framed_art(
	parent: Node3D,
	label: String,
	low: Vector2,
	high: Vector2,
	z: float,
	face: Material,
	frame := 0.12
) -> void:
	var quad := QuadMesh.new()
	quad.size = high - low
	var center := (low + high) * 0.5
	decor_mesh(parent, label, quad, Vector3(center.x, center.y, z + 0.02), face)
	var gold := SurfacePalette.gold()
	var back := z - 0.02
	var front := z + frame * 0.8
	for edge in [
		["Top", Vector2(low.x - frame, high.y), Vector2(high.x + frame, high.y + frame)],
		["Bottom", Vector2(low.x - frame, low.y - frame), Vector2(high.x + frame, low.y)],
		["Left", Vector2(low.x - frame, low.y), Vector2(low.x, high.y)],
		["Right", Vector2(high.x, low.y), Vector2(high.x + frame, high.y)],
	]:
		var a: Vector2 = edge[1]
		var b: Vector2 = edge[2]
		var bar := AABB(Vector3(a.x, a.y, back), Vector3(b.x - a.x, b.y - a.y, front - back))
		decor_rounded(parent, label + "Frame" + str(edge[0]), bar, frame * 0.5, gold)


## 4 隅を張る 1 枚の板。corners は左下から反時計回りで、UV もその順に張る。
static func sheet(corners: PackedVector3Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 細かく割る。4 隅は同じ平面に無いので、2 枚の三角形だと折れ目が見える。
	var steps := 8
	for row in steps + 1:
		for column in steps + 1:
			var u := float(column) / steps
			var v := float(row) / steps
			tool.set_uv(Vector2(u, 1.0 - v))
			tool.add_vertex(corners[0].lerp(corners[1], u).lerp(corners[3].lerp(corners[2], u), v))
	for row in steps:
		for column in steps:
			var a := row * (steps + 1) + column
			var b := a + steps + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


## 当たり判定を持たない飾りのメッシュ。
static func decor_mesh(
	parent: Node3D, node_name: String, mesh: Mesh, center: Vector3, material: Material
) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = mesh
	visual.material_override = material
	visual.position = center
	parent.add_child(visual)
	return visual


## 同じ粒を並べる。粒ごとにノードを作ると島で数千になるので MultiMesh 1 つにまとめる。
static func beads(
	parent: Node3D, node_name: String, points: PackedVector3Array, radius: float, material: Material
) -> MultiMeshInstance3D:
	var bead := SphereMesh.new()
	bead.radius = radius
	bead.height = radius * 2.0
	bead.radial_segments = 8
	bead.rings = 4
	bead.material = material
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = bead
	multi.instance_count = points.size()
	for i in points.size():
		multi.set_instance_transform(i, Transform3D(Basis(), points[i]))
	var visual := MultiMeshInstance3D.new()
	visual.name = node_name
	visual.multimesh = multi
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)
	return visual


static func _mesh_instance(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	return visual
