class_name MedalGeometry
extends RefCounted

const TEXTURES := "res://assets/textures/medal/"
## 描画だけの角数。当たり判定(MedalSpec.SIDES)より細かくして、縁の角ばりを隠す。
const MESH_SIDES := 28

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
## 表と裏の平らな面、角の面取り、側面の輪を重ねただけの円盤。細かい刻印は
## 法線マップが受け持つ。盤面と見た目の山で 1000 枚以上並ぶので 300 三角形以下に抑える。
static func build_mesh() -> Mesh:
	var half := MedalSpec.VISUAL_THICKNESS * 0.5
	var inner := MedalSpec.RADIUS - MedalSpec.CHAMFER
	var shoulder := half - MedalSpec.CHAMFER
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [半径, 高さ, 法線の外向きの成分, 法線の上向きの成分]。上の面から側面を通って下の面まで。
	var rings := [
		[0.0, half, 0.0, 1.0],
		[inner, half, 0.0, 1.0],
		[MedalSpec.RADIUS, shoulder, 1.0, 0.0],
		[MedalSpec.RADIUS, -shoulder, 1.0, 0.0],
		[inner, -half, 0.0, -1.0],
		[0.0, -half, 0.0, -1.0],
	]
	for ring: Array in rings:
		for side in MESH_SIDES + 1:
			var angle := TAU * side / MESH_SIDES
			var out := Vector2(cos(angle), sin(angle))
			var spread := out * float(ring[0])
			tool.set_normal(Vector3(out.x * ring[2], ring[3], out.y * ring[2]))
			tool.set_tangent(Plane(1.0, 0.0, 0.0, 1.0))
			tool.set_uv(Vector2(0.5, 0.5) + spread / MedalSpec.DIAMETER)
			tool.add_vertex(Vector3(spread.x, ring[1], spread.y))
	for ring in rings.size() - 1:
		for side in MESH_SIDES:
			var a := ring * (MESH_SIDES + 1) + side
			var b := a + MESH_SIDES + 1
			# 中心の輪は 1 点に潰れているので、片方の三角形は面積が無い。
			if ring > 0:
				for index: int in [a, b, a + 1]:
					tool.add_index(index)
			if ring < rings.size() - 2:
				for index: int in [b, b + 1, a + 1]:
					tool.add_index(index)
	return tool.commit()


## 白銅色のメダル。実機の写真はどれも銀色だった(docs/cabinet-look-design.md)。
## 金属らしさは反射環境(SceneEnvironment)に依存し、反射源が無い場所では真っ黒に潰れる。
static func build_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.60, 0.55, 0.49)
	# 谷に汚れが溜まった絵。これが無いと、寄ったときに刻印が読めない。
	material.albedo_texture = load(TEXTURES + "medal_albedo.jpg")
	material.metallic = 1.0
	material.metallic_specular = 0.5
	# 擦り傷の入った絵を粗さに使う。刻印の角だけが光を返し、谷は暗く残る。
	material.roughness = 0.8
	material.roughness_texture = load(TEXTURES + "medal_rough.jpg")
	material.normal_enabled = true
	material.normal_texture = load(TEXTURES + "medal_normal.png")
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


static func build_physics_material() -> PhysicsMaterial:
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = MedalSpec.FRICTION
	physics_material.bounce = MedalSpec.BOUNCE
	return physics_material
