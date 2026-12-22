class_name PusherDress
extends RefCounted

## 筐体の見た目 ── 外装、ガラスの柱、盤面の両脇の棚、操作台、看板、LED。
##
## 当たり判定は一切持たない。メダルが触れる面は PusherField と PusherShell が持ち、
## ここはその外側を実機のサテライトの形に着せるだけ。寸法は PusherDressSpec。
## 情報は現実の筐体にあるものだけ載せる(設計書 1 章)。印刷は台名と絵柄だけ。

const ART_MARQUEE := "res://assets/textures/cabinet/marquee.jpg"
const ART_DECK := "res://assets/textures/cabinet/deck.jpg"
const ART_APRON := "res://assets/textures/cabinet/apron.jpg"
const ART_SIDE := "res://assets/textures/cabinet/side.jpg"
const ART_CREST := "res://assets/textures/cabinet/crest.jpg"
const ART_WING := "res://assets/textures/cabinet/wing.jpg"

const R := PusherDressSpec.BODY_RADIUS
const HALF := PusherSpec.CABINET_HALF_WIDTH


static func build(parent: Node3D) -> void:
	_build_body(parent)
	_build_apron(parent)
	_build_glass_box(parent)
	_build_side_decks(parent)
	_build_backdrop(parent)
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
	var pearl := SurfacePalette.pearl()
	var back := PusherSpec.CABINET_Z_BACK
	var front := PusherSpec.CABINET_Z_FRONT
	var bottom := PusherSpec.CABINET_Y_BOTTOM
	var ledge := PusherSpec.WALL_TOP_Y + PusherDressSpec.SIDE_DECK_THICKNESS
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
			pearl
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
		# 側面の印刷。島の隣の席や通路から見える、いちばん広い面。
		var flank := Node3D.new()
		flank.name = "Flank" + label
		flank.transform = Transform3D(
			Basis(Vector3.UP, side * PI * 0.5), Vector3(side * HALF, 0, 0)
		)
		parent.add_child(flank)
		# 回したあとの横は、右の面では -z、左の面では +z を向く。
		var z_mid := (back + front) * 0.5
		var half := (front - back) * 0.5 - 0.45
		_framed_art(
			flank,
			"FlankArt",
			Vector2(-side * z_mid - half, bottom + 1.3),
			Vector2(-side * z_mid + half, PusherSpec.APRON_Y_TOP - 0.4),
			0.0,
			ART_SIDE,
			0.35
		)
	_slab(
		parent,
		"BodyBack",
		Vector3(-HALF, bottom, back - thickness),
		Vector3(HALF, PusherSpec.GLASS_Y_TOP, back),
		pearl
	)
	_slab(
		parent,
		"Canopy",
		Vector3(-HALF, PusherSpec.GLASS_Y_TOP, back),
		Vector3(HALF, PusherSpec.GLASS_Y_TOP + 0.2, PusherSpec.GLASS_Z),
		pearl
	)


## 受け皿より下の前面。金の額に入った印刷パネルと、金物の蹴込み。
static func _build_apron(parent: Node3D) -> void:
	var front := PusherSpec.CABINET_Z_FRONT
	var bottom := PusherSpec.CABINET_Y_BOTTOM
	var kick_top := bottom + 0.9
	_slab(
		parent,
		"Apron",
		Vector3(-HALF, kick_top, front - 0.3),
		Vector3(HALF, PusherSpec.APRON_Y_TOP, front),
		SurfacePalette.pearl()
	)
	# 蹴込みは引っ込める。つま先が入るのは実機の椅子席の作り。
	_slab(
		parent,
		"KickPlate",
		Vector3(-HALF + 0.2, bottom, front - 0.7),
		Vector3(HALF - 0.2, kick_top, front - 0.5),
		SurfacePalette.chrome(),
		0.03
	)
	var low := Vector2(-HALF + 0.42, kick_top + 0.4)
	var high := Vector2(HALF - 0.42, PusherSpec.APRON_Y_TOP - 0.4)
	_framed_art(parent, "ApronArt", low, high, front, ART_APRON, 0.35)


## 金の額に入った印刷パネル。手前(+z)を向く。
static func _framed_art(
	parent: Node3D,
	label: String,
	low: Vector2,
	high: Vector2,
	z: float,
	path: String,
	glow: float,
	frame := 0.12
) -> void:
	var quad := QuadMesh.new()
	quad.size = high - low
	var center := (low + high) * 0.5
	PropBuilder.decor_mesh(
		parent, label, quad, Vector3(center.x, center.y, z + 0.02), SurfacePalette.art(path, glow)
	)
	var gold := SurfacePalette.gold()
	var back := z - 0.02
	var front := z + frame * 0.8
	for edge in [
		["Top", Vector2(low.x - frame, high.y), Vector2(high.x + frame, high.y + frame)],
		["Bottom", Vector2(low.x - frame, low.y - frame), Vector2(high.x + frame, low.y)],
		["Left", Vector2(low.x - frame, low.y), Vector2(low.x, high.y)],
		["Right", Vector2(high.x, low.y), Vector2(high.x + frame, high.y)],
	]:
		var a: Vector2 = edge[1]
		var b: Vector2 = edge[2]
		_slab(
			parent,
			label + "Frame" + str(edge[0]),
			Vector3(a.x, a.y, back),
			Vector3(b.x, b.y, front),
			gold,
			frame * 0.5
		)


## ガラスの箱の柱と横のガラス。前面のガラスは当たり判定を持つので PusherShell にある。
static func _build_glass_box(parent: Node3D) -> void:
	var z := PusherSpec.GLASS_Z
	var half_depth := PusherDressSpec.POST_DEPTH * 0.5
	var bottom := PusherSpec.GLASS_Y_BOTTOM - 0.2
	var ledge := PusherSpec.WALL_TOP_Y + PusherDressSpec.SIDE_DECK_THICKNESS
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var x := _span(side, HALF - PusherDressSpec.POST_WIDTH, HALF)
		_slab(
			parent,
			"Post" + label,
			Vector3(x.x, bottom, z - half_depth),
			Vector3(x.y, PusherSpec.GLASS_Y_TOP, z + half_depth),
			SurfacePalette.gold()
		)
		var post_x := (x.x + x.y) * 0.5
		PropBuilder.beads(
			parent,
			"PostLeds" + label,
			PusherDressSpec.led_points(
				Vector3(post_x, PusherSpec.GLASS_Y_BOTTOM + 0.15, z + half_depth),
				Vector3(post_x, PusherDressSpec.MARQUEE_Y_BOTTOM - 0.1, z + half_depth),
				PusherDressSpec.LED_PITCH
			),
			PusherDressSpec.LED_RADIUS * 1.6,
			SurfacePalette.led_chase()
		)
		# 横のガラス。島の外からも盤面が見える。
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
		_slab(
			parent,
			"SideRail" + label,
			Vector3(minf(x.x, x.y), ledge - 0.04, PusherSpec.BACKBOARD_Z),
			Vector3(maxf(x.x, x.y), ledge + 0.12, z),
			SurfacePalette.gold(),
			0.06
		)


## 盤面の両脇の棚。印刷パネルを敷き、奥に飾りを立てる。
static func _build_side_decks(parent: Node3D) -> void:
	var art := SurfacePalette.art(ART_DECK, 0.45)
	var ornament := load(PropModels.ORNAMENT) as PackedScene
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		var box := PusherDressSpec.side_deck_box(side)
		PropBuilder.decor_rounded(parent, "SideDeck" + label, box, 0.05, SurfacePalette.gold())
		var plane := PlaneMesh.new()
		plane.size = Vector2(box.size.x - 0.16, box.size.z - 0.12)
		var center := box.get_center()
		PropBuilder.decor_mesh(
			parent,
			"SideDeckArt" + label,
			plane,
			Vector3(center.x, box.end.y + 0.005, center.z),
			art
		)
		# 棚の前垂れ。ガラス越しに回収路の側面が見えないように塞ぐ。
		var fascia_z := box.end.z
		_framed_art(
			parent,
			"SideFascia" + label,
			Vector2(box.position.x + 0.10, PusherSpec.GLASS_Y_BOTTOM + 0.05),
			Vector2(box.end.x - 0.10, box.position.y - 0.08),
			fascia_z - 0.08,
			ART_WING,
			0.45,
			0.10
		)
		# モデルは +X が前。左右とも盤面の中央へ顔を向ける。
		PropModels.place(
			parent,
			"Ornament" + label,
			ornament,
			PusherDressSpec.ORNAMENT_HEIGHT,
			Vector3(center.x, box.end.y, PusherDressSpec.ORNAMENT_Z),
			PropModels.TRIPO_FRONT_YAW - side * 0.45
		)


## 抽選画面のまわり。後壁の地、金の額と LED、両袖の印刷。
static func _build_backdrop(parent: Node3D) -> void:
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
	var margin := PusherSpec.SCREEN_BEZEL_MARGIN
	var half := PusherSpec.SCREEN_HALF_WIDTH + margin
	var low := PusherSpec.SCREEN_Y_BOTTOM - margin
	var high := PusherSpec.SCREEN_Y_TOP + margin
	var front := PusherSpec.SCREEN_Z + PusherSpec.SCREEN_BEZEL_DEPTH + 0.05
	var gold := SurfacePalette.gold()
	var rim := 0.12
	_slab(
		parent,
		"ScreenRimTop",
		Vector3(-half - rim, high, z),
		Vector3(half + rim, high + rim, front),
		gold
	)
	_slab(
		parent,
		"ScreenRimBottom",
		Vector3(-half - rim, low - rim, z),
		Vector3(half + rim, low, front),
		gold
	)
	var beads := PusherDressSpec.led_points(
		Vector3(-half, high + rim * 0.5, front),
		Vector3(half, high + rim * 0.5, front),
		PusherDressSpec.LED_PITCH
	)
	for side in [-1.0, 1.0]:
		var x := _span(side, half, half + rim)
		_slab(
			parent,
			"ScreenRim" + _side_name(side),
			Vector3(x.x, low, z),
			Vector3(x.y, high, front),
			gold
		)
		beads.append_array(
			PusherDressSpec.led_points(
				Vector3(side * (half + rim * 0.5), high, front),
				Vector3(side * (half + rim * 0.5), low, front),
				PusherDressSpec.LED_PITCH
			)
		)
		var wing := _span(side, half + rim + 0.12, inner - 0.12)
		_framed_art(
			parent,
			"Wing" + _side_name(side),
			Vector2(wing.x, low),
			Vector2(wing.y, high),
			z + 0.02,
			ART_WING,
			0.7,
			0.07
		)
	PropBuilder.beads(
		parent, "ScreenLeds", beads, PusherDressSpec.LED_RADIUS, SurfacePalette.led_chase()
	)
	# 画面の上、天板まで。
	_framed_art(
		parent,
		"Crest",
		Vector2(-inner + 0.2, high + rim + 0.14),
		Vector2(inner - 0.2, PusherSpec.GLASS_Y_TOP - 0.24),
		z + 0.02,
		ART_CREST,
		0.7,
		0.07
	)
	# 台内の天井灯。実物の照明は PusherShell の SpotLight で、ここは光っている面だけ。
	for lamp_z in [-2.2, -0.4, 1.2]:
		_slab(
			parent,
			"CeilingPanel%d" % int(lamp_z * 10.0),
			Vector3(-inner + 0.4, PusherSpec.GLASS_Y_TOP - 0.10, lamp_z - 0.35),
			Vector3(inner - 0.4, PusherSpec.GLASS_Y_TOP, lamp_z + 0.35),
			SurfacePalette.ceiling_panel(),
			0.03
		)


## 操作台。受け皿の両脇の台と手前の渡し、投入ユニット、ボタン。
static func _build_console(parent: Node3D) -> void:
	var pearl := SurfacePalette.pearl()
	PropBuilder.decor_rounded(
		parent, "ConsoleRail", PusherDressSpec.console_rail_box(), 0.18, pearl
	)
	for side in [-1.0, 1.0]:
		var label := _side_name(side)
		PropBuilder.decor_rounded(
			parent, "ConsolePod" + label, PusherDressSpec.console_pod_box(side), 0.22, pearl
		)
		_build_slot_unit(parent, side)
		_build_button(parent, side)

	# 操作台の下を通る金の帯と LED。
	var front := PusherSpec.CABINET_Z_FRONT + PusherDressSpec.CONSOLE_OVERHANG
	var y := PusherDressSpec.CONSOLE_Y_BOTTOM
	_slab(
		parent,
		"ConsoleTrim",
		Vector3(-HALF - 0.12, y - 0.10, front - 0.30),
		Vector3(HALF + 0.12, y + 0.10, front + 0.05),
		SurfacePalette.gold(),
		0.08
	)
	PropBuilder.beads(
		parent,
		"ConsoleLeds",
		PusherDressSpec.led_points(
			Vector3(-HALF, y, front + 0.05),
			Vector3(HALF, y, front + 0.05),
			PusherDressSpec.LED_PITCH
		),
		PusherDressSpec.LED_RADIUS * 1.4,
		SurfacePalette.led_chase()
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


static func _build_button(parent: Node3D, side: float) -> void:
	var at := PusherDressSpec.button_center(side)
	var ring := CylinderMesh.new()
	ring.top_radius = PusherDressSpec.BUTTON_RADIUS
	ring.bottom_radius = PusherDressSpec.BUTTON_RADIUS + 0.05
	ring.height = 0.10
	PropBuilder.decor_mesh(
		parent,
		"ButtonRing" + _side_name(side),
		ring,
		at + Vector3(0.0, 0.05, 0.0),
		SurfacePalette.chrome()
	)
	var dome := SphereMesh.new()
	dome.radius = PusherDressSpec.BUTTON_RADIUS * 0.82
	dome.height = 0.26
	PropBuilder.decor_mesh(
		parent,
		"Button" + _side_name(side),
		dome,
		at + Vector3(0.0, 0.10, 0.0),
		SurfacePalette.button_lens()
	)


## ガラスの上に張り出した内照の看板。
static func _build_marquee(parent: Node3D) -> void:
	var box := PusherDressSpec.marquee_box()
	PropBuilder.decor_rounded(parent, "Marquee", box, 0.30, SurfacePalette.pearl())
	var frame := PusherDressSpec.MARQUEE_FRAME
	var low := Vector2(box.position.x + frame * 2.6, box.position.y + frame * 2.0)
	var high := Vector2(box.end.x - frame * 2.6, box.end.y - frame * 2.0)
	_framed_art(parent, "MarqueeArt", low, high, box.end.z, ART_MARQUEE, 1.0, frame)
	var z := box.end.z + frame * 0.8
	var points := PackedVector3Array()
	for y in [low.y - frame * 0.5, high.y + frame * 0.5]:
		points.append_array(
			PusherDressSpec.led_points(
				Vector3(low.x, y, z), Vector3(high.x, y, z), PusherDressSpec.LED_PITCH
			)
		)
	PropBuilder.beads(
		parent, "MarqueeLeds", points, PusherDressSpec.LED_RADIUS * 1.4, SurfacePalette.led_chase()
	)
	# 看板の下から操作台を照らす灯り。実機は看板の底に照明が入っている。
	var lamp := SpotLight3D.new()
	lamp.name = "ConsoleLamp"
	lamp.position = Vector3(0.0, box.position.y - 0.1, box.end.z + 0.9)
	lamp.rotation_degrees = Vector3(-88.0, 0.0, 0.0)
	lamp.light_color = Color(1.0, 0.93, 0.82)
	lamp.light_energy = 2.2
	lamp.spot_range = 17.0
	lamp.spot_angle = 48.0
	lamp.spot_angle_attenuation = 0.6
	# 白い樹脂に灯りの形がそのまま映ると、白い塊になる。
	lamp.light_specular = 0.0
	lamp.shadow_enabled = false
	parent.add_child(lamp)
