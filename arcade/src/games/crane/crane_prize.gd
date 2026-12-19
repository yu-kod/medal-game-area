class_name CranePrize
extends RigidBody3D

## クレーンの景品(#70)。いまは丸いぬいぐるみ 1 種類。
## 形と重さは 1 種類に決め打ち。種類を増やすときに景品ごとの定義へ分ける。

## セーブに残す景品の id(PlayerState.prizes)。
const ID := "ball"
## 直径 10cm(10 倍スケール)。
const RADIUS := 0.5
## 綿の詰まったぬいぐるみ。軽い。
const MASS := 0.15


static func create() -> CranePrize:
	var prize := CranePrize.new()
	prize.name = "Prize"
	prize.mass = MASS
	# 動く機構(爪)が当たっても、眠った剛体は Jolt が起こさない。爪が素通りする。
	# shortcut: 景品は眠らせない。数が数十を超えて重くなったら、爪が下りるときに周りを起こす形にする。
	prize.can_sleep = false
	prize.collision_layer = PhysicsLayers.PRIZE
	prize.collision_mask = PhysicsLayers.FIELD | PhysicsLayers.MECHANISM | PhysicsLayers.PRIZE
	var material := PhysicsMaterial.new()
	# 布は滑りにくく、ほとんど跳ねない。
	material.friction = 0.9
	material.bounce = 0.0
	prize.physics_material_override = material

	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = sphere
	prize.add_child(collision)

	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	prize.add_child(visual)
	return prize
