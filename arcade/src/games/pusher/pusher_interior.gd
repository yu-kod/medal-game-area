class_name PusherInterior
extends RefCounted

## ガラスの箱の中 ── 盤の脇の台、透明のガード、光の棒、画面まわり、席の札。
##
## 部品は 1 つずつ、板厚・曲げ・留め方が決まった実物として組む。
## 部品表は docs/cabinet-parts.md、寸法は PusherDressSpec。当たり判定は持たない。

const ART_SIDE_FOIL := "res://assets/textures/cabinet/side_foil.png"
const ART_LATTICE := "res://assets/textures/cabinet/lattice.png"
const ART_ARROW := "res://assets/textures/cabinet/arrow.png"
const ART_ENTRY := "res://assets/textures/cabinet/entry.jpg"

const T := PusherDressSpec.SHEET
const HALF := PusherSpec.CABINET_HALF_WIDTH


static func build(parent: Node3D, seat: int) -> void:
	for side: float in [-1.0, 1.0]:
		var label := "L" if side < 0.0 else "R"
		_build_bench(parent, side, label)
		_build_light_rod(parent, side, label)
		_build_guard(parent, side, label)
		_build_arrow(parent, side, label)
		_build_column(parent, side, label)
	_build_backboard(parent)
	_build_screen_cover(parent)
	_build_station_sign(parent, seat)


## 樹脂の板。面は透明、切り口だけ光る。
static func acrylic_plate(outline: PackedVector2Array, thickness: float) -> ArrayMesh:
	var mesh := SheetMetal.cut_plate(outline, thickness)
	mesh.surface_set_material(0, PartPalette.acrylic())
	mesh.surface_set_material(1, PartPalette.acrylic_edge())
	return mesh


## 台の斜面に張り付く座標系。x が斜面を上る向き、y が面から離れる向き、原点は斜面の下の折り目。
static func _on_slope(parent: Node3D, side: float, label: String) -> Node3D:
	var profile := PusherDressSpec.bench_profile(side)
	var foot := profile[2]
	var up := (profile[3] - foot).normalized()
	var x := Vector3(up.x, up.y, 0.0)
	var y := Vector3(-up.y * side, up.x * side, 0.0)
	var slope := Node3D.new()
	slope.name = "Slope" + label
	slope.transform = Transform3D(Basis(x, y, x.cross(y)), Vector3(foot.x, foot.y, 0.0))
	parent.add_child(slope)
	return slope


## 盤の脇の台。側壁の上端から外側の棚まで、折り曲げた 1 枚の板。
static func _build_bench(parent: Node3D, side: float, label: String) -> void:
	var back := PusherSpec.BACKBOARD_Z
	var front := PusherDressSpec.BENCH_Z_FRONT
	var profile := PusherDressSpec.bench_profile(side)
	PropBuilder.decor_mesh(
		parent,
		"Bench" + label,
		SheetMetal.folded(profile, front - back, T, 0.05),
		Vector3(0.0, 0.0, (front + back) * 0.5),
		SurfacePalette.inner_wall()
	)
	# 側壁に留めるねじ。盤の側から見える。
	var rivets := PackedVector3Array()
	var lid := PackedVector3Array()
	for z: float in [-2.9, -2.1, -1.3, -0.5, 0.3, 1.1]:
		rivets.append(Vector3(side * PusherSpec.WALL_X_INNER, PusherSpec.WALL_TOP_Y - 0.14, z))
		lid.append(Vector3(side * 3.53, profile[4].y + T * 0.5, z))
	PropBuilder.bolts(parent, "WallBolts" + label, rivets, Vector3(-side, 0.0, 0.0), 0.03)
	PropBuilder.bolts(parent, "BenchBolts" + label, lid, Vector3.UP)

	var slope := _on_slope(parent, side, label)
	# 斜面に重ねるパンチングの板と、奥の箔の印刷板。
	var mesh_half := PusherDressSpec.PUNCH_HALF
	var punch := PropBuilder.decor_mesh(
		slope,
		"Punch",
		SheetMetal.cut_plate(SheetMetal.rect(mesh_half, 0.08), T),
		Vector3(0.80, T, _along(slope, 0.55)),
		PartPalette.punched()
	)
	punch.basis = Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
	_face_bolts(slope, "PunchBolts", punch, mesh_half - Vector2.ONE * 0.10, T * 0.5, 0.0)

	var foil_half := PusherDressSpec.FOIL_HALF
	var plate := SheetMetal.cut_plate(SheetMetal.rect(foil_half, 0.28), 0.04)
	plate.surface_set_material(0, LightPalette.foil(ART_SIDE_FOIL, 0.10, 90.0))
	plate.surface_set_material(1, PartPalette.acrylic_edge())
	var foil := PropBuilder.decor_mesh(
		slope, "Foil", plate, Vector3(0.80, 0.16, _along(slope, -2.05)), null
	)
	foil.basis = Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
	# 四隅の支柱で台から浮かせる。
	_face_bolts(slope, "FoilBolts", foil, foil_half - Vector2(0.14, 0.24), 0.02, 0.16)

	# 台の手前の端を塞ぐ板。投入口の銘板もここにねじで付く。
	var fascia := PusherDressSpec.fascia_outline(side)
	PropBuilder.decor_mesh(
		parent,
		"Fascia" + label,
		SheetMetal.cut_plate(fascia, T),
		Vector3(0.0, 0.0, front),
		SurfacePalette.chrome()
	)
	var points := PackedVector3Array()
	for at: Vector2 in [
		Vector2(2.12, 1.45), Vector2(3.5, 2.2), Vector2(2.12, 0.2), Vector2(3.5, 0.2)
	]:
		points.append(Vector3(side * at.x, at.y, front + T * 0.5))
	PropBuilder.bolts(parent, "FasciaBolts" + label, points, Vector3.BACK)
	PropBuilder.bolted_print(
		parent,
		"FasciaArt" + label,
		Vector2(0.60, 0.16),
		Vector3(side * 2.81, 1.05, front + T * 0.5),
		SurfacePalette.art(ART_ENTRY, 0.35)
	)


## 台の座標系で、奥行き z にあたる値。左右で軸の向きが逆になる。
static func _along(slope: Node3D, z: float) -> float:
	return z * slope.basis.z.z


## 斜面に寝かせた板の四隅のねじ。gap があれば、板の裏に支柱も立てる。
static func _face_bolts(
	slope: Node3D, label: String, plate: MeshInstance3D, half: Vector2, top: float, gap: float
) -> void:
	var points := PackedVector3Array()
	for corner in PropBuilder.corners(half, Vector3(0.0, 0.0, top)):
		points.append(plate.transform * corner)
	PropBuilder.bolts(slope, label, points, Vector3.UP)
	if gap <= 0.0:
		return
	for i in points.size():
		var post := CylinderMesh.new()
		post.top_radius = 0.035
		post.bottom_radius = 0.035
		post.height = gap
		post.radial_segments = 10
		PropBuilder.decor_mesh(
			slope,
			"%sPost%d" % [label, i],
			post,
			points[i] - Vector3(0.0, top + gap * 0.5, 0.0),
			PartPalette.bolt()
		)


## 気泡入りアクリルの光る丸棒。両端は金物の筒に差し、途中は帯の金具で台に留める。
static func _build_light_rod(parent: Node3D, side: float, label: String) -> void:
	var radius := PusherDressSpec.TUBE_RADIUS
	var path := PusherDressSpec.side_tube(side)
	PropBuilder.decor_mesh(
		parent,
		"SideTube" + label,
		TubeMesh.mesh(path, radius),
		Vector3.ZERO,
		LightPalette.ice(PusherDress.FROST, PusherDress.ICE, 1.5, Vector2(26.0, 4.2), 70.0)
	)
	for end: Array in [["Front", path[0], path[1]], ["Back", path[-1], path[-2]]]:
		var at: Vector3 = end[1]
		var inward: Vector3 = (end[2] - at).normalized()
		var sleeve := CylinderMesh.new()
		sleeve.top_radius = radius + 0.03
		sleeve.bottom_radius = radius + 0.03
		sleeve.height = 0.24
		sleeve.radial_segments = 20
		var visual := PropBuilder.decor_mesh(
			parent, "Sleeve%s%s" % [end[0], label], sleeve, at, SurfacePalette.chrome()
		)
		visual.basis = Basis(Quaternion(Vector3.UP, inward))
	# 奥の筒を背板へ留める腕。
	var top := path[-1]
	var reach := top.z - PusherSpec.BACKBOARD_Z
	PropBuilder.decor_box(
		parent,
		"RodArm" + label,
		Vector3(0.12, 0.05, reach),
		Vector3(top.x, top.y, top.z - reach * 0.5),
		SurfacePalette.chrome()
	)
	var slope := parent.get_node("Slope" + label) as Node3D
	var strap := SheetMetal.folded(PusherDressSpec.strap_profile(), 0.14, T, 0.03)
	for z: float in [1.45, 0.1, -1.25]:
		var node := PropBuilder.decor_mesh(
			slope,
			"Strap%d" % int(z * 100.0),
			strap,
			Vector3(0.0, 0.0, _along(slope, z)),
			PartPalette.bolt()
		)
		var feet := PackedVector3Array()
		for x: float in [-0.21, 0.21]:
			feet.append(Vector3(PusherDressSpec.ROD_AT.x + x, T * 1.6, node.position.z))
		PropBuilder.bolts(slope, "StrapBolts%d" % int(z * 100.0), feet, Vector3.UP, 0.03)


## 側壁の上に立つ透明のガードと、その足元の LED の棒。
static func _build_guard(parent: Node3D, side: float, label: String) -> void:
	var deck := PusherSpec.WALL_TOP_Y + 0.02 + T * 0.5
	var x := side * PusherDressSpec.GUARD_X
	var plate := PropBuilder.decor_mesh(
		parent,
		"Guard" + label,
		acrylic_plate(PusherDressSpec.guard_outline(), 0.05),
		Vector3(x, deck, 0.0),
		null
	)
	plate.rotation.y = -PI * 0.5
	# L 字の足 3 つ。台の折り返しと、ガードの外側に 1 本ずつ留める。
	var foot := PackedVector2Array([Vector2(0.03, 0.16), Vector2(0.03, 0.01), Vector2(0.16, 0.01)])
	for i in foot.size():
		foot[i].x *= side
	var mesh := SheetMetal.folded(foot, 0.16, T, 0.02)
	for z: float in [-1.9, -0.4, 1.0]:
		var at := Vector3(x, deck, z)
		PropBuilder.decor_mesh(
			parent, "GuardFoot%s%d" % [label, int(z * 10.0)], mesh, at, PartPalette.bolt()
		)
		PropBuilder.bolts(
			parent,
			"GuardBolt%s%d" % [label, int(z * 10.0)],
			PackedVector3Array([at + Vector3(-side * 0.025, 0.10, 0.0)]),
			Vector3(-side, 0.0, 0.0),
			0.035
		)
	# LED の基板を封じた角棒(PusherField.WallLeds が中の粒)。
	var length := PusherDressSpec.BENCH_Z_FRONT - PusherSpec.BACKBOARD_Z - 0.5
	var bar := PropBuilder.decor_box(
		parent,
		"LedBar" + label,
		Vector3(0.07, 0.07, length),
		Vector3(side * (PusherSpec.WALL_X_INNER + 0.1), deck + 0.035, 1.55 - length * 0.5),
		PartPalette.acrylic()
	)
	for z: float in [-length * 0.5, length * 0.5]:
		PropBuilder.decor_box(
			parent,
			"LedBarCap%s%s" % [label, "F" if z > 0.0 else "B"],
			Vector3(0.10, 0.10, 0.08),
			bar.position + Vector3(0.0, 0.015, z),
			PartPalette.bolt()
		)


## 投入口の赤い矢印。鏡面の小板に貼り、足を台に留める。
static func _build_arrow(parent: Node3D, side: float, label: String) -> void:
	var deck := PusherSpec.WALL_TOP_Y + 0.02 + T * 0.5
	var holder := Node3D.new()
	holder.name = "EntryArrow" + label
	holder.position = Vector3(side * 2.02, deck, PusherSpec.RAIL_Z + 0.42)
	holder.rotation.y = -side * 0.35
	parent.add_child(holder)
	var bend := PackedVector2Array(
		[Vector2(-0.16, 0.012), Vector2(0.0, 0.012), Vector2(0.06, 0.52)]
	)
	var stand := PropBuilder.decor_mesh(
		holder,
		"Stand",
		SheetMetal.folded(bend, 0.50, T, 0.02),
		Vector3.ZERO,
		SurfacePalette.inner_wall()
	)
	# 折り線を横向きにし、面を手前へ向ける。
	stand.rotation.y = PI * 0.5
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.44
	var uv := Vector3(side, 1.0, 1.0)
	var decal := PropBuilder.decor_mesh(
		holder,
		"Label",
		quad,
		Vector3(0.0, 0.28, -0.012),
		SurfacePalette.cutout(ART_ARROW, 0.4, uv.x > 0.0)
	)
	decal.rotation.x = 0.12


## 画面の両脇の灯り。コの字に曲げた箱に気泡入りの樹脂板を嵌め、前に抜き板を重ねる。
static func _build_column(parent: Node3D, side: float, label: String) -> void:
	var low := PusherSpec.SCREEN_Y_BOTTOM + 0.02
	var high := PusherSpec.SCREEN_Y_TOP + PusherSpec.SCREEN_BEZEL_MARGIN
	var half := Vector2(PusherDressSpec.COLUMN_WIDTH, high - low) * 0.5
	var column := Node3D.new()
	column.name = "Column" + label
	column.position = Vector3(
		side * (PusherDressSpec.COLUMN_X_INNER + half.x + 0.03),
		(low + high) * 0.5,
		PusherSpec.BACKBOARD_Z + 0.16
	)
	parent.add_child(column)
	var a := half.x + 0.03
	var case := (
		PropBuilder
		. decor_mesh(
			column,
			"Case",
			(
				SheetMetal
				. folded(
					PackedVector2Array(
						[
							Vector2(-a + 0.05, 0.12),
							Vector2(-a, 0.12),
							Vector2(-a, -0.14),
							Vector2(a, -0.14),
							Vector2(a, 0.12),
							Vector2(a - 0.05, 0.12),
						]
					),
					half.y * 2.0,
					T,
					0.015
				)
			),
			Vector3.ZERO,
			SurfacePalette.chrome()
		)
	)
	case.basis = Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var ice := SheetMetal.cut_plate(SheetMetal.rect(half), 0.08)
	PropBuilder.decor_mesh(
		column,
		"Ice",
		ice,
		Vector3(0.0, 0.0, 0.06),
		LightPalette.ice(PusherDress.CYAN, PusherDress.BLUE, 1.5, Vector2(17.0, 92.0), 1.0)
	)
	var face := QuadMesh.new()
	face.size = half * 2.0
	PropBuilder.decor_mesh(
		column, "Lattice", face, Vector3(0.0, 0.0, 0.14), SurfacePalette.cutout(ART_LATTICE, 0.0)
	)
	PropBuilder.bolts(
		column,
		"Bolts",
		PropBuilder.corners(half - Vector2(0.03, 0.06), Vector3(0.0, 0.0, 0.14)),
		Vector3.BACK,
		0.03
	)


## 背板。継ぎ目で分かれた 3 枚を、上下の端でねじ留めする。
static func _build_backboard(parent: Node3D) -> void:
	var inner := HALF - 0.24
	var low := PusherSpec.WALL_TOP_Y
	var high := PusherSpec.GLASS_Y_TOP
	var points := PackedVector3Array()
	for index: int in [-1, 0, 1]:
		var width := inner * 2.0 / 3.0
		var center := Vector3(index * width, (low + high) * 0.5, PusherSpec.BACKBOARD_Z)
		PropBuilder.decor_mesh(
			parent,
			"Backboard%d" % (index + 1),
			SheetMetal.cut_plate(
				SheetMetal.rect(Vector2(width * 0.5 - 0.008, (high - low) * 0.5)), T
			),
			center,
			SurfacePalette.backdrop() if index == 0 else SurfacePalette.steel()
		)
		points.append_array(
			PropBuilder.corners(
				Vector2(width * 0.5 - 0.12, (high - low) * 0.5 - 0.12),
				center + Vector3(0.0, 0.0, T * 0.5)
			)
		)
	PropBuilder.bolts(parent, "BackboardBolts", points, Vector3.BACK)
	# 台内の天井灯。実物の照明は PusherShell の SpotLight で、ここは光っている面だけ。
	# 細く間を空けて並べる。一面を白くすると、金物に映る明暗が消えて樹脂に見える。
	for lamp_z: float in [-2.2, -0.4, 1.2]:
		PropBuilder.decor_box(
			parent,
			"CeilingPanel%d" % int(lamp_z * 10.0),
			Vector3(inner * 2.0 - 1.8, 0.08, 0.36),
			Vector3(0.0, high - 0.04, lamp_z),
			SurfacePalette.ceiling_panel()
		)


## 画面の前の透明の保護板。四隅の支柱で背板から浮かせる。
static func _build_screen_cover(parent: Node3D) -> void:
	var margin := PusherSpec.SCREEN_BEZEL_MARGIN + 0.05
	var half := Vector2(
		PusherSpec.SCREEN_HALF_WIDTH + margin,
		(PusherSpec.SCREEN_Y_TOP - PusherSpec.SCREEN_Y_BOTTOM) * 0.5 + margin
	)
	var z := PusherSpec.SCREEN_Z + PusherSpec.SCREEN_BEZEL_DEPTH + 0.04
	var center := Vector3(0.0, (PusherSpec.SCREEN_Y_TOP + PusherSpec.SCREEN_Y_BOTTOM) * 0.5, z)
	PropBuilder.decor_mesh(
		parent, "ScreenCover", acrylic_plate(SheetMetal.rect(half, 0.06), 0.03), center, null
	)
	var points := PropBuilder.corners(half - Vector2.ONE * 0.07, center + Vector3(0.0, 0.0, 0.015))
	PropBuilder.bolts(parent, "ScreenBolts", points, Vector3.BACK, 0.045)
	for i in points.size():
		var length := z - PusherSpec.BACKBOARD_Z
		PropBuilder.decor_box(
			parent,
			"ScreenPost%d" % i,
			Vector3(0.05, 0.05, length),
			points[i] - Vector3(0.0, 0.0, length * 0.5 + 0.015),
			PartPalette.bolt()
		)


## 席の札。厚い透明板を下の溝の LED で縁から照らす。背板から 2 本の腕で持ち出す。
static func _build_station_sign(parent: Node3D, seat: int) -> void:
	var size := PusherDressSpec.SIGN_SIZE
	var board := Node3D.new()
	board.name = "StationSign"
	board.position = Vector3(
		0.0, PusherDressSpec.SIGN_Y_BOTTOM + size.y * 0.5, PusherSpec.BACKBOARD_Z + 0.42
	)
	board.rotation.x = 0.16
	parent.add_child(board)
	var half := size.x * 0.5
	var foot := size.x * 0.40
	var outline := PackedVector2Array([Vector2(-foot, -size.y * 0.5), Vector2(foot, -size.y * 0.5)])
	for point in TubeMesh.bend(
		Vector3(half, size.y * 0.32, 0.0),
		Vector3(0.0, size.y * 0.68, 0.0),
		Vector3(-half, size.y * 0.32, 0.0),
		20
	):
		outline.append(Vector2(point.x, point.y))
	PropBuilder.decor_mesh(board, "Board", acrylic_plate(outline, 0.10), Vector3.ZERO, null)
	# 裏に彫った筋。縁から入った光を拾う。
	for i in range(-8, 9):
		var x := i * size.x * 0.046
		PropBuilder.decor_box(
			board,
			"Line%d" % i,
			Vector3(0.018, size.y * 0.78, 0.01),
			Vector3(x, -0.02, -0.055),
			PartPalette.engraved()
		)
	var text := Label3D.new()
	text.name = "Number"
	text.text = "STATION %d" % (seat + 1)
	text.font = load("res://assets/fonts/bungee.woff2")
	text.font_size = 128
	text.outline_size = 0
	text.pixel_size = 0.0036
	text.modulate = Color(1.5, 1.55, 1.65)
	text.position = Vector3(0.0, -0.04, 0.056)
	board.add_child(text)
	# 下の溝。コの字に曲げた板で、板の下端をくわえる。
	var channel := PropBuilder.decor_mesh(
		board,
		"Channel",
		SheetMetal.folded(
			PackedVector2Array(
				[
					Vector2(-0.08, 0.08),
					Vector2(-0.08, -0.08),
					Vector2(0.08, -0.08),
					Vector2(0.08, 0.08)
				]
			),
			foot * 2.0 + 0.1,
			T,
			0.02
		),
		Vector3(0.0, -size.y * 0.5, 0.0),
		SurfacePalette.chrome()
	)
	channel.rotation.y = PI * 0.5
	for side: float in [-1.0, 1.0]:
		var at := Vector3(
			side * (foot - 0.3), PusherDressSpec.SIGN_Y_BOTTOM - 0.02, PusherSpec.BACKBOARD_Z + 0.2
		)
		PropBuilder.decor_box(
			parent,
			"SignArm%s" % ("L" if side < 0.0 else "R"),
			Vector3(0.10, 0.06, 0.44),
			at,
			SurfacePalette.chrome()
		)
