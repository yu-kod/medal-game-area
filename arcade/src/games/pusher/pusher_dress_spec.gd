class_name PusherDressSpec
extends RefCounted

## 筐体の見た目だけの部品の寸法。座標系は PusherSpec と同じ(10 倍スケール、+z が手前)。
##
## 実機のサテライト(島の 1 席)の写真と比べて決めた。根拠は docs/cabinet-look-design.md。
##   画面          盤とほぼ同じ幅。両脇に光る柱、上に席の札
##   側面パネル    盤の両脇から外へ、斜めに立ち上がる箔の印刷。画面へ向かってすぼまる
##   光の筒        盤の両脇のへりを、奥から手前へ流れる
##   手前          曲げたステンレスの受けと、中央の光る押し板
## 当たり判定に関わる寸法はここに置かない。それは PusherSpec の担当。

## 外装の角。実物で 10mm 前後。
const BODY_RADIUS := 0.12

# --- ガラスの柱 ---

const POST_WIDTH := PusherSpec.CABINET_HALF_WIDTH - PusherSpec.GLASS_OPENING_HALF_WIDTH
const POST_DEPTH := 0.36
## ガラスの下端の框。盤の前端を見下ろす視線(VIEW_EYE)を遮らない高さまで。
const SILL_Y_TOP := 0.10

# --- 画面の両脇の光る柱 ---

const COLUMN_X_INNER := PusherSpec.SCREEN_HALF_WIDTH + PusherSpec.SCREEN_BEZEL_MARGIN + 0.05
const COLUMN_WIDTH := 0.46

# --- 席の札 ---

const SIGN_SIZE := Vector2(3.9, 1.05)
const SIGN_Y_BOTTOM := PusherSpec.SCREEN_Y_TOP + 0.14

# --- 盤の両脇 ---

## 側壁(厚み 0.2)のすぐ外から。横穴の回収路をこのパネルが隠す。
const PANEL_X_INNER := PusherSpec.WALL_X_INNER + 0.21
const TUBE_RADIUS := 0.085

# --- 操作台 ---

const CONSOLE_Y_BOTTOM := -1.70
## 筐体の外へわずかに張り出させる。縁が本体の影になると厚みが見えない。
const CONSOLE_OVERHANG := 0.10
## 受け皿の手前の渡し。受け皿の縁(床から 20mm)より少し高い。
const CONSOLE_RAIL_Y_TOP := -1.05
## 投入ユニット。
const SLOT_UNIT_SIZE := Vector3(0.78, 0.56, 1.0)
const BUTTON_RADIUS := 0.27
const PUSH_PLATE_SIZE := Vector2(1.7, 0.85)

# --- 看板 ---

const MARQUEE_Y_BOTTOM := 6.05
const MARQUEE_Y_TOP := 8.15
## 上端が手前へ出る量。見上げる客のほうへ絵を向ける。
const MARQUEE_LEAN := 0.95

# --- LED ---

const LED_RADIUS := 0.022
const LED_PITCH := 0.10


## 盤の脇の箔パネルの 4 隅。奥の下、手前の下、手前の上、奥の上の順。
## 手前はガラスの柱まで開き、奥は光る柱の外でそろう。
static func side_panel(side: float) -> PackedVector3Array:
	var base := PusherSpec.WALL_TOP_Y + 0.02
	var back := PusherSpec.BACKBOARD_Z + 0.03
	var front := PusherSpec.GLASS_Z - 0.10
	var top_x := PusherSpec.CABINET_HALF_WIDTH - 0.12
	return PackedVector3Array(
		[
			Vector3(side * (PANEL_X_INNER + 0.34), base, back),
			Vector3(side * PANEL_X_INNER, base, front),
			Vector3(side * top_x, base + 1.35, front),
			Vector3(side * top_x, base + 2.75, back),
		]
	)


## 盤の脇のへりを流れる光の筒の通り道。画面の脇から弧を描いて手前の框へ降りる。
static func side_tube(side: float) -> PackedVector3Array:
	var y := PusherSpec.WALL_TOP_Y
	return TubeMesh.bend(
		Vector3(side * 2.42, y + 0.55, PusherSpec.BACKBOARD_Z + 0.35),
		Vector3(side * 2.36, y + 0.75, -0.6),
		Vector3(side * 2.16, y + 0.12, PusherSpec.GLASS_Z - 0.14)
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
