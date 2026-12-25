class_name PartPalette
extends RefCounted

## 板金に付く部品の素材 ── ねじ、打ち出し、パンチング、透明アクリル、ランプ。

static var _cache := {}


## ねじの頭。艶のあるステンレス。
static func bolt() -> StandardMaterial3D:
	if not _cache.has(&"bolt"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.80, 0.79, 0.77)
		material.roughness = 0.22
		material.metallic = 0.85
		_cache[&"bolt"] = material
	return _cache[&"bolt"]


## 打ち出しの粒が並んだ板。光を細かく散らす。
static func dimpled() -> StandardMaterial3D:
	return _pressed(&"dimple", Color(0.74, 0.72, 0.68), 0.24)


## 丸穴を抜いた板(パンチングメタル)。穴の奥は暗い。
static func punched() -> StandardMaterial3D:
	var material := _pressed(&"punch", Color(0.46, 0.45, 0.44), 0.36)
	material.albedo_texture = load(SurfacePalette.METAL + "punch_albedo.jpg")
	material.metallic_texture = load(SurfacePalette.METAL + "punch_metal.jpg")
	return material


## 透明アクリルの面。
static func acrylic() -> StandardMaterial3D:
	if not _cache.has(&"acrylic"):
		var material := SurfacePalette.glass().duplicate() as StandardMaterial3D
		material.albedo_color = Color(0.80, 0.90, 0.96, 0.025)
		_cache[&"acrylic"] = material
	return _cache[&"acrylic"]


## 透明アクリルの切り口。中を通った光が集まって、ここだけ明るく見える。
static func acrylic_edge() -> StandardMaterial3D:
	return _lit(&"acrylic_edge", Color(0.62, 0.86, 1.0), 0.75)


## 透明板に彫った筋。
static func engraved() -> StandardMaterial3D:
	return _lit(&"engraved", Color(0.16, 0.42, 1.0), 1.1)


## 平たい丸いランプのレンズ。電球色。
static func amber_lens() -> StandardMaterial3D:
	return _lit(&"amber_lens", Color(1.0, 0.46, 0.14), 2.0)


## 裏から照らした乳白の樹脂板。warm で隣り合う区画の色を変える。
static func milk(warm: bool) -> StandardMaterial3D:
	if warm:
		return _lit(&"milk_warm", Color(1.0, 0.80, 0.52), 0.16)
	return _lit(&"milk", Color(0.94, 0.95, 1.0), 0.16)


static func red_led() -> StandardMaterial3D:
	return _lit(&"red_led", Color(1.0, 0.08, 0.06), 3.2)


static func blue_led() -> StandardMaterial3D:
	return _lit(&"blue_led", Color(0.10, 0.40, 1.0), 3.2)


static func _pressed(pattern: StringName, albedo: Color, roughness: float) -> StandardMaterial3D:
	if not _cache.has(pattern):
		var material := SurfacePalette.chrome().duplicate() as StandardMaterial3D
		material.albedo_color = albedo
		material.roughness_texture = null
		material.roughness = roughness
		material.normal_texture = load(SurfacePalette.METAL + pattern + "_normal.png")
		material.normal_scale = 1.0
		_cache[pattern] = material
	return _cache[pattern]


static func _lit(key: StringName, color: Color, energy: float) -> StandardMaterial3D:
	if not _cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color * 0.4
		material.roughness = 0.4
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = energy
		_cache[key] = material
	return _cache[key]
