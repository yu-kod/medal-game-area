class_name ArcadeRoom
extends Node3D

## メダルコーナーの箱。台を置く場所そのもの。
##
## Phase 3 で店内移動と複数台を入れる下地。今は 1 台目のプッシャーが立つ島だけ作る。
## 隣に並ぶ台は、いまはシルエットと光だけのダミー。
## 暗い床に光り物が点在する、という関係を先に作っておくと台の見え方が決まる。

## 床。台のフィールド面(y = 0)が床上 950mm に来る高さ。
## 筐体の PusherSpec.CABINET_Y_BOTTOM と一致させること。ずれると台が浮くか埋まる。
const FLOOR_Y := -9.60
## 天井高 3.2m。ゲームセンターの実際の天井はこのくらい。
const CEILING_Y := 22.0
## 幅 6.8m 奥行 8.1m の島。
const HALF_WIDTH := 34.0
const Z_BACK := -55.0
const Z_FRONT := 26.0

## 1 台ぶんの設置間隔。筐体幅 700mm にわずかな隙間を足した値。
## メダルコーナーの台は隙間なく並んでいる。ここに 2 台目以降が並ぶ。
const BAY_PITCH := 7.4

## 隣の台の全高。実機のアーケード筐体は 1.7〜1.9m。
## 個体ごとに NEIGHBOUR_HEIGHT_SPREAD_DOWN〜UP の幅でばらつかせ、同じ箱の複製に見せない。
const NEIGHBOUR_HEIGHT := 17.5
const NEIGHBOUR_HEIGHT_SPREAD_DOWN := 0.8
## 上振れを 1.8 にすると、等倍拡縮で幅も伸びて隣の台と重なる(arcade_room_test)。
const NEIGHBOUR_HEIGHT_SPREAD_UP := 1.2

## メダル貸機。左右の壁際に 1 台ずつ、壁を背にして店の中を向く。
## 実機は全高 1.7m 前後。
const LENDER_HEIGHT := 17.0
## 壁から機械の中心までの距離。奥行き(約 900mm)の半分に余裕を足した値。
const LENDER_FROM_WALL := 5.2
## 隣の台の列(z = 2)より手前、通路の入口側に置く。
const LENDER_Z := 14.0

## メダル計数機。貸機の隣に並べる。預かりメダル(設計書 8 章)を入れる機械で、今は飾り。
## 実機は全高 1.3m 前後。
const COUNTER_HEIGHT := 13.0
## 貸機の中心からの間隔。貸機と計数機の幅(各 700mm 前後)に隙間を足した値。
const COUNTER_GAP := 8.0

## 隣の台(飾り)の置き場所。プッシャーの島は差し渡し 25 単位ほどあるので、
## 通路を挟んだ両脇に寄せる。奥の列は通路を挟んで背中合わせ。
const NEIGHBOUR_SLOTS: Array[Vector3] = [
	Vector3(-BAY_PITCH * 2.6, 0.0, 2.0),
	Vector3(-BAY_PITCH * 3.6, 0.0, 2.0),
	Vector3(BAY_PITCH * 2.6, 0.0, 2.0),
	Vector3(BAY_PITCH * 3.6, 0.0, 2.0),
	Vector3(-BAY_PITCH * 0.5, 0.0, -34.0),
	Vector3(BAY_PITCH * 0.5, 0.0, -34.0),
	Vector3(-BAY_PITCH * 1.5, 0.0, -34.0),
	Vector3(BAY_PITCH * 1.5, 0.0, -34.0),
]
## 隣の台の音が出る高さ。払い出し口のあたり(床から 1m)。
const NEIGHBOUR_SOUND_HEIGHT := 10.0

# --- 立ち位置(店内移動 #58) ---

## プレイヤーが使う貸機と計数機の側。+1 が右の壁。
const PLAYER_SIDE := 1.0
## 立った人の目線の高さ。床から 1.55m。
const STANDING_EYE := 15.5
## 機械の前面から目までの距離。腕を伸ばしてボタンに届く 0.9m。
const STAND_OFF := 9.0
## 機械のどこを見るか。全高に対する割合。操作面(ボタンや投入口)はこのあたり。
const VIEW_AIM := 0.6

# --- メダル競馬(#88) ---

## 筐体の大きさ。実機の大型機は幅 3m 超だが、通路と台の席を塞がない幅にしてある。
const RACE_SIZE := Vector3(16.0, 16.0, 4.0)
## 店の入口側の壁際、通路の正面。台の席は背中側にあたる。
const RACE_CENTER := Vector3(0.0, FLOOR_Y + 8.0, Z_FRONT - 2.0)

const CARPET := "res://assets/textures/room/carpet.jpg"
## 柄の 1 枚の大きさ。1.6m 角。
const CARPET_REPEAT := 16.0

var _rng := RandomNumberGenerator.new()


static func create() -> ArcadeRoom:
	var room := ArcadeRoom.new()
	room.name = "ArcadeRoom"
	return room


## プレイヤーが遊ぶ台を置く位置。index 0 が正面。
## 2 台目以降を実装するときはここに並べる。
static func bay_origin(index: int) -> Vector3:
	return Vector3(BAY_PITCH * index, 0.0, 0.0)


## 貸機の設置位置。side は -1 が左の壁、+1 が右の壁。
static func lender_origin(side: float) -> Vector3:
	return Vector3(side * (HALF_WIDTH - LENDER_FROM_WALL), FLOOR_Y, LENDER_Z)


## 計数機の設置位置。貸機の隣(手前側)に並べ、向きは貸機と同じ。
static func counter_origin(side: float) -> Vector3:
	return lender_origin(side) + Vector3(0.0, 0.0, COUNTER_GAP)


## 貸機の向き。壁を背にして、店の中央(x = 0)へ前面を向ける。
static func lender_yaw(side: float) -> float:
	return PropModels.TRIPO_FRONT_YAW - side * PI * 0.5


## 貸機の操作面。立ち位置の目線はここを見る。
static func lender_face(side: float) -> Vector3:
	return lender_origin(side) + Vector3(0.0, LENDER_HEIGHT * VIEW_AIM, 0.0)


## 計数機の操作面。
static func counter_face(side: float) -> Vector3:
	return counter_origin(side) + Vector3(0.0, COUNTER_HEIGHT * VIEW_AIM, 0.0)


## 貸機の前に立った目線。機械は店の中央を向いているので、中央側に立つ。
static func lender_view(side: float) -> Transform3D:
	return _standing_view(lender_origin(side), lender_face(side), side)


## 計数機の前に立った目線。
static func counter_view(side: float) -> Transform3D:
	return _standing_view(counter_origin(side), counter_face(side), side)


## 隣の台の音源の位置(環境音 #92)。
static func neighbour_sound_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for slot in NEIGHBOUR_SLOTS:
		spots.append(slot + Vector3(0.0, FLOOR_Y + NEIGHBOUR_SOUND_HEIGHT, 0.0))
	return spots


## メダル競馬の筐体が占める範囲。
static func race_bounds() -> AABB:
	return AABB(RACE_CENTER - RACE_SIZE * 0.5, RACE_SIZE)


## メダル競馬の画面。筐体は店の奥(-z)を向いている。
static func race_face() -> Vector3:
	var box := race_bounds()
	return Vector3(RACE_CENTER.x, FLOOR_Y + RACE_SIZE.y * VIEW_AIM, box.position.z)


## メダル競馬の前に立った目線。
static func race_view() -> Transform3D:
	var face := race_face()
	var eye := Vector3(face.x, FLOOR_Y + STANDING_EYE, face.z - STAND_OFF)
	return Transform3D(Basis.IDENTITY, eye).looking_at(face, Vector3.UP)


static func _standing_view(origin: Vector3, face: Vector3, side: float) -> Transform3D:
	var eye := origin + Vector3(-side * STAND_OFF, STANDING_EYE, 0.0)
	return Transform3D(Basis.IDENTITY, eye).looking_at(face, Vector3.UP)


func _ready() -> void:
	_rng.seed = 4423
	_build_shell()
	_build_ceiling_lights()
	_build_neighbours()
	_build_lenders()
	_build_counters()
	_build_race()


func _build_shell() -> void:
	var depth := Z_FRONT - Z_BACK
	var center_z := (Z_FRONT + Z_BACK) * 0.5

	var carpet := StandardMaterial3D.new()
	# 柄物のカーペット。無地の黒だと床が見えず、台が宙に浮く。
	carpet.albedo_texture = load(CARPET) as Texture2D
	carpet.albedo_color = Color(0.55, 0.55, 0.55)
	carpet.uv1_triplanar = true
	carpet.uv1_world_triplanar = true
	carpet.uv1_scale = Vector3.ONE / CARPET_REPEAT
	carpet.roughness = 0.95
	PropBuilder.static_box(
		self,
		"Floor",
		Vector3(HALF_WIDTH * 2.0, 0.4, depth),
		Vector3(0.0, FLOOR_Y - 0.2, center_z),
		carpet,
		ContactMaterials.carpet()
	)

	var ceiling := StandardMaterial3D.new()
	ceiling.albedo_color = Color(0.12, 0.12, 0.15)
	ceiling.roughness = 0.85
	PropBuilder.decor_box(
		self,
		"Ceiling",
		Vector3(HALF_WIDTH * 2.0, 0.3, depth),
		Vector3(0.0, CEILING_Y + 0.15, center_z),
		ceiling
	)

	var wall := StandardMaterial3D.new()
	wall.albedo_color = Color(0.16, 0.11, 0.24)
	wall.roughness = 0.9
	for side in [-1.0, 1.0]:
		PropBuilder.decor_box(
			self,
			"Wall%s" % ("L" if side < 0.0 else "R"),
			Vector3(0.3, CEILING_Y - FLOOR_Y, depth),
			Vector3(side * HALF_WIDTH, (CEILING_Y + FLOOR_Y) * 0.5, center_z),
			wall
		)
	PropBuilder.decor_box(
		self,
		"WallBack",
		Vector3(HALF_WIDTH * 2.0, CEILING_Y - FLOOR_Y, 0.3),
		Vector3(0.0, (CEILING_Y + FLOOR_Y) * 0.5, Z_BACK),
		wall
	)


## 天井の蛍光灯。設計書 11 章のとおり色温度を混ぜる。
## 店内そのものは暗いままにして、明るいのは台の中だけという関係を守る。
func _build_ceiling_lights() -> void:
	var tube := StandardMaterial3D.new()
	tube.albedo_color = Color(0.6, 0.65, 0.7)
	tube.emission_enabled = true
	tube.emission = Color(0.72, 0.82, 1.0)
	tube.emission_energy_multiplier = 1.6

	for index in 5:
		var z := Z_BACK + 8.0 + index * 16.0
		PropBuilder.decor_box(
			self, "Tube%d" % index, Vector3(48.0, 0.5, 1.4), Vector3(0.0, CEILING_Y - 0.8, z), tube
		)
		var lamp := OmniLight3D.new()
		lamp.name = "CeilingLamp%d" % index
		lamp.position = Vector3(0.0, CEILING_Y - 2.0, z)
		lamp.light_color = Color(0.70, 0.80, 1.0)
		# 天井は床から 30 単位以上あるので、台に届かせるにはこの強さが要る。
		# 弱いと筐体の外装が真っ黒になって、島の形が読めなくなる。
		lamp.light_energy = 16.0
		lamp.omni_range = 46.0
		lamp.shadow_enabled = false
		add_child(lamp)


## 隣に並ぶ台。中身は無く、見た目だけのアーケード筐体(PropModels.CABINET)と看板の光。
## 空間の広がりと、台が「並んでいる場所」であることを出すための背景。
func _build_neighbours() -> void:
	var cabinet_scene := load(PropModels.CABINET) as PackedScene

	var hues := [
		Color(0.20, 0.62, 1.00),
		Color(1.00, 0.30, 0.55),
		Color(0.45, 1.00, 0.55),
		Color(1.00, 0.72, 0.15),
		Color(0.72, 0.42, 1.00),
		Color(0.20, 0.95, 0.90),
	]

	for index in NEIGHBOUR_SLOTS.size():
		var origin: Vector3 = NEIGHBOUR_SLOTS[index]
		var height := (
			NEIGHBOUR_HEIGHT
			+ _rng.randf_range(-NEIGHBOUR_HEIGHT_SPREAD_DOWN, NEIGHBOUR_HEIGHT_SPREAD_UP)
		)
		var cabinet := Node3D.new()
		cabinet.name = "NeighbourCabinet%d" % index
		cabinet.position = origin
		cabinet.rotation_degrees = Vector3(0.0, 180.0 if origin.z < -10.0 else 0.0, 0.0)
		add_child(cabinet)

		PropModels.place(
			cabinet,
			"Body",
			cabinet_scene,
			height,
			Vector3(0.0, FLOOR_Y, 0.0),
			PropModels.TRIPO_FRONT_YAW
		)

		# 看板の色を台ごとに変えて、同じモデルの複製に見えないようにする。
		var hue: Color = hues[index % hues.size()]
		var lamp := OmniLight3D.new()
		lamp.name = "MarqueeLamp"
		lamp.position = Vector3(0.0, FLOOR_Y + height - 1.8, 6.0)
		lamp.light_color = hue
		lamp.light_energy = 3.0
		lamp.omni_range = 14.0
		lamp.shadow_enabled = false
		cabinet.add_child(lamp)


## 壁際のメダル貸機。飾りで、メダル購入の画面とはつながっていない。
func _build_lenders() -> void:
	var scene := load(PropModels.LENDER) as PackedScene
	for side in [-1.0, 1.0]:
		PropModels.place(
			self,
			"MedalLender%s" % ("L" if side < 0.0 else "R"),
			scene,
			LENDER_HEIGHT,
			lender_origin(side),
			lender_yaw(side)
		)


## 貸機の隣のメダル計数機。飾りで、預かりメダルの機能とはつながっていない。
func _build_counters() -> void:
	var scene := load(PropModels.COUNTER) as PackedScene
	for side in [-1.0, 1.0]:
		PropModels.place(
			self,
			"MedalCounter%s" % ("L" if side < 0.0 else "R"),
			scene,
			COUNTER_HEIGHT,
			counter_origin(side),
			lender_yaw(side)
		)


## メダル競馬の筐体(#88)。箱で組む。遊ぶ画面は RacePanel で、ここは見た目だけ。
func _build_race() -> void:
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.10, 0.08, 0.14)
	body.roughness = 0.6
	PropBuilder.static_box(self, "RaceCabinet", RACE_SIZE, RACE_CENTER, body)

	# 芝のコースが光る画面。店内は暗いので、自分で光らせないと見えない。
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color(0.15, 0.55, 0.25)
	turf.emission_enabled = true
	turf.emission = Color(0.2, 0.8, 0.35)
	turf.emission_energy_multiplier = 1.5
	var face := race_face()
	PropBuilder.decor_box(
		self,
		"RaceScreen",
		Vector3(RACE_SIZE.x - 2.0, RACE_SIZE.y * 0.45, 0.1),
		Vector3(face.x, face.y, face.z - 0.06),
		turf
	)
