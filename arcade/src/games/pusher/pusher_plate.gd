class_name PusherPlate
extends AnimatableBody3D

## 往復するプッシャー盤。上面が上段フィールドを兼ねる。
##
## 実機のクランク機構に合わせて正弦運動にする。ストローク幅と往復周期は
## 台ごとの還元率を決めるパラメータ(設計書 5 章)なので、乱数は一切挟まない。

## 前進行程が始まったフレームに 1 度だけ発火する。前方のメダルを起こすのに使う。
signal stroke_started(front_z: float)
## 最前進に達したフレーム。機構の駆動音を鳴らす合図。
signal stroke_reversed

## 折り曲げた板の厚み。実物で 3mm。
const SHEET := 0.03

var running := true
## 1 往復の秒数。席ごとに少し違う(PusherSpec.seat_cycle_sec)。
var cycle_sec := PusherSpec.PUSHER_CYCLE_SEC

var _phase := 0.0
var _home_z := 0.0
var _was_advancing := false


static func create() -> PusherPlate:
	var plate := PusherPlate.new()
	plate.name = "PusherPlate"
	plate.sync_to_physics = true
	plate.collision_layer = PhysicsLayers.MECHANISM
	plate.collision_mask = 0
	# 山を前へ運ぶ面。ここが滑ると山がその場で足踏みして前に出ない。
	plate.physics_material_override = ContactMaterials.pusher_plate()

	var size := Vector3(
		PusherSpec.PUSHER_HALF_WIDTH * 2.0, PusherSpec.PUSHER_TOP_Y, PusherSpec.PUSHER_DEPTH
	)
	var center_z := (PusherSpec.PUSHER_Z_REAR_HOME + PusherSpec.PUSHER_Z_FRONT_HOME) * 0.5
	plate.position = Vector3(0.0, PusherSpec.PUSHER_TOP_Y * 0.5, center_z)

	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	plate.add_child(collision)

	# 箱ではなく、上面から前面へ折り下げた 1 枚の板。中は空で、実機と同じ作り。
	var half := size.z * 0.5
	var top := size.y * 0.5 - SHEET * 0.5
	var profile := PackedVector2Array(
		[Vector2(-half, top), Vector2(half - SHEET * 0.5, top), Vector2(half - SHEET * 0.5, -top)]
	)
	var visual := PropBuilder.decor_mesh(
		plate,
		"Body",
		SheetMetal.folded(profile, size.x, SHEET, 0.045),
		Vector3.ZERO,
		SurfacePalette.pusher_plate()
	)
	visual.rotation.y = -PI * 0.5

	_dress_front(plate, size)
	return plate


## 前面。打ち出しの板をねじで留め、その間に丸いランプを 3 つ埋める。
##
## 実機はここに抽選の口が 3 つ並ぶが、この台の口は床の穴(CHUCKER_*)。
## 入らない穴を描くと嘘になるので、穴ではなくランプにする。
static func _dress_front(plate: Node3D, size: Vector3) -> void:
	var front := size.z * 0.5
	var half := Vector2(size.x * 0.5 - 0.12, 0.15)
	PropBuilder.decor_mesh(
		plate,
		"FrontPlate",
		SheetMetal.cut_plate(SheetMetal.rect(half, 0.04), 0.02),
		Vector3(0.0, -0.02, front + 0.008),
		PartPalette.dimpled()
	)
	var points := PackedVector3Array()
	for x: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		if x != 0.0:
			points.append(Vector3(x * (half.x - 0.07), 0.09, front + 0.018))
		if absf(x) != 0.5:
			points.append(Vector3(x * (half.x - 0.07), -0.13, front + 0.018))
	PropBuilder.bolts(plate, "FrontBolts", points, Vector3.BACK, 0.03)
	for x: float in [-1.05, 0.0, 1.05]:
		for part: Array in [
			["Ring", 0.115, 0.016, PartPalette.bolt()],
			["Lamp", 0.088, 0.024, PartPalette.amber_lens()]
		]:
			var disc := CylinderMesh.new()
			disc.bottom_radius = part[1]
			disc.top_radius = float(part[1]) * 0.9
			disc.height = part[2]
			disc.radial_segments = 24
			var visual := PropBuilder.decor_mesh(
				plate,
				"%s%d" % [part[0], int(x * 100.0)],
				disc,
				Vector3(x, -0.02, front + 0.018 + float(part[2]) * 0.5),
				part[3]
			)
			visual.rotation.x = PI * 0.5


func _ready() -> void:
	_home_z = position.z


## プッシャー前面の現在位置(グローバル z)。
func front_z() -> float:
	return position.z + PusherSpec.PUSHER_DEPTH * 0.5


## 1 往復のどこにいるか。0.0 が最後退、0.5 が最前進。
func phase() -> float:
	return _phase


func _physics_process(delta: float) -> void:
	if not running:
		return
	_phase = fmod(_phase + delta / cycle_sec, 1.0)
	var angle := TAU * _phase
	# 位相 0 で最後退、0.5 で最前進。
	var offset := PusherSpec.PUSHER_STROKE * 0.5 * (1.0 - cos(angle))
	position.z = _home_z + offset

	var advancing := sin(angle) > 0.0
	if advancing and not _was_advancing:
		stroke_started.emit(front_z())
	elif not advancing and _was_advancing:
		stroke_reversed.emit()
	_was_advancing = advancing
