class_name MedalGeometry
extends RefCounted

## メダル 1 枚ぶんの形状・素材を組み立てる(設計書 4.2)。
##
## プール全体で 1 つずつを共有するので、生成はプール初期化時の一度だけ。


## 16 角柱の凸包。薄い円柱プリミティブは剛体ソルバの最悪ケースなので使わない。
static func build_collision_shape() -> ConvexPolygonShape3D:
	var half_thickness := MedalSpec.COLLISION_THICKNESS * 0.5
	var points := PackedVector3Array()
	for i in MedalSpec.SIDES:
		var angle := TAU * float(i) / float(MedalSpec.SIDES)
		var x := MedalSpec.RADIUS * cos(angle)
		var z := MedalSpec.RADIUS * sin(angle)
		points.push_back(Vector3(x, half_thickness, z))
		points.push_back(Vector3(x, -half_thickness, z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape


## 描画メッシュは実寸の厚み。水増しはコリジョンだけに効かせる。
##
## 形は Tripo で作ったメダル(PropModels.MEDAL)。当たり判定の 16 角柱と同じ
## 直径・厚み・原点中心に焼き直して返す。三角形は 300 以下に間引いてある
## (盤面と見た目の山で 1000 枚以上並ぶため)。
static func build_mesh() -> Mesh:
	var source := _source_mesh()
	var box := source.get_aabb()
	var factor := Vector3(
		MedalSpec.DIAMETER / box.size.x,
		MedalSpec.VISUAL_THICKNESS / box.size.y,
		MedalSpec.DIAMETER / box.size.z
	)
	var xform := Transform3D(Basis.from_scale(factor), -box.get_center() * factor)
	var tool := SurfaceTool.new()
	tool.append_from(source, 0, xform)
	return tool.commit()


## 真鍮メッキのメダル。金属らしさは反射環境(SceneEnvironment)に依存する。
## 反射源が無い場所でこのマテリアルを使うと真っ黒に潰れる。
##
## 色は手で詰めたもの。Tripo のテクスチャの色は暗すぎるので使わず、
## 刻印の凹凸だけを法線マップから借りる。
static func build_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.78, 0.63, 0.31)
	material.metallic = 0.90
	# 鏡面を抑える。実機のメダルは擦れて曇っており、鏡ではない。
	# ここを magnify すると、盤面いっぱいのメダルが照明を返して白く飛ぶ。
	material.metallic_specular = 0.35
	material.roughness = 0.44
	var source := _source_mesh().surface_get_material(0) as BaseMaterial3D
	if source != null and source.normal_texture != null:
		material.normal_enabled = true
		material.normal_texture = source.normal_texture
	return material


static func _source_mesh() -> Mesh:
	var model := (load(PropModels.MEDAL) as PackedScene).instantiate()
	var visual := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := visual.mesh
	model.free()
	return mesh


static func build_physics_material() -> PhysicsMaterial:
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = MedalSpec.FRICTION
	physics_material.bounce = MedalSpec.BOUNCE
	return physics_material
