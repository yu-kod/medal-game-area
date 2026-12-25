class_name PusherTower
extends RefCounted

## 島の中央塔。店内のどこからでも見える、この台の看板。
##
## 実機の大型プッシャーは、島の真ん中に円い抽選機や看板が載っている。
## 丸く並べた角パイプの骨組みに、曲げた内照パネルを張り、継ぎ目を金物の帯とねじで押さえる。
## 部品表は docs/cabinet-parts.md。

const ART_DRUM := "res://assets/textures/cabinet/drum.png"
const LED_PITCH := 0.42
const LED_RADIUS := 0.10


## merge を切ると、部品を結合せずに残す(テストが 1 つずつ調べる)。
static func build(island: Node3D, station_count: int, merge := true) -> void:
	# 席と同じ親に直に置くと、まとめるときに席の動く部品まで巻き込む。
	var parent := Node3D.new()
	parent.name = "Tower"
	island.add_child(parent)
	var apothem := PusherSpec.station_apothem(station_count)
	var gold := SurfacePalette.gold()

	# 席の裏を埋める芯。席と席のあいだからだけ見える。
	_drum(
		parent,
		"TowerCore",
		Vector2(apothem * 0.92, apothem * 0.92),
		PusherSpec.CABINET_Y_BOTTOM,
		PusherSpec.TOWER_BAND_Y_BOTTOM,
		SurfacePalette.backdrop()
	)

	var band := apothem * PusherSpec.TOWER_BAND_WIDTH
	_drum(
		parent,
		"TowerBand",
		Vector2(band, band),
		PusherSpec.TOWER_BAND_Y_BOTTOM,
		PusherSpec.TOWER_BAND_Y_TOP,
		LightPalette.ice(PusherDress.ICE, PusherDress.CYAN, 1.3, Vector2(150.0, 34.0), 0.5)
	)
	_rim(parent, "BandRimBottom", band, PusherSpec.TOWER_BAND_Y_BOTTOM)
	_rim(parent, "BandRimTop", band, PusherSpec.TOWER_BAND_Y_TOP)

	# 帯から胴へ広がる受け。無塗装の板を継いだ円すい。
	var drum := apothem * PusherSpec.TOWER_DRUM_WIDTH
	_drum(
		parent,
		"TowerFlare",
		Vector2(band, drum),
		PusherSpec.TOWER_BAND_Y_TOP,
		PusherSpec.TOWER_DRUM_Y_BOTTOM,
		SurfacePalette.chrome()
	)
	var seams := art_copies(drum, PusherSpec.TOWER_DRUM_Y_TOP - PusherSpec.TOWER_DRUM_Y_BOTTOM, 2.0)
	var low := PusherSpec.TOWER_BAND_Y_BOTTOM
	var neck := PusherSpec.TOWER_BAND_Y_TOP
	var chin := PusherSpec.TOWER_DRUM_Y_BOTTOM
	var brow := PusherSpec.TOWER_DRUM_Y_TOP
	# 骨組みの管が、そのままパネルの継ぎ目を押さえる。胴の継ぎ目は絵の切れ目に合わせる。
	_ribs(parent, "BandRib", seams * 3, Vector2(band, band), Vector2(low, neck))
	_ribs(parent, "FlareRib", seams * 3, Vector2(band, drum), Vector2(neck, chin))
	_ribs(parent, "DrumRib", seams, Vector2(drum, drum), Vector2(chin, brow))
	_wrapped(
		parent,
		"TowerDrum",
		drum,
		PusherSpec.TOWER_DRUM_Y_BOTTOM,
		PusherSpec.TOWER_DRUM_Y_TOP,
		ART_DRUM,
		2.0
	)
	_rim(parent, "DrumRimBottom", drum, PusherSpec.TOWER_DRUM_Y_BOTTOM)
	_rim(parent, "DrumRimTop", drum, PusherSpec.TOWER_DRUM_Y_TOP)
	# 上は平らな蓋。飾りの柱を、蓋の縁から渡した斜めの管で支える。
	_drum(parent, "Lid", Vector2(drum, drum), brow - 0.1, brow + 0.05, SurfacePalette.steel())
	var crown := PusherSpec.TOWER_CROWN_Y_TOP
	_drum(parent, "Mast", Vector2(0.28, 0.28), brow, crown, SurfacePalette.chrome())
	_drum(parent, "MastCap", Vector2(0.7, 0.7), crown - 0.12, crown, SurfacePalette.chrome())
	for i in 6:
		var out := Vector3(sin(TAU * i / 6.0), 0.0, cos(TAU * i / 6.0))
		PropBuilder.decor_mesh(
			parent,
			"Stay%d" % i,
			TubeMesh.mesh(
				PackedVector3Array(
					[
						out * (drum - 0.5) + Vector3(0.0, brow, 0.0),
						out * 0.25 + Vector3(0.0, crown - 0.3, 0.0)
					]
				),
				0.08
			),
			Vector3.ZERO,
			SurfacePalette.chrome()
		)

	# 冠の上の金のメダル。元の絵は暗く、店内では黒い円盤に見えるので、輪と同じ金で塗る。
	var topper := PropModels.place(
		parent,
		"TowerTopper",
		load(PropModels.TOWER_TOPPER),
		PusherSpec.TOWER_TOPPER_HEIGHT,
		Vector3(0.0, PusherSpec.TOWER_CROWN_Y_TOP, 0.0),
		PropModels.TRIPO_FRONT_YAW
	)
	for node in topper.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = gold

	# 塔から席を照らす灯り。実機の島も中央から手元を照らしている。
	var wash := OmniLight3D.new()
	wash.name = "TowerWash"
	wash.position = Vector3(0.0, PusherSpec.TOWER_DRUM_Y_BOTTOM, 0.0)
	wash.light_color = Color(1.0, 0.80, 0.62)
	wash.light_energy = 5.0
	wash.light_specular = 0.2
	wash.omni_range = apothem + PusherSpec.station_radius(station_count) + 8.0
	wash.shadow_enabled = false
	parent.add_child(wash)

	# 金の輪と飾りに天井の灯りを映す。席の映り込みは塔まで届かない。
	SceneEnvironment.add_reflection_probe(
		parent,
		Vector3(0.0, (PusherSpec.TOWER_BAND_Y_BOTTOM + ArcadeRoom.CEILING_Y) * 0.5, 0.0),
		Vector3(drum * 2.6, ArcadeRoom.CEILING_Y - PusherSpec.TOWER_BAND_Y_BOTTOM, drum * 2.6),
		Vector3(0.0, 5.0, 0.0)
	)
	if merge:
		MeshMerge.bake(parent)


## 円筒のパネルの継ぎ目を押さえる角パイプ。radii は下と上の半径、span は下と上の高さ。
static func _ribs(parent: Node3D, label: String, count: int, radii: Vector2, span: Vector2) -> void:
	var rise := Vector2(radii.y - radii.x, span.y - span.x)
	var mesh := RoundedBox.mesh(Vector3(0.22, rise.length(), 0.12), 0.03)
	for i in count:
		var rib := Node3D.new()
		rib.name = "%s%d" % [label, i]
		# 外向きを z に、パネルの面に沿って寝かせる。
		var out := Vector3(sin(TAU * i / count), 0.0, cos(TAU * i / count))
		var up := (out * rise.x + Vector3.UP * rise.y).normalized()
		var across := up.cross(out).normalized()
		rib.transform = Transform3D(
			Basis(across, up, across.cross(up)),
			out * (radii.x + radii.y) * 0.5 + Vector3.UP * (span.x + span.y) * 0.5
		)
		parent.add_child(rib)
		PropBuilder.decor_mesh(rib, "Pipe", mesh, Vector3(0, 0, 0.04), SurfacePalette.chrome())
		var points := PackedVector3Array()
		for end: float in [-0.38, 0.0, 0.38]:
			points.append(Vector3(0.0, rise.length() * end, 0.10))
		PropBuilder.bolts(rib, "Bolts", points, Vector3.BACK, 0.06)


## 半径 radius、高さ height の円筒に、縦横比 aspect の絵を何枚巻くか。
static func art_copies(radius: float, height: float, aspect: float) -> int:
	return maxi(1, roundi(TAU * radius / (height * aspect)))


## 円筒。radii は x が下、y が上の半径。
static func _drum(
	parent: Node3D, label: String, radii: Vector2, y_bottom: float, y_top: float, material: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radii.x
	mesh.top_radius = radii.y
	mesh.height = y_top - y_bottom
	mesh.radial_segments = 64
	mesh.rings = 1
	return PropBuilder.decor_mesh(
		parent, label, mesh, Vector3(0.0, (y_top + y_bottom) * 0.5, 0.0), material
	)


## 内照の絵を巻いた円筒。
static func _wrapped(
	parent: Node3D,
	label: String,
	radius: float,
	y_bottom: float,
	y_top: float,
	path: String,
	aspect: float
) -> void:
	var material := SurfacePalette.art(path, 0.8).duplicate() as StandardMaterial3D
	# CylinderMesh の側面は UV の上半分だけを使う。
	var copies := art_copies(radius, y_top - y_bottom, aspect)
	material.uv1_scale = Vector3(copies, 2.0, 1.0)
	var visual := _drum(parent, label, Vector2(radius, radius), y_bottom, y_top, material)
	# 絵の継ぎ目が正面に来るので、半枚ぶん回して台名を席に向ける。
	visual.rotation.y = PI / copies


## 丸く曲げた金物の輪と、それに沿って並ぶ LED。
static func _rim(parent: Node3D, label: String, radius: float, y: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.10
	torus.outer_radius = radius + 0.24
	torus.rings = 64
	torus.ring_segments = 12
	PropBuilder.decor_mesh(parent, label, torus, Vector3(0.0, y, 0.0), SurfacePalette.chrome())
	var points := PackedVector3Array()
	var count := roundi(TAU * radius / LED_PITCH)
	for i in count:
		var angle := TAU * i / count
		points.append(Vector3(sin(angle) * (radius + 0.24), y, cos(angle) * (radius + 0.24)))
	PropBuilder.beads(parent, label + "Leds", points, LED_RADIUS, SurfacePalette.led_chase())
