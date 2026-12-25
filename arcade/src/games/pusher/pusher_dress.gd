class_name PusherDress
extends RefCounted

## 筐体の見た目 ── 外装、ガラスの柱、盤面の両脇のパネル、操作台、看板、LED。
##
## 当たり判定は一切持たない。メダルが触れる面は PusherField と PusherShell が持ち、
## ここはその外側を実機のサテライトの形に着せるだけ。寸法は PusherDressSpec。
## 情報は現実の筐体にあるものだけ載せる(設計書 1 章)。印刷は台名と絵柄だけ。

const ART_MARQUEE := "res://assets/textures/cabinet/marquee.png"
const ART_SIDE_FOIL := "res://assets/textures/cabinet/side_foil.png"
const ART_LATTICE := "res://assets/textures/cabinet/lattice.png"
const ART_ARROW := "res://assets/textures/cabinet/arrow.png"
const ART_CAUTION := "res://assets/textures/cabinet/caution.jpg"
const ART_ENTRY := "res://assets/textures/cabinet/entry.jpg"
const ART_PUSH := "res://assets/textures/cabinet/push.jpg"
const ART_APRON := "res://assets/textures/cabinet/apron.png"
const ART_SIDE := "res://assets/textures/cabinet/side.png"

## 光の色。暗い店内で、青から紫のあいだだけを使う。
const ICE := Color(0.50, 0.74, 1.0)
const CYAN := Color(0.02, 0.42, 1.0)
const BLUE := Color(0.04, 0.12, 1.0)
const VIOLET := Color(0.50, 0.10, 1.0)
const DEEP := Color(0.03, 0.05, 0.34)

const R := PusherDressSpec.BODY_RADIUS
const HALF := PusherSpec.CABINET_HALF_WIDTH


## seat は席の番号(0 から)。札に書く。
static func build(parent: Node3D, seat := 0) -> void:
	_build_body(parent)
	_build_apron(parent)
	_build_glass_box(parent)
	_build_sides(parent)
	_build_backdrop(parent, seat)
	_build_console(parent)
	_build_marquee(parent)


## 角の丸い箱を、向かい合う 2 点で置く。
static func _slab(
	parent: Node3D, label: String, low: Vector3, high: Vector3, material: Material, radius := R
) -> MeshInstance3D:
	return PropBuilder.decor_rounded(parent, label, AABB(low, high - low), radius, material)


static func _side_name(side: float) -> String:
	return "L" if side < 0.0 else "R"


## side 側の x の範囲を、小さいほうから並べて返す。
static func _span(side: float, inner: float, outer: float) -> Vector2:
	return Vector2(inner, outer) if side > 0.0 else Vector2(-outer, -inner)


## 台の土台と、ガラスの箱より奥の機械室。
static func _build_body(parent: Node3D) -> void:
	var shell := SurfacePalette.cabinet_frame()
	var back := PusherSpec.CABINET_Z_BACK
	var front := PusherSpec.CABINET_Z_FRONT
	var bottom := PusherSpec.CABINET_Y_BOTTOM
	var ledge := PusherSpec.WALL_TOP_Y
	var thickness := 0.24
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var x := _span(side, HALF - thickness, HALF)
		# 足元から操作台の下まで。前面まで通る。
		_slab(
			parent,
			"BodyLower" + label,
			Vector3(x.x, bottom, back),
			Vector3(x.y, PusherDressSpec.CONSOLE_Y_BOTTOM, front),
			shell
		)
		# 盤面の脇。ガラスの手前の面で終わる。
		_slab(
			parent,
			"BodyUpper" + label,
			Vector3(x.x, PusherDressSpec.CONSOLE_Y_BOTTOM - R, back),
			Vector3(x.y, ledge, PusherSpec.GLASS_Z),
			SurfacePalette.backdrop()
		)
		# 画面の裏の機械室。
		_slab(
			parent,
			"BodyTower" + label,
			Vector3(x.x, ledge - R, back),
			Vector3(x.y, PusherSpec.GLASS_Y_TOP, PusherSpec.BACKBOARD_Z + 0.1),
			SurfacePalette.backdrop()
		)
		# 側面の印刷。席と席のあいだの島(PusherCorner)より手前に出ている分だけ。
		var flank := Node3D.new()
		flank.name = "Flank" + label
		flank.transform = Transform3D(
			Basis(Vector3.UP, side * PI * 0.5), Vector3(side * HALF, 0, 0)
		)
		parent.add_child(flank)
		# 回したあとの横は、右の面では -z、左の面では +z を向く。
		var z_mid := (PusherSpec.CORNER_Z + front) * 0.5
		var half := (front - PusherSpec.CORNER_Z) * 0.5 - 0.3
		var y_mid := (bottom + PusherSpec.APRON_Y_TOP) * 0.5
		PropBuilder.framed_art(
			flank,
			"FlankArt",
			Vector2(-side * z_mid - half, y_mid - half * 2.0 / 3.0),
			Vector2(-side * z_mid + half, y_mid + half * 2.0 / 3.0),
			0.0,
			LightPalette.foil(ART_SIDE, 0.25, 90.0),
			0.06
		)
	_slab(
		parent,
		"BodyBack",
		Vector3(-HALF, bottom, back - thickness),
		Vector3(HALF, PusherSpec.GLASS_Y_TOP, back),
		shell
	)
	_slab(
		parent,
		"Canopy",
		Vector3(-HALF, PusherSpec.GLASS_Y_TOP, back),
		Vector3(HALF, PusherSpec.GLASS_Y_TOP + 0.2, PusherSpec.GLASS_Z),
		shell
	)


## 受け皿より下の前面。黒い点検扉が 2 枚と、あいだの箔のポスター。足元に光の線。
static func _build_apron(parent: Node3D) -> void:
	var front := PusherSpec.CABINET_Z_FRONT
	var bottom := PusherSpec.CABINET_Y_BOTTOM
	var kick_top := bottom + 0.9
	var top := PusherSpec.APRON_Y_TOP
	var frame := SurfacePalette.cabinet_frame()
	_slab(parent, "Apron", Vector3(-HALF, kick_top, front - 0.3), Vector3(HALF, top, front), frame)
	# 蹴込みは引っ込める。つま先が入るのは実機の椅子席の作り。
	_slab(
		parent,
		"KickPlate",
		Vector3(-HALF + 0.2, bottom, front - 0.7),
		Vector3(HALF - 0.2, kick_top, front - 0.5),
		SurfacePalette.chrome(),
		0.03
	)
	var glow := QuadMesh.new()
	glow.size = Vector2(HALF * 2.0 - 0.6, 0.07)
	PropBuilder.decor_mesh(
		parent,
		"KickLight",
		glow,
		Vector3(0.0, kick_top + 0.16, front + 0.004),
		LightPalette.ice(VIOLET, BLUE, 2.2, Vector2(150.0, 1.0), 1.0)
	)
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var x := _span(side, 2.35, HALF - 0.16)
		_slab(
			parent,
			"Door" + label,
			Vector3(x.x, kick_top + 0.4, front - 0.05),
			Vector3(x.y, top - 0.3, front + 0.05),
			SurfacePalette.backdrop(),
			0.05
		)
		var lock := CylinderMesh.new()
		lock.top_radius = 0.10
		lock.bottom_radius = 0.12
		lock.height = 0.06
		var visual := PropBuilder.decor_mesh(
			parent,
			"DoorLock" + label,
			lock,
			Vector3(side * 2.62, (kick_top + top) * 0.5 + 0.6, front + 0.08),
			SurfacePalette.chrome()
		)
		visual.rotation.x = PI * 0.5
	var half := 2.1
	var center := (kick_top + top) * 0.5 + 0.7
	var tall := half * 1024.0 / 1536.0
	PropBuilder.framed_art(
		parent,
		"ApronArt",
		Vector2(-half, center - tall),
		Vector2(half, center + tall),
		front,
		LightPalette.foil(ART_APRON, 0.30, 90.0),
		0.07
	)


## ガラスの箱の柱と横のガラス。前面のガラスは当たり判定を持つので PusherShell にある。
static func _build_glass_box(parent: Node3D) -> void:
	var z := PusherSpec.GLASS_Z
	var half_depth := PusherDressSpec.POST_DEPTH * 0.5
	var bottom := PusherSpec.GLASS_Y_BOTTOM - 0.2
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var x := _span(side, HALF - PusherDressSpec.POST_WIDTH, HALF)
		_slab(
			parent,
			"Post" + label,
			Vector3(x.x, bottom, z - half_depth),
			Vector3(x.y, PusherSpec.GLASS_Y_TOP, z + half_depth),
			SurfacePalette.cabinet_frame(),
			0.06
		)
		# 柱の前面に埋めた光の線。
		var post_x := (x.x + x.y) * 0.5
		var strip := QuadMesh.new()
		strip.size = Vector2(
			0.07, PusherDressSpec.MARQUEE_Y_BOTTOM - PusherSpec.GLASS_Y_BOTTOM - 0.4
		)
		PropBuilder.decor_mesh(
			parent,
			"PostLight" + label,
			strip,
			Vector3(
				post_x,
				(PusherDressSpec.MARQUEE_Y_BOTTOM + PusherSpec.GLASS_Y_BOTTOM) * 0.5,
				z + half_depth + 0.004
			),
			LightPalette.ice(BLUE, VIOLET, 1.6, Vector2(2.0, 90.0), 1.0)
		)
		# 横のガラス。島の外からも盤面が見える。
		var ledge := PusherSpec.WALL_TOP_Y
		PropBuilder.decor_box(
			parent,
			"SideGlass" + label,
			Vector3(
				PusherSpec.GLASS_THICKNESS,
				PusherSpec.GLASS_Y_TOP - ledge,
				z - PusherSpec.BACKBOARD_Z
			),
			Vector3(
				side * (HALF - 0.08),
				(PusherSpec.GLASS_Y_TOP + ledge) * 0.5,
				(z + PusherSpec.BACKBOARD_Z) * 0.5
			),
			SurfacePalette.glass()
		)
	# ガラスの下の框と、点検扉の鍵。
	var sill := PusherDressSpec.SILL_Y_TOP
	_slab(
		parent,
		"Sill",
		Vector3(-HALF + 0.1, PusherSpec.GLASS_Y_BOTTOM - 0.1, z + 0.02),
		Vector3(HALF - 0.1, sill, z + 0.16),
		SurfacePalette.cabinet_frame(),
		0.03
	)
	var lock := CylinderMesh.new()
	lock.top_radius = 0.09
	lock.bottom_radius = 0.10
	lock.height = 0.08
	var lock_visual := PropBuilder.decor_mesh(
		parent, "SillLock", lock, Vector3(0.0, sill - 0.2, z + 0.19), SurfacePalette.cabinet_frame()
	)
	lock_visual.rotation.x = PI * 0.5
	var notice := QuadMesh.new()
	notice.size = Vector2(0.36, 0.48)
	PropBuilder.decor_mesh(
		parent,
		"Notice",
		notice,
		Vector3(HALF - 0.62, sill + 0.34, z + 0.04),
		SurfacePalette.art(ART_CAUTION, 0.12)
	)


## 盤の両脇。箔のパネルと、へりを流れる光の筒。
static func _build_sides(parent: Node3D) -> void:
	var chrome := SurfacePalette.chrome()
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var corners := PusherDressSpec.side_panel(side)
		PropBuilder.decor_mesh(
			parent,
			"SidePanel" + label,
			PropBuilder.sheet(corners),
			Vector3.ZERO,
			LightPalette.foil(ART_SIDE_FOIL, 0.10, 110.0)
		)
		# パネルの縁の金物。上と、手前の立ち上がり。
		for edge in [[2, 3], [1, 2]]:
			PropBuilder.decor_mesh(
				parent,
				"SidePanelEdge%s%d" % [label, edge[0]],
				TubeMesh.mesh(PackedVector3Array([corners[edge[0]], corners[edge[1]]]), 0.035),
				Vector3.ZERO,
				chrome
			)
		var path := PusherDressSpec.side_tube(side)
		PropBuilder.decor_mesh(
			parent,
			"SideTube" + label,
			TubeMesh.mesh(path, PusherDressSpec.TUBE_RADIUS),
			Vector3.ZERO,
			LightPalette.ice(ICE, VIOLET, 1.3, Vector2(26.0, 4.2), 70.0)
		)
		# パネルの下、ガラスとのあいだ。回収路の箱が見えないように塞ぐ板。
		var pod := PusherDressSpec.console_pod_box(side)
		var fascia := _span(side, PusherDressSpec.PANEL_X_INNER, HALF - 0.12)
		_slab(
			parent,
			"Fascia" + label,
			Vector3(fascia.x, pod.end.y - 0.1, PusherSpec.GLASS_Z - 0.16),
			Vector3(fascia.y, corners[1].y, PusherSpec.GLASS_Z - 0.08),
			SurfacePalette.cabinet_frame(),
			0.03
		)
		var fascia_art := QuadMesh.new()
		fascia_art.size = Vector2(1.36, 0.34)
		PropBuilder.decor_mesh(
			parent,
			"FasciaArt" + label,
			fascia_art,
			Vector3((fascia.x + fascia.y) * 0.5, 1.28, PusherSpec.GLASS_Z - 0.075),
			SurfacePalette.art(ART_ENTRY, 0.35)
		)
		# 筒を受ける金物。
		for index: int in [0, path.size() / 2, path.size() - 1]:
			var at := path[index]
			PropBuilder.decor_mesh(
				parent,
				"SideTubeClamp%s%d" % [label, index],
				RoundedBox.mesh(Vector3(0.24, 0.24, 0.12), 0.04),
				at,
				SurfacePalette.cabinet_frame()
			)
		# 投入口の赤い矢印。メダルの出てくる向き(盤の中央)を指す。
		var arrow := QuadMesh.new()
		arrow.size = Vector2(0.62, 0.62)
		var plate := PropBuilder.decor_mesh(
			parent,
			"EntryArrow" + label,
			arrow,
			Vector3(side * 1.98, PusherSpec.WALL_TOP_Y + 0.32, PusherSpec.RAIL_Z + 0.22),
			SurfacePalette.cutout(ART_ARROW, 0.5)
		)
		plate.scale.x = -side
		plate.rotation = Vector3(-0.35, -side * 0.35, 0.0)
		# 盤を両脇から染める色の灯り。左右で色を変えると、銀のメダルに 2 色が乗る。
		var lamp := OmniLight3D.new()
		lamp.name = "SideLamp" + label
		lamp.position = Vector3(side * 2.1, PusherSpec.WALL_TOP_Y + 0.9, -0.5)
		lamp.light_color = BLUE if side < 0.0 else VIOLET
		lamp.light_energy = 2.4
		lamp.omni_range = 5.0
		lamp.shadow_enabled = false
		parent.add_child(lamp)


## 抽選画面のまわり。黒い地、光る柱、席の札。
static func _build_backdrop(parent: Node3D, seat: int) -> void:
	var z := PusherSpec.BACKBOARD_Z
	var inner := HALF - 0.24
	_slab(
		parent,
		"Backdrop",
		Vector3(-inner, PusherSpec.WALL_TOP_Y, z - 0.10),
		Vector3(inner, PusherSpec.GLASS_Y_TOP, z + 0.01),
		SurfacePalette.backdrop(),
		0.02
	)
	var low := PusherSpec.SCREEN_Y_BOTTOM
	var high := PusherSpec.SCREEN_Y_TOP + PusherSpec.SCREEN_BEZEL_MARGIN
	var column_size := Vector2(PusherDressSpec.COLUMN_WIDTH, high - low)
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var column := Node3D.new()
		column.name = "Column" + label
		column.position = Vector3(
			side * (PusherDressSpec.COLUMN_X_INNER + column_size.x * 0.5),
			(low + high) * 0.5,
			z + 0.20
		)
		# 客のほうへ少し開く。
		column.rotation.y = -side * 0.45
		parent.add_child(column)
		PropBuilder.decor_mesh(
			column,
			"Case",
			RoundedBox.mesh(Vector3(column_size.x + 0.06, column_size.y + 0.06, 0.16), 0.04),
			Vector3(0.0, 0.0, -0.085),
			SurfacePalette.cabinet_frame()
		)
		var face := QuadMesh.new()
		face.size = column_size
		PropBuilder.decor_mesh(
			column,
			"Ice",
			face,
			Vector3.ZERO,
			LightPalette.ice(CYAN, BLUE, 1.9, Vector2(17.0, 92.0), 1.0)
		)
		PropBuilder.decor_mesh(
			column,
			"Lattice",
			face,
			Vector3(0.0, 0.0, 0.02),
			SurfacePalette.cutout(ART_LATTICE, 0.0)
		)
	_build_station_sign(parent, seat)
	# 台内の天井灯。実物の照明は PusherShell の SpotLight で、ここは光っている面だけ。
	# 細く間を空けて並べる。一面を白くすると、金物に映る明暗が消えて樹脂に見える。
	for lamp_z in [-2.2, -0.4, 1.2]:
		_slab(
			parent,
			"CeilingPanel%d" % int(lamp_z * 10.0),
			Vector3(-inner + 0.9, PusherSpec.GLASS_Y_TOP - 0.10, lamp_z - 0.2),
			Vector3(inner - 0.9, PusherSpec.GLASS_Y_TOP, lamp_z + 0.2),
			SurfacePalette.ceiling_panel(),
			0.03
		)


## 画面の上の席の札。煙った透明板の中に光の縦筋が走り、番号が浮く。
static func _build_station_sign(parent: Node3D, seat: int) -> void:
	var size := PusherDressSpec.SIGN_SIZE
	var board := Node3D.new()
	board.name = "StationSign"
	board.position = Vector3(
		0.0, PusherDressSpec.SIGN_Y_BOTTOM + size.y * 0.5, PusherSpec.BACKBOARD_Z + 0.32
	)
	board.rotation.x = 0.16
	parent.add_child(board)
	var bottom := size.x * 0.40
	var half := size.x * 0.5
	PropBuilder.decor_mesh(
		board,
		"Board",
		PropBuilder.sheet(
			PackedVector3Array(
				[
					Vector3(-bottom, -size.y * 0.5, 0.0),
					Vector3(bottom, -size.y * 0.5, 0.0),
					Vector3(half, size.y * 0.32, 0.0),
					Vector3(-half, size.y * 0.32, 0.0)
				]
			)
		),
		Vector3.ZERO,
		LightPalette.ice(DEEP, BLUE, 0.5, Vector2(90.0, 1.0), 1.0)
	)
	# 上の縁は弓なりで、そこに LED が並ぶ。
	var crown := TubeMesh.bend(
		Vector3(-half, size.y * 0.32, 0.0),
		Vector3(0.0, size.y * 0.68, 0.0),
		Vector3(half, size.y * 0.32, 0.0),
		28
	)
	PropBuilder.decor_mesh(
		board, "Crown", TubeMesh.mesh(crown, 0.05), Vector3.ZERO, SurfacePalette.chrome()
	)
	for i in crown.size():
		crown[i].z += 0.05
	PropBuilder.beads(board, "CrownLeds", crown, 0.032, SurfacePalette.led_chase())
	var text := Label3D.new()
	text.name = "Number"
	text.text = "STATION %d" % (seat + 1)
	text.font = load("res://assets/fonts/bungee.woff2")
	text.font_size = 128
	text.outline_size = 0
	text.pixel_size = 0.0036
	text.modulate = Color(1.7, 1.75, 1.9)
	text.position = Vector3(0.0, -0.08, 0.03)
	board.add_child(text)


## 操作台。曲げたステンレスの受け、投入ユニット、ボタン、中央の光る押し板。
static func _build_console(parent: Node3D) -> void:
	var steel := SurfacePalette.chrome()
	var rail := PusherDressSpec.console_rail_box()
	PropBuilder.decor_rounded(parent, "ConsoleRail", rail, 0.10, steel)
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var pod := PusherDressSpec.console_pod_box(side)
		PropBuilder.decor_rounded(
			parent, "ConsolePod" + label, pod, 0.10, SurfacePalette.cabinet_frame()
		)
		_build_slot_unit(parent, side)
		build_button(parent, label, PusherDressSpec.button_center(side))
		# 投入ユニットの奥、ガラスの下に立つ銘板。
		var name_plate := QuadMesh.new()
		name_plate.size = Vector2(1.5, 0.375)
		var plate := PropBuilder.decor_mesh(
			parent,
			"EntryPlate" + label,
			name_plate,
			Vector3(pod.get_center().x, pod.end.y + 0.19, PusherSpec.GLASS_Z + 0.21),
			SurfacePalette.art(ART_ENTRY, 0.6)
		)
		plate.rotation.x = -0.2

	# 操作台の前の縁を通る光の線。
	var front := PusherSpec.CABINET_Z_FRONT + PusherDressSpec.CONSOLE_OVERHANG
	var line := QuadMesh.new()
	line.size = Vector2(HALF * 2.0 - 0.2, 0.08)
	PropBuilder.decor_mesh(
		parent,
		"ConsoleLight",
		line,
		Vector3(0.0, PusherDressSpec.CONSOLE_Y_BOTTOM + 0.16, front + 0.004),
		LightPalette.ice(CYAN, VIOLET, 2.2, Vector2(150.0, 1.0), 1.0)
	)

	# 押し板。下から照らされた透明の板で、金物の枠に載る。
	var size := PusherDressSpec.PUSH_PLATE_SIZE
	var push := Node3D.new()
	push.name = "PushPlate"
	push.position = Vector3(0.0, rail.end.y + 0.07, rail.get_center().z + 0.10)
	push.rotation.x = -PI * 0.5 + 0.32
	parent.add_child(push)
	PropBuilder.decor_mesh(
		push,
		"Frame",
		RoundedBox.mesh(Vector3(size.x + 0.14, size.y + 0.14, 0.16), 0.05),
		Vector3(0.0, 0.0, -0.09),
		steel
	)
	var face := QuadMesh.new()
	face.size = size
	PropBuilder.decor_mesh(push, "Face", face, Vector3.ZERO, SurfacePalette.backlit(ART_PUSH))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var bolt := SphereMesh.new()
		bolt.radius = 0.035
		bolt.height = 0.05
		PropBuilder.decor_mesh(
			push,
			"Bolt%d%d" % [int(corner.x), int(corner.y)],
			bolt,
			Vector3(corner.x * (size.x * 0.5 - 0.07), corner.y * (size.y * 0.5 - 0.07), 0.01),
			steel
		)


## 投入ユニット。金の台座に、縦の溝が切られた金物の板。溝のふちだけ光る。
static func _build_slot_unit(parent: Node3D, side: float) -> void:
	var unit := Node3D.new()
	unit.name = "SlotUnit" + _side_name(side)
	unit.position = PusherDressSpec.slot_unit_center(side)
	# 客のほうへ寝かせる。立った手から入れやすい向き。
	unit.rotation.x = 0.30
	parent.add_child(unit)
	var size := PusherDressSpec.SLOT_UNIT_SIZE
	PropBuilder.decor_mesh(
		unit, "Base", RoundedBox.mesh(size, 0.14), Vector3.ZERO, SurfacePalette.gold()
	)
	var top := size.y * 0.5
	var plate := Vector3(size.x * 0.62, 0.06, size.z * 0.72)
	PropBuilder.decor_mesh(
		unit, "Plate", RoundedBox.mesh(plate, 0.03), Vector3(0.0, top, 0.0), SurfacePalette.chrome()
	)
	# 溝は実物のメダル(直径 0.25、厚み 0.02)が立って入る幅。
	PropBuilder.decor_mesh(
		unit,
		"SlotGlow",
		RoundedBox.mesh(Vector3(0.13, 0.03, 0.46), 0.015),
		Vector3(0.0, top + 0.025, 0.0),
		SurfacePalette.accent_glow()
	)
	PropBuilder.decor_mesh(
		unit,
		"Slot",
		RoundedBox.mesh(Vector3(0.05, 0.03, 0.38), 0.015),
		Vector3(0.0, top + 0.032, 0.0),
		SurfacePalette.screen_bezel()
	)


## 丸い照光ボタン。at は台の面。
static func build_button(parent: Node3D, label: String, at: Vector3) -> void:
	var radius := PusherDressSpec.BUTTON_RADIUS
	var ring := CylinderMesh.new()
	ring.top_radius = radius
	ring.bottom_radius = radius + 0.05
	ring.height = 0.10
	PropBuilder.decor_mesh(
		parent, "ButtonRing" + label, ring, at + Vector3(0.0, 0.05, 0.0), SurfacePalette.chrome()
	)
	var dome := SphereMesh.new()
	dome.radius = radius * 0.82
	dome.height = 0.26
	PropBuilder.decor_mesh(
		parent, "Button" + label, dome, at + Vector3(0.0, 0.10, 0.0), SurfacePalette.button_lens()
	)


## ガラスの上から手前へ倒れかかる内照の看板。底に操作台を照らす灯りが入る。
static func _build_marquee(parent: Node3D) -> void:
	var half := PusherSpec.CABINET_HALF_WIDTH + PusherDressSpec.CONSOLE_OVERHANG
	build_marquee_panel(
		parent, half, PusherSpec.GLASS_Z, LightPalette.foil(ART_MARQUEE, 0.9, 130.0)
	)
	var lamp := SpotLight3D.new()
	lamp.name = "ConsoleLamp"
	lamp.position = Vector3(0.0, PusherDressSpec.MARQUEE_Y_BOTTOM - 0.1, PusherSpec.GLASS_Z + 1.8)
	lamp.rotation_degrees = Vector3(-88.0, 0.0, 0.0)
	lamp.light_color = Color(1.0, 0.86, 0.80)
	lamp.light_energy = 1.2
	lamp.spot_range = 17.0
	lamp.spot_angle = 48.0
	lamp.spot_angle_attenuation = 0.6
	# 金物に灯りの形がそのまま映ると、白い塊になる。
	lamp.light_specular = 0.0
	lamp.shadow_enabled = false
	parent.add_child(lamp)


## 傾いた看板 1 枚。half は半幅、z は看板の付け根。席と、席のあいだの島で同じ形を使う。
static func build_marquee_panel(parent: Node3D, half: float, z: float, face: Material) -> void:
	var low := PusherDressSpec.MARQUEE_Y_BOTTOM
	var high := PusherDressSpec.MARQUEE_Y_TOP
	var lean := PusherDressSpec.MARQUEE_LEAN
	var foot := z + 0.25
	var corners := PackedVector3Array(
		[
			Vector3(-half, low, foot),
			Vector3(half, low, foot),
			Vector3(half, high, foot + lean),
			Vector3(-half, high, foot + lean),
		]
	)
	PropBuilder.decor_mesh(parent, "MarqueeFace", PropBuilder.sheet(corners), Vector3.ZERO, face)
	var shell := SurfacePalette.cabinet_frame()
	for side in [-1.0, 1.0]:
		var x: float = side * half
		var cheek := PackedVector3Array(
			[
				Vector3(x, low, z - 0.6),
				Vector3(x, low, foot),
				Vector3(x, high, foot + lean),
				Vector3(x, high, z - 0.6),
			]
		)
		if side < 0.0:
			cheek = PackedVector3Array([cheek[1], cheek[0], cheek[3], cheek[2]])
		PropBuilder.decor_mesh(
			parent, "MarqueeCheek" + _side_name(side), PropBuilder.sheet(cheek), Vector3.ZERO, shell
		)
	_slab(
		parent,
		"MarqueeTop",
		Vector3(-half, high - 0.02, z - 0.7),
		Vector3(half, high + 0.14, foot + lean + 0.06),
		shell,
		0.05
	)
	_slab(
		parent,
		"MarqueeFoot",
		Vector3(-half, low - 0.14, z - 0.6),
		Vector3(half, low + 0.02, foot + 0.06),
		shell,
		0.05
	)
	for edge in [low - 0.06, high + 0.06]:
		var depth := foot + 0.07 if edge < high else foot + lean + 0.07
		PropBuilder.beads(
			parent,
			"MarqueeLeds%d" % int(edge * 10.0),
			PusherDressSpec.led_points(
				Vector3(-half + 0.1, edge, depth), Vector3(half - 0.1, edge, depth), 0.16
			),
			0.035,
			SurfacePalette.led_chase()
		)
