class_name PusherShell
extends RefCounted

## 筐体の外側 ── 払い出しシュート、受け皿、前面ガラス、台内照明。
##
## メダルが触れるものはここに置く。外装や看板など見た目だけの部品は PusherDress の担当。
##
## 設計書 11 章「リアルさの 9 割は音と光」の光の側。
## 情報は現実の筐体にあるものだけ載せる(設計書 1 章)。説明パネルの類は置かない。

const RAMP_THICKNESS := 0.6


## simulated が false の席は誰も遊んでいない席。影の生成を止めて負荷を落とす。
## 島には 4〜6 席あるので、全席で影付きライトを焚くと描画が持たない。
static func build(parent: Node3D, simulated := true) -> void:
	_build_payout_ramp(parent)
	_build_tray(parent)
	_build_glass(parent)
	_build_house_lights(parent, simulated)


## 前端からこぼれたメダルを受け皿まで運ぶ傾斜。
## 板ではなく厚い楔にしてある。薄い板だと裏側に隙間ができて、
## そこにメダルが 1 枚挟まったまま永久に残る。
static func _build_payout_ramp(parent: Node3D) -> void:
	var run := PusherSpec.RAMP_Z_FRONT - PusherSpec.RAMP_Z_BACK
	var drop := PusherSpec.RAMP_Y_BACK - PusherSpec.RAMP_Y_FRONT
	var pitch := atan2(drop, run)
	var length := sqrt(run * run + drop * drop)

	# 上面の中点から法線方向に半分沈めた位置が箱の中心。
	var surface_mid := Vector3(
		0.0,
		(PusherSpec.RAMP_Y_BACK + PusherSpec.RAMP_Y_FRONT) * 0.5,
		(PusherSpec.RAMP_Z_BACK + PusherSpec.RAMP_Z_FRONT) * 0.5
	)
	var normal := Vector3(0.0, cos(pitch), sin(pitch))
	PropBuilder.static_ramp(
		parent,
		"PayoutRamp",
		Vector3(PusherSpec.TRAY_HALF_WIDTH * 2.0, RAMP_THICKNESS, length),
		surface_mid - normal * (RAMP_THICKNESS * 0.5),
		pitch,
		SurfacePalette.steel(),
		ContactMaterials.steel()
	)


static func _build_tray(parent: Node3D) -> void:
	var tray_depth := PusherSpec.TRAY_Z_FRONT - PusherSpec.TRAY_Z_BACK
	var tray_center_z := (PusherSpec.TRAY_Z_BACK + PusherSpec.TRAY_Z_FRONT) * 0.5
	var floor_thickness := 0.16

	PropBuilder.static_box(
		parent,
		"TrayFloor",
		Vector3(PusherSpec.TRAY_HALF_WIDTH * 2.0, floor_thickness, tray_depth),
		Vector3(0.0, PusherSpec.TRAY_FLOOR_Y - floor_thickness * 0.5, tray_center_z),
		SurfacePalette.steel(),
		ContactMaterials.steel()
	)

	# 手前の縁。ここが無いとメダルが床にこぼれ続ける。
	PropBuilder.static_box(
		parent,
		"TrayLip",
		Vector3(
			PusherSpec.TRAY_HALF_WIDTH * 2.0 + PusherSpec.TRAY_WALL_THICKNESS * 2.0,
			PusherSpec.TRAY_LIP_HEIGHT,
			PusherSpec.TRAY_WALL_THICKNESS
		),
		Vector3(
			0.0,
			PusherSpec.TRAY_FLOOR_Y + PusherSpec.TRAY_LIP_HEIGHT * 0.5,
			PusherSpec.TRAY_Z_FRONT + PusherSpec.TRAY_WALL_THICKNESS * 0.5
		),
		SurfacePalette.cabinet_frame(),
		ContactMaterials.steel()
	)

	# 払い出し口から受け皿の前縁までを通しで塞ぐ側壁。
	# 後端をフィールド前端より奥まで伸ばしてあり、
	# サイドの落とし穴の前側の栓を兼ねている。
	var wall_z_back := PusherSpec.RAMP_Z_BACK
	var wall_depth := PusherSpec.TRAY_Z_FRONT - wall_z_back
	var wall_y_bottom := PusherSpec.TRAY_FLOOR_Y - 0.2
	var wall_y_top := PusherSpec.GLASS_Y_BOTTOM
	for side in [-1.0, 1.0]:
		PropBuilder.static_box(
			parent,
			"PayoutWall%s" % ("L" if side < 0.0 else "R"),
			Vector3(PusherSpec.TRAY_WALL_THICKNESS, wall_y_top - wall_y_bottom, wall_depth),
			Vector3(
				side * (PusherSpec.TRAY_HALF_WIDTH + PusherSpec.TRAY_WALL_THICKNESS * 0.5),
				(wall_y_top + wall_y_bottom) * 0.5,
				wall_z_back + wall_depth * 0.5
			),
			SurfacePalette.cabinet_frame(),
			ContactMaterials.steel()
		)


## 前面ガラス。フィールドとプレイヤーのあいだ。
## メダルが台の外へ飛び出すのを止める実体でもあるので、当たり判定を持たせる。
static func _build_glass(parent: Node3D) -> void:
	PropBuilder.static_box(
		parent,
		"FrontGlass",
		Vector3(
			PusherSpec.GLASS_OPENING_HALF_WIDTH * 2.0,
			PusherSpec.GLASS_Y_TOP - PusherSpec.GLASS_Y_BOTTOM,
			PusherSpec.GLASS_THICKNESS
		),
		Vector3(
			0.0, (PusherSpec.GLASS_Y_TOP + PusherSpec.GLASS_Y_BOTTOM) * 0.5, PusherSpec.GLASS_Z
		),
		SurfacePalette.glass(),
		ContactMaterials.glass()
	)


## 台に内蔵された照明。店内は暗い前提なので、フィールドの明るさはここで決まる。
static func _build_house_lights(parent: Node3D, simulated: bool) -> void:
	# 天板の裏に仕込んだ蛍光灯。盤面が奥行き 625mm あるので 1 灯では届かない。
	# 下段の前寄り / 下段の奥 / 上段 の 3 灯で通しに照らす。
	# 天板がフィールドから 450mm 上がっているぶん、距離の二乗で暗くなる。
	# 光源の高さを変えたら必ず強さを見直すこと。
	#
	# 影を落とすのは中央の 1 灯だけ。山の立体感はそれで足りるし、
	# 席が 6 つある島で影付きを増やすと描画が持たない。
	var lower_center := (PusherSpec.FLOOR_Z_FRONT + PusherSpec.PUSHER_Z_FRONT_HOME) * 0.5
	var upper_center := (PusherSpec.PUSHER_Z_FRONT_HOME + PusherSpec.DECK_Z_FRONT) * 0.5
	# 強さは控えめに。盤面(albedo 0.5)に 3 灯が重なるので、1 灯ずつを明るくすると
	# 重なった中央だけが白く飛ぶ。全体が均一に見える強さで止める。
	var lamps := [
		# z 位置, 色, 強さ, 影を落とすか
		[lower_center + 1.40, Color(1.0, 0.60, 0.30), 1.15, false],
		[lower_center - 1.40, Color(1.0, 0.66, 0.38), 1.3, simulated],
		# 奥は電球色を混ぜる。1 色だけだと山が平らに見える(設計書 11 章)。
		[upper_center, Color(1.0, 0.58, 0.28), 1.7, false],
	]
	for index in lamps.size():
		var entry: Array = lamps[index]
		var lamp := SpotLight3D.new()
		lamp.name = "CanopyLamp%d" % index
		lamp.position = Vector3(0.0, PusherSpec.HOUSE_LAMP_Y, entry[0])
		lamp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lamp.light_color = entry[1]
		lamp.light_energy = entry[2]
		lamp.spot_range = 14.0
		lamp.spot_angle = 74.0
		# 減衰の指数。小さいほど中心と縁の差が減る。大きいと山の中央だけ白く飛ぶ。
		lamp.spot_angle_attenuation = 0.25
		# 真上からの鏡面反射を抑える。残すとメダルの表が一斉に光り、銀が白い紙に見える。
		lamp.light_specular = 0.35
		lamp.shadow_enabled = entry[3]
		lamp.shadow_bias = 0.02
		parent.add_child(lamp)

	# バックボードを洗う光。天板を上げたぶんここが広く空いたので、
	# 当てないと画面の周りが真っ黒な穴になって、モニターだけが宙に浮く。
	# 灯具は天板の裏、ガラス寄りに吊って奥へ向ける。実機の内照と同じ位置。
	var wash := SpotLight3D.new()
	wash.name = "BackboardWash"
	wash.position = Vector3(0.0, PusherSpec.GLASS_Y_TOP - 0.30, PusherSpec.BACKBOARD_Z + 2.20)
	wash.rotation_degrees = Vector3(-32.0, 180.0, 0.0)
	wash.light_color = Color(0.72, 0.80, 1.0)
	wash.light_energy = 0.15
	wash.spot_range = 9.0
	wash.spot_angle = 66.0
	wash.spot_angle_attenuation = 0.5
	wash.shadow_enabled = false
	parent.add_child(wash)

	# 受け皿の照明。溜まったメダルが見えないと払い出しの手応えが消える。
	var tray_lamp := SpotLight3D.new()
	tray_lamp.name = "TrayLamp"
	tray_lamp.position = Vector3(
		0.0, PusherSpec.GLASS_Y_BOTTOM - 0.02, PusherSpec.TRAY_Z_BACK + 0.35
	)
	tray_lamp.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
	tray_lamp.light_color = Color(1.0, 0.90, 0.74)
	# ステンレスの傾斜に強い光を当てると鏡面が飽和して白い塊になる。弱く広く。
	tray_lamp.light_energy = 0.35
	tray_lamp.spot_range = 6.0
	tray_lamp.spot_angle = 72.0
	tray_lamp.spot_angle_attenuation = 0.4
	tray_lamp.light_specular = 0.3
	tray_lamp.shadow_enabled = false
	parent.add_child(tray_lamp)
