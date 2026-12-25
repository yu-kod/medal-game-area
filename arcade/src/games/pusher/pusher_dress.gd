class_name PusherDress
extends RefCounted

## 筐体の外側の見た目 ── 外装、ガラスの柱、操作台、看板。ガラスの中は PusherInterior。
##
## 当たり判定は一切持たない。メダルが触れる面は PusherField と PusherShell が持ち、
## ここはその外側を実機のサテライトの形に着せるだけ。寸法は PusherDressSpec。
## 情報は現実の筐体にあるものだけ載せる(設計書 1 章)。印刷は台名と絵柄だけ。

const ART_MARQUEE := "res://assets/textures/cabinet/marquee.png"
const ART_CAUTION := "res://assets/textures/cabinet/caution.jpg"
const ART_PUSH := "res://assets/textures/cabinet/push.jpg"
const ART_APRON := "res://assets/textures/cabinet/apron.png"
const ART_SIDE := "res://assets/textures/cabinet/side.png"

## 光る樹脂の色。
const ICE := Color(0.50, 0.74, 1.0)
const CYAN := Color(0.02, 0.42, 1.0)
const BLUE := Color(0.04, 0.12, 1.0)
const FROST := Color(0.86, 0.93, 1.0)

const R := PusherDressSpec.BODY_RADIUS
const HALF := PusherSpec.CABINET_HALF_WIDTH


## seat は席の番号(0 から)。札に書く。
static func build(parent: Node3D, seat := 0) -> void:
	_build_body(parent)
	_build_apron(parent)
	_build_glass_box(parent)
	_build_field_lamps(parent)
	PusherInterior.build(parent, seat)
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
		PropBuilder.bolted_print(
			flank,
			"FlankArt",
			Vector2(half, half * 2.0 / 3.0),
			Vector3(-side * z_mid, y_mid, 0.0),
			LightPalette.foil(ART_SIDE, 0.12, 90.0)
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


## 受け皿より下の前面。黒い焼付の鋼板に、無塗装の点検扉が 2 枚と、あいだに箔のポスター。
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
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var x := _span(side, 2.35, HALF - 0.16)
		_slab(
			parent,
			"Door" + label,
			Vector3(x.x, kick_top + 0.4, front - 0.05),
			Vector3(x.y, top - 0.3, front + 0.02),
			SurfacePalette.chrome(),
			0.015
		)
		# 外側の蝶番 2 つ。扉はここを軸に開く。
		for hinge_y: float in [kick_top + 1.2, top - 1.1]:
			var hinge := CylinderMesh.new()
			hinge.top_radius = 0.05
			hinge.bottom_radius = 0.05
			hinge.height = 0.6
			PropBuilder.decor_mesh(
				parent,
				"Hinge%s%d" % [label, int(hinge_y * 10.0)],
				hinge,
				Vector3(side * (HALF - 0.15), hinge_y, front + 0.04),
				PartPalette.bolt()
			)
		var lock := CylinderMesh.new()
		lock.top_radius = 0.10
		lock.bottom_radius = 0.12
		lock.height = 0.06
		var visual := PropBuilder.decor_mesh(
			parent,
			"DoorLock" + label,
			lock,
			Vector3(side * 2.62, (kick_top + top) * 0.5 + 0.6, front + 0.05),
			PartPalette.bolt()
		)
		visual.rotation.x = PI * 0.5
	var half := 2.1
	var center := (kick_top + top) * 0.5 + 0.7
	var tall := half * 1024.0 / 1536.0
	PropBuilder.bolted_print(
		parent,
		"ApronArt",
		Vector2(half, tall),
		Vector3(0.0, center, front),
		LightPalette.foil(ART_APRON, 0.15, 90.0)
	)
	# 前面の黒い鋼板を骨組みに留めるねじ。
	var rows := PackedVector3Array()
	for y: float in [kick_top + 0.2, top - 0.15]:
		for i in range(-4, 5):
			rows.append(Vector3(i * 0.85, y, front))
	PropBuilder.bolts(parent, "ApronBolts", rows, Vector3.BACK)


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
			SurfacePalette.chrome(),
			0.06
		)
		var points := PackedVector3Array()
		for y: float in [0.2, 1.8, 3.4, 5.0]:
			points.append(Vector3((x.x + x.y) * 0.5, y, z + half_depth))
		PropBuilder.bolts(parent, "PostBolts" + label, points, Vector3.BACK)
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
		SurfacePalette.chrome(),
		0.03
	)
	var lock := CylinderMesh.new()
	lock.top_radius = 0.09
	lock.bottom_radius = 0.10
	lock.height = 0.08
	var lock_visual := PropBuilder.decor_mesh(
		parent, "SillLock", lock, Vector3(0.0, sill - 0.2, z + 0.19), PartPalette.bolt()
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


## 盤を照らす 2 灯。脇の光る棒のぶんの明るさで、色は写真と同じ電球色と白。
static func _build_field_lamps(parent: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var lamp := OmniLight3D.new()
		lamp.name = "SideLamp" + _side_name(side)
		lamp.position = Vector3(side * 2.1, PusherSpec.WALL_TOP_Y + 0.9, -0.5)
		lamp.light_color = Color(0.86, 0.92, 1.0) if side < 0.0 else Color(1.0, 0.80, 0.56)
		lamp.light_energy = 1.0
		# 金物に灯りの形がそのまま映ると、白い塊になる。
		lamp.light_specular = 0.1
		lamp.omni_range = 5.0
		lamp.shadow_enabled = false
		parent.add_child(lamp)


## 操作台。曲げたステンレスの受け、投入ユニット、ボタン、中央の光る押し板。
static func _build_console(parent: Node3D) -> void:
	var steel := SurfacePalette.chrome()
	var rail := PusherDressSpec.console_rail_box()
	_build_console_sheet(parent, "ConsoleRail", rail)
	for side: float in [-1.0, 1.0]:
		var label := _side_name(side)
		var pod := PusherDressSpec.console_pod_box(side)
		_build_console_sheet(parent, "ConsolePod" + label, pod)
		_build_slot_unit(parent, side)
		build_button(parent, label, PusherDressSpec.button_center(side))
	# 押し板。下から照らされた透明の板で、金物の枠に載る。
	var size := PusherDressSpec.PUSH_PLATE_SIZE
	var push := Node3D.new()
	push.name = "PushPlate"
	push.position = Vector3(0.0, rail.end.y + 0.07, rail.get_center().z + 0.10)
	push.rotation.x = -PI * 0.5 + 0.32
	parent.add_child(push)
	# 受け皿の縁に載る金物の座。中に LED が入る。
	PropBuilder.decor_mesh(
		push,
		"Base",
		RoundedBox.mesh(Vector3(size.x - 0.2, size.y - 0.1, 0.12), 0.02),
		Vector3(0.0, 0.0, -0.11),
		steel
	)
	var plate := SheetMetal.cut_plate(SheetMetal.rect(size * 0.5, 0.10), 0.10)
	plate.surface_set_material(0, SurfacePalette.backlit(ART_PUSH))
	plate.surface_set_material(1, PartPalette.acrylic_edge())
	PropBuilder.decor_mesh(push, "Plate", plate, Vector3.ZERO, null)
	PropBuilder.bolts(
		push,
		"Bolts",
		PropBuilder.corners(size * 0.5 - Vector2.ONE * 0.11, Vector3(0.0, 0.0, 0.05)),
		Vector3.BACK,
		0.05
	)


## 操作台の板。奥から手前へ平らに来て、縁で下へ折れ、裏へ返る。両端は切り板で塞ぐ。
static func _build_console_sheet(parent: Node3D, label: String, box: AABB) -> void:
	var sheet := PusherDressSpec.SHEET
	var low := box.position
	var high := box.end
	var top := high.y - sheet * 0.5
	var front := high.z - sheet * 0.5
	var visual := (
		PropBuilder
		. decor_mesh(
			parent,
			label,
			(
				SheetMetal
				. folded(
					PackedVector2Array(
						[
							Vector2(low.z, top),
							Vector2(front, top),
							Vector2(front, low.y),
							Vector2(front - 0.3, low.y),
						]
					),
					box.size.x,
					sheet,
					0.10
				)
			),
			Vector3(box.get_center().x, 0.0, 0.0),
			SurfacePalette.chrome()
		)
	)
	visual.rotation.y = -PI * 0.5
	var inside := front - 0.01
	var outline := PackedVector2Array(
		[
			Vector2(low.z, low.y),
			Vector2(inside, low.y),
			Vector2(inside, top - 0.10),
			Vector2(inside - 0.10, top),
			Vector2(low.z, top),
		]
	)
	for x: float in [low.x + sheet * 0.5, high.x - sheet * 0.5]:
		var cheek := PropBuilder.decor_mesh(
			parent,
			"%sEnd%d" % [label, int(x * 100.0)],
			SheetMetal.cut_plate(outline, sheet),
			Vector3(x, 0.0, 0.0),
			SurfacePalette.chrome()
		)
		cheek.rotation.y = -PI * 0.5
	var points := PackedVector3Array()
	var count := maxi(2, int(box.size.x / 0.8))
	for i in count + 1:
		points.append(
			Vector3(lerpf(low.x + 0.12, high.x - 0.12, float(i) / count), low.y + 0.10, high.z)
		)
	PropBuilder.bolts(parent, label + "Bolts", points, Vector3.BACK)


## 投入ユニット。鋳物の台座に、縦の溝が切られた板をねじで留める。溝のふちだけ光る。
static func _build_slot_unit(parent: Node3D, side: float) -> void:
	var unit := Node3D.new()
	unit.name = "SlotUnit" + _side_name(side)
	unit.position = PusherDressSpec.slot_unit_center(side)
	# 客のほうへ寝かせる。立った手から入れやすい向き。
	unit.rotation.x = 0.30
	parent.add_child(unit)
	var size := PusherDressSpec.SLOT_UNIT_SIZE
	PropBuilder.decor_mesh(
		unit, "Base", RoundedBox.mesh(size, 0.08), Vector3.ZERO, SurfacePalette.steel()
	)
	var top := size.y * 0.5
	var plate := Vector3(size.x * 0.62, 0.06, size.z * 0.72)
	PropBuilder.decor_mesh(
		unit, "Plate", RoundedBox.mesh(plate, 0.03), Vector3(0.0, top, 0.0), SurfacePalette.chrome()
	)
	(
		PropBuilder
		. bolts(
			unit,
			"PlateBolts",
			PackedVector3Array(
				[
					Vector3(0.0, top + 0.03, plate.z * 0.42),
					Vector3(0.0, top + 0.03, -plate.z * 0.42),
				]
			),
			Vector3.UP
		)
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
		SurfacePalette.chrome(),
		0.05
	)
	_slab(
		parent,
		"MarqueeFoot",
		Vector3(-half, low - 0.14, z - 0.6),
		Vector3(half, low + 0.02, foot + 0.06),
		SurfacePalette.chrome(),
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
