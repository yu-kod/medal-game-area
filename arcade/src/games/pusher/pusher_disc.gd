class_name PusherDisc
extends RefCounted

## 角の円い抽選盤。飾りで、回らず、玉も入らない。枚数も書かない(存在しない抽選の情報になる)。
##
## 実機の写真と同じく、乳白の板に穴を抜き、穴のまわりに LED を並べ、透明の囲いを立てる。
## 部品表は docs/cabinet-parts.md。盤の座標系は z が盤の表の向き。

const OUTER_HOLES := 10
const INNER_HOLES := 5
const PLATE := 0.08
## 囲いと縁が、盤の板より外へ出る量。
const MARGIN := 0.20
## 盤の起こし方。-90 度で水平。
const TILT := -1.10
## 前面のガラスとのすきま。
const GAP := 0.15


## 角に収まる半径(囲いまで)。half は角の間口の半分、count は席の数。
## 奥ほど狭まる三角の床に、傾いた円を入れたときに、両脇の席とガラスの両方に触れない大きさ。
static func fit_radius(half: float, count: int) -> float:
	var slant := PI / count
	var lie := absf(sin(TILT))
	var reach := sqrt(pow(cos(slant), 2.0) + pow(lie * sin(slant), 2.0))
	return (half * cos(slant) - GAP * sin(slant)) / (reach + lie * sin(slant))


## 盤の中心の奥行き。手前の縁がガラスから GAP だけ離れる。
static func center_z(radius: float) -> float:
	return -(radius * absf(sin(TILT)) + GAP)


## floor_y は軸を立てる床の高さ。
static func build(parent: Node3D, fit: float, y: float, floor_y: float) -> void:
	var radius := fit - MARGIN
	var disc := Node3D.new()
	disc.name = "Disc"
	disc.position = Vector3(0.0, y, center_z(fit))
	disc.rotation.x = TILT
	parent.add_child(disc)

	var inner := radius * 0.44
	var ring_hole := radius * 0.135
	_build_plate(disc, "Outer", Vector2(inner - 0.05, radius), OUTER_HOLES, ring_hole, 0.0)
	_build_plate(disc, "Inner", Vector2(0.0, inner), INNER_HOLES, ring_hole * 0.8, 0.12)
	_build_rim(disc, radius)
	_build_fence(disc, fit - 0.04)
	_ring(disc, "InnerRing", inner, 0.035, 0.12 + PLATE * 0.5, SurfacePalette.gold())

	# 裏の皿と、皿を受ける腕 3 本、床から立つ軸。
	_cylinder(disc, "Tray", Vector2(radius * 0.7, radius), 0.30, -0.24, SurfacePalette.steel())
	for i in 3:
		var arm := PropBuilder.decor_box(
			disc,
			"Arm%d" % i,
			Vector3(radius * 0.85, 0.12, 0.10),
			Vector3.ZERO,
			SurfacePalette.chrome()
		)
		arm.basis = Basis(Vector3.BACK, TAU * i / 3.0 + PI * 0.5)
		arm.position = arm.basis.x * radius * 0.42 + Vector3(0.0, 0.0, -0.44)
	_cylinder(disc, "Hub", Vector2(0.30, 0.30), 0.40, -0.56, SurfacePalette.chrome())
	var top := disc.transform * Vector3(0.0, 0.0, -0.66)
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.17
	shaft.bottom_radius = 0.17
	shaft.height = top.y - floor_y
	PropBuilder.decor_mesh(
		parent,
		"Shaft",
		shaft,
		Vector3(top.x, (top.y + floor_y) * 0.5, top.z),
		SurfacePalette.chrome()
	)
	var foot := CylinderMesh.new()
	foot.top_radius = 0.42
	foot.bottom_radius = 0.42
	foot.height = 0.05
	PropBuilder.decor_mesh(
		parent, "ShaftFoot", foot, Vector3(top.x, floor_y + 0.025, top.z), SurfacePalette.chrome()
	)
	var bolts := PackedVector3Array()
	for i in 6:
		var angle := TAU * i / 6.0
		bolts.append(Vector3(top.x + cos(angle) * 0.32, floor_y + 0.05, top.z + sin(angle) * 0.32))
	PropBuilder.bolts(parent, "ShaftBolts", bolts, Vector3.UP)


## 穴を抜いた輪の板。radii は内と外の半径。穴は輪の真ん中に等間隔。
static func _build_plate(
	disc: Node3D, label: String, radii: Vector2, holes: int, hole: float, z: float
) -> void:
	var middle := radii.x + (radii.y - radii.x) * (0.5 if radii.x > 0.0 else 0.62)
	for i in holes:
		var turn := TAU * i / holes
		var face := PartPalette.milk(i % 2 == 0)
		for side: float in [-1.0, 1.0]:
			var piece := PropBuilder.decor_mesh(
				disc,
				"%sPlate%d%s" % [label, i, "A" if side < 0.0 else "B"],
				SheetMetal.cut_plate(half_sector(radii, PI / holes, middle, hole, side), PLATE),
				Vector3(0.0, 0.0, z),
				face
			)
			piece.rotation.z = turn
		var at := Vector3(cos(turn) * middle, sin(turn) * middle, z)
		# 穴の奥の暗い筒と、穴のふちの透明な輪、輪に埋めた LED。
		_cylinder(
			disc,
			"%sWell%d" % [label, i],
			Vector2(hole, hole),
			0.02,
			z - PLATE * 0.5 - 0.01,
			SurfacePalette.backdrop(),
			at
		)
		_ring(
			disc,
			"%sCollar%d" % [label, i],
			hole + 0.02,
			0.022,
			z + PLATE * 0.5,
			SurfacePalette.chrome(),
			at
		)
		for led in 8:
			var angle := TAU * led / 8.0
			var lens := SphereMesh.new()
			lens.radius = 0.034
			lens.height = 0.045
			lens.radial_segments = 8
			lens.rings = 4
			PropBuilder.decor_mesh(
				disc,
				"%sLed%d_%d" % [label, i, led],
				lens,
				at + Vector3(cos(angle), sin(angle), 0.0) * (hole + 0.075) + Vector3(0, 0, 0.045),
				PartPalette.red_led() if radii.x > 0.0 else PartPalette.blue_led()
			)


## 穴の真ん中で縦に割った、扇形の片割れの輪郭(反時計回り)。
## 穴の開いた多角形はそのままでは三角形に割れないので、半分ずつ作って並べる。
static func half_sector(
	radii: Vector2, half_angle: float, middle: float, hole: float, side: float
) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 7:
		out.append(Vector2(radii.y, 0.0).rotated(half_angle * i / 6.0))
	if radii.x > 0.0:
		for i in 7:
			out.append(Vector2(radii.x, 0.0).rotated(half_angle * (6 - i) / 6.0))
	else:
		out.append(Vector2.ZERO)
	for i in 13:
		out.append(Vector2(middle, 0.0) + Vector2(-hole, 0.0).rotated(-PI * i / 12.0))
	if side < 0.0:
		for i in out.size():
			out[i].y = -out[i].y
		out.reverse()
	return out


## 縁の飾り。めっきした台形の駒を、輪に沿ってねじで並べる。
static func _build_rim(disc: Node3D, radius: float) -> void:
	_ring(disc, "Rim", radius, 0.06, 0.0, SurfacePalette.gold())
	var count := 28
	var mesh := RoundedBox.mesh(Vector3(0.14, TAU * radius / count * 0.62, 0.10), 0.03)
	for i in count:
		var angle := TAU * i / count
		var block := PropBuilder.decor_mesh(
			disc,
			"RimBlock%d" % i,
			mesh,
			Vector3(cos(angle), sin(angle), 0.0) * (radius + 0.03) + Vector3(0.0, 0.0, 0.05),
			SurfacePalette.gold()
		)
		block.rotation.z = angle


## 透明の囲い。支柱 8 本で盤に立て、上に LED の帯を渡す。
static func _build_fence(disc: Node3D, radius: float) -> void:
	var wall := CylinderMesh.new()
	wall.top_radius = radius
	wall.bottom_radius = radius
	wall.height = 0.34
	wall.radial_segments = 48
	wall.cap_top = false
	wall.cap_bottom = false
	var glass := PropBuilder.decor_mesh(
		disc, "Fence", wall, Vector3(0.0, 0.0, 0.17), PartPalette.acrylic()
	)
	glass.rotation.x = PI * 0.5
	_ring(disc, "FenceTop", radius, 0.018, 0.34, PartPalette.acrylic_edge())
	_ring(disc, "LedBand", radius, 0.045, 0.62, SurfacePalette.chrome())
	for i in 8:
		var angle := TAU * i / 8.0
		var out := Vector3(cos(angle), sin(angle), 0.0)
		var post := PropBuilder.decor_box(
			disc,
			"FencePost%d" % i,
			Vector3(0.04, 0.09, 0.74),
			out * radius + Vector3(0.0, 0.0, 0.28),
			SurfacePalette.chrome()
		)
		post.rotation.z = angle
	var leds := PackedVector3Array()
	for i in 40:
		var angle := TAU * i / 40.0
		leds.append(Vector3(cos(angle) * radius, sin(angle) * radius, 0.665))
	PropBuilder.beads(disc, "BandLeds", leds, 0.028, SurfacePalette.led_chase())


## 盤と同じ向きに寝た輪。
static func _ring(
	disc: Node3D,
	label: String,
	radius: float,
	thick: float,
	z: float,
	material: Material,
	at := Vector3.ZERO
) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - thick
	torus.outer_radius = radius + thick
	torus.rings = 48 if radius > 0.5 else 16
	torus.ring_segments = 8
	var visual := PropBuilder.decor_mesh(disc, label, torus, Vector3(at.x, at.y, z), material)
	visual.rotation.x = PI * 0.5


## 盤と同じ向きの円筒。radii は裏と表の半径。
static func _cylinder(
	disc: Node3D,
	label: String,
	radii: Vector2,
	height: float,
	z: float,
	material: Material,
	at := Vector3.ZERO
) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radii.x
	mesh.top_radius = radii.y
	mesh.height = height
	mesh.radial_segments = 48 if radii.y > 0.5 else 16
	mesh.rings = 1
	var visual := PropBuilder.decor_mesh(disc, label, mesh, Vector3(at.x, at.y, z), material)
	visual.rotation.x = PI * 0.5
