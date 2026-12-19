class_name CraneMachine
extends Node3D

## クレーン 1 台(#72)。CraneRun(操作の流れ)と CraneClaw(爪)と CranePrize(景品)を組む。
##
## 原点は筐体の床面の中心。前面(プレイヤー側)が +Z。
## 手前左の角に取り出し口があり、爪の帰る場所(CraneRun の原点)はその真上。
## 取れるかどうかは爪と景品の物理だけで決まる。乱数は景品の並べ方にしか使わない。

## 取れた。景品の id を渡す。
signal prize_won(id: String)

## 筐体。実寸 0.9m 角、高さ 1.9m(10 倍スケール)。
const CABINET_WIDTH := 9.0
const CABINET_HEIGHT := 19.0
## 景品の床の高さ。腰の高さ 0.8m。
const FLOOR_TOP := 8.0
## 景品の床の内のり(ガラスの内側)の半分。
const FIELD_HALF := 4.0
## 取り出し口の穴の大きさと、手前左の角からの位置。
const CHUTE_SIZE := 2.2
const CHUTE_CENTER := Vector2(
	-FIELD_HALF + CHUTE_SIZE * 0.5 + 0.2, FIELD_HALF - CHUTE_SIZE * 0.5 - 0.2
)
## 取り出し口のまわりの仕切り。転がった景品が勝手に落ちないように。
const GUARD_HEIGHT := 0.8
## 爪の付け根の高さ。待つときと、下りきったとき。
const CLAW_TOP := FLOOR_TOP + 7.0
const CLAW_BOTTOM := FLOOR_TOP + CraneClaw.GRAB_HEIGHT
## 並べる景品の数。全部取られたら並べ直す。
const STOCK := 6

var run := CraneRun.new()
## いまの段階のボタンが押されているか。操作側(店のキー)が毎フレーム入れる。
var held := false
var wallet: PlayerWallet

var _claw: CraneClaw
var _rng := RandomNumberGenerator.new()


static func create(player_wallet: PlayerWallet) -> CraneMachine:
	var machine := CraneMachine.new()
	machine.name = "CraneMachine"
	machine.wallet = player_wallet
	return machine


## 段階と進み具合から、爪の付け根の高さ。
static func claw_height(phase: int, progress: float) -> float:
	match phase:
		CraneRun.Phase.DROP:
			return lerpf(CLAW_TOP, CLAW_BOTTOM, progress)
		CraneRun.Phase.GRAB:
			return CLAW_BOTTOM
		CraneRun.Phase.LIFT:
			return lerpf(CLAW_BOTTOM, CLAW_TOP, progress)
	return CLAW_TOP


## 段階と進み具合から、爪の閉じ具合(0 が開き、1 が閉じ)。
static func claw_closure(phase: int, progress: float) -> float:
	match phase:
		CraneRun.Phase.GRAB:
			return progress
		CraneRun.Phase.LIFT, CraneRun.Phase.CARRY:
			return 1.0
		CraneRun.Phase.RELEASE:
			return 1.0 - progress
	return 0.0


## 100 円を払って始める。
func start() -> bool:
	return run.start(wallet)


func chute_center() -> Vector3:
	return Vector3(CHUTE_CENTER.x, FLOOR_TOP, CHUTE_CENTER.y)


func prizes() -> Array[CranePrize]:
	var result: Array[CranePrize] = []
	for child in get_children():
		if child is CranePrize and not child.is_queued_for_deletion():
			result.append(child)
	return result


func prize_count() -> int:
	return prizes().size()


## 景品が取れた。取り出し口から消し、空になったら並べ直す。
func take(prize: CranePrize) -> void:
	if prize.is_queued_for_deletion():
		return
	prize.queue_free()
	prize_won.emit(CranePrize.ID)
	if prize_count() == 0:
		_restock()


func _ready() -> void:
	_rng.seed = 7302
	_build_cabinet()
	_build_chute()
	_claw = CraneClaw.create()
	_claw.position = _claw_position()
	add_child(_claw)
	_restock()


func _physics_process(delta: float) -> void:
	run.tick(delta, held)
	_claw.position = _claw_position()
	_claw.set_closure(claw_closure(run.phase, run.progress()))


func _claw_position() -> Vector3:
	return Vector3(
		CHUTE_CENTER.x + run.claw.x,
		claw_height(run.phase, run.progress()),
		CHUTE_CENTER.y - run.claw.y
	)


## 奥の広いところに、少しずつずらして並べる。
func _restock() -> void:
	for index in STOCK:
		var prize := CranePrize.create()
		var column := index % 3
		var row := index / 3
		prize.position = Vector3(
			-1.0 + column * 2.0 + _rng.randf_range(-0.3, 0.3),
			FLOOR_TOP + CranePrize.RADIUS + 0.05,
			-2.6 + row * 2.0 + _rng.randf_range(-0.3, 0.3)
		)
		add_child(prize)


func _build_cabinet() -> void:
	# 下の箱。中は見えない。
	_add_box(
		Vector3(CABINET_WIDTH, FLOOR_TOP, CABINET_WIDTH),
		Vector3(0.0, FLOOR_TOP * 0.5, 0.0),
		false,
		_paint(Color(0.85, 0.12, 0.35))
	)
	# 景品の床。取り出し口の穴を角に開けるので 2 枚に分ける。
	var hole_back := CHUTE_CENTER.y - CHUTE_SIZE * 0.5
	var hole_right := CHUTE_CENTER.x + CHUTE_SIZE * 0.5
	var floor_paint := _paint(Color(0.9, 0.9, 0.95))
	_add_box(
		Vector3(FIELD_HALF * 2.0, 0.2, hole_back + FIELD_HALF),
		Vector3(0.0, FLOOR_TOP - 0.1, (hole_back - FIELD_HALF) * 0.5),
		true,
		floor_paint
	)
	_add_box(
		Vector3(FIELD_HALF - hole_right, 0.2, FIELD_HALF - hole_back),
		Vector3((hole_right + FIELD_HALF) * 0.5, FLOOR_TOP - 0.1, (hole_back + FIELD_HALF) * 0.5),
		true,
		floor_paint
	)
	# 取り出し口の仕切り。穴の奥と右に立てる。
	var clear := _glass()
	_add_box(
		Vector3(CHUTE_SIZE, GUARD_HEIGHT, 0.1),
		Vector3(CHUTE_CENTER.x, FLOOR_TOP + GUARD_HEIGHT * 0.5, hole_back),
		true,
		clear
	)
	_add_box(
		Vector3(0.1, GUARD_HEIGHT, CHUTE_SIZE),
		Vector3(hole_right, FLOOR_TOP + GUARD_HEIGHT * 0.5, CHUTE_CENTER.y),
		true,
		clear
	)
	# 値段の札。前面の上。
	var price := Label3D.new()
	price.name = "PriceTag"
	price.text = "1回 %d円" % CraneRun.PRICE_YEN
	price.font_size = 96
	price.pixel_size = 0.01
	price.position = Vector3(0.0, CABINET_HEIGHT + 0.8, FIELD_HALF)
	add_child(price)
	# ガラスの壁。
	var wall_height := CABINET_HEIGHT - FLOOR_TOP
	var wall_y := FLOOR_TOP + wall_height * 0.5
	for side in [-1.0, 1.0]:
		_add_box(
			Vector3(0.1, wall_height, FIELD_HALF * 2.0),
			Vector3(side * FIELD_HALF, wall_y, 0.0),
			true,
			clear
		)
		_add_box(
			Vector3(FIELD_HALF * 2.0, wall_height, 0.1),
			Vector3(0.0, wall_y, side * FIELD_HALF),
			true,
			clear
		)


## 穴の下の受け口。景品がここに入ったら取れた。
func _build_chute() -> void:
	var area := Area3D.new()
	area.name = "Chute"
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.PRIZE
	var box := BoxShape3D.new()
	box.size = Vector3(CHUTE_SIZE, 1.0, CHUTE_SIZE)
	var shape := CollisionShape3D.new()
	shape.shape = box
	area.add_child(shape)
	area.position = Vector3(CHUTE_CENTER.x, FLOOR_TOP - 1.5, CHUTE_CENTER.y)
	area.body_entered.connect(
		func(body: Node3D) -> void:
			if body is CranePrize:
				take(body)
	)
	add_child(area)


func _add_box(size: Vector3, center: Vector3, solid: bool, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.position = center
	add_child(visual)
	if not solid:
		return
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.FIELD
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	body.position = center
	add_child(body)


func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


func _glass() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.9, 1.0, 0.12)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.05
	return material
