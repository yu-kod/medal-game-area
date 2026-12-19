class_name CraneClaw
extends Node3D

## クレーンの 3 本爪(#70)。
##
## 爪は動く機構(AnimatableBody3D)。閉じると景品の下へ回り込み、下から抱えて持ち上げる。
## 挟む力で持つ形にしないのは、動く機構で剛体を締めつけると Jolt が押し出して暴れるから。
## 実機の 3 本爪も、ぬいぐるみは爪に「乗せて」運ぶことが多い。
##
## 原点は爪の付け根(ハブ)。上下・前後左右の移動は親が position を動かす。
##
## AnimatableBody3D は自分の変換が変わったときしか動きを物理へ渡さない。親を動かしても
## 爪は物理の上では止まったままになり、景品を素通りする。なので爪の体は top_level にして、
## 物理フレームごとに「本来いるべき位置」(目印の Node3D)へ自分で合わせる。

## 爪の付け根の、中心からの距離。景品(CranePrize.RADIUS)より外に置き、爪の軸は景品の脇を通す。
const HINGE_RADIUS := 0.65
const PRONG_LENGTH := 1.2
const PRONG_THICKNESS := 0.12
## 爪先で内へ折れた鉤の長さ。景品の下へ回り込むのはこの鉤。
const HOOK_LENGTH := 0.4
## 開いたとき外へ、閉じたとき内へ倒れる角度。
const OPEN_DEG := 25.0
const CLOSED_DEG := 5.0
## 開いたときの爪先の、中心からの距離。これより外の景品には触れない。
const OPEN_REACH := HINGE_RADIUS + PRONG_LENGTH * 0.4226  # sin(25°)
## 下りきったときの、ハブの床からの高さ。閉じた鉤が景品の中心より下へ回り込む高さ。
const GRAB_HEIGHT := 1.4

var _pivots: Array[Node3D] = []
## 物理の体と、その体がいるべき位置の目印。
var _bodies: Array[AnimatableBody3D] = []
var _marks: Array[Node3D] = []


static func create() -> CraneClaw:
	var claw := CraneClaw.new()
	claw.name = "CraneClaw"
	claw._build()
	return claw


## 0 が開ききり、1 が閉じきり。
func set_closure(closure: float) -> void:
	var tilt := deg_to_rad(lerpf(-OPEN_DEG, CLOSED_DEG, clampf(closure, 0.0, 1.0)))
	for pivot in _pivots:
		pivot.basis = Basis(Vector3.RIGHT, tilt)


func _physics_process(_delta: float) -> void:
	for index in _bodies.size():
		_bodies[index].global_transform = _marks[index].global_transform


## 体は、置き場所が決まってからツリーに入れる。先に入れると原点で物理に登録され、
## 次の物理フレームで原点から一気に動いた扱いになって、周りの景品を弾き飛ばす。
func _ready() -> void:
	for index in _bodies.size():
		_bodies[index].transform = _marks[index].global_transform
		_marks[index].add_child(_bodies[index])


func _build() -> void:
	_attach(
		self, _body(Vector3(HINGE_RADIUS * 2.2, 0.3, HINGE_RADIUS * 2.2)), Vector3(0.0, 0.15, 0.0)
	)
	for index in 3:
		var arm := Node3D.new()
		arm.basis = Basis(Vector3.UP, TAU * index / 3.0)
		add_child(arm)
		var pivot := Node3D.new()
		pivot.position = Vector3(0.0, 0.0, HINGE_RADIUS)
		arm.add_child(pivot)
		var prong := _body(Vector3(PRONG_THICKNESS, PRONG_LENGTH, PRONG_THICKNESS))
		_attach(pivot, prong, Vector3(0.0, -PRONG_LENGTH * 0.5, 0.0))
		var hook := _body(Vector3(PRONG_THICKNESS, PRONG_THICKNESS, HOOK_LENGTH))
		_attach(pivot, hook, Vector3(0.0, -PRONG_LENGTH, -HOOK_LENGTH * 0.5))
		_pivots.append(pivot)
	set_closure(0.0)


## 目印を parent の下に置き、体は top_level で同じ場所に添える。
func _attach(parent: Node3D, body: AnimatableBody3D, offset: Vector3) -> void:
	var mark := Node3D.new()
	mark.position = offset
	parent.add_child(mark)
	body.top_level = true
	_bodies.append(body)
	_marks.append(mark)


func _body(size: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = true
	body.collision_layer = PhysicsLayers.MECHANISM
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	body.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	return body
