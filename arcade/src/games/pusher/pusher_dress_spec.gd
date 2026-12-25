class_name PusherDressSpec
extends RefCounted

## 筐体の見た目だけの部品の寸法。座標系は PusherSpec と同じ(10 倍スケール、+z が手前)。
##
## 実機のサテライト(島の 1 席)の写真と比べて決めた。部品表は docs/cabinet-parts.md。
##   画面          盤とほぼ同じ幅。両脇に光る柱、上に席の札
##   脇の台        側壁の上端から外へ、折り曲げた 1 枚の鏡面の板。透明のガードと光る棒が載る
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

## 板金の厚み。実物で 2mm。
const SHEET := 0.02
const BENCH_Z_FRONT := PusherSpec.GLASS_Z - 0.10
## 透明のガードを立てる位置。側壁の上の折り返しの外寄り。
const GUARD_X := PusherSpec.WALL_X_INNER + 0.19
const TUBE_RADIUS := 0.095
## 光る棒の中心。斜面の座標(上る向き、面からの高さ)。
const ROD_AT := Vector2(0.34, 0.20)
const PUNCH_HALF := Vector2(1.20, 0.68)
const FOIL_HALF := Vector2(1.12, 0.66)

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


## 盤の脇の台の断面。側壁の上端 → 折り返し → 斜面 → 外側の棚。1 枚の板を 3 回曲げる。
static func bench_profile(side: float) -> PackedVector2Array:
	var top := PusherSpec.WALL_TOP_Y + 0.02
	var x := PusherSpec.WALL_X_INNER
	return PackedVector2Array(
		[
			Vector2(side * (x + 0.03), top - 0.16),
			Vector2(side * (x + 0.03), top),
			Vector2(side * (x + 0.26), top),
			Vector2(side * 3.40, top + 0.86),
			Vector2(side * 3.66, top + 0.86),
		]
	)


## 台の手前の端を塞ぐ板の輪郭。上辺は台の断面に沿う。反時計回り。
static func fascia_outline(side: float) -> PackedVector2Array:
	var bench := bench_profile(1.0)
	var out := PackedVector2Array(
		[
			Vector2(bench[1].x, PusherSpec.GLASS_Y_BOTTOM - 0.1),
			Vector2(bench[4].x, PusherSpec.GLASS_Y_BOTTOM - 0.1),
			bench[4],
			bench[3],
			bench[2],
			bench[1],
		]
	)
	if side < 0.0:
		for i in out.size():
			out[i].x = -out[i].x
		out.reverse()
	return out


## 光る棒の通り道。手前から台に沿ってまっすぐ奥へ行き、画面の脇で上へ曲がる。
static func side_tube(side: float) -> PackedVector3Array:
	var bench := bench_profile(side)
	var up := (bench[3] - bench[2]).normalized()
	var at := bench[2] + up * ROD_AT.x + Vector2(-up.y, up.x) * side * ROD_AT.y
	var path := PackedVector3Array([Vector3(at.x, at.y, BENCH_Z_FRONT - 0.18)])
	path.append_array(
		TubeMesh.bend(
			Vector3(at.x, at.y, -1.9),
			Vector3(at.x, at.y, -3.0),
			Vector3(at.x + side * 0.25, at.y + 1.3, -3.05)
		)
	)
	return path


## 光る棒を押さえる帯の断面(斜面の座標)。両足を台に留める。
static func strap_profile() -> PackedVector2Array:
	var grip := TUBE_RADIUS + SHEET * 0.5
	var top := ROD_AT.y + grip
	var x := ROD_AT.x
	return PackedVector2Array(
		[
			Vector2(x - grip - 0.16, SHEET),
			Vector2(x - grip, SHEET),
			Vector2(x - grip, top),
			Vector2(x + grip, top),
			Vector2(x + grip, SHEET),
			Vector2(x + grip + 0.16, SHEET),
		]
	)


## 透明のガードの輪郭。x が奥行き(台の z)、y が台の面からの高さ。手前は丸く落とす。
static func guard_outline() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-2.45, 0.0), Vector2(1.55, 0.0), Vector2(1.55, 0.18)])
	for i in 9:
		var angle := PI * 0.5 * i / 8.0
		out.append(Vector2(0.65 + 0.9 * cos(angle), 0.18 + 0.50 * sin(angle)))
	out.append_array([Vector2(-2.25, 0.68), Vector2(-2.45, 0.48)])
	# 角と弧の始まりが重なる点を 1 つにする。
	out.remove_at(2)
	return out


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
