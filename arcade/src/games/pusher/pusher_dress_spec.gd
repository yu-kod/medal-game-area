class_name PusherDressSpec
extends RefCounted

## 筐体の見た目だけの部品の寸法。座標系は PusherSpec と同じ(10 倍スケール、+z が手前)。
##
## 実機のサテライト(島の 1 席)の構成に合わせてある。
##   ガラスの箱    ほぼ全幅。両脇は光る柱だけ
##   棚            盤面の両脇。印刷パネルと飾りが載る。下は横穴の回収路
##   操作台        受け皿の両脇。投入口とボタン。縁に LED
##   看板          ガラスの上に張り出した内照パネル
## 当たり判定に関わる寸法はここに置かない。それは PusherSpec の担当。

## 樹脂の外装の角。実物で 10mm 前後。
const BODY_RADIUS := 0.12

# --- ガラスの柱 ---

const POST_WIDTH := PusherSpec.CABINET_HALF_WIDTH - PusherSpec.GLASS_OPENING_HALF_WIDTH
const POST_DEPTH := 0.36

# --- 盤面の両脇の棚 ---

## 側壁(厚み 0.2)のすぐ外から。側壁の上端の LED は隠さない。
const SIDE_DECK_X_INNER := PusherSpec.WALL_X_INNER + 0.21
const SIDE_DECK_X_OUTER := PusherSpec.CABINET_HALF_WIDTH - 0.07
const SIDE_DECK_THICKNESS := 0.14
## ガラスとのあいだに残す隙間。
const SIDE_DECK_FRONT_GAP := 0.12

# --- 棚の奥の飾り ---

const ORNAMENT_HEIGHT := 1.75
const ORNAMENT_Z := PusherSpec.DECK_Z_FRONT + 0.95

# --- 操作台 ---

const CONSOLE_Y_BOTTOM := -1.70
## 筐体の外へわずかに張り出させる。縁が本体の影になると厚みが見えない。
const CONSOLE_OVERHANG := 0.10
## 受け皿の手前の渡し。受け皿の縁(床から 20mm)より少し高い。
const CONSOLE_RAIL_Y_TOP := -1.05
## 投入ユニット。
const SLOT_UNIT_SIZE := Vector3(0.78, 0.56, 1.0)
const BUTTON_RADIUS := 0.27

# --- 看板 ---

const MARQUEE_Y_BOTTOM := 6.05
const MARQUEE_Y_TOP := 8.15
const MARQUEE_DEPTH := 0.95
const MARQUEE_FRAME := 0.14

# --- LED ---

const LED_RADIUS := 0.035
const LED_PITCH := 0.16


## 棚。side は -1 が左、+1 が右。
static func side_deck_box(side: float) -> AABB:
	var width := SIDE_DECK_X_OUTER - SIDE_DECK_X_INNER
	return AABB(
		Vector3(
			SIDE_DECK_X_INNER if side > 0.0 else -SIDE_DECK_X_OUTER,
			PusherSpec.WALL_TOP_Y,
			PusherSpec.BACKBOARD_Z
		),
		Vector3(
			width,
			SIDE_DECK_THICKNESS,
			PusherSpec.GLASS_Z - SIDE_DECK_FRONT_GAP - PusherSpec.BACKBOARD_Z
		)
	)


## 操作台の片側。受け皿の側壁の外から筐体の端まで。上面は PusherSpec.GLASS_Y_BOTTOM。
static func console_pod_box(side: float) -> AABB:
	var x_inner := PusherSpec.TRAY_HALF_WIDTH + PusherSpec.TRAY_WALL_THICKNESS
	var x_outer := PusherSpec.CABINET_HALF_WIDTH + CONSOLE_OVERHANG
	return AABB(
		Vector3(
			x_inner if side > 0.0 else -x_outer, CONSOLE_Y_BOTTOM, PusherSpec.GLASS_Z - POST_DEPTH
		),
		Vector3(
			x_outer - x_inner,
			PusherSpec.GLASS_Y_BOTTOM - CONSOLE_Y_BOTTOM,
			PusherSpec.CABINET_Z_FRONT + CONSOLE_OVERHANG - PusherSpec.GLASS_Z + POST_DEPTH
		)
	)


## 受け皿の手前の渡し。左右の操作台をつなぐ。手をかける所。
static func console_rail_box() -> AABB:
	var z_back := PusherSpec.TRAY_Z_FRONT + PusherSpec.TRAY_WALL_THICKNESS
	var half := PusherSpec.TRAY_HALF_WIDTH + 0.10
	return AABB(
		Vector3(-half, CONSOLE_Y_BOTTOM, z_back),
		Vector3(
			half * 2.0,
			CONSOLE_RAIL_Y_TOP - CONSOLE_Y_BOTTOM,
			PusherSpec.CABINET_Z_FRONT + CONSOLE_OVERHANG - z_back
		)
	)


static func marquee_box() -> AABB:
	var half := PusherSpec.CABINET_HALF_WIDTH + CONSOLE_OVERHANG
	return AABB(
		Vector3(-half, MARQUEE_Y_BOTTOM, PusherSpec.GLASS_Z - 0.10),
		Vector3(half * 2.0, MARQUEE_Y_TOP - MARQUEE_Y_BOTTOM, MARQUEE_DEPTH)
	)


## 投入ユニットの中心。操作台の奥、受け皿寄り。
static func slot_unit_center(side: float) -> Vector3:
	return Vector3(
		side * (PusherSpec.TRAY_HALF_WIDTH + 0.62),
		PusherSpec.GLASS_Y_BOTTOM + SLOT_UNIT_SIZE.y * 0.5 - 0.06,
		PusherSpec.GLASS_Z + 0.75
	)


## ボタンの中心。投入ユニットの手前。
static func button_center(side: float) -> Vector3:
	return Vector3(
		side * (PusherSpec.TRAY_HALF_WIDTH + 0.62),
		PusherSpec.GLASS_Y_BOTTOM,
		PusherSpec.CABINET_Z_FRONT - 0.42
	)


## from から to まで、両端を含めておよそ pitch 間隔に並べた点。
static func led_points(from: Vector3, to: Vector3, pitch: float) -> PackedVector3Array:
	var steps := maxi(1, roundi(from.distance_to(to) / pitch))
	var out := PackedVector3Array()
	for i in steps + 1:
		out.append(from.lerp(to, float(i) / steps))
	return out
