class_name PusherCorner
extends RefCounted

## 席と席のあいだを埋める、島の角。見た目だけで当たり判定は持たない。
##
## 実機の島は、席が離れて立つ箱ではなく、ひと続きの多角形の機械に見える。
## 角はガラスの中に大きな円い抽選盤が光っている場所で、看板も途切れずに回る。
## 盤は飾りで回らない。数字も書かない(存在しない抽選の情報になる)。

const ART_DISC := "res://assets/textures/cabinet/disc.png"
const ART_FRONT := "res://assets/textures/cabinet/side.png"


static func build(parent: Node3D, station_count: int) -> void:
	for index in station_count:
		var ends := edge(index, station_count)
		var corner := Node3D.new()
		corner.name = "Corner%d" % index
		var middle := (ends[0] + ends[1]) * 0.5
		# 自分の座標では +z が外、x が隣り合う席を結ぶ向き。
		corner.transform = Transform3D(Basis(Vector3.UP, atan2(middle.x, middle.z)), middle)
		parent.add_child(corner)
		_build_corner(corner, ends[0].distance_to(ends[1]) * 0.5)


## index 番の席と次の席のあいだに渡す線の両端。どちらも席の側面の上にある。
static func edge(index: int, count: int) -> PackedVector3Array:
	var half := PusherSpec.CABINET_HALF_WIDTH
	return PackedVector3Array(
		[
			PusherSpec.station_transform(index, count) * Vector3(half, 0.0, PusherSpec.CORNER_Z),
			(
				PusherSpec.station_transform((index + 1) % count, count)
				* Vector3(-half, 0.0, PusherSpec.CORNER_Z)
			),
		]
	)


static func _build_corner(corner: Node3D, half: float) -> void:
	var shell := SurfacePalette.cabinet_frame()
	var bottom := PusherSpec.CABINET_Y_BOTTOM
	var ledge := PusherSpec.GLASS_Y_BOTTOM
	var glass_top := PusherDressSpec.MARQUEE_Y_BOTTOM
	_slab(corner, "Base", Vector3(-half, bottom, -0.4), Vector3(half, ledge, 0.0), shell)
	_slab(
		corner,
		"Ledge",
		Vector3(-half, ledge, -0.6),
		Vector3(half, ledge + 0.2, 0.25),
		SurfacePalette.chrome()
	)
	# 奥を閉じる黒い面。無いと、向こう側の席の裏まで素通しになる。
	var depth := half * 0.92
	_slab(
		corner,
		"Back",
		Vector3(-half * 0.6, ledge, -depth - 0.1),
		Vector3(half * 0.6, glass_top + 1.5, -depth),
		SurfacePalette.backdrop()
	)
	var line := QuadMesh.new()
	line.size = Vector2(half * 2.0 - 0.1, 0.08)
	PropBuilder.decor_mesh(
		corner,
		"LedgeLight",
		line,
		Vector3(0.0, ledge + 0.1, 0.254),
		LightPalette.ice(PusherDress.CYAN, PusherDress.VIOLET, 2.2, Vector2(150.0, 1.0), 1.0)
	)
	var art_half := half * 0.78
	var middle := (bottom + ledge) * 0.5
	PropBuilder.framed_art(
		corner,
		"BaseArt",
		Vector2(-art_half, middle - art_half * 2.0 / 3.0),
		Vector2(art_half, middle + art_half * 2.0 / 3.0),
		0.0,
		LightPalette.foil(ART_FRONT, 0.25, 90.0),
		0.07
	)
	PropBuilder.decor_box(
		corner,
		"Glass",
		Vector3(half * 2.0, glass_top - ledge, PusherSpec.GLASS_THICKNESS),
		Vector3(0.0, (glass_top + ledge) * 0.5, -0.05),
		SurfacePalette.glass()
	)
	_build_disc(corner, half)
	PusherDress.build_marquee_panel(
		corner,
		half,
		-0.2,
		LightPalette.ice(PusherDress.CYAN, PusherDress.VIOLET, 1.5, Vector2(70.0, 20.0), 1.0)
	)


## 円い抽選盤。客のほうへ起こして、縁を光の輪で囲む。
static func _build_disc(corner: Node3D, half: float) -> void:
	var radius := half * 0.52
	var disc := Node3D.new()
	disc.name = "Disc"
	disc.position = Vector3(0.0, 2.5, -half * 0.45)
	disc.rotation.x = -0.75
	corner.add_child(disc)
	var face := QuadMesh.new()
	face.size = Vector2.ONE * radius * 2.0
	PropBuilder.decor_mesh(
		disc, "Face", face, Vector3(0.0, 0.0, 0.03), SurfacePalette.cutout(ART_DISC, 0.7)
	)
	var ring := PackedVector3Array()
	for i in 49:
		var angle := TAU * i / 48
		ring.append(Vector3(cos(angle), sin(angle), 0.0) * (radius + 0.08))
	PropBuilder.decor_mesh(
		disc,
		"Ring",
		TubeMesh.mesh(ring, 0.12),
		Vector3.ZERO,
		LightPalette.ice(PusherDress.ICE, PusherDress.VIOLET, 1.6, Vector2(26.0, 4.2), 120.0)
	)
	var stem := CylinderMesh.new()
	stem.top_radius = radius * 0.3
	stem.bottom_radius = radius * 0.55
	stem.height = 3.0
	PropBuilder.decor_mesh(
		corner, "Stem", stem, disc.position + Vector3(0.0, -1.7, -0.5), SurfacePalette.chrome()
	)


static func _slab(
	corner: Node3D, label: String, low: Vector3, high: Vector3, material: Material
) -> void:
	PropBuilder.decor_rounded(corner, label, AABB(low, high - low), 0.05, material)
