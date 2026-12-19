class_name WorkSite
extends Node3D

## 働く場所(#82)。メダルゲームコーナーとは別の場所にある、倉庫の片隅の作業机。
##
## 設計書 §6.3「意図的に退屈な作業」。殺風景にしてある。店の明かりや音が届かないよう、
## 店から十分に離れた座標に置く。行き来は視点を切り替えるだけ(StoreWalk の WORK)。
## 見た目だけで、当たり判定は持たない。

## 店から離した原点。店の床と同じ高さ。
const ORIGIN := Vector3(0.0, 0.0, 600.0)
const FLOOR_Y := ArcadeRoom.FLOOR_Y
## 部屋の広さ(半分)と天井の高さ。倉庫の片隅を仕切った狭い場所。
const ROOM_HALF := 16.0
const CEILING := 26.0
## 作業机。天板は床から 0.72m。
const DESK_HEIGHT := 7.2
const DESK_SIZE := Vector3(12.0, 0.4, 6.0)
## 座った人の目線の高さと、机からの距離。
const SEATED_EYE := 12.0
const SEAT_BACK := 5.0


## 机の天板の中央。
static func desk_top() -> Vector3:
	return ORIGIN + Vector3(0.0, FLOOR_Y + DESK_HEIGHT, 0.0)


## 机に向かって座った目線。
static func desk_view() -> Transform3D:
	var eye := ORIGIN + Vector3(0.0, FLOOR_Y + SEATED_EYE, SEAT_BACK)
	return Transform3D(Basis.IDENTITY, eye).looking_at(desk_top(), Vector3.UP)


func _ready() -> void:
	position = ORIGIN
	var concrete := _paint(Color(0.42, 0.42, 0.40), 0.95)
	var wall := _paint(Color(0.58, 0.58, 0.55), 0.9)
	var cardboard := _paint(Color(0.62, 0.47, 0.30), 0.9)
	var steel := _paint(Color(0.35, 0.37, 0.40), 0.5)

	_box(Vector3(ROOM_HALF * 2.0, 0.2, ROOM_HALF * 2.0), Vector3(0.0, FLOOR_Y - 0.1, 0.0), concrete)
	_box(Vector3(ROOM_HALF * 2.0, 0.2, ROOM_HALF * 2.0), Vector3(0.0, FLOOR_Y + CEILING, 0.0), wall)
	for side in [-1.0, 1.0]:
		_box(
			Vector3(0.2, CEILING, ROOM_HALF * 2.0),
			Vector3(side * ROOM_HALF, FLOOR_Y + CEILING * 0.5, 0.0),
			wall
		)
		_box(
			Vector3(ROOM_HALF * 2.0, CEILING, 0.2),
			Vector3(0.0, FLOOR_Y + CEILING * 0.5, side * ROOM_HALF),
			wall
		)

	# 作業机と、検品を待つ段ボール。
	_box(DESK_SIZE, Vector3(0.0, FLOOR_Y + DESK_HEIGHT - DESK_SIZE.y * 0.5, 0.0), steel)
	for leg_x in [-1.0, 1.0]:
		for leg_z in [-1.0, 1.0]:
			_box(
				Vector3(0.3, DESK_HEIGHT, 0.3),
				Vector3(
					leg_x * (DESK_SIZE.x * 0.5 - 0.4),
					FLOOR_Y + DESK_HEIGHT * 0.5,
					leg_z * (DESK_SIZE.z * 0.5 - 0.4)
				),
				steel
			)
	_box(Vector3(3.0, 2.0, 2.4), Vector3(-3.0, FLOOR_Y + DESK_HEIGHT + 1.0, -1.0), cardboard)
	_box(Vector3(2.4, 1.6, 2.0), Vector3(3.2, FLOOR_Y + DESK_HEIGHT + 0.8, -1.2), cardboard)
	for index in 6:
		_box(
			Vector3(4.0, 3.0, 4.0),
			Vector3(-11.0 + (index % 3) * 4.2, FLOOR_Y + 1.5 + (index / 3) * 3.0, -12.5),
			cardboard
		)

	# 天井の蛍光灯 1 本。白く冷たい光。
	var tube := _box(
		Vector3(8.0, 0.3, 0.6),
		Vector3(0.0, FLOOR_Y + CEILING - 0.4, 0.0),
		_glow(Color(0.9, 0.95, 1.0))
	)
	tube.name = "FluorescentTube"
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, FLOOR_Y + CEILING - 2.0, 0.0)
	light.light_color = Color(0.88, 0.94, 1.0)
	light.light_energy = 1.6
	light.omni_range = 40.0
	add_child(light)


func _box(size: Vector3, center: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.position = center
	add_child(visual)
	return visual


func _paint(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.0
	return material
