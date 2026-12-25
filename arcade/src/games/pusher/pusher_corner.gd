class_name PusherCorner
extends RefCounted

## 席と席のあいだを埋める、島の角。見た目だけで当たり判定は持たない。
##
## 実機の島は、席が離れて立つ箱ではなく、ひと続きの多角形の機械に見える。
## 角はガラスの中に大きな円い抽選盤が光っている場所で、看板も途切れずに回る。
## 盤そのものは PusherDisc。

const ART_FRONT := "res://assets/textures/cabinet/side.png"


## merge を切ると、部品を結合せずに残す(テストが 1 つずつ調べる)。
static func build(parent: Node3D, station_count: int, merge := true) -> void:
	for index in station_count:
		var ends := edge(index, station_count)
		var corner := Node3D.new()
		corner.name = "Corner%d" % index
		var middle := (ends[0] + ends[1]) * 0.5
		# 自分の座標では +z が外、x が隣り合う席を結ぶ向き。
		corner.transform = Transform3D(Basis(Vector3.UP, atan2(middle.x, middle.z)), middle)
		parent.add_child(corner)
		_build_corner(corner, ends[0].distance_to(ends[1]) * 0.5, station_count)
		if merge:
			MeshMerge.bake(corner)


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


static func _build_corner(corner: Node3D, half: float, count: int) -> void:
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
	# 奥は両脇の席の側面が寄って狭まる。床の板と、突き当たりの黒い板で閉じる。
	var narrow := tan(PI / count)
	var depth := half / narrow - 0.5
	var tip := half - depth * narrow
	var deck := (
		PropBuilder
		. decor_mesh(
			corner,
			"Deck",
			(
				SheetMetal
				. cut_plate(
					PackedVector2Array(
						[
							Vector2(-half, -0.1),
							Vector2(-tip, -depth),
							Vector2(tip, -depth),
							Vector2(half, -0.1),
						]
					),
					PusherDressSpec.SHEET
				)
			),
			Vector3(0.0, ledge + 0.19, 0.0),
			SurfacePalette.steel()
		)
	)
	# 板の y を奥行きに向ける。
	deck.rotation.x = PI * 0.5
	_slab(
		corner,
		"Back",
		Vector3(-tip, ledge, -depth - 0.1),
		Vector3(tip, glass_top, -depth),
		SurfacePalette.backdrop()
	)
	var art_half := half * 0.78
	var middle := (bottom + ledge) * 0.5
	PropBuilder.bolted_print(
		corner,
		"BaseArt",
		Vector2(art_half, art_half * 2.0 / 3.0),
		Vector3(0.0, middle, 0.0),
		LightPalette.foil(ART_FRONT, 0.12, 90.0)
	)
	# 看板を支える柱。席の柱とは別に、角の両端に立つ。
	for side: float in [-1.0, 1.0]:
		var x := side * (half - 0.12)
		_slab(
			corner,
			"Post%s" % ("L" if side < 0.0 else "R"),
			Vector3(x - 0.12, ledge, -0.2),
			Vector3(x + 0.12, glass_top, 0.04),
			SurfacePalette.chrome()
		)
	PropBuilder.decor_box(
		corner,
		"Glass",
		Vector3(half * 2.0, glass_top - ledge, PusherSpec.GLASS_THICKNESS),
		Vector3(0.0, (glass_top + ledge) * 0.5, -0.05),
		SurfacePalette.glass()
	)
	PusherDisc.build(corner, PusherDisc.fit_radius(half, count), 1.9, ledge + 0.2)
	PusherDress.build_marquee_panel(
		corner,
		half,
		-0.2,
		LightPalette.ice(PusherDress.FROST, PusherDress.ICE, 1.1, Vector2(70.0, 20.0), 1.0)
	)


static func _slab(
	corner: Node3D, label: String, low: Vector3, high: Vector3, material: Material
) -> void:
	PropBuilder.decor_rounded(corner, label, AABB(low, high - low), 0.05, material)
