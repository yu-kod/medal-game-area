class_name PropModels
extends RefCounted

## 持ち込んだ 3D モデル(.glb)を実寸で置くためのヘルパ。
##
## PropBuilder が箱を積むのに対して、こちらは見た目だけのモデルを置く。
## 当たり判定は持たせない。台の寸法は実測で決めた箱のほうが正で、
## モデルはその上に被せる飾りにとどめる。
##
## モデルは Tripo で生成した。書き出しは EXT_meshopt_compression 付きで
## Godot が素では読めないので、展開したものを assets/models に置いている。

## プッシャー席の前の丸椅子。
const STOOL := "res://assets/models/arcade_stool.glb"
## 通路の両脇と奥に並ぶ、隣の台(アーケード筐体)。
const CABINET := "res://assets/models/arcade_cabinet.glb"
## 店の壁際のメダル貸機。
const LENDER := "res://assets/models/medal_lender.glb"
## 受け皿の脇に置くメダルカップ。
const CUP := "res://assets/models/medal_cup.glb"
## プッシャー筐体の受け皿より下の前面パネル。
const FRONT_PANEL := "res://assets/models/pusher_front_panel.glb"
## 島の中央塔の冠に載せる金のメダルの飾り。
const TOWER_TOPPER := "res://assets/models/tower_topper.glb"
## 貸機の隣のメダル計数機。
const COUNTER := "res://assets/models/medal_counter.glb"
## プッシャー筐体のガラスの左右のパネル。
const GLASS_SIDE_PANEL := "res://assets/models/pusher_glass_side_panel.glb"
## メダル 1 枚。MedalGeometry が描画メッシュとマテリアルをここから取る。
const BACKBOARD_CREST := "res://assets/models/backboard_crest.glb"
const MEDAL := "res://assets/models/medal.glb"

## Tripo は前面を +X に向けて書き出す。この座標系では台の前は +Z なので、
## Y 軸まわりに -90° 回して前を揃える。
const TRIPO_FRONT_YAW := -PI * 0.5


## scene を高さ height に等倍で拡縮し、底が at に来るように立てる。
## 元のモデルの大きさや原点の位置には依存しない。
static func place(
	parent: Node3D, node_name: String, scene: PackedScene, height: float, at: Vector3, yaw := 0.0
) -> Node3D:
	var model := scene.instantiate() as Node3D
	model.name = node_name
	var raw := bounds(model)
	var factor := height / raw.size.y
	model.basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * factor)
	model.position = at - Vector3(0.0, raw.position.y * factor, 0.0)
	parent.add_child(model)
	return model


## scene を yaw だけ回してから、親から見た箱 target にぴったり収まるよう軸ごとに拡縮する。
## 縦横比は保たない。既存の箱の面に板状のモデルを被せるときに使う。
## mirror を立てると X を反転した鏡像にする。左右で対になる板を 1 つのモデルから作る用。
static func fit(
	parent: Node3D, node_name: String, scene: PackedScene, target: AABB, yaw := 0.0, mirror := false
) -> Node3D:
	var model := scene.instantiate() as Node3D
	model.name = node_name
	var turn := Basis(Vector3.UP, yaw)
	if mirror:
		turn = Basis.from_scale(Vector3(-1.0, 1.0, 1.0)) * turn
	model.basis = turn
	var raw := bounds(model)
	var factor := target.size / raw.size
	model.basis = Basis.from_scale(factor) * turn
	model.position = target.position - raw.position * factor
	parent.add_child(model)
	return model


## root 配下のメッシュをすべて包む箱。root の親から見た座標で返す。
## ツリーに入っていなくても使えるよう、変換は自前で辿る。
static func bounds(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var visual := node as MeshInstance3D
		var box := _transform_within(visual, root) * visual.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return root.transform * result


static func _transform_within(node: Node3D, root: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var current := node
	while current != root and current != null:
		xform = current.transform * xform
		current = current.get_parent() as Node3D
	return xform
