class_name PusherTower
extends RefCounted

## 島の中央塔。店内のどこからでも見える、この台の看板。
##
## 実機の大型プッシャーは、島の真ん中に円い抽選機や看板が載っている。
## 下から、色の分かれた抽選盤の帯、台名を巻いた大きな胴、金の冠。
## 盤の区画には数字を書かない。存在しない抽選の数字を出すのは、
## 設計書 1 章が禁じている「嘘の情報」になる。

const ART_DRUM := "res://assets/textures/cabinet/drum.png"
const LED_PITCH := 0.42
const LED_RADIUS := 0.10


static func build(parent: Node3D, station_count: int) -> void:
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
		LightPalette.ice(PusherDress.VIOLET, PusherDress.BLUE, 1.6, Vector2(150.0, 34.0), 0.5)
	)
	_rim(parent, "BandRimBottom", band, PusherSpec.TOWER_BAND_Y_BOTTOM)
	_rim(parent, "BandRimTop", band, PusherSpec.TOWER_BAND_Y_TOP)

	# 帯から胴へ広がる金の受け。
	var drum := apothem * PusherSpec.TOWER_DRUM_WIDTH
	_drum(
		parent,
		"TowerFlare",
		Vector2(band, drum),
		PusherSpec.TOWER_BAND_Y_TOP,
		PusherSpec.TOWER_DRUM_Y_BOTTOM,
		gold
	)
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
	_drum(
		parent,
		"TowerCrown",
		Vector2(drum, band * 0.45),
		PusherSpec.TOWER_DRUM_Y_TOP,
		PusherSpec.TOWER_CROWN_Y_TOP,
		gold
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


## 金の輪と、それに沿って並ぶ LED。
static func _rim(parent: Node3D, label: String, radius: float, y: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.10
	torus.outer_radius = radius + 0.24
	torus.rings = 64
	torus.ring_segments = 12
	PropBuilder.decor_mesh(parent, label, torus, Vector3(0.0, y, 0.0), SurfacePalette.gold())
	var points := PackedVector3Array()
	var count := roundi(TAU * radius / LED_PITCH)
	for i in count:
		var angle := TAU * i / count
		points.append(Vector3(sin(angle) * (radius + 0.24), y, cos(angle) * (radius + 0.24)))
	PropBuilder.beads(parent, label + "Leds", points, LED_RADIUS, SurfacePalette.led_chase())
