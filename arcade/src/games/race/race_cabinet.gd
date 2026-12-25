class_name RaceCabinet
extends RefCounted

## メダル競馬の筐体。見た目だけで、遊ぶ画面は RacePanel。
##
## 実機の競馬ゲームは、奥に大きな画面、手前に横並びのベット卓という大型機。
## 店が空けてある場所(ArcadeRoom.race_bounds)に収める。素材はプッシャーと揃える。

const ART_SCREEN := "res://assets/textures/cabinet/race_screen.jpg"
const ART_MARQUEE := "res://assets/textures/cabinet/race_marquee.jpg"
const ART_FRONT := "res://assets/textures/cabinet/crest.jpg"

## 画面の大きさと縦横比。絵(2048 x 1056)に合わせる。
const SCREEN_HALF_WIDTH := 6.8
const SCREEN_ASPECT := 2048.0 / 1056.0
## 看板の絵(2048 x 384)。
const MARQUEE_HALF_WIDTH := 5.3
const MARQUEE_ASPECT := 2048.0 / 384.0
## 奥の壁(画面の付く面)の厚み。残りがベット卓の奥行きになる。
const WALL_DEPTH := 2.2
const DESK_Y_BOTTOM := 4.3
const DESK_Y_TOP := 5.2
## 卓に並ぶ席の数。
const SEATS := 5
const LED_PITCH := 0.30
const LED_RADIUS := 0.07


## 店の奥(-z)を向けて place に建てる。
static func build(parent: Node3D, place: AABB) -> void:
	var root := Node3D.new()
	root.name = "RaceCabinet"
	# 自分の座標では +z が前、原点は背面の足元の中央。
	root.transform = Transform3D(
		Basis(Vector3.UP, PI), Vector3(place.get_center().x, place.position.y, place.end.z)
	)
	parent.add_child(root)

	var half := place.size.x * 0.5
	_build_body(root, half, place.size)
	_build_screen(root, place.size.y * ArcadeRoom.VIEW_AIM)
	_build_marquee(root, place.size.y)
	_build_desk(root, half, place.size.z)


static func _build_body(root: Node3D, half: float, size: Vector3) -> void:
	var shell := SurfacePalette.cabinet_frame()
	PropBuilder.decor_rounded(
		root,
		"Wall",
		AABB(Vector3(-half, 0.0, 0.0), Vector3(half * 2.0, size.y - 2.4, WALL_DEPTH)),
		0.25,
		shell
	)
	# 卓の下。足元は引っ込める。
	PropBuilder.decor_rounded(
		root,
		"DeskBody",
		AABB(
			Vector3(-half + 0.2, 0.7, WALL_DEPTH - 0.2),
			Vector3(half * 2.0 - 0.4, DESK_Y_BOTTOM - 0.7, size.z - WALL_DEPTH - 0.3)
		),
		0.12,
		shell
	)
	PropBuilder.framed_art(
		root,
		"DeskArt",
		Vector2(-5.2, 1.0),
		Vector2(5.2, DESK_Y_BOTTOM - 0.3),
		size.z - 0.5,
		SurfacePalette.art(ART_FRONT, 0.35),
		0.14
	)


static func _build_screen(root: Node3D, center_y: float) -> void:
	var half_height := SCREEN_HALF_WIDTH / SCREEN_ASPECT
	var low := Vector2(-SCREEN_HALF_WIDTH, center_y - half_height)
	var high := Vector2(SCREEN_HALF_WIDTH, center_y + half_height)
	PropBuilder.framed_art(
		root, "RaceScreen", low, high, WALL_DEPTH, SurfacePalette.art(ART_SCREEN, 0.7), 0.24
	)
	_led_frame(root, "ScreenLeds", low, high, 0.12, WALL_DEPTH + 0.2)


static func _build_marquee(root: Node3D, top: float) -> void:
	var half_height := MARQUEE_HALF_WIDTH / MARQUEE_ASPECT
	var pad := 0.34
	var low := Vector2(-MARQUEE_HALF_WIDTH, top - pad - half_height * 2.0)
	var high := Vector2(MARQUEE_HALF_WIDTH, top - pad)
	var front := WALL_DEPTH + 0.5
	PropBuilder.decor_rounded(
		root,
		"Marquee",
		AABB(
			Vector3(low.x - pad, low.y - pad, 0.3),
			Vector3(high.x - low.x + pad * 2.0, high.y - low.y + pad * 2.0, front - 0.3)
		),
		0.25,
		SurfacePalette.cabinet_frame()
	)
	PropBuilder.framed_art(
		root, "MarqueeArt", low, high, front, SurfacePalette.art(ART_MARQUEE, 1.0), 0.16
	)
	_led_frame(root, "MarqueeLeds", low, high, 0.08, front + 0.13)


## ベット卓。席ごとに投入口とボタンを並べる。
static func _build_desk(root: Node3D, half: float, depth: float) -> void:
	PropBuilder.decor_rounded(
		root,
		"Desk",
		AABB(
			Vector3(-half, DESK_Y_BOTTOM, 0.4),
			Vector3(half * 2.0, DESK_Y_TOP - DESK_Y_BOTTOM, depth - 0.45)
		),
		0.25,
		SurfacePalette.cabinet_frame()
	)
	PropBuilder.beads(
		root,
		"DeskLeds",
		PusherDressSpec.led_points(
			Vector3(-half + 0.3, DESK_Y_BOTTOM + 0.35, depth - 0.07),
			Vector3(half - 0.3, DESK_Y_BOTTOM + 0.35, depth - 0.07),
			LED_PITCH
		),
		LED_RADIUS,
		SurfacePalette.led_chase()
	)
	var z := (WALL_DEPTH + depth) * 0.5
	for seat in SEATS:
		var x := lerpf(-half + 1.8, half - 1.8, float(seat) / (SEATS - 1))
		PropBuilder.decor_rounded(
			root,
			"SeatPlate%d" % seat,
			AABB(Vector3(x - 1.1, DESK_Y_TOP - 0.05, z - 0.5), Vector3(2.2, 0.12, 1.0)),
			0.06,
			SurfacePalette.gold()
		)
		PusherDress.build_button(root, "%d" % seat, Vector3(x + 0.5, DESK_Y_TOP + 0.06, z))
		PropBuilder.decor_rounded(
			root,
			"SeatSlot%d" % seat,
			AABB(Vector3(x - 0.6, DESK_Y_TOP + 0.05, z - 0.25), Vector3(0.08, 0.04, 0.5)),
			0.02,
			SurfacePalette.screen_bezel()
		)

	# 卓を照らす灯り。看板の下から落とす。
	var lamp := SpotLight3D.new()
	lamp.name = "DeskLamp"
	lamp.position = Vector3(0.0, 13.0, depth + 1.0)
	lamp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	lamp.light_color = Color(1.0, 0.93, 0.82)
	lamp.light_energy = 2.5
	lamp.light_specular = 0.0
	lamp.spot_range = 16.0
	lamp.spot_angle = 50.0
	lamp.shadow_enabled = false
	root.add_child(lamp)


## 額の上に LED を一周させる。
static func _led_frame(
	root: Node3D, label: String, low: Vector2, high: Vector2, out: float, z: float
) -> void:
	var corners: Array[Vector3] = [
		Vector3(low.x - out, low.y - out, z),
		Vector3(low.x - out, high.y + out, z),
		Vector3(high.x + out, high.y + out, z),
		Vector3(high.x + out, low.y - out, z),
	]
	var points := PackedVector3Array()
	for i in 4:
		points.append_array(PusherDressSpec.led_points(corners[i], corners[(i + 1) % 4], LED_PITCH))
	PropBuilder.beads(root, label, points, LED_RADIUS, SurfacePalette.led_chase())
